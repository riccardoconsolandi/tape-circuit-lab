import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:dio/dio.dart';
import 'design_system/backend_messages.dart';
import 'design_system/dialog.dart';
import 'design_system/error_text.dart';
import 'design_system/si.dart';
import 'design_system/signal_sources.dart';
import 'l10n/app_localizations.dart';
import 'signal_preview.dart';

typedef LabMap = Map<String, dynamic>;

/// Set by the editor: writes an export through the backend when it has a folder
/// configured (TAPE_EXPORT_DIR). Returns false to fall back to the save panel.
Future<String?> Function(String name, List<int> bytes)? exportSink;

Future<dynamic> native(String method, [dynamic data]) async {
  if (method == 'save' && exportSink != null && data is Map) {
    final bytes = data['bytes'];
    if (bytes is List<int>) {
      final savedName = await exportSink!('${data['name']}', bytes);
      if (savedName != null) return savedName;
    }
  }
  return const MethodChannel('tape/window').invokeMethod(method, data);
}

Future<void> showLab(
  BuildContext context,
  Dio api,
  int revision,
  String probe,
  LabMap circuit,
  LabMap? result,
  GlobalKey boardKey,
  GlobalKey plotKey,
  String Function(List, String) schematicSvg,
  void Function(LabMap) onResult, {
  Rect? drawing,
  LabMap? audioOptions,
  void Function(LabMap)? onAudioOptions,
  String? initialMode,
  void Function(String)? onError,
}) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (_) => SignalLabDialog(
    post: (op, data) async =>
        (await api.post(op, data: {'revision': revision, ...data})).data,
    revision: revision,
    probe: probe,
    circuit: circuit,
    result: result,
    boardKey: boardKey,
    plotKey: plotKey,
    schematicSvg: schematicSvg,
    drawing: drawing,
    onResult: onResult,
    audioOptions: audioOptions,
    onAudioOptions: onAudioOptions,
    initialMode: initialMode,
    onError: onError,
  ),
);

/// What an operation left behind: a short status and, for a measurement, the
/// figures to keep in view.
class _Outcome {
  final String status;

  /// Figures of a measurement; the first one is the answer.
  final List<(String, String)> figures;
  final String? formula;
  final TapeTone tone;
  const _Outcome(
    this.status, {
    this.figures = const [],
    this.formula,
    this.tone = TapeTone.success,
  });
}

/// Test signals, WAV listening and export for one revision of the circuit.
class SignalLabDialog extends StatefulWidget {
  final Future<LabMap> Function(String op, LabMap data) post;
  final int revision;
  final String probe;
  final LabMap circuit;
  final LabMap? result, audioOptions;
  final GlobalKey boardKey, plotKey;
  final String Function(List, String) schematicSvg;

  /// The used part of the sheet: the schematic image is cut to it.
  final Rect? drawing;
  final void Function(LabMap) onResult;
  final void Function(LabMap)? onAudioOptions;

  /// Analysis in view when the window opens.
  final String? initialMode;

  /// Told the text of every failure, for the simulation console.
  final void Function(String)? onError;
  const SignalLabDialog({
    required this.post,
    required this.revision,
    required this.probe,
    required this.circuit,
    required this.result,
    required this.boardKey,
    required this.plotKey,
    required this.schematicSvg,
    this.drawing,
    required this.onResult,
    this.audioOptions,
    this.onAudioOptions,
    this.initialMode,
    this.onError,
    super.key,
  });

  @override
  State<SignalLabDialog> createState() => _SignalLabDialogState();
}

class _SignalLabDialogState extends State<SignalLabDialog> {
  late final sources = [
    for (final p in signalFirst(widget.circuit['parts']))
      if (!'${p['id']}'.startsWith('I')) p['id'] as String,
  ];
  late String? source = sources.contains(widget.audioOptions?['source'])
      ? widget.audioOptions!['source']
      : sources.firstOrNull;
  String section = 'analysis', window = 'hann', channel = 'mix';
  late String mode = widget.initialMode ?? 'fft';

  /// Text of every numeric field, kept when another analysis is chosen.
  late final values = <String, String>{
    'frequency': '1000',
    'frequency2': '1100',
    'amplitude': '1',
    'offset': '0',
    'warmup':
        (widget.circuit['parts'] as List).any((p) => p['id'].startsWith('Q'))
        ? '384'
        : '24',
    'harmonics': '10',
    'band': '',
    'start': '0',
    'frames': '48000',
    'sourceOhms': '0',
  };
  bool busy = false, loop = false, removeDc = true, power = false;
  int oversampling = 2, outputRate = 0;

  /// Level-matched comparison: only the playback volume changes.
  bool matched = false;
  String heard = 'dry';

  double factor(String key) {
    final factors = audio?['level_match'];
    return matched && factors is Map ? (factors[key] as num).toDouble() : 1;
  }

  /// A saved offset is in view from the start.
  late bool advanced = siNumber(values['offset']!) != 0;
  double volume = .35;
  String? job, wav;
  late LabMap? result = widget.result;
  late LabMap? audio =
      result?['mode'] == 'audio' && result?['revision'] == widget.revision
      ? result
      : null;
  _Outcome? outcome;
  String? outcomeSection;

  /// Last figures of each analysis with the settings behind them. Playing or
  /// saving a file changes the status, never these.
  final results = <String, (_Outcome, String)>{};

  /// Settings of the running job, taken again once its WAV is chosen.
  String ranWith = '';
  String get kind => section == 'audio' ? 'audio' : mode;
  late WavPreview? file = wav == null ? null : WavPreview.read(wav!);

  AppLocalizations get l => AppLocalizations.of(context);

  @override
  void initState() {
    super.initState();
    final saved = widget.audioOptions;
    wav = saved?['wav'];
    if (wav != null) {
      values['amplitude'] = '${saved?['amplitude'] ?? 1}';
      values['offset'] = '${saved?['offset'] ?? 0}';
      values['start'] = '${saved?['start_frame'] ?? 0}';
      values['frames'] = '${saved?['frames'] ?? 48000}';
      channel = saved?['channel'] ?? 'mix';
      removeDc = saved?['remove_dc'] ?? true;
      oversampling = saved?['oversampling'] ?? 2;
      outputRate = saved?['output_rate'] ?? 0;
      values['sourceOhms'] = '${saved?['source_ohms'] ?? 0}';
    }
  }

  @override
  void dispose() {
    if (audio != null) native('stop').catchError((_) => null);
    super.dispose();
  }

  static const limits = <String, (num, num)>{
    'frequency': (10, 100000),
    'frequency2': (10, 100000),
    'offset': (-500, 500),
    'warmup': (1, 384),
    'harmonics': (2, 100),
    'frames': (16, 48000),
    'sourceOhms': (0, 10000000),
  };

  num number(String key) => siNumber(values[key]!)!;

  /// Why a field cannot be used, before the backend checks it again.
  String? problem(String key) {
    final text = values[key]!.trim();
    if (key == 'band' && text.isEmpty) return null;
    final value = siNumber(text);
    if (value == null) return l.optInvalid;
    final whole = switch (key) {
      'warmup' || 'harmonics' || 'start' || 'frames' => true,
      'frequency' || 'frequency2' => section == 'analysis' && mode == 'imd',
      _ => false,
    };
    if (whole && value is! int) return l.labInteger;
    if (key == 'amplitude' && (value <= 0 || value > 100)) {
      return l.labRange('> 0', '100');
    }
    if (key == 'start' && value < 0) return l.optInvalid;
    if (key == 'band') {
      final tone = siNumber(values['frequency']!);
      if (tone != null && (value < 2 * tone || value > 256 * tone)) {
        return l.labRange('${2 * tone}', '${256 * tone}');
      }
    }
    if (key == 'frames' && value * oversampling > 192000) {
      return l.labRange('16', '${192000 ~/ oversampling}');
    }
    final limit = limits[key];
    if (limit != null && (value < limit.$1 || value > limit.$2)) {
      return l.labRange('${limit.$1}', '${limit.$2}');
    }
    if (key == 'frequency2') {
      final first = siNumber(values['frequency']!);
      if (first != null && value <= first) return l.labToneOrder;
    }
    return null;
  }

  List<String> get used => section == 'audio'
      ? const ['amplitude', 'offset', 'start', 'frames', 'sourceOhms']
      : switch (mode) {
          'fft' => const [
            'frequency',
            'amplitude',
            'offset',
            'warmup',
            'harmonics',
            'band',
          ],
          'imd' => const ['frequency', 'frequency2', 'amplitude', 'offset'],
          _ => const [],
        };

  bool get ready => used.every((key) => problem(key) == null);

  String get settings => jsonEncode([
    kind,
    source,
    for (final key in used) values[key],
    if (section == 'audio') ...[
      channel,
      removeDc,
      oversampling,
      outputRate,
      wav.hashCode,
    ],
    if (section == 'analysis' && mode == 'fft') ...[window, power],
  ]);

  Future<void> perform(Future<_Outcome> Function() task) async {
    setState(() {
      busy = true;
      outcome = null;
      outcomeSection = section;
    });
    final started = kind;
    ranWith = settings;
    late _Outcome done;
    try {
      done = await task();
    } catch (e) {
      if (!mounted) return;
      widget.onError?.call(errorText(e));
      done = _Outcome(
        backendText(l.localeName, errorText(e)),
        tone: TapeTone.error,
      );
    }
    if (mounted) {
      setState(() {
        outcome = done;
        if (done.figures.isNotEmpty || done.formula != null) {
          results[started] = (done, ranWith);
        }
        job = null;
        busy = false;
      });
    }
  }

  Future<_Outcome> save(String name, List<int> bytes) async {
    final text = l;
    // An export folder answers with the name used, the save panel with true.
    final saved = await native('save', {
      'name': name,
      'bytes': Uint8List.fromList(bytes),
    });
    return saved == true || saved is String
        ? _Outcome(text.labSaved(saved is String ? saved : name))
        : _Outcome(text.labCancelled, tone: TapeTone.neutral);
  }

  Future<_Outcome> snapshot(GlobalKey key, String name, {Rect? crop}) async {
    final view =
        key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (view == null) return _Outcome(l.labOpenPanel, tone: TapeTone.warning);
    final part = crop?.intersect(Offset.zero & view.size);
    final ui.Image image;
    if (part == null || part.isEmpty) {
      image = await view.toImage(pixelRatio: 3);
    } else {
      // Only the used part of the sheet, drawn again larger: a small circuit
      // gives an image as wide as a big one, not a few enlarged pixels.
      final scale = math.min(
        math.max(3.0, 3840 / part.width),
        8192 / math.max(part.width, part.height),
      );
      // What toImage does, on a part of the boundary.
      // ignore: invalid_use_of_protected_member
      final layer = view.layer! as OffsetLayer;
      image = await layer.toImage(part, pixelRatio: scale);
    }
    try {
      final bytes = (await image.toByteData(
        format: ui.ImageByteFormat.png,
      ))!.buffer.asUint8List();
      return await save('$name.png', bytes);
    } finally {
      image.dispose();
    }
  }

  Future<_Outcome> analyze(String mode, {bool load = false}) async {
    final l = this.l;
    final closed = _Outcome(l.labClosed, tone: TapeTone.neutral);
    final opts = <String, dynamic>{};
    if (mode != 'symbolic') {
      if (source != null) opts['source'] = source;
      opts['amplitude'] = number('amplitude').toDouble();
      opts['offset'] = number('offset').toDouble();
      if (mode == 'fft') {
        opts['frequency'] = number('frequency').toDouble();
        opts['warmup_cycles'] = number('warmup');
        opts['window'] = window;
        opts['harmonics'] = number('harmonics');
        opts['scale'] = power ? 'power' : 'amplitude';
        if (values['band']!.trim().isNotEmpty) {
          opts['band_hz'] = number('band').toDouble();
        }
      } else if (mode == 'imd') {
        opts['frequency1'] = number('frequency');
        opts['frequency2'] = number('frequency2');
      } else {
        opts['channel'] = channel;
        opts['start_frame'] = number('start');
        opts['frames'] = number('frames');
        opts['remove_dc'] = removeDc;
        // Defaults are left out, so older projects keep the same settings.
        if (oversampling != 2) opts['oversampling'] = oversampling;
        if (outputRate != 0) opts['output_rate'] = outputRate;
        if (number('sourceOhms') != 0) {
          opts['source_ohms'] = number('sourceOhms').toDouble();
        }
        if (load || wav == null) {
          final chosen = await native('open', 'wav');
          if (!mounted) return closed;
          if (chosen == null) {
            return _Outcome(l.labCancelled, tone: TapeTone.neutral);
          }
          setState(() {
            wav = base64Encode(chosen);
            file = WavPreview.read(wav!);
            ranWith = settings;
          });
        }
        opts['wav'] = wav;
      }
    }
    final start = await widget.post('start', {
      'mode': mode,
      'probe': widget.probe,
      'options': opts,
    });
    if (!mounted) return closed;
    setState(() => job = start['job']);
    while (mounted) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
      final state = await widget.post('job', {'job': job});
      if (state['status'] == 'running') continue;
      if (state['status'] == 'cancelled') {
        return _Outcome(l.labCancelled, tone: TapeTone.neutral);
      }
      if (state['status'] != 'done') {
        final problem = '${state['error'] ?? state['status']}';
        widget.onError?.call(problem);
        return _Outcome(
          backendText(l.localeName, problem),
          tone: TapeTone.error,
        );
      }
      final LabMap d = state['result'];
      if ((await widget.post('state', {}))['revision'] != widget.revision) {
        return _Outcome(l.labStale, tone: TapeTone.warning);
      }
      if (mode == 'symbolic') {
        return _Outcome(l.labDone, formula: symbolicText(l, d));
      }
      result = d;
      if (mode == 'audio') {
        audio = d;
        widget.onAudioOptions?.call(Map<String, dynamic>.from(opts));
      }
      widget.onResult(d);
      if (mode == 'audio') {
        return _Outcome(
          l.labAudioDone(
            '${d['output_rate'] ?? d['rate']}',
            '${d["frames"]}',
            siValue(d["peak"], 'V', digits: 4),
            (d["gain"] as num).toStringAsPrecision(4),
          ),
          figures: [
            (l.labPeakAfter, siValue(d['peak'], 'V', digits: 4)),
            if (d['dc'] != null) (l.labQDc, siValue(d['dc'], 'V', digits: 4)),
          ],
        );
      }
      if (mode == 'imd') {
        return _Outcome(
          l.labDone,
          figures: [
            ('IMD', '${(d["imd_percent"] as num).toStringAsPrecision(4)} %'),
            for (final e in (d['products'] as Map).entries)
              (
                '${e.key} · ${siValue(e.value['frequency'], 'Hz')}',
                siValue(e.value['amplitude'], 'V', digits: 4),
              ),
          ],
        );
      }
      final drift = d['cycle_drift'] as num;
      return _Outcome(
        drift > 0.001
            ? l.labDrift((drift * 100).toStringAsPrecision(3))
            : l.labDone,
        tone: drift > 0.001 ? TapeTone.warning : TapeTone.success,
        figures: [
          ('THD', '${(d["thd_percent"] as num).toStringAsPrecision(4)} %'),
          ('THD+N', '${(d["thdn_percent"] as num).toStringAsPrecision(4)} %'),
          // 400 dB is the ceiling the engine writes when nothing is left once
          // the harmonics are removed: a missing residual, not a ratio.
          (
            'SNR',
            (d['snr_db'] as num) >= 400
                ? l.labSnrNone
                : '${(d["snr_db"] as num).toStringAsFixed(1)} dB',
          ),
          for (final (i, h) in (d["harmonics"] as List).indexed)
            (
              i == 0 ? l.labFundamental : l.labHarmonicRow('${i + 1}'),
              siValue(h, 'V', digits: 4),
            ),
        ],
      );
    }
    return closed;
  }

  static String symbolicText(AppLocalizations l, LabMap d) {
    String roots(List all) => all.isEmpty
        ? l.labNoRoots
        : [
            for (final z in all)
              '${(z['hz'] as num).toStringAsPrecision(6)} Hz (${(z['real'] as num).toStringAsPrecision(4)}${z['imag'] == 0 ? '' : ' ${z['imag'] > 0 ? '+' : '−'} j${(z['imag'] as num).abs().toStringAsPrecision(4)}'})${z['q'] == null ? '' : ' Q ${(z['q'] as num).toStringAsPrecision(4)}'}',
          ].join('; ');
    return [
      'H(s) = ${d["expression"]}',
      '${d["numeric"]}',
      if (d['differential_equation'] != null)
        '${l.labTimeEquation}:\n${d['differential_equation']}',
      '${l.labPoles}: ${roots(d['poles'])}',
      '${l.labZeros}: ${roots(d['zeros'])}',
      if (d['input_impedance'] != null)
        '${l.labInputZ}: ${d['input_impedance']}',
      if ((d['nodal_equations'] as List).isNotEmpty)
        '${l.labNodal}:\n${d['nodal_equations'].join('\n')}',
    ].join('\n');
  }

  Future<_Outcome> play(String key) async {
    final l = this.l;
    heard = key;
    await native('play', {
      'bytes': base64Decode(audio![key]),
      'loop': loop,
      'volume': volume * factor(key),
    });
    final now = (await widget.post('state', {}))['revision'];
    final playing = key == 'dry' ? l.labPlayingDry : l.labPlayingWet;
    return now == widget.revision
        ? _Outcome(playing)
        : _Outcome(
            '$playing ${l.labPlayingOld('${widget.revision}', '$now')}',
            tone: TapeTone.warning,
          );
  }

  Future<void> cancel() async {
    try {
      await widget.post('cancel', {'job': job});
    } catch (_) {
      // The job poll reports how the simulation ended.
    }
  }

  Widget field(
    String key,
    String label, {
    String? unit,
    String? tooltip,
    String? hint,
  }) => TapeNumericField(
    key: ValueKey('lab-$key'),
    label: label,
    value: values[key]!,
    unit: unit,
    tooltip: tooltip,
    hint: hint,
    enabled: !busy,
    error: problem(key),
    onChanged: (v) => setState(() => values[key] = v),
    onSubmitted: primary?.$3,
  );

  Widget get sourceSelect => TapeSelect<String>(
    label: l.labDrive,
    tooltip: l.labTipSource,
    fieldKey: const ValueKey('lab-source'),
    value: source,
    items: [for (final id in sources) (id, id)],
    onChanged: busy ? null : (v) => setState(() => source = v),
  );

  Widget get amplitude =>
      field('amplitude', l.labAmplitude, unit: 'V', tooltip: l.labTipAmplitude);
  Widget get offset =>
      field('offset', l.labOffset, unit: 'V', tooltip: l.labTipOffset);

  List<Widget> analysisContent() {
    final cards = [
      ('fft', Icons.graphic_eq, 'FFT + THD', l.labFftHelp),
      ('imd', Icons.call_merge, 'IMD', l.labImdHelp),
      ('symbolic', Icons.functions, l.labSymbolic, l.labSymbolicHelp),
    ];
    return [
      TapeSection(
        title: l.labTypeGroup,
        child: TapeGrid(
          children: [
            for (final (id, icon, name, help) in cards)
              TapeAnalysisCard(
                key: ValueKey('lab-mode-$id'),
                icon: icon,
                name: name,
                description: help,
                selected: mode == id,
                onPressed: busy ? null : () => setState(() => mode = id),
              ),
          ],
        ),
      ),
      if (mode == 'symbolic') ...[
        TapeNote(l.labSymbolicNote),
        if (results[kind] case (_Outcome(:final formula?), _))
          TapeSection(
            title: l.labResultTitle('${widget.revision}'),
            description: l.labSymbolicMethod,
            child: SelectionArea(
              child: Text(
                formula,
                style: TapeTokens.of(
                  context,
                ).value.copyWith(fontSize: 12, height: 1.6),
              ),
            ),
          ),
      ] else
        TapeSection(
          title: l.labSignalGroup,
          child: TapeGrid(
            columns: mode == 'imd' ? 2 : 3,
            children: [
              sourceSelect,
              field(
                'frequency',
                mode == 'imd' ? l.labTone1 : l.labFrequency,
                unit: 'Hz',
                tooltip: mode == 'imd' ? l.labTipTones : null,
              ),
              if (mode == 'imd')
                field(
                  'frequency2',
                  l.labTone2,
                  unit: 'Hz',
                  tooltip: l.labTipTones,
                ),
              amplitude,
            ],
          ),
        ),
      if (mode == 'fft')
        TapeSection(
          title: l.labProcessingGroup,
          child: TapeGrid(
            children: [
              field(
                'warmup',
                l.labSettling,
                unit: l.labCycles,
                tooltip: l.labTipSettling,
              ),
              TapeSelect<String>(
                label: l.labWindow,
                tooltip: l.labTipWindow,
                fieldKey: const ValueKey('lab-window'),
                value: window,
                items: const [
                  ('hann', 'Hann'),
                  ('blackman', 'Blackman'),
                  ('flattop', 'Flat top'),
                  ('rectangular', 'Rectangular'),
                ],
                onChanged: busy ? null : (v) => setState(() => window = v!),
              ),
            ],
          ),
        ),
      if (mode != 'symbolic')
        TapeDisclosure(
          key: const ValueKey('lab-advanced'),
          title: l.labAdvancedGroup,
          description: mode == 'fft' ? l.labAdvancedHelp : l.labAdvancedImdHelp,
          // A value that cannot be used must be visible.
          open:
              advanced ||
              problem('offset') != null ||
              mode == 'fft' &&
                  (problem('harmonics') != null || problem('band') != null),
          onToggle: (v) => setState(() => advanced = v),
          child: TapeGrid(
            children: [
              offset,
              if (mode == 'fft') ...[
                field('harmonics', l.labHarmonics, tooltip: l.labTipHarmonics),
                field(
                  'band',
                  l.labBand,
                  unit: 'Hz',
                  hint: l.labFullBand,
                  tooltip: l.labTipBand,
                ),
                TapeSegmentedControl<bool>(
                  label: l.labScale,
                  tooltip: l.labTipScale,
                  value: power,
                  items: [
                    (false, l.labScaleAmplitude),
                    (true, l.labScalePower),
                  ],
                  onChanged: busy ? null : (v) => setState(() => power = v),
                ),
              ],
            ],
          ),
        ),
    ];
  }

  List<Widget> audioContent() {
    final t = TapeTokens.of(context);
    Widget row(
      IconData icon,
      String name,
      Future<_Outcome> Function() task, {
      String? description,
      String? tag,
    }) => TapeActionRow(
      icon: icon,
      name: name,
      description: description,
      tag: tag,
      onPressed: busy ? null : () => perform(task),
    );
    Widget transport(
      IconData icon,
      String name,
      String method,
      String done, [
      TapeTone tone = TapeTone.neutral,
    ]) => TapeSecondaryButton(
      icon: icon,
      label: name,
      onPressed: busy
          ? null
          : () => perform(() async {
              await native(method);
              return _Outcome(done, tone: tone);
            }),
    );
    return [
      TapeSection(
        title: l.labSignalGroup,
        child: TapeGrid(
          children: [
            sourceSelect,
            amplitude,
            offset,
            field(
              'sourceOhms',
              l.labSourceOhms,
              unit: 'Ω',
              tooltip: l.labTipSourceOhms,
            ),
          ],
        ),
      ),
      TapeSection(
        title: l.labFileGroup,
        description: l.labWav,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TapeGrid(
              children: [
                field('start', l.labStartFrame, unit: l.labSamples),
                field('frames', l.labLength, unit: l.labSamples),
                TapeSegmentedControl<String>(
                  label: l.labChannel,
                  value: channel,
                  items: [
                    ('mix', l.labMix),
                    ('left', l.labLeft),
                    ('right', l.labRight),
                  ],
                  onChanged: busy ? null : (v) => setState(() => channel = v),
                ),
                TapeSelect<int>(
                  label: l.labOversampling,
                  tooltip: l.labTipOversampling,
                  fieldKey: const ValueKey('lab-oversampling'),
                  value: oversampling,
                  items: const [(2, '2×'), (4, '4×'), (8, '8×')],
                  onChanged: busy
                      ? null
                      : (v) => setState(() => oversampling = v ?? 2),
                ),
                TapeSelect<int>(
                  label: l.labOutputRate,
                  fieldKey: const ValueKey('lab-output-rate'),
                  value: outputRate,
                  items: [
                    (0, l.labSameRate),
                    for (final rate in const [
                      44100,
                      48000,
                      88200,
                      96000,
                      192000,
                    ])
                      (rate, siValue(rate, 'Hz')),
                  ],
                  onChanged: busy
                      ? null
                      : (v) => setState(() => outputRate = v ?? 0),
                ),
              ],
            ),
            const SizedBox(height: TapeSpace.md),
            TapeToggle(
              label: l.labRemoveDc,
              tooltip: l.labTipRemoveDc,
              value: removeDc,
              onChanged: busy ? null : (v) => setState(() => removeDc = v),
            ),
          ],
        ),
      ),
      TapeSection(
        title: l.labListenGroup,
        child: audio == null
            ? Text(l.labNoAudio, style: t.description)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TapeGrid(
                    children: [
                      row(Icons.play_arrow, l.labDry, () => play('dry')),
                      row(Icons.play_arrow, l.labWet, () => play('wet')),
                    ],
                  ),
                  const SizedBox(height: TapeSpace.md),
                  Wrap(
                    spacing: TapeSpace.sm,
                    runSpacing: TapeSpace.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      transport(Icons.pause, l.labPause, 'pause', l.labPaused),
                      transport(
                        Icons.play_arrow,
                        l.labResume,
                        'resume',
                        l.labPlaying,
                        TapeTone.success,
                      ),
                      transport(Icons.stop, l.labStop, 'stop', l.labStopped),
                      SizedBox(
                        width: 104,
                        child: TapeToggle(
                          label: l.labLoop,
                          value: loop,
                          onChanged: (v) {
                            setState(() => loop = v);
                            native('loop', v);
                          },
                        ),
                      ),
                      SizedBox(
                        width: 180,
                        child: TapeToggle(
                          switchKey: const Key('level-match'),
                          label: l.labLevelMatch,
                          tooltip: l.labTipLevelMatch,
                          value: matched,
                          onChanged: audio?['level_match'] is Map
                              ? (v) {
                                  setState(() => matched = v);
                                  native('volume', volume * factor(heard));
                                }
                              : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: TapeSpace.sm),
                  Row(
                    children: [
                      Text(l.labVolume, style: t.label),
                      Expanded(
                        child: Slider(
                          value: volume,
                          label: l.labVolume,
                          semanticFormatterCallback: (v) =>
                              '${l.labVolume} ${(v * 100).round()}%',
                          onChanged: (v) {
                            setState(() => volume = v);
                            native('volume', v * factor(heard));
                          },
                        ),
                      ),
                      SizedBox(
                        width: 44,
                        child: Text(
                          '${(volume * 100).round()}%',
                          textAlign: TextAlign.end,
                          style: t.value,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
      ),
      if (audio != null)
        TapeSection(
          title: l.labSaveAudio,
          child: TapeGrid(
            children: [
              row(
                Icons.save_alt,
                l.labRawWav,
                () => save('volts.wav', base64Decode(audio!['raw_wav'])),
                description: l.labRawWavHelp,
                tag: '.wav',
              ),
              row(
                Icons.save_alt,
                l.labWetWav,
                () => save('wet.wav', base64Decode(audio!['wet'])),
                description: l.labWetWavHelp,
                tag: '.wav',
              ),
            ],
          ),
        ),
    ];
  }

  List<Widget> exportContent() {
    Widget item(
      IconData icon,
      String name,
      String help,
      String tag,
      Future<_Outcome> Function() task,
    ) => TapeActionRow(
      icon: icon,
      name: name,
      description: help,
      tag: tag,
      onPressed: busy ? null : () => perform(task),
    );
    final circuit = widget.circuit;
    final r = result;
    return [
      TapeSection(
        title: l.labExportCircuit,
        child: TapeGrid(
          children: [
            item(
              Icons.data_object,
              l.labCircuitJson,
              l.labCircuitJsonHelp,
              '.json',
              () => save('circuit.json', utf8.encode(jsonEncode(circuit))),
            ),
            item(
              Icons.image_outlined,
              l.labSchematicPng,
              l.labImageHelp,
              '.png',
              () =>
                  snapshot(widget.boardKey, 'schematic', crop: widget.drawing),
            ),
            item(
              Icons.polyline_outlined,
              l.labSchematicSvg,
              l.labVectorHelp,
              '.svg',
              () => save(
                'schematic.svg',
                utf8.encode(
                  widget.schematicSvg(circuit['parts'], circuit['notes'] ?? ''),
                ),
              ),
            ),
          ],
        ),
      ),
      TapeSection(
        title: l.labExportResult,
        child: r == null
            ? Text(l.labNoResult, style: TapeTokens.of(context).description)
            : TapeGrid(
                children: [
                  item(
                    Icons.image_outlined,
                    l.labPlotPng,
                    l.labImageHelp,
                    '.png',
                    () => snapshot(widget.plotKey, 'plot'),
                  ),
                  item(
                    Icons.show_chart,
                    l.labPlotSvg,
                    l.labVectorHelp,
                    '.svg',
                    () => save('plot.svg', utf8.encode(plotSvg(r))),
                  ),
                  item(
                    Icons.table_rows_outlined,
                    l.labDataCsv,
                    l.labCsvHelp,
                    '.csv',
                    () => save(
                      'data.csv',
                      utf8.encode(
                        (r['rows'] as List).map((v) => v.join(',')).join('\n'),
                      ),
                    ),
                  ),
                  item(
                    Icons.notes,
                    'Netlist',
                    l.labNetlistHelp,
                    '.cir',
                    () => save('simulation.cir', utf8.encode(r['netlist'])),
                  ),
                  item(
                    Icons.description_outlined,
                    l.labReportJson,
                    l.labReportHelp,
                    '.json',
                    () => save(
                      'analysis.json',
                      utf8.encode(
                        jsonEncode({'circuit': circuit, 'result': r}),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    ];
  }

  _Outcome? get shown => outcomeSection == section ? outcome : null;

  /// The source as the settings describe it, before any simulation.
  Widget previewPanel() {
    final audioTab = section == 'audio';
    if (audioTab && wav == null) {
      return SourcePreviewPanel(preview: null, note: l.labPreviewNoFile);
    }
    if (!ready) {
      return SourcePreviewPanel(preview: null, note: l.labPreviewInvalid);
    }
    double volts(String key) => number(key).toDouble();
    if (audioTab) {
      final part = file?.section(
        number('start').toInt(),
        number('frames').toInt(),
        channel,
      );
      return SourcePreviewPanel(
        preview: part == null
            ? null
            : SourcePreview.file(
                l,
                section: part,
                rate: file!.rate,
                amplitude: volts('amplitude'),
                offset: volts('offset'),
              ),
        note: part == null ? l.labPreviewUnread : l.labPreviewFile,
      );
    }
    return SourcePreviewPanel(
      preview: mode == 'imd'
          ? SourcePreview.tones(
              l,
              first: number('frequency').toInt(),
              second: number('frequency2').toInt(),
              amplitude: volts('amplitude'),
              offset: volts('offset'),
            )
          : SourcePreview.sine(
              l,
              frequency: volts('frequency'),
              amplitude: volts('amplitude'),
              offset: volts('offset'),
              warmup: number('warmup').toInt(),
            ),
      note: l.labPreviewHelp,
    );
  }

  /// What ngspice computed for this revision, kept apart from the preview.
  Widget resultPanel() {
    final (last, ran) = results[kind] ?? (null, '');
    final figures = last?.figures ?? const [];
    final stale = figures.isNotEmpty && ran != settings;
    return TapeSection(
      title: l.labResultTitle('${widget.revision}'),
      child: figures.isEmpty
          ? Text(l.labResultNone, style: TapeTokens.of(context).description)
          : SelectionArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (stale) ...[
                    TapeNote(l.labResultStale, tone: TapeTone.warning),
                    const SizedBox(height: TapeSpace.sm),
                  ],
                  for (final (i, (name, value)) in figures.indexed)
                    TapeFigure(name, value, strong: i == 0),
                ],
              ),
            ),
    );
  }

  /// The one main action of the open tab; its callback is null when unusable.
  (String, IconData, VoidCallback?)? get primary {
    VoidCallback? run(String mode, {bool load = false}) =>
        busy || !ready ? null : () => perform(() => analyze(mode, load: load));
    return switch (section) {
      'analysis' => (l.labRun, Icons.play_arrow, run(mode)),
      'audio' =>
        wav == null
            ? (l.labLoad, Icons.audio_file_outlined, run('audio', load: true))
            : (l.labResimulate, Icons.replay, run('audio')),
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final shown = this.shown;
    final main = primary;
    final side =
        section == 'audio' || section == 'analysis' && mode != 'symbolic';
    final wide = TapeDialog.twoColumns(context);
    return PopScope(
      canPop: !busy,
      child: TapeDialog(
        title: l.labTitle,
        description: l.labDescription,
        size: TapeDialogSize.workspace,
        height: 660,
        onClose: busy ? null : () => Navigator.pop(context),
        tab: section,
        onTab: busy ? null : (id) => setState(() => section = id),
        tabs: [
          for (final (id, label, icon) in [
            ('analysis', l.labAnalysis, Icons.insights),
            ('audio', l.labAudio, Icons.headphones_outlined),
            ('export', l.labExport, Icons.ios_share),
          ])
            TapeTab(id, label, icon: icon, key: ValueKey('lab-section-$id')),
        ],
        scrollKey: ValueKey('lab-body-$section'),
        side: !side
            ? null
            : wide
            ? TapeStack(children: [previewPanel(), resultPanel()])
            : previewPanel(),
        // A narrow window keeps the figures above the footer.
        result: side && !wide && results.containsKey(kind)
            ? SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: TapeSpace.xl,
                  vertical: TapeSpace.md,
                ),
                child: resultPanel(),
              )
            : null,
        status: busy
            ? TapeStatusIndicator(
                job == null ? l.uiWorking : l.labRunning,
                tone: TapeTone.busy,
              )
            : shown != null
            ? TapeStatusIndicator(shown.status, tone: shown.tone)
            : TapeStatusIndicator(
                l.labIntro(
                  source ?? l.labUnavailable,
                  widget.probe,
                  '${widget.revision}',
                ),
              ),
        actions: [
          if (job != null)
            TapeSecondaryButton(
              icon: Icons.stop,
              label: l.labCancelJob,
              onPressed: cancel,
            )
          else
            TapeSecondaryButton(
              label: l.labClose,
              onPressed: busy ? null : () => Navigator.pop(context),
            ),
          if (section == 'audio' && wav != null)
            TapeSecondaryButton(
              icon: Icons.audio_file_outlined,
              label: l.labLoad,
              onPressed: busy || !ready
                  ? null
                  : () => perform(() => analyze('audio', load: true)),
            ),
          if (main != null)
            TapePrimaryButton(
              icon: main.$2,
              label: main.$1,
              onPressed: main.$3,
            ),
        ],
        children: switch (section) {
          'analysis' => analysisContent(),
          'audio' => audioContent(),
          _ => exportContent(),
        },
      ),
    );
  }
}

String plotSvg(LabMap result) {
  final List rows = result['rows'];
  final out = StringBuffer(
    '<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="640"><rect width="100%" height="100%" fill="#10171f"/><g fill="#78e6c1" font-family="monospace" font-size="16"><text x="30" y="30">${result["mode"]} · ${result["probe"]} · raw linear axes</text>',
  );
  final int count = rows.first.length - 1;
  for (var j = 1; j <= count; j++) {
    final ys = rows.map<double>((r) => r[j].toDouble());
    final lo = ys.reduce((a, b) => a < b ? a : b),
        hi = ys.reduce((a, b) => a > b ? a : b);
    final height = 540 / count, top = 55 + height * (j - 1);
    final span = rows.last[0] - rows.first[0];
    final points = rows
        .map(
          (r) =>
              '${155 + 1000 * (r[0] - rows.first[0]) / (span == 0 ? 1 : span)},${top + (height - 24) * (hi - r[j]) / (hi == lo ? 1 : hi - lo)}',
        )
        .join(' ');
    out.write(
      '<text x="18" y="${top + 10}">${hi.toStringAsPrecision(6)}</text><text x="18" y="${top + height - 24}">${lo.toStringAsPrecision(6)}</text><polyline fill="none" stroke="#78e6c1" stroke-width="2" points="$points"/>',
    );
  }
  return '$out<text x="155" y="620">${rows.first[0]}</text><text x="1155" text-anchor="end" y="620">${rows.last[0]}</text></g></svg>';
}
