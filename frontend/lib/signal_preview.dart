import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'design_system/dialog.dart';
import 'design_system/si.dart';
import 'l10n/app_localizations.dart';

/// Samples of a WAV file, only for drawing the source. The simulation reads the
/// file on its own.
class WavPreview {
  final int rate, channels;
  final Float64List samples;
  const WavPreview(this.rate, this.channels, this.samples);

  int get frames => samples.length ~/ channels;

  /// Null when the file is not a WAV this preview can read.
  static WavPreview? read(String base64) {
    final Uint8List bytes;
    try {
      bytes = base64Decode(base64);
    } on FormatException {
      return null;
    }
    final data = ByteData.sublistView(bytes);
    String tag(int at) => String.fromCharCodes(bytes, at, at + 4);
    if (bytes.length < 44 || tag(0) != 'RIFF' || tag(8) != 'WAVE') return null;
    int? format, channels, rate, bits;
    for (var at = 12; at + 8 <= bytes.length;) {
      final size = data.getUint32(at + 4, Endian.little), body = at + 8;
      if (tag(at) == 'fmt ' && body + 16 <= bytes.length) {
        format = data.getUint16(body, Endian.little);
        channels = data.getUint16(body + 2, Endian.little);
        rate = data.getUint32(body + 4, Endian.little);
        bits = data.getUint16(body + 14, Endian.little);
        // The extensible header holds the real format in its sub-format field.
        if (format == 0xfffe && size >= 26 && body + 26 <= bytes.length) {
          format = data.getUint16(body + 24, Endian.little);
        }
      } else if (tag(at) == 'data' && bits != null) {
        final width = bits ~/ 8;
        final double Function(int)? sample = switch ((format, bits)) {
          (1, 16) => (i) => data.getInt16(i, Endian.little) / 32768,
          (1, 24) =>
            (i) =>
                (data.getUint16(i, Endian.little) | data.getInt8(i + 2) << 16) /
                8388608,
          (1, 32) => (i) => data.getInt32(i, Endian.little) / 2147483648,
          (3, 32) => (i) => data.getFloat32(i, Endian.little),
          (3, 64) => (i) => data.getFloat64(i, Endian.little),
          _ => null,
        };
        if (sample == null || rate! <= 0 || channels! < 1 || channels > 2) {
          return null;
        }
        final end = math.min(body + size, bytes.length);
        final count = (end - body) ~/ (width * channels) * channels;
        return count == 0
            ? null
            : WavPreview(
                rate,
                channels,
                Float64List.fromList([
                  for (var i = 0; i < count; i++) sample(body + i * width),
                ]),
              );
      }
      at = body + size + (size.isOdd ? 1 : 0);
    }
    return null;
  }

  /// The section and channel sent to the circuit; null outside the file.
  List<double>? section(int start, int length, String channel) {
    if (start < 0 || start >= frames || channel == 'right' && channels < 2) {
      return null;
    }
    final end = math.min(start + length, frames);
    return [
      for (var i = start; i < end; i++)
        channels == 1
            ? samples[i]
            : switch (channel) {
                'left' => samples[2 * i],
                'right' => samples[2 * i + 1],
                _ => (samples[2 * i] + samples[2 * i + 1]) / 2,
              },
    ];
  }
}

/// What the settings alone say about the source: a curve and its figures.
/// It knows nothing about the circuit.
class SourcePreview {
  /// Voltage at evenly spaced instants from 0 to [span] seconds.
  final List<double> volts;
  final double span;
  final List<(String, String)> figures;
  const SourcePreview(this.volts, this.span, this.figures);

  static String _v(num value) =>
      siValue(value, 'V', digits: 4).replaceFirst('-', '\u2212');

  static SourcePreview sine(
    AppLocalizations l, {
    required double frequency,
    required double amplitude,
    required double offset,
    required int warmup,
  }) {
    final rms = amplitude / math.sqrt2;
    return SourcePreview(
      [
        for (var i = 0; i <= 300; i++)
          offset + amplitude * math.sin(2 * math.pi * 3 * i / 300),
      ],
      3 / frequency,
      [
        (l.labQRange, '${_v(offset - amplitude)} / ${_v(offset + amplitude)}'),
        (l.labQPp, _v(2 * amplitude)),
        (l.labQRms, _v(rms)),
        if (offset != 0)
          (l.labQRmsTotal, _v(math.sqrt(rms * rms + offset * offset))),
        (l.labQPeriod, siValue(1 / frequency, 's', digits: 4)),
        // The analysis measures 16 periods after the settling cycles.
        (l.labQTime, siValue((warmup + 16) / frequency, 's', digits: 4)),
        (l.labQResolution, siValue(frequency / 16, 'Hz', digits: 4)),
      ],
    );
  }

  static SourcePreview tones(
    AppLocalizations l, {
    required int first,
    required int second,
    required double amplitude,
    required double offset,
  }) {
    // Two sines with the same peak repeat at their common divisor.
    final spacing = first.gcd(second);
    // Enough of the envelope to recognize the beat, never an aliased comb.
    final span = math.min(1 / spacing, 40 / second);
    final volts = [
      for (var i = 0; i <= 1200; i++)
        offset +
            amplitude *
                (math.sin(2 * math.pi * first * span * i / 1200) +
                    math.sin(2 * math.pi * second * span * i / 1200)),
    ];
    return SourcePreview(volts, span, [
      (l.labQRms, _v(amplitude)),
      if (offset != 0)
        (
          l.labQRmsTotal,
          _v(math.sqrt(amplitude * amplitude + offset * offset)),
        ),
      (l.labQBeat, siValue(1 / spacing, 's', digits: 4)),
      (l.labQResolution, siValue(spacing / 16, 'Hz', digits: 4)),
    ]);
  }

  /// [section] holds samples within ±1; one is the full scale in volts.
  static SourcePreview file(
    AppLocalizations l, {
    required List<double> section,
    required int rate,
    required double amplitude,
    required double offset,
  }) {
    final volts = [for (final s in section) offset + amplitude * s];
    final mean = volts.reduce((a, b) => a + b) / volts.length;
    final square =
        volts.fold(0.0, (sum, v) => sum + (v - mean) * (v - mean)) /
        volts.length;
    return SourcePreview(volts, volts.length / rate, [
      (
        l.labQRange,
        '${_v(volts.reduce(math.min))} / ${_v(volts.reduce(math.max))}',
      ),
      (l.labQRms, _v(math.sqrt(square))),
      (l.labQDc, _v(mean)),
      (l.labQDuration, siValue(volts.length / rate, 's', digits: 4)),
      (l.labQRate, siValue(rate, 'Hz')),
    ]);
  }
}

/// Curve and figures that come before any simulation.
class SourcePreviewPanel extends StatelessWidget {
  final SourcePreview? preview;

  /// Where the preview comes from, or why there is none.
  final String note;
  const SourcePreviewPanel({
    required this.preview,
    required this.note,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = TapeTokens.of(context);
    final shown = preview;
    return TapeSection(
      title: l.labPreviewTitle,
      description: note,
      child: shown == null
          ? const SizedBox.shrink()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  label: l.labPreviewTitle,
                  image: true,
                  child: SizedBox(
                    height: 112,
                    child: CustomPaint(painter: _Curve(shown, t)),
                  ),
                ),
                const SizedBox(height: TapeSpace.sm),
                for (final (name, value) in shown.figures)
                  TapeFigure(name, value),
              ],
            ),
    );
  }
}

class _Curve extends CustomPainter {
  final SourcePreview preview;
  final TapeTokens t;
  const _Curve(this.preview, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    const bottom = 18.0;
    final area = Offset.zero & Size(size.width, size.height - bottom);
    canvas.drawRRect(
      RRect.fromRectAndRadius(area, const Radius.circular(TapeSpace.xs)),
      Paint()..color = t.field,
    );
    final volts = preview.volts;
    var low = volts.reduce(math.min), high = volts.reduce(math.max);
    // Zero stays in view, so an offset is visible as such.
    low = math.min(low, 0);
    high = math.max(high, 0);
    final range = high == low ? 1.0 : high - low;
    double y(double v) =>
        area.bottom - 8 - (v - low) / range * (area.height - 16);
    canvas.drawLine(
      Offset(0, y(0)),
      Offset(size.width, y(0)),
      Paint()..color = t.border,
    );
    final path = Path();
    final columns = size.width.floor();
    if (volts.length > 2 * columns) {
      // One vertical stroke per column keeps every peak of a long file.
      for (var x = 0; x < columns; x++) {
        final from = x * volts.length ~/ columns;
        final to = math.max(from + 1, (x + 1) * volts.length ~/ columns);
        var a = volts[from], b = a;
        for (var i = from; i < to; i++) {
          a = math.min(a, volts[i]);
          b = math.max(b, volts[i]);
        }
        path
          ..moveTo(x + .5, y(a))
          ..lineTo(x + .5, y(b) - .5);
      }
    } else {
      for (final (i, v) in volts.indexed) {
        final x = size.width * i / math.max(1, volts.length - 1);
        i == 0 ? path.moveTo(x, y(v)) : path.lineTo(x, y(v));
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = t.secondary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25,
    );
    void text(String s, Offset Function(Size) at) {
      final painter = TextPainter(
        text: TextSpan(text: s, style: t.description.copyWith(fontSize: 11)),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(canvas, at(painter.size));
    }

    text('0', (_) => Offset(0, area.bottom + 2));
    text(
      siValue(preview.span, 's', digits: 3),
      (s) => Offset(size.width - s.width, area.bottom + 2),
    );
  }

  @override
  bool shouldRepaint(_Curve old) => old.preview != preview || old.t != t;
}
