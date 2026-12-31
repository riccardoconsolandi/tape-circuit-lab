import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'design_system/controls.dart';
import 'interactive_lab/axis_ticks.dart';
import 'l10n/app_localizations.dart';
import 'physical_editor/viewer_3d/scene.dart' show Point3, PreviewCamera;

typedef _Map = Map<String, dynamic>;

String dynamicTransferName(AppLocalizations l) => l.localeName.startsWith('it')
    ? 'Curva di compressione'
    : 'Compression curve';

/// The V sources that can drive the sweep, the likely signal first: one left at
/// 0 V, then one that does not feed a supply rail, and the supplies last.
List<String> dynamicSources(List<Map<String, dynamic>> parts) {
  final supply = RegExp(
    r'^(v(cc|dd|ee|bat)?|b\+|hv|[+-]?\d+v\d*)$',
    caseSensitive: false,
  );
  int rank(Map<String, dynamic> p) => p['value'] == 0
      ? 0
      : ['a', 'b'].any((pin) => supply.hasMatch('${p[pin]}'))
      ? 2
      : 1;
  final found = [
    for (final p in parts)
      if ('${p['id']}'.startsWith('V') &&
          p['a'] != p['b'] &&
          ['a', 'b'].every(
            (pin) => parts.any(
              (other) =>
                  !identical(p, other) &&
                  'abcdefghijklmnopqr'.split('').any((k) => other[k] == p[pin]),
            ),
          ))
        p,
  ];
  return [
    for (var wanted = 0; wanted < 3; wanted++)
      for (final p in found)
        if (rank(p) == wanted) p['id'] as String,
  ];
}

class DynamicTransferDialog extends StatefulWidget {
  const DynamicTransferDialog({
    super.key,
    required this.parts,
    required this.nodes,
    required this.probe,
    this.previous,
  });

  final List<Map<String, dynamic>> parts;
  final List<String> nodes;
  final String probe;
  final Map<String, dynamic>? previous;

  @override
  State<DynamicTransferDialog> createState() => _DynamicTransferDialogState();
}

class _DynamicTransferDialogState extends State<DynamicTransferDialog> {
  late final sources = dynamicSources(widget.parts);
  late String? source = sources.contains(widget.previous?['source'])
      ? widget.previous!['source']
      : sources.firstOrNull;
  late String output = widget.nodes.contains(widget.previous?['probe'])
      ? widget.previous!['probe']
      : widget.nodes.contains(widget.probe)
      ? widget.probe
      : widget.nodes.firstOrNull ?? '0';

  late String view = widget.previous?['view'] ?? 'single';

  late final values = <String, String>{
    for (final (key, initial) in [
      ('frequency', 1000),
      ('frequency_min_hz', 80),
      ('frequency_max_hz', 8000),
      ('frequency_count', 12),
      ('min_dbv', -60),
      ('max_dbv', 0),
      ('step_db', 3),
      ('min_settle_s', .1),
      ('max_settle_s', 4),
      ('offset_v', ''),
    ])
      key: '${widget.previous?[key] ?? initial}',
    'frequencies_hz':
        (widget.previous?['frequencies_hz'] as List?)?.join(' ') ??
        '125 500 1000 4000',
  };

  double? number(String key) =>
      double.tryParse(values[key]!.trim().replaceAll(',', '.'));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final it = l.localeName.startsWith('it');
    String t(String en, String italian) => it ? italian : en;
    final labels = [
      if (view == 'single') ('frequency', l.optFrequency, 'Hz'),
      if (view == '3d') ...[
        ('frequency_min_hz', t('Minimum frequency', 'Frequenza minima'), 'Hz'),
        ('frequency_max_hz', t('Maximum frequency', 'Frequenza massima'), 'Hz'),
        (
          'frequency_count',
          t('Log-spaced frequencies (2–24)', 'Frequenze logaritmiche (2–24)'),
          '',
        ),
      ],
      ('min_dbv', t('Minimum input', 'Ingresso minimo'), 'dBV RMS'),
      ('max_dbv', t('Maximum input', 'Ingresso massimo'), 'dBV RMS'),
      ('step_db', t('Level step', 'Passo di livello'), 'dB'),
      (
        'offset_v',
        t('DC offset (blank = source DC)', 'Offset CC (vuoto = CC sorgente)'),
        'V',
      ),
      ('min_settle_s', t('Minimum settling time', 'Assestamento minimo'), 's'),
      ('max_settle_s', t('Maximum settling time', 'Assestamento massimo'), 's'),
    ];
    String? volts(String key) {
      final level = number(key);
      if (level == null || !level.isFinite) return null;
      return '${math.pow(10, level / 20).toStringAsPrecision(3)} V RMS';
    }

    final frequencies = values['frequencies_hz']!
        .trim()
        .split(RegExp(r'\s+'))
        .map((text) => double.tryParse(text.replaceAll(',', '.')))
        .toList();
    final frequencyListValid =
        frequencies.length <= 5 &&
        frequencies.every((v) => v != null && v >= 10 && v <= 100000) &&
        frequencies.toSet().length == frequencies.length;
    final frequencyCount = int.tryParse(values['frequency_count']!);
    final rangeValid =
        frequencyCount != null &&
        frequencyCount >= 2 &&
        frequencyCount <= 24 &&
        (number('frequency_min_hz') ?? 0) >= 10 &&
        (number('frequency_max_hz') ?? double.infinity) <= 100000 &&
        (number('frequency_min_hz') ?? double.infinity) <
            (number('frequency_max_hz') ?? 0);
    final valid =
        source != null &&
        (view != 'overlay' || frequencyListValid) &&
        (view != '3d' || rangeValid) &&
        labels.every(
          (e) =>
              (e.$1 == 'offset_v' && values[e.$1]!.trim().isEmpty) ||
              (number(e.$1)?.isFinite ?? false),
        );
    return AlertDialog(
      title: Text(dynamicTransferName(l)),
      scrollable: true,
      content: SizedBox(
        width: 460,
        child: source == null
            ? Text(
                t(
                  'No connected voltage source.',
                  'Nessuna sorgente di tensione collegata.',
                ),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TapeSelect<String>(
                    label: l.optSource,
                    value: source!,
                    items: [for (final id in sources) (id, id)],
                    onChanged: (id) => setState(() => source = id),
                  ),
                  TapeSelect<String>(
                    label: t('Output node', 'Nodo di uscita'),
                    value: output,
                    items: [for (final node in widget.nodes) (node, node)],
                    onChanged: (node) => setState(() => output = node!),
                  ),
                  TapeSelect<String>(
                    label: t('View', 'Vista'),
                    value: view,
                    items: [
                      ('single', t('Single frequency', 'Frequenza singola')),
                      ('overlay', t('2D overlay', 'Sovrapposte 2D')),
                      (
                        '3d',
                        t('3D frequency range', 'Intervallo di frequenze 3D'),
                      ),
                    ],
                    onChanged: (value) => setState(() => view = value!),
                  ),
                  if (view == 'overlay')
                    TapeNumericField(
                      fieldKey: const ValueKey('frequencies_hz'),
                      label: t('Frequencies', 'Frequenze'),
                      unit: 'Hz',
                      numeric: false,
                      value: values['frequencies_hz']!,
                      helper: t(
                        'Up to 5 distinct values, separated by spaces',
                        'Fino a 5 valori distinti, separati da spazi',
                      ),
                      onChanged: (value) =>
                          setState(() => values['frequencies_hz'] = value),
                    ),
                  Text(
                    t(
                      'Suggested input ranges · editable',
                      'Intervalli di ingresso indicativi · modificabili',
                    ),
                  ),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final (label, lo, hi) in [
                        (t('Microphone', 'Microfono'), -80, -30),
                        (t('Electric guitar', 'Chitarra elettrica'), -35, -5),
                        (t('Line', 'Linea'), -30, 8),
                        (t('Preamplified', 'Preamplificato'), -15, 20),
                      ])
                        TextButton(
                          onPressed: () => setState(() {
                            values['min_dbv'] = '$lo';
                            values['max_dbv'] = '$hi';
                          }),
                          child: Text(label),
                        ),
                    ],
                  ),
                  Text(
                    t(
                      'dBV = dB relative to 1 V RMS',
                      'dBV = dB riferiti a 1 V RMS',
                    ),
                  ),
                  for (final (key, label, unit) in labels)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: TapeNumericField(
                        fieldKey: ValueKey(key),
                        label: label,
                        unit: unit,
                        value: values[key]!,
                        helper: key.endsWith('_dbv') ? volts(key) : null,
                        onChanged: (value) =>
                            setState(() => values[key] = value),
                      ),
                    ),
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.uiClose),
        ),
        FilledButton(
          onPressed: !valid
              ? null
              : () => Navigator.pop(context, <String, dynamic>{
                  'probe': output,
                  'source': source,
                  'view': view,
                  if (view == 'overlay') 'frequencies_hz': frequencies,

                  for (final (key, _, _) in labels)
                    if (number(key) case final double value)
                      key: key == 'frequency_count' ? value.toInt() : value,
                }),
          child: Text(t('Run sweep', 'Avvia scansione')),
        ),
      ],
    );
  }
}

const transferColors = [
  Color(0xff70ead1),
  Color(0xfffbc169),
  Color(0xff9fbcff),
  Color(0xffff9fb7),
  Color(0xffe6b2ff),
];

class DynamicTransferResult extends StatelessWidget {
  const DynamicTransferResult({super.key, required this.result});

  final Map<String, dynamic> result;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    String t(String en, String it) => l.localeName.startsWith('it') ? it : en;
    final curves = (result['curves'] as List).cast<_Map>();
    final labels = (t('Input', 'Ingresso'), t('Output', 'Uscita'));
    String state(String status) => switch (status) {
      'estimated' => t('Estimated', 'Stimato'),
      'no_compression' => t(
        'No compression in range',
        'Nessuna compressione nell’intervallo',
      ),
      'clipping_or_saturation' => t(
        'Likely clipping or saturation',
        'Probabile clipping o saturazione',
      ),
      'unsettled' => t('Did not settle', 'Assestamento non raggiunto'),
      'no_convergence' => t(
        'ngspice did not converge',
        'ngspice non è convergente',
      ),
      'timeout' => t('ngspice timed out', 'Tempo limite ngspice superato'),
      'below_floor' => t('Below numerical floor', 'Sotto il limite numerico'),
      _ => t('Not determinable', 'Non determinabile'),
    };
    String number(dynamic value, String unit) =>
        value is num ? '${value.toStringAsFixed(2)} $unit' : state('');
    const colors = transferColors;
    final settling = result['settling'] as Map;
    final is3d = result['view'] == '3d';
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      children: [
        Text(
          '${dynamicTransferName(l)} · ${result['source']} → V(${result['probe']})',
        ),
        if (is3d)
          _TransferOrbit(
            curves: curves,
            colors: colors,
            labels: labels,
            depthLabel: t('Frequency · Hz (log)', 'Frequenza · Hz (log)'),
            rotateLabel: t('Drag to rotate', 'Trascina per ruotare'),
            resetLabel: t('Reset view', 'Ripristina vista'),
          )
        else
          SizedBox(
            height: 300,
            child: CustomPaint(
              key: const ValueKey('dynamic-transfer-plot'),
              painter: _TransferPainter(curves, colors, labels),
            ),
          ),
        Text(t('Dashed: 1:1 reference', 'Tratteggio: riferimento 1:1')),
        for (final (i, c) in curves.indexed)
          ExpansionTile(
            title: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                Icon(Icons.circle, size: 12, color: colors[i % colors.length]),
                Text('${(c['frequency_hz'] as num).toStringAsPrecision(4)} Hz'),
                Text(state('${c['status']}')),
                if (c['limit_s'] case final num limit)
                  Text(
                    '${t('Limit', 'Limite')} ${limit.toStringAsPrecision(3)} s',
                  ),
              ],
            ),
            subtitle: Text(
              [
                '${t('Threshold', 'Soglia')} ${number(c['threshold_dbv'], 'dBV RMS')}',
                '${t('Knee', 'Ginocchio')} ${number(c['knee_db'], 'dB')}',
                '${t('Ratio', 'Rapporto')} ${number(c['ratio'], ':1')}',
              ].join(' · '),
            ),
            children: [
              for (final p in c['points'] as List)
                ListTile(
                  dense: true,
                  title: Text(
                    '${number(p['input_dbv'], 'dBV')} (${(p['input_rms_v'] as num).toStringAsPrecision(4)} V RMS) → '
                    '${p['output_dbv'] == null ? state('${p['status']}') : "${number(p['output_dbv'], 'dBV')} (${(p['output_rms_v'] as num).toStringAsPrecision(4)} V RMS)"}',
                  ),
                ),
            ],
          ),
        Text(
          t(
            'AC RMS includes harmonics and excludes DC. Each level starts independently from the DC operating point.',
            'Il valore RMS AC include le armoniche ed esclude la CC. Ogni livello parte separatamente dal punto di lavoro in CC.',
          ),
        ),
        Text(
          t(
            'Settling: ${settling['periods']} periods, 0.2% waveform tolerance, up to ${settling['limit_s']} s and ${settling['max_periods'] ?? 20000} periods. Slower dynamics can escape detection. Results depend on the component models.',
            'Assestamento: ${settling['periods']} periodi, tolleranza 0,2% sulla forma d’onda, fino a ${settling['limit_s']} s e ${settling['max_periods'] ?? 20000} periodi. Dinamiche più lente possono sfuggire al controllo. I risultati dipendono dai modelli dei componenti.',
          ),
        ),
      ],
    );
  }
}

class _TransferPainter extends CustomPainter {
  _TransferPainter(this.curves, this.colors, this.labels);

  final List<_Map> curves;
  final List<Color> colors;
  final (String, String) labels;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width < 120 || size.height < 80) return;
    final plot = Rect.fromLTRB(48, 23, size.width - 14, size.height - 39);
    final (xTicks, yTicks) = _transferTicks(curves);
    Offset at(num x, num y) => Offset(
      plot.left +
          plot.width * (x - xTicks.first) / (xTicks.last - xTicks.first),
      plot.bottom -
          plot.height * (y - yTicks.first) / (yTicks.last - yTicks.first),
    );
    void text(String label, double x, double y, [double align = 0]) =>
        _axisText(canvas, label, Offset(x, y), align: align);

    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xff172332),
    );
    final grid = Paint()..color = const Color(0xff3d5267);
    for (final x in xTicks) {
      final p = at(x, yTicks.first);
      canvas.drawLine(p, Offset(p.dx, plot.top), grid);
      text(_tick(x), p.dx, plot.bottom + 4, .5);
    }
    for (final y in yTicks) {
      final p = at(xTicks.first, y);
      canvas.drawLine(p, Offset(plot.right, p.dy), grid);
      text(_tick(y), plot.left - 5, p.dy - 7, 1);
    }
    text('${labels.$2} · dBV RMS', plot.left, 4);
    text('${labels.$1} · dBV RMS', plot.center.dx, size.height - 16, .5);
    canvas.save();
    canvas.clipRect(plot.inflate(.5));
    final low = math.max(xTicks.first, yTicks.first);
    final high = math.min(xTicks.last, yTicks.last);
    if (high > low) {
      final a = at(low, low);
      final b = at(high, high);
      _dashed(canvas, a, b);
    }
    for (final (i, curve) in curves.indexed) {
      _paintCurve(canvas, curve, colors[i % colors.length], at);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TransferPainter oldDelegate) =>
      oldDelegate.curves != curves || oldDelegate.labels != labels;
}

(List<double>, List<double>) _transferTicks(List<_Map> curves) {
  final points = [for (final c in curves) ...(c['points'] as List)];
  final xs = points.map((p) => (p['input_dbv'] as num).toDouble());
  final ys = points
      .map((p) => p['output_dbv'])
      .whereType<num>()
      .map((v) => v.toDouble())
      .toList();
  final xTicks = enclosingTicks(xs.reduce(math.min), xs.reduce(math.max), 6);
  final yr = ys.isEmpty
      ? (xTicks.first, xTicks.last)
      : readableAxisRange(ys.reduce(math.min), ys.reduce(math.max));
  final yTicks = enclosingTicks(yr.$1, yr.$2, 4);
  return (xTicks, yTicks);
}

String _tick(double value) => (value.abs() < 1e-10 ? 0.0 : value)
    .toStringAsFixed(6)
    .replaceFirst(RegExp(r'\.?0+$'), '');

void _axisText(Canvas canvas, String label, Offset at, {double align = 0}) {
  final painter = TextPainter(
    text: TextSpan(
      text: label,
      style: const TextStyle(fontSize: 11, color: Color(0xffdae5ef)),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  painter.paint(canvas, at.translate(-painter.width * align, 0));
}

class _TransferOrbit extends StatefulWidget {
  const _TransferOrbit({
    required this.curves,
    required this.colors,
    required this.labels,
    required this.depthLabel,
    required this.rotateLabel,
    required this.resetLabel,
  });

  final List<_Map> curves;
  final List<Color> colors;
  final (String, String) labels;
  final String depthLabel, rotateLabel, resetLabel;

  @override
  State<_TransferOrbit> createState() => _TransferOrbitState();
}

class _TransferOrbitState extends State<_TransferOrbit> {
  PreviewCamera camera = const PreviewCamera(yaw: .6, pitch: 1.15);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      MouseRegion(
        cursor: SystemMouseCursors.grab,
        child: GestureDetector(
          onPanUpdate: (event) => setState(() {
            camera = PreviewCamera(
              yaw: camera.yaw - event.delta.dx * .012,
              pitch: (camera.pitch + event.delta.dy * .012).clamp(
                .15,
                math.pi - .15,
              ),
            );
          }),
          child: SizedBox(
            height: 360,
            child: CustomPaint(
              key: const ValueKey('dynamic-transfer-plot'),
              painter: _Transfer3dPainter(
                widget.curves,
                widget.colors,
                widget.labels,
                widget.depthLabel,
                camera,
              ),
            ),
          ),
        ),
      ),
      Wrap(
        spacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(widget.rotateLabel),
          TextButton(
            onPressed: () => setState(
              () => camera = const PreviewCamera(yaw: .6, pitch: 1.15),
            ),
            child: Text(widget.resetLabel),
          ),
        ],
      ),
    ],
  );
}

class _Transfer3dPainter extends CustomPainter {
  _Transfer3dPainter(
    this.curves,
    this.colors,
    this.labels,
    this.depthLabel,
    this.camera,
  );

  final List<_Map> curves;
  final List<Color> colors;
  final (String, String) labels;
  final String depthLabel;
  final PreviewCamera camera;

  @override
  void paint(Canvas canvas, Size size) {
    final (xTicks, yTicks) = _transferTicks(curves);
    double hertz(_Map curve) => (curve['frequency_hz'] as num).toDouble();
    final minHz = hertz(curves.first), maxHz = hertz(curves.last);
    double x(num value) =>
        (value - xTicks.first) / (xTicks.last - xTicks.first);
    double z(num value) =>
        (value - yTicks.first) / (yTicks.last - yTicks.first);
    double depth(double hz) => math.log(hz / minHz) / math.log(maxHz / minHz);
    final view = camera.viewBounds(size, centerX: .5, centerY: .5, span: 1);
    // The box of the three axes fills the canvas, whatever its proportions and
    // the angle of view: it is a data plot, so width and height scale apart.
    Offset raw(double a, double b, double c) =>
        view.project(Point3(a, b, c - .5)).position;
    var box = Rect.fromPoints(raw(0, 0, 0), raw(1, 1, 1));
    for (final a in const [0.0, 1.0]) {
      for (final b in const [0.0, 1.0]) {
        for (final c in const [0.0, 1.0]) {
          box = box.expandToInclude(
            Rect.fromPoints(raw(a, b, c), raw(a, b, c)),
          );
        }
      }
    }
    final frame = Rect.fromLTRB(48, 30, size.width - 64, size.height - 44);
    Offset at(double a, double b, double c) {
      final point = raw(a, b, c);
      return Offset(
        frame.left + (point.dx - box.left) * frame.width / box.width,
        frame.top + (point.dy - box.top) * frame.height / box.height,
      );
    }

    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xff172332),
    );
    final grid = Paint()..color = const Color(0xff3d5267);
    for (final xTick in xTicks) {
      final a = x(xTick);
      canvas.drawLine(at(a, 0, 0), at(a, 1, 0), grid);
      _axisText(canvas, _tick(xTick), at(a, 0, 0).translate(0, 4), align: .5);
    }
    for (final zTick in yTicks) {
      final c = z(zTick);
      canvas.drawLine(at(0, 0, c), at(0, 1, c), grid);
      _axisText(canvas, _tick(zTick), at(0, 0, c).translate(-5, -7), align: 1);
    }
    final fTicks = {minHz, maxHz};
    for (final d in decadeTicks(
      math.log(minHz) / math.ln10,
      math.log(maxHz) / math.ln10,
    )) {
      final hz = math.pow(10, d).toDouble();
      if (hz / minHz > 1.18 && maxHz / hz > 1.18) fTicks.add(hz);
    }
    // Grid lines for every frequency tick, labels only where they stay apart.
    final written = <Offset>[];
    for (final hz in fTicks) {
      final b = depth(hz);
      canvas.drawLine(at(0, b, 0), at(1, b, 0), grid);
      final place = at(1, b, 0).translate(5, 0);
      if (written.any((other) => (other - place).distance < 24)) continue;
      written.add(place);
      _axisText(canvas, _tick(hz), place);
    }
    canvas.drawLine(at(0, 0, 0), at(0, 0, 1), grid);
    _axisText(canvas, '${labels.$2} · dBV RMS', const Offset(12, 8));
    _axisText(canvas, '${labels.$1} · dBV RMS', Offset(12, size.height - 20));
    _axisText(
      canvas,
      depthLabel,
      Offset(size.width - 12, size.height - 20),
      align: 1,
    );
    final lo = math.max(xTicks.first, yTicks.first);
    final hi = math.min(xTicks.last, yTicks.last);
    if (hi > lo) _dashed(canvas, at(x(lo), 1, z(lo)), at(x(hi), 1, z(hi)));
    final layers = curves.indexed.toList()
      ..sort(
        (a, b) => view
            .project(Point3(.5, depth(hertz(a.$2)), 0))
            .depth
            .compareTo(view.project(Point3(.5, depth(hertz(b.$2)), 0)).depth),
      );
    for (final (i, curve) in layers) {
      final b = depth(hertz(curve));
      _paintCurve(
        canvas,
        curve,
        colors[i % colors.length],
        (input, output) => at(x(input), b, z(output)),
      );
    }
  }

  @override
  bool shouldRepaint(_Transfer3dPainter oldDelegate) =>
      camera != oldDelegate.camera ||
      curves != oldDelegate.curves ||
      labels != oldDelegate.labels ||
      depthLabel != oldDelegate.depthLabel;
}

void _dashed(Canvas canvas, Offset a, Offset b) {
  final length = (b - a).distance;
  final pen = Paint()
    ..color = const Color(0xff9aacbc)
    ..strokeWidth = 1.25;
  for (double d = 0; d < length; d += 10) {
    canvas.drawLine(
      Offset.lerp(a, b, d / length)!,
      Offset.lerp(a, b, math.min(d + 5, length) / length)!,
      pen,
    );
  }
}

void _paintCurve(
  Canvas canvas,
  _Map curve,
  Color color,
  Offset Function(num, num) at,
) {
  final pen = Paint()
    ..color = color
    ..strokeWidth = 2;
  Offset? previous;
  for (final p in curve['points'] as List) {
    final y = p['output_dbv'];
    if (y is! num) {
      previous = null;
      continue;
    }
    final here = at(p['input_dbv'] as num, y);
    if (previous != null) canvas.drawLine(previous, here, pen);
    canvas.drawCircle(here, 2.2, pen);
    previous = here;
  }
}

/// The compression plot of a result, for an image drawn outside the panel.
void paintTransfer(Canvas canvas, Size size, Map data, AppLocalizations l) {
  final it = l.localeName.startsWith('it');
  final labels = (it ? 'Ingresso' : 'Input', it ? 'Uscita' : 'Output');
  final curves = [for (final c in data['curves'] as List) _Map.from(c as Map)];
  final painter = data['view'] == '3d'
      ? _Transfer3dPainter(
          curves,
          transferColors,
          labels,
          it ? 'Frequenza · Hz (log)' : 'Frequency · Hz (log)',
          const PreviewCamera(yaw: .6, pitch: 1.15),
        )
      : _TransferPainter(curves, transferColors, labels);
  painter.paint(canvas, size);
  // The colour of each frequency, which the panel lists beside the plot.
  var left = 60.0;
  for (final (i, curve) in curves.indexed) {
    _axisText(
      canvas,
      '${_tick((curve['frequency_hz'] as num).toDouble())} Hz',
      Offset(left + 10, 28),
    );
    canvas.drawCircle(
      Offset(left, 35),
      4,
      Paint()..color = transferColors[i % transferColors.length],
    );
    left += 76;
    if (left > size.width - 80) break;
  }
}
