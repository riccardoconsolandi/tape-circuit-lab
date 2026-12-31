import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../design_system/controls.dart';
import '../design_system/side_panel.dart';
import '../design_system/si.dart';
import '../design_system/tokens.dart';
import '../design_system/error_text.dart';
import '../design_system/backend_messages.dart';
import '../design_system/signal_sources.dart';
import '../l10n/app_localizations.dart';
import 'axis_ticks.dart';

typedef ScopeSend =
    Future<dynamic> Function(String op, Map<String, dynamic> data);

const scopeInput = Color(0xff8ab4ff);
const scopeOutput = Color(0xff78deba);
const scopeDisturbance = Color(0xffff8fa3);

/// The nearest note of the equal temperament, such as A4 for 440 Hz.
(String, double) nearestNote(double frequency) {
  final n = (12 * math.log(frequency / 440) / math.ln2).round();
  const names = [
    'A',
    'A♯',
    'B',
    'C',
    'C♯',
    'D',
    'D♯',
    'E',
    'F',
    'F♯',
    'G',
    'G♯',
  ];
  return (
    '${names[n % 12]}${4 + ((n + 9) / 12).floor()}',
    440 * math.pow(2, n / 12).toDouble(),
  );
}

/// An oscilloscope with its generator. Every change is solved again by
/// ngspice; only the newest request counts, so the picture follows the hand.
class ScopePanel extends StatefulWidget {
  final ScopeSend send;
  final int revision;
  final String probe;
  final List parts;
  final Map<String, dynamic> initial;

  /// Noise is shown with [real]; hum too when [hum] describes the mains.
  final bool real;
  final Map<String, dynamic>? hum;
  final ValueChanged<bool> onReal;
  final VoidCallback? onSettings;
  final VoidCallback onClose;
  const ScopePanel({
    required this.send,
    required this.revision,
    required this.probe,
    required this.parts,
    required this.real,
    required this.onReal,
    required this.onClose,
    this.onSettings,
    this.initial = const {},
    this.hum,
    super.key,
  });

  @override
  State<ScopePanel> createState() => _ScopePanelState();
}

class _ScopePanelState extends State<ScopePanel>
    with SingleTickerProviderStateMixin {
  late String wave = 'sine';
  late double amplitude, frequency, frequency2;
  String? source;
  bool long = false, ownScale = true;
  Map<String, dynamic>? shown, floor;
  String? shownKey, floorKey, refusedKey, error;
  bool asking = false, askingFloor = false;
  Timer? retry;
  late final Ticker ticker = createTicker(tick);
  final clock = ValueNotifier<double>(0);
  double drawn = -1;

  List<Map> get sources => [
    for (final p in signalFirst(widget.parts))
      if (!'${p['id']}'.startsWith('I') &&
          !(widget.hum?['mains'] as Map? ?? const {}).containsKey(p['id']))
        p,
  ];

  /// Like the other analyses: see [signalFirst].
  String? get drive {
    final ids = [for (final p in sources) '${p['id']}'];
    if (ids.contains(source)) return source;
    return ids.where((id) => id.startsWith('G')).firstOrNull ?? ids.firstOrNull;
  }

  String get key => jsonEncode([
    widget.revision,
    widget.probe,
    drive,
    wave,
    amplitude,
    frequency,
    if (wave == 'two_tones') frequency2,
    if (widget.real) widget.hum,
  ]);
  String get keyOfFloor =>
      jsonEncode([widget.revision, widget.probe, drive, widget.hum]);
  bool get current => shownKey == key;

  @override
  void initState() {
    super.initState();
    double read(String k, double fallback, double low, double high) =>
        switch (widget.initial[k]) {
          final num v when v > 0 => v.toDouble().clamp(low, high),
          _ => fallback,
        };
    source = widget.initial['source'] as String?;
    frequency = read('frequency', 440, 20, 20000);
    frequency2 = math.min(20000, frequency * 1.25);
    final value = sources.where((p) => p['id'] == drive).firstOrNull?['value'];
    amplitude = read(
      'amplitude',
      value is num && value != 0 ? value.abs().toDouble().clamp(.001, 10) : .1,
      .001,
      10,
    );
    unawaited(ask());
    unawaited(askFloor());
  }

  @override
  void didUpdateWidget(ScopePanel old) {
    super.didUpdateWidget(old);
    unawaited(ask());
    unawaited(askFloor());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    animate();
  }

  @override
  void dispose() {
    retry?.cancel();
    ticker.dispose();
    clock.dispose();
    super.dispose();
  }

  /// Only noise and hum move on a triggered screen.
  void animate() {
    final move =
        widget.real &&
        floor != null &&
        floorKey == keyOfFloor &&
        MediaQuery.maybeDisableAnimationsOf(context) != true;
    if (move && !ticker.isActive) unawaited(ticker.start());
    if (!move && ticker.isActive) ticker.stop();
  }

  void tick(Duration elapsed) {
    final now = elapsed.inMicroseconds / 1e6;
    if (now - drawn < 1 / 25 && now >= drawn) return;
    drawn = now;
    clock.value = now;
  }

  void change(VoidCallback edit) {
    setState(edit);
    unawaited(ask());
  }

  /// One request at a time. While it runs, later changes only wait: the last
  /// one is asked next and those in between are skipped.
  Future<void> ask() async {
    if (asking || !mounted || current || drive == null) return;
    if (refusedKey == key) return;
    if (widget.probe.isEmpty) return;
    asking = true;
    final asked = key;
    try {
      final d = await widget.send('simulate', {
        'mode': 'scope',
        'probe': widget.probe,
        'options': {
          'source': drive,
          'wave': wave,
          'amplitude': amplitude,
          'frequency': frequency,
          if (wave == 'two_tones') 'frequency2': frequency2,
          if (widget.real && widget.hum != null) 'hum': widget.hum,
        },
      });
      if (!mounted) return;
      setState(() {
        shown = Map<String, dynamic>.from(d as Map);
        shownKey = asked;
        error = null;
      });
    } catch (e) {
      if (!mounted) return;
      // A refusal of the picture in view; an older one is asked again.
      if (asked == key) {
        setState(() {
          error = errorText(e);
          shownKey = null;
          refusedKey = asked;
        });
        if (error!.contains('slots busy')) again();
        return;
      }
    } finally {
      asking = false;
    }
    if (mounted && !current) unawaited(ask());
  }

  /// Other analyses are running: the request waits for its turn.
  void again() {
    retry?.cancel();
    retry = Timer(const Duration(milliseconds: 300), () {
      refusedKey = null;
      unawaited(ask());
      unawaited(askFloor());
    });
  }

  Future<void> askFloor() async {
    if (!widget.real) return animate();
    if (askingFloor || floorKey == keyOfFloor || widget.probe.isEmpty) {
      return animate();
    }
    askingFloor = true;
    final asked = keyOfFloor;
    Map<String, dynamic>? found;
    String? problem;
    try {
      found = Map<String, dynamic>.from(
        await widget.send('simulate', {
              'mode': 'scope_floor',
              'probe': widget.probe,
              'options': {
                'source': ?drive,
                if (widget.hum != null) 'hum': widget.hum,
              },
            })
            as Map,
      );
    } catch (e) {
      problem = errorText(e);
    } finally {
      askingFloor = false;
    }
    if (!mounted) return;
    if (problem != null && problem.contains('slots busy')) return again();
    setState(() {
      floor = found;
      floorKey = asked;
      if (problem != null && asked == keyOfFloor) error = problem;
    });
    animate();
    if (floorKey != keyOfFloor) unawaited(askFloor());
  }

  Widget _slider(
    String id,
    String label,
    String value,
    double now,
    double low,
    double high,
    ValueChanged<double> set,
  ) {
    final t = TapeTokens.of(context);
    final span = math.log(high / low);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: t.label)),
            Text(value, style: t.value),
          ],
        ),
        SizedBox(
          height: 26,
          child: Slider(
            key: ValueKey('scope-$id'),
            value: (math.log(now / low) / span).clamp(0, 1),
            semanticFormatterCallback: (_) => '$label $value',
            onChanged: (v) => change(
              () => set(
                double.parse(
                  (low * math.exp(v * span)).toStringAsPrecision(3),
                ).clamp(low, high),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _generator(AppLocalizations l, TapeTokens t) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(l.scopeGenerator, style: t.panelTitle),
      const SizedBox(height: TapeSpace.sm),
      TapeSelect<String>(
        fieldKey: const ValueKey('scope-wave'),
        label: l.optWaveform,
        value: wave,
        items: [
          ('sine', l.optSine),
          ('square', l.optSquare),
          ('triangle', l.optTriangle),
          ('note', l.scopeNote),
          ('two_tones', l.scopeTwoTones),
        ],
        onChanged: (v) => change(() {
          wave = v!;
          if (wave == 'note') frequency = nearestNote(frequency).$2;
        }),
      ),
      const SizedBox(height: TapeSpace.sm),
      if (sources.length > 1) ...[
        TapeSelect<String>(
          label: l.labDrive,
          value: drive,
          items: [for (final p in sources) ('${p['id']}', '${p['id']}')],
          onChanged: (v) => change(() => source = v),
        ),
        const SizedBox(height: TapeSpace.sm),
      ],
      _slider(
        'frequency',
        wave == 'note'
            ? l.scopeNote
            : wave == 'two_tones'
            ? l.labTone1
            : l.optFrequency,
        wave == 'note'
            ? '${nearestNote(frequency).$1} · ${siValue(frequency, 'Hz', digits: 4)}'
            : siValue(frequency, 'Hz', digits: 3),
        frequency,
        20,
        wave == 'note' ? 5000 : 20000,
        (v) =>
            frequency = wave == 'note' ? nearestNote(v).$2.clamp(20, 5000) : v,
      ),
      if (wave == 'two_tones')
        _slider(
          'frequency2',
          l.labTone2,
          siValue(
            current && shown?['frequency2'] is num
                ? shown!['frequency2']
                : frequency2,
            'Hz',
            digits: 3,
          ),
          frequency2,
          20,
          20000,
          (v) => frequency2 = v,
        ),
      _slider(
        'amplitude',
        l.optAmplitude,
        siValue(
          amplitude,
          drive?.startsWith('G') == true ? 'Pa' : 'V',
          digits: 3,
        ),
        amplitude,
        .001,
        10,
        (v) => amplitude = v,
      ),
      Row(
        children: [
          Expanded(
            child: TapeToggle(
              switchKey: const ValueKey('scope-real'),
              label: l.scopeReal,
              value: widget.real,
              onChanged: widget.onReal,
            ),
          ),
          if (widget.onSettings != null)
            RealSettingsButton(
              key: const ValueKey('scope-real-settings'),
              onPressed: widget.onSettings,
            ),
        ],
      ),
      TapeToggle(
        label: l.scopeOwnScale,
        value: ownScale,
        onChanged: (v) => setState(() => ownScale = v),
      ),
      TapeToggle(
        label: l.scopeLong,
        value: long,
        onChanged: (v) => setState(() => long = v),
      ),
    ],
  );

  /// What the picture says in numbers, from the same solution.
  List<(String, String)> figures(AppLocalizations l) {
    final d = shown;
    if (d == null) return const [];
    double swing(String k) {
      final v = (d[k] as List).cast<num>();
      return (v.reduce(math.max) - v.reduce(math.min)).toDouble();
    }

    final lines = d['lines'] as List;
    final first = lines
        .where((e) => ((e[0] as num) / (d['frequency'] as num) - 1).abs() < .01)
        .firstOrNull;
    final below = widget.real && floorKey == keyOfFloor ? floor : null;
    final out = first == null ? 0.0 : (first[2] as num).toDouble();
    String ratio(double a, double b) => a > 0 && b > 0
        ? '${(20 * math.log(a / b) / math.ln10).toStringAsFixed(1)} dB'
        : '–';
    final bent = math.sqrt(
      lines
          .where((e) => e != first)
          .fold<double>(0, (s, e) => s + (e[2] as num) * (e[2] as num)),
    );
    return [
      (l.scopeInPeak, siValue(swing('input'), '${d['unit']}', digits: 3)),
      (l.scopeOutPeak, siValue(swing('output'), 'V', digits: 3)),
      if (first != null) (l.scopeGain, ratio(out, (first[1] as num) * 1.0)),
      if (wave == 'sine' && out > 0)
        ('THD', '${(100 * bent / out).toStringAsPrecision(3)} %'),
      if (below != null && first != null) ...[
        (l.scopeSnr, ratio(out, (below['noise_V'] as num) * 1.0)),
        if (below['hum_V'] case final num hum)
          (
            l.scopeSnrHum,
            ratio(
              out,
              math.sqrt(hum * hum + math.pow(below['noise_V'] as num, 2)),
            ),
          ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = TapeTokens.of(context);
    final below = widget.real && floorKey == keyOfFloor ? floor : null;
    final notes = [
      if (drive == null) l.scopeNoSource,
      if (error != null) backendText(l.localeName, error!),
      if (error == null && shown != null && shown!['settled'] == false)
        l.scopeUnsettled,
      if (widget.real && widget.hum == null) l.noiseNoHum,
      if (below != null && (below['silent'] as List).isNotEmpty)
        l.noiseSilent((below['silent'] as List).join(', ')),
      for (final w in below?['warnings'] ?? const [])
        backendText(l.localeName, '$w'),
    ];
    return ColoredBox(
      key: const ValueKey('scope'),
      color: t.window,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 232,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(TapeSpace.md),
              child: _generator(l, t),
            ),
          ),
          Container(width: 1, color: t.border),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    TapeSpace.md,
                    TapeSpace.xs,
                    TapeSpace.xs,
                    0,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${l.scopeTitle} · V(${widget.probe}) · Rev ${widget.revision}'
                          '${current || error != null ? '' : ' · ${l.scopeUpdating}'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.panelTitle,
                        ),
                      ),
                      SideButton(
                        key: const ValueKey('scope-close'),
                        label: l.uiClose,
                        icon: Icons.close,
                        onPressed: widget.onClose,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: shown == null
                      ? const SizedBox()
                      // An older picture is dimmed until the new one arrives.
                      : Opacity(
                          opacity: current ? 1 : .45,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                flex: 3,
                                child: Semantics(
                                  image: true,
                                  label: l.scopeTitle,
                                  child: RepaintBoundary(
                                    child: CustomPaint(
                                      painter: ScopeWavePainter(
                                        data: shown!,
                                        floor: below,
                                        clock: clock,
                                        long: long,
                                        ownScale: ownScale,
                                        t: t,
                                        input: l.scopeIn,
                                        output: l.scopeOut,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: RepaintBoundary(
                                  child: CustomPaint(
                                    painter: ScopeSpectrumPainter(
                                      data: shown!,
                                      floor: below,
                                      t: t,
                                      title: l.scopeSpectrum,
                                      noise: l.anNoise,
                                      hum: l.lineHum,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    TapeSpace.md,
                    TapeSpace.xs,
                    TapeSpace.md,
                    TapeSpace.sm,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (current)
                        Wrap(
                          spacing: TapeSpace.lg,
                          children: [
                            for (final (name, value) in figures(l))
                              Text.rich(
                                TextSpan(
                                  text: '$name  ',
                                  style: t.description,
                                  children: [
                                    TextSpan(text: value, style: t.value),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      if (notes.isNotEmpty)
                        Tooltip(
                          message: notes.join('\n'),
                          child: Text(
                            notes.join(' '),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: t.description.copyWith(
                              color: error == null ? null : t.warning,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

void _write(
  Canvas c,
  String s,
  Offset at,
  TextStyle style, {
  bool right = false,
  double max = 300,
}) {
  final p = TextPainter(
    text: TextSpan(text: s, style: style),
    textDirection: TextDirection.ltr,
    maxLines: 1,
    ellipsis: '…',
  )..layout(maxWidth: math.max(0, max));
  p.paint(c, right ? at - Offset(p.width, 0) : at);
  p.dispose();
}

/// Input and output in time, still because the screen is triggered by the
/// generator. Noise and hum do not follow it, so they move.
class ScopeWavePainter extends CustomPainter {
  final Map data;
  final Map? floor;
  final ValueNotifier<double> clock;
  final bool long, ownScale;
  final TapeTokens t;
  final String input, output;
  ScopeWavePainter({
    required this.data,
    required this.floor,
    required this.clock,
    required this.long,
    required this.ownScale,
    required this.t,
    required this.input,
    required this.output,
  }) : super(repaint: clock);

  static double _periodic(List samples, double turns) {
    final x = (turns - turns.floorToDouble()) * samples.length;
    final i = x.floor() % samples.length;
    final a = samples[i] as num, b = samples[(i + 1) % samples.length] as num;
    return a + (b - a) * (x - x.floor());
  }

  /// Output at time [s] of the sweep, with what the moment adds to it.
  double outputAt(double s) {
    var v = _periodic(data['output'] as List, s / (data['period_s'] as num));
    if (floor case final Map below) {
      // Each sweep starts at another moment of the mains and of the noise.
      final start = clock.value;
      final hum = below['hum'] as List;
      if (hum.isNotEmpty) {
        v += _periodic(hum, (start + s) * (below['mains_hz'] as num));
      }
      final noise = below['noise'] as List;
      v += _periodic(
        noise,
        (start + s) * (below['rate'] as num) / noise.length,
      );
    }
    return v;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final area = Rect.fromLTRB(54, 22, size.width - 54, size.height - 20);
    if (area.width < 20 || area.height < 20) return;
    canvas.drawRect(area, Paint()..color = t.field);
    final grid = Paint()..color = t.border;
    final period = (data['period_s'] as num).toDouble();
    // Three waves of the first tone, or two and a half periods of the mains.
    final span = long
        ? .05
        : math.max(period, 3 / (data['frequency'] as num).toDouble());
    // Several samples for each pixel keep the outline of a dense wave.
    final columns = area.width.ceil();
    final dense =
        (span / period * (data['output'] as List).length / columns / 8)
            .ceil()
            .clamp(1, 12) *
        (floor == null ? 1 : 2);
    final count = columns * dense;
    final a = List<double>.filled(count, 0), b = List<double>.filled(count, 0);
    var lowA = double.infinity, highA = -lowA, lowB = lowA, highB = -lowA;
    for (var i = 0; i < count; i++) {
      final s = span * i / (count - 1);
      final u = a[i] = _periodic(data['input'] as List, s / period);
      final v = b[i] = outputAt(s);
      lowA = math.min(lowA, u);
      highA = math.max(highA, u);
      lowB = math.min(lowB, v);
      highB = math.max(highB, v);
    }
    if (!ownScale) {
      lowA = lowB = math.min(lowA, lowB);
      highA = highB = math.max(highA, highB);
    }
    (double, double) room(double low, double high) {
      (low, high) = readableAxisRange(low, high);
      final gap = (high - low) * .06;
      return (low - gap, high + gap);
    }

    (lowA, highA) = room(lowA, highA);
    (lowB, highB) = room(lowB, highB);
    final times = niceTicks(0, span, math.max(2, (area.width / 74).floor()));
    final countY = math.max(2, (area.height / 29).floor());
    final levelsA = niceTicks(lowA, highA, countY);
    final levelsB = ownScale ? niceTicks(lowB, highB, countY) : levelsA;
    double xAt(double time) => area.left + area.width * time / span;
    double yAt(double value, double low, double high) =>
        area.bottom - area.height * (value - low) / (high - low);
    for (final time in times) {
      final x = xAt(time);
      canvas.drawLine(Offset(x, area.top), Offset(x, area.bottom), grid);
    }
    for (final value in levelsA) {
      final y = yAt(value, lowA, highA);
      canvas.drawLine(Offset(area.left, y), Offset(area.right, y), grid);
    }
    canvas.save();
    canvas.clipRect(area);
    for (final (samples, low, high, color) in [
      (a, lowA, highA, scopeInput),
      (b, lowB, highB, scopeOutput),
    ]) {
      final path = Path();
      for (var i = 0; i < count; i++) {
        final x = area.left + area.width * i / (count - 1);
        final y = yAt(samples[i], low, high);
        i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }
    canvas.restore();
    final small = t.description.copyWith(fontSize: 10);
    String volts(double v, String unit) => siValue(v, unit, digits: 3);
    final unit = '${data['unit']}';
    _write(
      canvas,
      '●  $input',
      Offset(area.left, 4),
      small.copyWith(color: scopeInput),
    );
    _write(
      canvas,
      '●  $output',
      Offset(area.right, 4),
      small.copyWith(color: scopeOutput),
      right: true,
    );
    for (final v in levelsA) {
      _write(
        canvas,
        volts(v, unit),
        Offset(area.left - 4, yAt(v, lowA, highA) - 6),
        small.copyWith(color: scopeInput),
        right: true,
      );
    }
    for (final v in levelsB) {
      _write(
        canvas,
        volts(v, 'V'),
        Offset(area.right + 4, yAt(v, lowB, highB) - 6),
        small.copyWith(color: scopeOutput),
        max: 50,
      );
    }
    for (final time in times) {
      _write(
        canvas,
        siValue(time, 's', digits: 3),
        Offset(xAt(time) - 11, area.bottom + 4),
        small,
      );
    }
  }

  @override
  bool shouldRepaint(ScopeWavePainter old) =>
      old.data != data ||
      old.floor != floor ||
      old.long != long ||
      old.ownScale != ownScale ||
      old.t != t ||
      old.input != input ||
      old.output != output;
}

/// The same two signals line by line, over the noise and the hum.
class ScopeSpectrumPainter extends CustomPainter {
  final Map data;
  final Map? floor;
  final TapeTokens t;
  final String title, noise, hum;
  const ScopeSpectrumPainter({
    required this.data,
    required this.floor,
    required this.t,
    required this.title,
    required this.noise,
    required this.hum,
  });

  static double _db(num v) => 20 * math.log(math.max(v, 1e-12)) / math.ln10;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Rect.fromLTRB(40, 22, size.width - 12, size.height - 20);
    if (area.width < 20 || area.height < 20) return;
    canvas.drawRect(area, Paint()..color = t.field);
    final grid = Paint()..color = t.border;
    final small = t.description.copyWith(fontSize: 10);
    final lines = data['lines'] as List;
    final top =
        (math.max(
                  -20.0,
                  lines.fold<double>(
                    -200,
                    (m, e) => math.max(m, math.max(_db(e[1]), _db(e[2]))),
                  ),
                ) /
                20)
            .ceil() *
        20.0;
    // Noise lies far below the signal: with it the scale reaches lower.
    final bottom = top - (floor == null ? 100 : 180);
    double across(num f) =>
        area.left + area.width * math.log(f / 10) / math.log(1e4);
    double down(double db) =>
        area.top +
        area.height * ((top - db) / (top - bottom)).clamp(0, 1).toDouble();
    for (final f in const [10, 100, 1000, 10000]) {
      final x = across(f);
      canvas.drawLine(Offset(x, area.top), Offset(x, area.bottom), grid);
      _write(canvas, siValue(f, 'Hz'), Offset(x, area.bottom + 4), small);
    }
    for (var db = top; db >= bottom; db -= floor == null ? 20 : 40) {
      final y = down(db);
      canvas.drawLine(Offset(area.left, y), Offset(area.right, y), grid);
      _write(
        canvas,
        db.toStringAsFixed(0),
        Offset(area.left - 4, y - 6),
        small,
        right: true,
      );
    }
    _write(canvas, '$title · dBV', Offset(area.left, 4), small);
    canvas.save();
    canvas.clipRect(area);
    void stem(num f, num v, Color color, double shift, double width) {
      final x = across(f) + shift;
      canvas.drawLine(
        Offset(x, down(_db(v))),
        Offset(x, area.bottom),
        Paint()
          ..color = color
          ..strokeWidth = width,
      );
    }

    if (floor case final Map below) {
      final path = Path();
      var open = false;
      for (final row in below['rows'] as List) {
        if ((row[0] as num) < 10) continue;
        final p = Offset(across(row[0]), down(_db(row[1])));
        open ? path.lineTo(p.dx, p.dy) : path.moveTo(p.dx, p.dy);
        open = true;
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = t.secondary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
      for (final e in below['hum_lines'] as List) {
        stem(e[0], e[1], scopeDisturbance, 0, 1.6);
      }
    }
    for (final e in lines) {
      stem(e[0], e[1], scopeInput, -1.5, 2);
      stem(e[0], e[2], scopeOutput, 1.5, 2);
    }
    canvas.restore();
    if (floor case final Map below) {
      _write(
        canvas,
        (below['hum_lines'] as List).isEmpty ? noise : '$noise  ·  $hum',
        Offset(area.right, 4),
        small.copyWith(
          color: (below['hum_lines'] as List).isEmpty
              ? t.secondary
              : scopeDisturbance,
        ),
        right: true,
      );
    }
  }

  @override
  bool shouldRepaint(ScopeSpectrumPainter old) =>
      old.data != data ||
      old.floor != floor ||
      old.t != t ||
      old.title != title;
}
