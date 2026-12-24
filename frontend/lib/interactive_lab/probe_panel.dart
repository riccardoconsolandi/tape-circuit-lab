import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../design_system/backend_messages.dart';
import '../design_system/themes.dart';
import '../l10n/app_localizations.dart';
import '../l10n/app_localizations_en.dart';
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
  });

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
          series.silent ? l.probeNoSignal : l.probeNoInput,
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

    final leftPad = 36.0;
    final rightPad = 34.0;
    final topPad = 14.0;
    final bottomPad = 18.0;

    final plotW = size.width - leftPad - rightPad;
    final plotH = size.height - topPad - bottomPad;
    if (plotW <= 0 || plotH <= 0) return;

    final originX = leftPad;
    final originY = topPad;

    double fx(double logF) {
      if (fRange.abs() < 1e-12) return originX + plotW / 2;
      return originX + (logF - minF) / fRange * plotW;
    }

    // Gain axis
    double gainMin = gainVals.isEmpty
        ? -60.0
        : gainVals.reduce((a, b) => a < b ? a : b);
    double gainMax = gainVals.isEmpty
        ? 0.0
        : gainVals.reduce((a, b) => a > b ? a : b);
    if (gainMax - gainMin < 1.0) {
      gainMin -= 5;
      gainMax += 5;
    }
    final gainRange = gainMax - gainMin;

    double gy(double gain) {
      if (gainRange.abs() < 1e-12) return originY + plotH / 2;
      return originY + (1.0 - (gain - gainMin) / gainRange) * plotH;
    }

    // Phase axis
    double phaseMin = phaseVals.isEmpty
        ? -180.0
        : phaseVals.reduce((a, b) => a < b ? a : b);
    double phaseMax = phaseVals.isEmpty
        ? 0.0
        : phaseVals.reduce((a, b) => a > b ? a : b);
    if (phaseMax - phaseMin < 1.0) {
      phaseMin -= 10;
      phaseMax += 10;
    }
    final phaseRange = phaseMax - phaseMin;

    double py(double phase) {
      if (phaseRange.abs() < 1e-12) return originY + plotH / 2;
      return originY + (1.0 - (phase - phaseMin) / phaseRange) * plotH;
    }

    // Grid lines
    final gridPaint = Paint()
      ..color = Colors.white10
      ..strokeWidth = 0.5;

    for (int i = 0; i <= 4; i++) {
      final y = originY + plotH * i / 4;
      canvas.drawLine(
        Offset(originX, y),
        Offset(originX + plotW, y),
        gridPaint,
      );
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

    // Labels: dB on the left, degrees on the right, Hz below.
    void text(
      String value,
      Color color,
      double x,
      double y, {
      bool right = false,
    }) {
      final tp = TextPainter(
        text: TextSpan(
          text: value,
          style: TextStyle(fontSize: 9, color: color),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(right ? x - tp.width : x, y));
    }

    final bottom = originY + plotH;
    text(probeLabel(gainMax, 'dB'), TapeTheme.accent, 2, originY - 6);
    text(probeLabel(gainMin, 'dB'), TapeTheme.accent, 2, bottom - 6);
    if (phaseVals.isNotEmpty) {
      final x = originX + plotW + 3;
      text(probeLabel(phaseMax, '°'), TapeTheme.warning, x, originY - 6);
      text(probeLabel(phaseMin, '°'), TapeTheme.warning, x, bottom - 6);
    }
    final first = series.frequency[validIndices.first];
    final last = series.frequency[validIndices.last];
    text(probeLabel(first, 'Hz'), Colors.white54, originX, bottom + 2);
    text(
      probeLabel(last, 'Hz'),
      Colors.white54,
      originX + plotW,
      bottom + 2,
      right: true,
    );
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
