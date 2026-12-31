part of 'main.dart';

/// The latest external analysis has its own display and never owns editor input.
class _ExternalAnalysisPanel extends StatefulWidget {
  const _ExternalAnalysisPanel({
    super.key,
    required this.report,
    required this.height,
    required this.onDismiss,
  });

  final Json report;
  final double height;
  final VoidCallback onDismiss;

  @override
  State<_ExternalAnalysisPanel> createState() => _ExternalAnalysisPanelState();
}

class _ExternalAnalysisPanelState extends State<_ExternalAnalysisPanel> {
  String? playbackError;
  late final Json? data = widget.report['result'];
  late final Json? plot = plotData();
  late final figures = metricsOf(data);

  Json? plotData() {
    final d = data;
    if (d == null) return null;
    final rows = d['rows'] as List?;
    switch (d['mode']) {
      case 'scope':
        final samples = d['output'] as List;
        return {
          ...d,
          'mode': 'tran',
          'rows': [
            for (final (i, sample) in samples.indexed)
              [i * (d['period_s'] as num) / samples.length, sample],
          ],
        };
      case 'scope_floor':
        return {...d, 'mode': 'noise'};
      case 'hum' || 'hum_advice' || 'hum_board':
        final hum = d['now'] as Json? ?? d;
        if (hum['resolved'] == false) return null;
        return {...d, 'mode': 'hum', 'rows': hum['rows']};
      case 'ac_transfer':
        if (rows == null || rows.any((r) => r[5] == null || r[7] == null)) {
          return null;
        }
        return {
          ...d,
          'mode': 'ac',
          'probe': d['output_node'],
          'rows': [
            for (final r in rows) [r[0], r[5], r[7]],
          ],
        };
      case 'op' || 'symbolic' || 'dynamic_transfer':
        return null;
      default:
        return rows == null || rows.isEmpty ? null : d;
    }
  }

  Future<void> play(String signal) async {
    try {
      await native('play', {
        'bytes': base64Decode(data![signal]),
        'loop': false,
      });
    } catch (e) {
      if (mounted) setState(() => playbackError = errorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final d = data;
    final chart = plot?['part'] == 'real'
        ? {
            ...plot!,
            'part': l.realConditions,
            'series': [l.realIdeal, l.realReal],
          }
        : plot;
    final error = widget.report['error'] ?? playbackError;
    final mode = d?['mode'] as String?;
    final operation = widget.report['operation'];
    final name = switch (mode) {
      'ac_transfer' => l.optFamilyAc,
      'scope' || 'scope_floor' => l.scopeTitle,
      'hum' || 'hum_board' || 'hum_advice' => humText(l.localeName, 'hum'),
      'symbolic' => l.labSymbolic,
      null => '$operation',
      _ => analysisName(l, mode),
    };
    final measurement = widget.report['measurement'] as Json?;
    final probe = measurement?['node'] ?? d?['output_node'] ?? d?['probe'];
    final input = d?['input_node'];
    final board = widget.report['board'] ?? d?['kind'];
    final hum = switch (mode) {
      'hum' || 'hum_board' || 'hum_advice' => d!['now'] as Json? ?? d,
      _ => null,
    };
    final warnings = d?['warnings'] as List? ?? const [];
    final details = mode == 'dynamic_transfer'
        ? <String, dynamic>{}
        : <String, dynamic>{
            if (d != null &&
                (chart == null || hum != null) &&
                mode != 'symbolic')
              ...reportDetails(d),
            if (d?['operating_point_details'] case final Map op)
              'components': op['components'],
            for (final field in [
              'components',
              'products',
              'noise_report',
              'lines',
            ])
              if (d?[field] != null) field: d![field],
            if (measurement != null) ...reportDetails(measurement),
          };

    return Material(
      color: TapeTheme.surfaceOf(context),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: widget.height),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      [
                        l.externalAnalysisTitle,
                        if (widget.report['error'] != null)
                          l.externalAnalysisFailed,
                        name,
                        if (probe != null)
                          input == null ? 'V($probe)' : 'V($input) → V($probe)',
                        if (board is String) uiLabel(l, board),
                      ].join(' · '),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    tooltip: l.uiClose,
                    onPressed: widget.onDismiss,
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (error != null)
                        TapeNote(
                          backendText(l.localeName, '$error'),
                          tone: TapeTone.error,
                          toneLabel: l.externalAnalysisFailed,
                        ),
                      for (final warning in warnings)
                        TapeNote(
                          backendText(l.localeName, '$warning'),
                          tone: TapeTone.warning,
                        ),
                      if (hum?['hum_V'] case final num value)
                        TapeFigure(
                          humText(l.localeName, 'hum'),
                          hum!['resolved'] == false
                              ? '< ${siValue(3 * (hum['numerical_floor_V'] as num), 'V')}'
                              : siValue(value, 'V'),
                        ),
                      if (hum?['resolved'] == false)
                        TapeNote(humText(l.localeName, 'quiet')),
                      if (mode == 'symbolic')
                        SelectableText(symbolicText(l, d!)),
                      if (mode == 'audio' && d != null) ...[
                        Text(
                          l.labAudioDone(
                            '${d['output_rate'] ?? d['rate']}',
                            '${d['frames']}',
                            siValue(d['peak'], 'V', digits: 4),
                            (d['gain'] as num).toStringAsPrecision(4),
                          ),
                        ),
                        Wrap(
                          children: [
                            for (final (signal, label) in [
                              ('dry', l.labDry),
                              ('wet', l.labWet),
                            ])
                              if (d[signal] is String)
                                TextButton(
                                  onPressed: () => play(signal),
                                  child: Text(label),
                                ),
                            TextButton(
                              onPressed: () async {
                                try {
                                  await native('stop');
                                } catch (e) {
                                  if (mounted) {
                                    setState(
                                      () => playbackError = errorText(e),
                                    );
                                  }
                                }
                              },
                              child: Text(l.labStop),
                            ),
                          ],
                        ),
                      ],
                      if (mode == 'dynamic_transfer')
                        SizedBox(
                          height: 320,
                          child: DynamicTransferResult(result: d!),
                        ),
                      if (chart != null)
                        SizedBox(
                          height: 224,
                          child: TapeTheme.instrument(PlotPanel(data: chart)),
                        ),
                      for (final e in figures.entries)
                        if (measuredFigure(
                              backendText(l.localeName, e.key),
                              e.value,
                            )
                            case (final label, final value))
                          TapeFigure(label, value),
                      if (details.isNotEmpty)
                        ExpansionTile(
                          initiallyExpanded: chart == null && hum == null,
                          title: Text(l.externalAnalysisDetails),
                          children: [
                            SelectableText(
                              const JsonEncoder.withIndent(
                                '  ',
                              ).convert(details),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Solver artefacts and media have their own presentation. Keep report values
  // and limitations here, without dumping decks, layouts or audio bytes.
  Map<String, dynamic> reportDetails(Map source) => {
    for (final e in source.entries)
      if (!const {
        'revision',
        'mode',
        'probe',
        'options',
        'netlist',
        'log',
        'sha256',
        'layout',
        'job',
        'dry',
        'wet',
        'raw_wav',
        'rows',
        'nodes',
        'operating_point_details',
        'warnings',
      }.contains(e.key))
        '${e.key}': e.value,
    if (source['mode'] == 'ac_transfer' && source['columns'] is List)
      'samples': source['rows'],
  };
}
