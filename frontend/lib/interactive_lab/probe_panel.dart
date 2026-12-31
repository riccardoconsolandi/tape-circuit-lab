import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../design_system/backend_messages.dart';
import '../design_system/themes.dart';
import '../l10n/app_localizations.dart';
import '../l10n/app_localizations_en.dart';
import 'axis_ticks.dart';
import 'probe_time_plot.dart';

export 'probe_time_plot.dart' show probeLabel;

class ProbeSeries {
  final List<double> frequency;
  final List<double?> gainDb;
  final List<double?> phaseDeg;

  /// The source reaches the input, and nothing of it reaches this node.
  final bool silent;

  const ProbeSeries({
    required this.frequency,
    required this.gainDb,
    required this.phaseDeg,
    this.silent = false,
  });

  int get measured => gainDb.where((g) => g != null).length;

  static ProbeSeries fromResult(Map<String, dynamic> result) {
    if (result['mode'] != 'ac_transfer') {
      throw const FormatException('Not an AC transfer result');
    }
    final rows = result['rows'];
    if (rows is! List || rows.isEmpty) {
      throw const FormatException('Rows must be a non-empty list');
    }
    final freq = <double>[];
    final gain = <double?>[];
    final phase = <double?>[];
    for (final row in rows) {
      if (row is! List || row.length < 8) {
        throw const FormatException('Each row must have 8 columns');
      }
      final f = row[0];
      if (f is! num) {
        throw const FormatException('Column 0 must be numeric');
      }
      freq.add(f.toDouble());
      final g = row[6];
      gain.add(g is num ? g.toDouble() : null);
      final p = row[7];
      phase.add(p is num ? p.toDouble() : null);
    }
    return ProbeSeries(
      frequency: freq,
      gainDb: gain,
      phaseDeg: phase,
      // A gain of zero has no decibels; without an input there is no gain at all.
      silent: rows.every((row) => row[5] == 0),
    );
  }
}

enum ProbeStatus { pending, ready, failed }

/// A structural suggestion only; nothing is shown unless it is a candidate.
String? topologyCaption(AppLocalizations l, Object? topology) {
  if (topology case {
    'status': 'candidate',
    'kind': final String kind,
    'witnesses': final List<dynamic> witnesses,
  }) {
    final parts = witnesses.join(', ');
    return switch (kind) {
      'rc_lowpass' => l.probeRcLowPass(parts),
      'rc_highpass' => l.probeRcHighPass(parts),
      'voltage_divider' => l.probeDivider(parts),
      'diode_clipper' => l.probeClipper(parts),
      'inverting_amplifier' => l.probeInverting(parts),
      'noninverting_amplifier' => l.probeNonInverting(parts),
      'buffer' => l.probeBuffer(parts),
      'common_emitter' => l.probeCommonEmitter(parts),
      'emitter_follower' => l.probeFollower(parts),
      'feedback_pair' => l.probeFeedbackPair(parts),
      _ => null,
    };
  }
  return null;
}

/// The view that suits the suggested block, and the limit of the suggestion.
String topologyAdvice(AppLocalizations l, Object? topology) =>
    topology is Map &&
        const ['diode_clipper', 'feedback_pair'].contains(topology['kind'])
    ? l.probeSuggestTime
    : l.probeSuggestFrequency;

class ProbePanel extends StatelessWidget {
  const ProbePanel({
    super.key,
    required this.title,
    required this.status,
    this.result,
    this.error,
    this.size = const Size(280, 200),
    required this.onClose,
    required this.onMove,
    required this.onResize,
    this.timeView = false,
    this.onToggleView,
    this.nodes = const [],
    this.reference,
    this.source,
    this.onReference,
    this.onPick,
    this.picking = false,
  });

  /// Nodes the comparison can start from; [reference] null means the source's.
  final List<String> nodes;
  final String? reference;
  final String? source;
  final ValueChanged<String?>? onReference;
  final VoidCallback? onPick;
  final bool picking;

  /// Shows the simultaneous transient instead of the frequency response.
  final bool timeView;
  final VoidCallback? onToggleView;

  final String title;
  final ProbeStatus status;
  final Map<String, dynamic>? result;
  final String? error;
  final Size size;
  final VoidCallback onClose;
  final ValueChanged<Offset> onMove;
  final ValueChanged<Offset> onResize;

  @override
  Widget build(BuildContext context) {
    // English when hosted without the app's localization delegates.
    final l =
        Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        AppLocalizationsEn();
    return SizedBox(
      width: size.width,
      height: size.height,
      child: Material(
        color: TapeTheme.surface,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: TapeTheme.accent),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: Column(
                  children: [
                    _buildHeader(l),
                    if (onReference != null) _buildReference(l),
                    Expanded(child: _buildBody(l)),
                  ],
                ),
              ),
              Positioned(right: 0, bottom: 0, child: _buildResizeHandle()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AppLocalizations l) {
    return SizedBox(
      height: 28,
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanUpdate: (details) => onMove(details.delta),
              child: Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: TapeTheme.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          if (onToggleView != null)
            SizedBox(
              width: 28,
              height: 28,
              child: IconButton(
                key: const ValueKey('probe-view'),
                tooltip: timeView ? l.probeFrequencyView : l.probeTimeView,
                icon: Icon(
                  timeView ? Icons.show_chart : Icons.timeline,
                  size: 14,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: onToggleView,
                color: Colors.white54,
              ),
            ),
          SizedBox(
            width: 28,
            height: 28,
            child: IconButton(
              key: const ValueKey('probe-close'),
              icon: const Icon(Icons.close, size: 14),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: onClose,
              color: Colors.white54,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReference(AppLocalizations l) {
    // Menu values: '' is the source, ':pick' a click on the schematic.
    final current = reference ?? l.probeReferenceSource(source ?? '?');
    return SizedBox(
      height: 20,
      child: PopupMenuButton<String>(
        key: const ValueKey('probe-reference'),
        tooltip: l.probeReferenceHelp,
        padding: EdgeInsets.zero,
        onSelected: (value) => value == ':pick'
            ? onPick?.call()
            : onReference!(value.isEmpty ? null : value),
        itemBuilder: (_) => [
          PopupMenuItem(
            height: 30,
            value: '',
            child: Text(l.probeReferenceSource(source ?? '?')),
          ),
          if (onPick != null)
            PopupMenuItem(
              height: 30,
              value: ':pick',
              child: Text(l.probeReferencePick),
            ),
          for (final node in nodes)
            PopupMenuItem(height: 30, value: node, child: Text(node)),
        ],
        child: Center(
          child: Text(
            picking ? l.probeReferencePicking : l.probeReference(current),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: picking ? TapeTheme.warning : Colors.white,
              decoration: TextDecoration.underline,
              decorationColor: Colors.white38,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(AppLocalizations l) {
    switch (status) {
      case ProbeStatus.pending:
        return Center(
          child: Text(
            l.probeMeasuring,
            style: const TextStyle(fontSize: 12, color: Colors.white54),
          ),
        );
      case ProbeStatus.failed:
        return Center(
          child: Text(
            // The board reports its own refusals in English; show them translated.
            switch (error) {
              'Ground cannot be measured' => l.probeGround,
              'No stimulus source to use as input' => l.probeNoSource,
              'Source positive node is ground' => l.probeSourceGround,
              'Configured stimulus source is unavailable' =>
                l.probeSourceUnavailable,
              'Differential source input is not supported' =>
                l.probeDifferentialUnsupported,
              'Reference node no longer exists' => l.probeReferenceGone,
              null => l.probeFailed,
              final other => backendText(l.localeName, other),
            },
            style: const TextStyle(fontSize: 12, color: TapeTheme.warning),
            textAlign: TextAlign.center,
          ),
        );
      case ProbeStatus.ready:
        return _buildReady(l);
    }
  }

  Widget _buildReady(AppLocalizations l) {
    if (timeView) return ProbeTimePlot(result: result);
    ProbeSeries? series;
    try {
      if (result != null) {
        series = ProbeSeries.fromResult(result!);
      }
    } on FormatException {
      series = null;
    }

    if (series == null) {
      return Center(
        child: Text(
          l.probeNoData,
          style: const TextStyle(fontSize: 12, color: Colors.white54),
        ),
      );
    }

    if (series.measured == 0) {
      return Center(
        child: Text(
          series.silent
              ? l.probeNoSignal
              : reference != null
              ? l.probeReferenceFlat(reference!)
              : l.probeNoInput,
          style: const TextStyle(fontSize: 11, color: Colors.white54),
          textAlign: TextAlign.center,
        ),
      );
    }

    final inputNode = result!['input_node'] ?? '?';
    final outputNode = result!['output_node'] ?? '?';
    final revision = result!['revision'] ?? '?';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: Text(
            '$inputNode → $outputNode · rev $revision',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: Colors.white70),
          ),
        ),
        if (topologyCaption(l, result!['topology']) case final String caption)
          Tooltip(
            message: '$caption\n${topologyAdvice(l, result!['topology'])}',
            child: Text(
              caption,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10, color: TapeTheme.accent),
            ),
          ),
        Expanded(
          child: CustomPaint(
            key: const ValueKey('probe-plot'),
            painter: _ProbePainter(series: series),
            child: const SizedBox.expand(),
          ),
        ),
      ],
    );
  }

  Widget _buildResizeHandle() {
    return GestureDetector(
      key: const ValueKey('probe-resize'),
      behavior: HitTestBehavior.opaque,
      onPanUpdate: (details) => onResize(details.delta),
      child: const SizedBox(
        width: 16,
        height: 16,
        child: Icon(Icons.open_with, size: 14, color: Colors.white38),
      ),
    );
  }
}

class _ProbePainter extends CustomPainter {
  final ProbeSeries series;

  _ProbePainter({required this.series});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width, size.height));

    final validIndices = <int>[];
    for (int i = 0; i < series.frequency.length; i++) {
      if (series.frequency[i] > 0) validIndices.add(i);
    }
    if (validIndices.isEmpty) return;

    final logFreqs = validIndices
        .map((i) => math.log(series.frequency[i]) / math.ln10)
        .toList();

    final minF = logFreqs.reduce((a, b) => a < b ? a : b);
    final maxF = logFreqs.reduce((a, b) => a > b ? a : b);
    final fRange = maxF - minF;

    final gainVals = validIndices
        .map((i) => series.gainDb[i])
        .where((g) => g != null)
        .cast<double>()
        .toList();

    final phaseVals = validIndices
        .map((i) => series.phaseDeg[i])
        .where((p) => p != null)
        .cast<double>()
        .toList();

    // The vertical ranges are those of the data, never narrower than readable.
    var gainMin = gainVals.isEmpty ? -60.0 : gainVals.reduce(math.min);
    var gainMax = gainVals.isEmpty ? 0.0 : gainVals.reduce(math.max);
    if (gainMax - gainMin < 1.0) {
      gainMin -= 5;
      gainMax += 5;
    }
    var phaseMin = phaseVals.isEmpty ? -180.0 : phaseVals.reduce(math.min);
    var phaseMax = phaseVals.isEmpty ? 0.0 : phaseVals.reduce(math.max);
    if (phaseMax - phaseMin < 1.0) {
      phaseMin -= 10;
      phaseMax += 10;
    }

    TextPainter label(String value, Color color) => TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(fontSize: 9, color: color),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    const topPad = 8.0, bottomPad = 18.0;
    final plotH = size.height - topPad - bottomPad;
    if (plotH <= 0) return;
    // One labelled line about every 24 logical pixels.
    final lines = (plotH / 24).floor().clamp(1, 6);
    // Round bounds, so that every line has a readable value and the trace fits.
    // Two intervals at least, or a round bound could not differ from the data.
    final steps = math.max(2, lines);
    final gains = enclosingTicks(gainMin, gainMax, steps);
    final phases = enclosingTicks(phaseMin, phaseMax, steps, degrees: true);
    final gainLabels = [
      for (final v in gains) label(probeLabel(v, 'dB'), TapeTheme.accent),
    ];
    final phaseLabels = [
      if (phaseVals.isNotEmpty)
        for (final v in phases) label(probeLabel(v, '°'), TapeTheme.warning),
    ];
    // The margins follow the widest label, so that no label meets a trace.
    final leftPad = gainLabels.map((t) => t.width).fold(0.0, math.max) + 6;
    final rightPad = phaseLabels.map((t) => t.width).fold(12.0, math.max) + 6;
    final plotW = size.width - leftPad - rightPad;
    if (plotW <= 0) return;
    final bottom = topPad + plotH;

    double fx(double logF) => fRange.abs() < 1e-12
        ? leftPad + plotW / 2
        : leftPad + (logF - minF) / fRange * plotW;
    double gy(double gain) =>
        bottom - (gain - gains.first) / (gains.last - gains.first) * plotH;
    double py(double phase) =>
        bottom - (phase - phases.first) / (phases.last - phases.first) * plotH;

    final gridPaint = Paint()
      ..color = Colors.white10
      ..strokeWidth = 0.5;
    for (var i = 0; i < gains.length; i++) {
      final y = gy(gains[i]);
      canvas.drawLine(
        Offset(leftPad, y),
        Offset(leftPad + plotW, y),
        gridPaint,
      );
      gainLabels[i].paint(
        canvas,
        Offset(leftPad - 3 - gainLabels[i].width, y - gainLabels[i].height / 2),
      );
    }
    for (var i = 0; i < phaseLabels.length; i++) {
      final y = py(phases[i]);
      phaseLabels[i].paint(
        canvas,
        Offset(leftPad + plotW + 3, y - phaseLabels[i].height / 2),
      );
    }

    // One vertical line per decade, labelled where it does not touch another;
    // the end of the sweep is placed first so that it is always named.
    final decades = decadeTicks(minF, maxF);
    final taken = <(double, double)>[];
    for (final decade in [
      if (decades.isNotEmpty) decades.last,
      if (decades.length > 1) ...decades.sublist(0, decades.length - 1),
    ]) {
      final x = fx(decade);
      canvas.drawLine(Offset(x, topPad), Offset(x, bottom), gridPaint);
      final text = label(
        probeLabel(math.pow(10, decade).toDouble(), 'Hz'),
        Colors.white54,
      );
      final at = (x - text.width / 2).clamp(0.0, size.width - 18 - text.width);
      if (taken.every((t) => at >= t.$2 + 4 || at + text.width + 4 <= t.$1)) {
        text.paint(canvas, Offset(at, bottom + 3));
        taken.add((at, at + text.width));
      }
    }

    // Gain trace
    _drawTrace(
      canvas,
      validIndices,
      logFreqs,
      series.gainDb,
      fx,
      gy,
      TapeTheme.accent,
      1.5,
    );

    // Phase trace
    _drawTrace(
      canvas,
      validIndices,
      logFreqs,
      series.phaseDeg,
      fx,
      py,
      TapeTheme.warning,
      1.0,
      wrap: 180,
    );

    // Single point dot
    if (validIndices.length == 1) {
      final idx = validIndices[0];
      final g = series.gainDb[idx];
      if (g != null) {
        final dotPaint = Paint()..color = TapeTheme.accent;
        canvas.drawCircle(Offset(fx(logFreqs[0]), gy(g)), 3, dotPaint);
      }
    }
  }

  /// A null sample breaks the line; so does a jump larger than [wrap] (phase wrap).
  void _drawTrace(
    Canvas canvas,
    List<int> indices,
    List<double> logFreqs,
    List<double?> values,
    double Function(double) mapX,
    double Function(double) mapY,
    Color color,
    double strokeWidth, {
    double? wrap,
  }) {
    final path = Path();
    double? previous;
    for (var j = 0; j < indices.length; j++) {
      final value = values[indices[j]];
      if (value != null) {
        final point = Offset(mapX(logFreqs[j]), mapY(value));
        if (previous == null ||
            (wrap != null && (value - previous).abs() > wrap)) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      previous = value;
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_ProbePainter old) => old.series != series;
}
