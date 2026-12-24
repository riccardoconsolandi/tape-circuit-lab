import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'tokens.dart';

/// The name of the program as it is written in its windows.
const brandName = 'TapeCircuitLab';

/// The mark and the name on one line. [size] is the font size of the name;
/// everything else follows it.
class TapeBrand extends StatelessWidget {
  const TapeBrand({super.key, this.size = 17});

  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = TapeTokens.of(context);
    TextSpan word(String text, FontWeight weight, Color color) => TextSpan(
      text: text,
      style: TextStyle(fontWeight: weight, color: color),
    );
    return Semantics(
      label: brandName,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomPaint(
            size: Size(size * 1.8, size * 1.2),
            painter: BrandMark(line: tokens.text, accent: tokens.accent),
          ),
          SizedBox(width: size * .45),
          Text.rich(
            TextSpan(
              children: [
                word('Tape', FontWeight.w700, tokens.text),
                word('Circuit', FontWeight.w400, tokens.text),
                word('Lab', FontWeight.w700, tokens.accent),
              ],
            ),
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontFamily: TapeTokens.family,
              fontSize: size,
              height: 1.2,
              letterSpacing: -.02 * size,
            ),
          ),
        ],
      ),
    );
  }
}

/// A tape reel; the tape leaves it as a circuit trace that ends in a pad.
class BrandMark extends CustomPainter {
  const BrandMark({required this.line, required this.accent});

  final Color line, accent;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 36 x 24 grid.
    canvas.save();
    canvas.scale(size.width / 36, size.height / 24);
    const centre = Offset(11.5, 11.5);
    Paint stroke(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    canvas.drawCircle(centre, 9.6, stroke(line));
    for (var i = 0; i < 3; i++) {
      final angle = -math.pi / 2 + i * 2 * math.pi / 3;
      canvas.drawCircle(
        centre + Offset(math.cos(angle), math.sin(angle)) * 4.6,
        2.1,
        Paint()..color = line,
      );
    }
    canvas.drawPath(
      Path()
        ..moveTo(11.5, 21.1)
        ..lineTo(22.5, 21.1)
        ..lineTo(29.2, 14.4)
        ..lineTo(29.2, 9.2),
      stroke(accent),
    );
    canvas.drawCircle(const Offset(29.2, 6), 3.2, stroke(accent));
    canvas.restore();
  }

  @override
  bool shouldRepaint(BrandMark old) => line != old.line || accent != old.accent;
}

/// The icon of the program on a square of [size]: the mark on a dark tile with
/// the margins macOS expects. Small sizes use more of the square.
void paintAppIcon(Canvas canvas, double size) {
  const tokens = TapeTokens.dark;
  final inset = size * (size <= 32 ? .03 : 100 / 1024);
  final tile = Rect.fromLTRB(inset, inset, size - inset, size - inset);
  final shape = RRect.fromRectAndRadius(
    tile,
    Radius.circular(tile.width * .225),
  );
  if (size > 32) {
    canvas.drawRRect(
      shape.shift(Offset(0, size * .01)),
      Paint()
        ..color = const Color(0x4d000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, size * .012),
    );
  }
  canvas.drawRRect(
    shape,
    Paint()
      ..isAntiAlias = true
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xff2b3541), Color(0xff11151b)],
      ).createShader(tile),
  );
  final width = tile.width * (size <= 32 ? .84 : .7);
  final height = width * 24 / 36;
  canvas.save();
  // The drawing fills 1 to 33.5 of its 36 columns: centre what is visible.
  canvas.translate(
    tile.center.dx - width * 17.2 / 36,
    tile.center.dy - height * 11.6 / 24,
  );
  BrandMark(
    line: tokens.text,
    accent: tokens.accent,
  ).paint(canvas, Size(width, height));
  canvas.restore();
}
