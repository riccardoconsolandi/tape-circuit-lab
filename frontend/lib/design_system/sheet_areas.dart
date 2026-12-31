import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'dialog.dart';

/// Named rectangles that group part of a schematic. No electrical meaning.
const areaColours = {
  'blue': Color(0xff4f8cff),
  'green': Color(0xff4fc98f),
  'violet': Color(0xffa98bff),
  'pink': Color(0xffff7fb5),
  'amber': Color(0xffffb662),
  'red': Color(0xffff6464),
  'grey': Color(0xff9aa5b1),
};
const areaBorders = ['thin', 'thick', 'dashed'];

Rect areaRect(Map a) => Rect.fromLTWH(
  (a['x'] as num).toDouble(),
  (a['y'] as num).toDouble(),
  (a['width'] as num).toDouble(),
  (a['height'] as num).toDouble(),
);

/// The area around these part centres, with room for symbols and names.
Map<String, dynamic> areaAround(Iterable<Offset> centres) {
  final left = centres.map((c) => c.dx).reduce(math.min) - 80;
  final top = centres.map((c) => c.dy).reduce(math.min) - 80;
  return {
    'x': left.round(),
    'y': top.round(),
    'width': (centres.map((c) => c.dx).reduce(math.max) + 80 - left).round(),
    'height': (centres.map((c) => c.dy).reduce(math.max) + 60 - top).round(),
  };
}

/// The colour used by fewest areas, so that neighbours can be told apart.
String freshAreaColour(List areas) {
  int used(String key) => areas.where((a) => a['color'] == key).length;
  return areaColours.keys.reduce((a, b) => used(b) < used(a) ? b : a);
}

/// The area the pointer can take hold of: its index, and whether it is held by
/// the corner that resizes it. The inside stays free for parts and selections.
(int, bool)? areaAt(List areas, Offset at, [double textScale = 1]) {
  for (var i = areas.length - 1; i >= 0; i--) {
    final rect = areaRect(areas[i]);
    if ((at - rect.bottomRight).distance < 14) return (i, true);
    final title = Rect.fromLTWH(
      rect.left,
      rect.top,
      math.min(rect.width, 200),
      26 * textScale,
    );
    if (title.contains(at) ||
        rect.inflate(8).contains(at) && !rect.deflate(8).contains(at)) {
      return (i, false);
    }
  }
  return null;
}

void paintAreas(Canvas c, List areas, [double textScale = 1, int? picked]) {
  for (final (i, a) in areas.indexed) {
    final rect = areaRect(a);
    final colour = areaColours[a['color']] ?? areaColours['blue']!;
    final shape = RRect.fromRectAndRadius(rect, const Radius.circular(10));
    c.drawRRect(shape, Paint()..color = colour.withValues(alpha: .10));
    final pen = Paint()
      ..color = colour
      ..style = PaintingStyle.stroke
      ..strokeWidth = a['border'] == 'thin' ? 1.2 : 3;
    final outline = Path()..addRRect(shape);
    if (a['border'] == 'dashed') {
      for (final line in outline.computeMetrics()) {
        for (var at = 0.0; at < line.length; at += 18) {
          c.drawPath(line.extractPath(at, math.min(at + 11, line.length)), pen);
        }
      }
    } else {
      c.drawPath(outline, pen);
    }
    final name = TextPainter(
      text: TextSpan(
        text: '${a['name']}',
        style: TextStyle(
          color: colour,
          fontSize: 13 * textScale,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: math.max(0, rect.width - 16));
    name.paint(c, rect.topLeft + const Offset(8, 6));
    if (i == picked) {
      c.drawRRect(
        shape.inflate(4),
        Paint()
          ..color = colour.withValues(alpha: .5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      c.drawRect(
        Rect.fromCircle(center: rect.bottomRight, radius: 6),
        Paint()..color = colour,
      );
    }
  }
}

String areaColourName(AppLocalizations l, String key) => switch (key) {
  'green' => l.areaGreen,
  'violet' => l.areaViolet,
  'pink' => l.areaPink,
  'amber' => l.areaAmber,
  'red' => l.areaRed,
  'grey' => l.areaGrey,
  _ => l.areaBlue,
};

String areaBorderName(AppLocalizations l, String key) => switch (key) {
  'thin' => l.areaThin,
  'dashed' => l.areaDashed,
  _ => l.areaThick,
};

/// Name, colour and border of one area. Returns null when cancelled.
class AreaDialog extends StatefulWidget {
  final Map<String, dynamic> initial;
  final Set<String> taken;
  const AreaDialog({super.key, required this.initial, required this.taken});

  @override
  State<AreaDialog> createState() => _AreaDialogState();
}

class _AreaDialogState extends State<AreaDialog> {
  late final name = TextEditingController(
    text: '${widget.initial['name'] ?? ''}',
  );
  late String colour = '${widget.initial['color'] ?? 'blue'}';
  late String border = '${widget.initial['border'] ?? 'thick'}';

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  bool get valid {
    final text = name.text.trim();
    return text.isNotEmpty && !widget.taken.contains(text);
  }

  void accept() {
    if (!valid) return;
    Navigator.pop(context, {
      ...widget.initial,
      'name': name.text.trim(),
      'color': colour,
      'border': border,
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return TapeDialog(
      title: l.areaTitle,
      // The name field takes the keyboard, not the dialog.
      autofocus: false,
      size: TapeDialogSize.compact,
      onClose: () => Navigator.pop(context),
      onSubmit: accept,
      actions: [
        FilledButton(
          key: const ValueKey('area-save'),
          onPressed: valid ? accept : null,
          child: Text(l.areaSave),
        ),
      ],
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: TapeSpace.md,
          children: [
            TapeLabeled(
              label: l.areaName,
              child: TextField(
                key: const ValueKey('area-name'),
                controller: name,
                autofocus: true,
                maxLength: 48,
                decoration: const InputDecoration(counterText: ''),
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => accept(),
              ),
            ),
            TapeLabeled(
              label: '${l.areaColour} · ${areaColourName(l, colour)}',
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: TapeSize.control),
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final MapEntry(:key, :value) in areaColours.entries)
                      IconButton(
                        key: ValueKey('area-colour-$key'),
                        tooltip: areaColourName(l, key),
                        isSelected: colour == key,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                          width: 28,
                          height: 28,
                        ),
                        icon: CircleAvatar(radius: 9, backgroundColor: value),
                        selectedIcon: CircleAvatar(
                          radius: 11,
                          backgroundColor: value,
                          child: const Icon(
                            Icons.check,
                            size: 14,
                            color: Colors.black,
                          ),
                        ),
                        onPressed: () => setState(() => colour = key),
                      ),
                  ],
                ),
              ),
            ),
            TapeSelect<String>(
              label: l.areaBorder,
              value: border,
              items: [
                for (final key in areaBorders) (key, areaBorderName(l, key)),
              ],
              onChanged: (key) => setState(() => border = key!),
            ),
          ],
        ),
      ],
    );
  }
}
