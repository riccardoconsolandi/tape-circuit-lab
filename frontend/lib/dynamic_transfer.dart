import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'design_system/dialog.dart';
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
  bool settlingOpen = false;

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
      ('min_settle_s', t('Minimum time', 'Tempo minimo'), 's'),
      ('max_settle_s', t('Maximum time', 'Tempo massimo'), 's'),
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
    final presets = [
      (t('Microphone', 'Microfono'), -80, -30),
      (t('Electric guitar', 'Chitarra elettrica'), -35, -5),
      (t('Line', 'Linea'), -30, 8),
      (t('Preamplified', 'Preamplificato'), -15, 20),
    ];
    Widget field((String, String, String) e) => TapeNumericField(
      fieldKey: ValueKey(e.$1),
      label: e.$2,
      unit: e.$3,
      value: values[e.$1]!,
      helper: e.$1.endsWith('_dbv') ? volts(e.$1) : null,
      onChanged: (value) => setState(() => values[e.$1] = value),
    );
    void run() => Navigator.pop(context, <String, dynamic>{
      'probe': output,
      'source': source,
      'view': view,
      if (view == 'overlay') 'frequencies_hz': frequencies,
      for (final (key, _, _) in labels)
        if (number(key) case final double value)
          key: key == 'frequency_count' ? value.toInt() : value,
    });
    bool settles((String, String, String) e) => e.$1.endsWith('_settle_s');
    return TapeDialog(
      title: dynamicTransferName(l),
      description: t(
        'dBV = dB relative to 1 V RMS',
        'dBV = dB riferiti a 1 V RMS',
      ),
      size: TapeDialogSize.compact,
      onClose: () => Navigator.pop(context),
      onSubmit: valid ? run : null,
      actions: [
        TapeSecondaryButton(
          label: l.uiClose,
          onPressed: () => Navigator.pop(context),
        ),
        TapePrimaryButton(
          label: t('Run sweep', 'Avvia scansione'),
          onPressed: valid ? run : null,
        ),
      ],
      children: [
        if (source == null)
          Text(
            t(
              'No connected voltage source.',
              'Nessuna sorgente di tensione collegata.',
            ),
          )
        else
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: TapeSpace.sm,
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
                  ('3d', t('3D frequency range', 'Intervallo di frequenze 3D')),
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
                    'Up to 5 values, separated by spaces',
                    'Fino a 5 valori, separati da spazi',
                  ),
                  onChanged: (value) =>
                      setState(() => values['frequencies_hz'] = value),
                ),
              TapeSelect<String>(
                label: t('Typical range', 'Intervallo tipico'),
                value:
                    presets
                        .where(
                          (p) =>
                              number('min_dbv') == p.$2 &&
                              number('max_dbv') == p.$3,
                        )
                        .firstOrNull
                        ?.$1 ??
                    'custom',
                items: [
                  for (final (name, _, _) in presets) (name, name),
                  ('custom', t('Custom', 'Personalizzato')),
                ],
                onChanged: (name) => setState(() {
                  for (final (_, lo, hi) in presets.where(
                    (p) => p.$1 == name,
                  )) {
                    values['min_dbv'] = '$lo';
                    values['max_dbv'] = '$hi';
                  }
                }),
              ),
              for (final e in labels)
                if (!settles(e)) field(e),
              TapeDisclosure(
                key: const ValueKey('transfer-settling'),
                title: t('Settling', 'Assestamento'),
                description:
                    '${values['min_settle_s']}–${values['max_settle_s']} s',
                open: settlingOpen,
                onToggle: (open) => setState(() => settlingOpen = open),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: TapeSpace.sm,
                  children: [
                    for (final e in labels)
                      if (settles(e)) field(e),
                  ],
                ),
              ),
            ],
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
    final tokens = TapeTokens.of(context);
    String t(String en, String it) => l.localeName.startsWith('it') ? it : en;
    final curves = (result['curves'] as List).cast<_Map>();
    final labels = (t('Input', 'Ingresso'), t('Output', 'Uscita'));
    final settling = result['settling'] as Map;
    final is3d = result['view'] == '3d';
    // Sizes: the title, the results and their names, then the small print.
    TextStyle style(double size, Color color, [FontWeight? weight]) =>
        TextStyle(
          fontFamily: TapeTokens.family,
          fontSize: size,
          height: 1.4,
          color: color,
          fontWeight: weight,
          letterSpacing: 0,
          fontFeatures: const [FontFeature.tabularFigures()],
        );
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 6),
      child: Text(
        text.toUpperCase(),
        style: style(
          9.5,
          tokens.accent,
          FontWeight.w700,
        ).copyWith(letterSpacing: .8),
      ),
    );
    Widget key(Widget mark, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 6),
        Text(text, style: style(10.5, tokens.secondary)),
      ],
    );
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              dynamicTransferName(l),
              style: style(13.5, tokens.text, FontWeight.w700),
            ),
            for (final (name, value) in [
              (t('Source', 'Sorgente'), '${result['source']}'),
              (labels.$2, 'V(${result['probe']})'),
            ])
              Text.rich(
                TextSpan(
                  text: '$name  ',
                  style: style(10.5, tokens.faint),
                  children: [
                    TextSpan(
                      text: value,
                      style: style(10.5, tokens.text, FontWeight.w600),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 16,
          runSpacing: 4,
          children: [
            for (final (i, c) in curves.indexed)
              key(
                Container(
                  width: 18,
                  height: 3,
                  color: transferColors[i % transferColors.length],
                ),
                _hertz(c),
              ),
            key(
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < 3; i++)
                    Container(
                      width: 4,
                      height: 2,
                      margin: const EdgeInsets.only(right: 3),
                      color: tokens.faint,
                    ),
                ],
              ),
              t(
                '1:1 reference (no compression)',
                'Riferimento 1:1 (nessuna compressione)',
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (is3d)
          _TransferOrbit(
            curves: curves,
            colors: transferColors,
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
              painter: _TransferPainter(curves, transferColors, labels),
            ),
          ),
        heading(t('Results', 'Risultati')),
        _ResultTable(curves: curves, style: style),
        heading(t('How it was measured', 'Come è stata misurata')),
        Text(
          t(
            'AC RMS includes harmonics and excludes DC. Each level starts independently from the DC operating point.',
            'Il valore RMS AC include le armoniche ed esclude la CC. Ogni livello parte separatamente dal punto di lavoro in CC.',
          ),
          style: style(10, tokens.faint),
        ),
        const SizedBox(height: 2),
        Text(
          t(
            'Settling: ${settling['periods']} periods, 0.2% waveform tolerance, up to ${settling['limit_s']} s and ${settling['max_periods'] ?? 20000} periods. Slower dynamics can escape detection. Results depend on the component models.',
            'Assestamento: ${settling['periods']} periodi, tolleranza 0,2% sulla forma d’onda, fino a ${settling['limit_s']} s e ${settling['max_periods'] ?? 20000} periodi. Dinamiche più lente possono sfuggire al controllo. I risultati dipendono dai modelli dei componenti.',
          ),
          style: style(10, tokens.faint),
        ),
      ],
    );
  }
}

String _hertz(_Map curve) =>
    '${_tick(double.parse((curve['frequency_hz'] as num).toStringAsPrecision(4)))} Hz';

/// One line for each frequency: state and figures, the measured points one
/// click away, and each reason written once with the frequencies it applies to.
class _ResultTable extends StatelessWidget {
  const _ResultTable({required this.curves, required this.style});

  final List<_Map> curves;
  final TextStyle Function(double, Color, [FontWeight?]) style;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = TapeTokens.of(context);
    String t(String en, String it) => l.localeName.startsWith('it') ? it : en;
    String state(String status) => switch (status) {
      'estimated' => t('Estimated', 'Stimato'),
      'settled' => t('Settled', 'Assestato'),
      'no_compression' => t('No compression', 'Nessuna compressione'),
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
    String fixed(dynamic value) =>
        value is num ? value.toStringAsFixed(2) : '—';
    String volts(dynamic v) => v is num ? v.toStringAsPrecision(4) : '—';

    // Why a figure is missing or bounded, for one curve.
    Iterable<String> notes(_Map curve) {
      final status = '${curve['status']}';
      final end = curve['range_end_dbv'];
      final points = (curve['points'] as List).cast<Map>();
      final limit = curve['limit_s'];
      return [
        if (status == 'no_compression')
          t(
            'The output follows the input over the whole range.',
            'L’uscita segue l’ingresso in tutto l’intervallo.',
          ),
        if (status == 'clipping_or_saturation')
          t(
            'The waveform is distorted or flattened, so compression cannot be told apart from clipping.',
            'La forma d’onda è distorta o schiacciata: non si può distinguere la compressione dal clipping.',
          ),
        if (end is num)
          t(
            'Compression ends near ${_tick(end.toDouble())} dBV: above it the output rises with the input again. Threshold and ratio describe the compressed stretch.',
            'La compressione termina intorno a ${_tick(end.toDouble())} dBV: sopra, l’uscita torna a salire come l’ingresso. Soglia e rapporto descrivono il tratto compresso.',
          ),
        if (status == 'estimated' && curve['knee_db'] == null)
          t(
            'Knee: the curve bends between too few levels. A smaller level step can resolve it.',
            'Ginocchio: la curva piega tra troppo pochi livelli. Con un passo di livello più piccolo si può stimare.',
          ),
        ?switch (curve['reason']) {
          'unsettled_points' => t(
            'Some levels did not settle or were not solved: see the measured points, or raise the maximum settling time.',
            'Alcuni livelli non si sono assestati o non sono stati calcolati: guarda i punti misurati o aumenta l’assestamento massimo.',
          ),
          'too_few_points' => t(
            'At least 6 input levels are needed.',
            'Servono almeno 6 livelli di ingresso.',
          ),
          'starts_low' => t(
            'The curve is already compressed at the first levels: lower the minimum input.',
            'La curva è già compressa ai primi livelli: abbassa l’ingresso minimo.',
          ),
          'ends_high' => t(
            'Too little of the curve lies above the threshold: raise the maximum input.',
            'C’è troppa poca curva oltre la soglia: alza l’ingresso massimo.',
          ),
          'irregular' => t(
            'The slope keeps changing above the threshold, with no steady ratio. Try a smaller level step.',
            'Oltre la soglia la pendenza continua a cambiare e non c’è un rapporto stabile. Prova un passo di livello più piccolo.',
          ),
          _ => null,
        },
        // The limit matters only when a level ran into it.
        if (limit is num && points.any((p) => p['status'] == 'unsettled'))
          t(
            'Settling limit ${limit.toStringAsPrecision(3)} s.',
            'Limite di assestamento ${limit.toStringAsPrecision(3)} s.',
          ),
      ];
    }

    final reasons = <String, List<String>>{};
    for (final curve in curves) {
      for (final note in notes(curve)) {
        (reasons[note] ??= []).add(_hertz(curve));
      }
    }

    Widget columns(List<Widget> cells) => Row(
      children: [
        for (final (i, cell) in cells.indexed)
          Expanded(flex: i == 1 ? 3 : 2, child: cell),
      ],
    );
    Widget figure(dynamic value, String unit) => Text.rich(
      TextSpan(
        text: fixed(value),
        style: style(
          13,
          value is num ? tokens.text : tokens.faint,
          FontWeight.w600,
        ),
        children: [
          if (value is num)
            TextSpan(text: ' $unit', style: style(9.5, tokens.secondary)),
        ],
      ),
    );
    TableRow row(List<String> cells, TextStyle cellStyle) => TableRow(
      children: [
        for (final cell in cells)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 1, horizontal: 4),
            child: Text(cell, style: cellStyle),
          ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: tokens.surface,
            border: Border.all(color: tokens.border),
            borderRadius: BorderRadius.circular(TapeRadius.section),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              children: [
                // The room on the right is that of the arrow of each line.
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 52, 2),
                  child: columns([
                    for (final name in [
                      t('Frequency', 'Frequenza'),
                      t('State', 'Stato'),
                      t('Threshold', 'Soglia'),
                      t('Knee', 'Ginocchio'),
                      t('Ratio', 'Rapporto'),
                    ])
                      Text(
                        name,
                        style: style(10, tokens.faint, FontWeight.w600),
                      ),
                  ]),
                ),
                for (final (i, curve) in curves.indexed)
                  ExpansionTile(
                    dense: true,
                    visualDensity: const VisualDensity(vertical: -3),
                    minTileHeight: 30,
                    shape: Border(top: BorderSide(color: tokens.border)),
                    collapsedShape: Border(
                      top: BorderSide(color: tokens.border),
                    ),
                    tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                    childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                    title: columns([
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: transferColors[i % transferColors.length],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              _hertz(curve),
                              style: style(12, tokens.text, FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        state('${curve['status']}'),
                        style: style(
                          10.5,
                          const {
                                'estimated',
                                'no_compression',
                              }.contains(curve['status'])
                              ? tokens.accent
                              : tokens.warning,
                          FontWeight.w600,
                        ),
                      ),
                      figure(curve['threshold_dbv'], 'dBV'),
                      figure(curve['knee_db'], 'dB'),
                      figure(curve['ratio'], ':1'),
                    ]),
                    children: [
                      Table(
                        children: [
                          row([
                            t('Input dBV', 'Ingresso dBV'),
                            t('Input V RMS', 'Ingresso V RMS'),
                            t('Output dBV', 'Uscita dBV'),
                            t('Output V RMS', 'Uscita V RMS'),
                            t('State', 'Stato'),
                          ], style(9.5, tokens.faint, FontWeight.w700)),
                          for (final p in curve['points'] as List)
                            row([
                              fixed(p['input_dbv']),
                              volts(p['input_rms_v']),
                              fixed(p['output_dbv']),
                              volts(p['output_rms_v']),
                              state('${p['status']}'),
                            ], style(10.5, tokens.text)),
                        ],
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        for (final entry in reasons.entries)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text.rich(
              TextSpan(
                children: [
                  if (curves.length > 1)
                    TextSpan(
                      text: '${entry.value.join(', ')}  ',
                      style: style(10.5, tokens.text, FontWeight.w700),
                    ),
                  TextSpan(text: entry.key),
                ],
              ),
              style: style(10.5, tokens.secondary),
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
    _axisTitle(canvas, '${labels.$2} · dBV RMS', Offset(plot.left, 5));
    _axisTitle(
      canvas,
      '${labels.$1} · dBV RMS',
      Offset(plot.center.dx, size.height - 15),
      align: .5,
    );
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

/// The name of an axis, smaller and quieter than the numbers along it.
void _axisTitle(Canvas canvas, String label, Offset at, {double align = 0}) =>
    _axisText(
      canvas,
      label,
      at,
      align: align,
      style: const TextStyle(
        fontSize: 9.5,
        fontWeight: FontWeight.w600,
        letterSpacing: .3,
        color: Color(0xff9fb4c8),
      ),
    );

void _axisText(
  Canvas canvas,
  String label,
  Offset at, {
  double align = 0,
  TextStyle style = const TextStyle(fontSize: 11, color: Color(0xffdae5ef)),
}) {
  final painter = TextPainter(
    text: TextSpan(text: label, style: style),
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
      // The ends of a logarithmic sweep are not round numbers.
      _axisText(canvas, _tick(double.parse(hz.toStringAsPrecision(4))), place);
    }
    canvas.drawLine(at(0, 0, 0), at(0, 0, 1), grid);
    _axisTitle(canvas, '${labels.$2} · dBV RMS', const Offset(12, 8));
    _axisTitle(canvas, '${labels.$1} · dBV RMS', Offset(12, size.height - 19));
    _axisTitle(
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
