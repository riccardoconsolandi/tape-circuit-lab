import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import '../design_system/themes.dart';
import '../l10n/app_localizations.dart';
import '../l10n/app_localizations_en.dart';
import 'axis_ticks.dart';

class ProbeTimeSeries {
  final List<String> nodes;
  final List<double> time;
  final List<List<double>> voltages;

  const ProbeTimeSeries({
    required this.nodes,
    required this.time,
    required this.voltages,
  });

  static ProbeTimeSeries fromResult(Map<String, dynamic> result) {
    if (result['mode'] != 'tran') {
      throw const FormatException('Not tran');
    }
    final probes = result['probes'];
    if (probes is! List || probes.isEmpty) {
      throw const FormatException('No probes');
    }
    for (final p in probes) {
      if (p is! String) {
        throw const FormatException('Probe not string');
      }
    }
    final rows = result['rows'];
    if (rows is! List || rows.isEmpty) {
      throw const FormatException('No rows');
    }
    final expectedLen = 1 + probes.length;
    final t = <double>[];
    final v = List.generate(probes.length, (_) => <double>[]);
    for (final row in rows) {
      if (row is! List || row.length != expectedLen) {
        throw const FormatException('Bad row length');
      }
      final timeVal = row[0];
      if (timeVal is! num || !timeVal.isFinite) {
        throw const FormatException('Bad time');
      }
      t.add(timeVal.toDouble());
      for (var i = 0; i < probes.length; i++) {
        final val = row[i + 1];
        if (val is! num || !val.isFinite) {
          throw const FormatException('Bad voltage');
        }
        v[i].add(val.toDouble());
      }
    }
    return ProbeTimeSeries(nodes: probes.cast<String>(), time: t, voltages: v);
  }
}

class _ProbeTimePainter extends CustomPainter {
  final ProbeTimeSeries series;

  _ProbeTimePainter(this.series);

  @override
  void paint(Canvas canvas, Size size) {
    const top = 6.0, bottom = 14.0, right = 18.0;
    final plotH = size.height - top - bottom;
    final t = series.time;
    final v = series.voltages;
    final n = t.length;
    if (n < 1 || plotH <= 0) return;

    final tMin = t.first, tMax = t.last;
    final tRange = tMax > tMin ? tMax - tMin : 1.0;

    double vMin = double.infinity, vMax = -double.infinity;
    for (final trace in v) {
      for (final val in trace) {
        if (val < vMin) vMin = val;
        if (val > vMax) vMax = val;
      }
    }
    if (vMax - vMin < 1e-12) {
      vMin -= 1.0;
      vMax += 1.0;
    }
    final values = enclosingTicks(vMin, vMax, (plotH / 24).floor().clamp(2, 6));
    vMin = values.first;
    vMax = values.last;

    TextPainter label(String value) => TextPainter(
      text: TextSpan(
        text: value,
        style: const TextStyle(color: Colors.white70, fontSize: 9),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final labels = [for (final at in values) label(probeLabel(at, 'V'))];
    final left = labels.map((p) => p.width).fold(0.0, math.max) + 6;
    final plotW = size.width - left - right;
    if (plotW <= 0) return;

    double tx(double time) => left + (time - tMin) / tRange * plotW;
    double ty(double val) => top + (vMax - val) / (vMax - vMin) * plotH;

    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.1)
      ..strokeWidth = 0.5;
    for (var i = 0; i < values.length; i++) {
      final y = ty(values[i]);
      canvas.drawLine(Offset(left, y), Offset(left + plotW, y), gridPaint);
      labels[i].paint(
        canvas,
        Offset(left - 3 - labels[i].width, y - labels[i].height / 2),
      );
    }
    var free = 0.0;
    for (final ms in niceTicks(
      tMin * 1000,
      (tMin + tRange) * 1000,
      (plotW / 56).floor().clamp(1, 8),
    )) {
      final x = tx(ms / 1000);
      canvas.drawLine(Offset(x, top), Offset(x, top + plotH), gridPaint);
      final text = label(probeLabel(ms, 'ms'));
      final at = (x - text.width / 2).clamp(
        0.0,
        size.width - right - text.width,
      );
      if (at >= free) {
        text.paint(canvas, Offset(at, top + plotH + 2));
        free = at + text.width + 4;
      }
    }

    // Traces
    final traceColors = [TapeTheme.accent, TapeTheme.warning];
    for (int i = 0; i < v.length; i++) {
      final paint = Paint()
        ..color = traceColors[i % traceColors.length]
        ..strokeWidth = 1.3
        ..style = PaintingStyle.stroke;
      final path = Path();
      for (int j = 0; j < n; j++) {
        final x = tx(t[j]);
        final y = ty(v[i][j]);
        if (j == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_ProbeTimePainter old) => old.series != series;
}

class ProbeTimePlot extends StatelessWidget {
  final Map<String, dynamic>? result;

  const ProbeTimePlot({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    ProbeTimeSeries? series;
    try {
      if (result != null) {
        series = ProbeTimeSeries.fromResult(result!);
      }
    } on FormatException {
      series = null;
    }

    if (series == null) {
      final l =
          Localizations.of<AppLocalizations>(context, AppLocalizations) ??
          AppLocalizationsEn();
      return Center(child: Text(l.probeNoData));
    }

    final nodes = series.nodes;
    final colors = [TapeTheme.accent, TapeTheme.warning];

    String subtitle;
    final options = result?['options'];
    final revision = result?['revision'];
    if (options is Map) {
      final waveform = options['waveform'] ?? 'unknown';
      final frequency = (options['frequency'] as num?)?.toDouble() ?? 0.0;
      final amplitude = options['amplitude'];
      final level = amplitude is num
          ? ' · ${probeLabel(amplitude.toDouble(), 'V')}'
          : '';
      subtitle =
          '$waveform ${probeLabel(frequency, 'Hz')}$level · rev $revision';
    } else {
      subtitle = 'stimulus unknown · rev $revision';
    }

    return Column(
      children: [
        Row(
          children: [
            for (int i = 0; i < nodes.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Flexible(
                child: Text(
                  nodes[i],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors[i % colors.length],
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ],
        ),
        Text(
          subtitle,
          style: const TextStyle(fontSize: 10),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Expanded(
          child: CustomPaint(
            key: const ValueKey('probe-time-plot'),
            painter: _ProbeTimePainter(series),
            child: const SizedBox.expand(),
          ),
        ),
      ],
    );
  }
}

/// Axis label with one decimal at most: k and M prefixes, for volts also m, µ
/// and n so that a small signal never reads as zero, never "-0".
String probeLabel(double value, String unit) {
  var prefix = '';
  if (unit == 'V' && value != 0 && value.abs() < .9995) {
    for (final (scale, letter) in const [(1e3, 'm'), (1e6, 'µ'), (1e9, 'n')]) {
      prefix = letter;
      if ((value * scale).abs() >= .95) {
        value *= scale;
        break;
      }
      if (letter == 'n') {
        value = 0;
        prefix = '';
      }
    }
  } else if (value.abs() >= 1e6) {
    value /= 1e6;
    prefix = 'M';
  } else if (value.abs() >= 1e3) {
    value /= 1e3;
    prefix = 'k';
  }
  var text = value.toStringAsFixed(1);
  if (text.endsWith('.0')) text = text.substring(0, text.length - 2);
  if (text == '-0') text = '0';
  return unit == '°' ? '$text°' : '$text $prefix$unit';
}
