import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/physical_editor/render.dart';

void main() {
  const board = Size(500, 600), text = Size(160, 14);
  final area = Offset.zero & board;

  test('a long name near an edge stays on the board', () {
    for (final at in const [
      Offset(30, 5),
      Offset(480, 5),
      Offset(30, 598),
      Offset(480, 598),
    ]) {
      final box = labelOrigin(text, at, within: board)! & text;
      expect(area.contains(box.topLeft), isTrue, reason: '$at');
      expect(area.contains(box.bottomRight), isTrue, reason: '$at');
    }
  });

  test('a name with room around it stays centred', () {
    final box =
        labelOrigin(text, const Offset(250, 300), within: board)! & text;
    expect(box.center, const Offset(250, 300));
  });

  test('labels avoid a nearby body and stay hidden when there is no room', () {
    final body = Rect.fromCenter(
      center: const Offset(80, 80),
      width: 100,
      height: 36,
    );
    final size = const Size(60, 14);
    final at = labelOrigin(size, body.center, taken: [body], within: board)!;
    expect((at & size).overlaps(body), isFalse);
    expect(
      labelOrigin(size, body.center, taken: [area], within: board),
      isNull,
    );
  });

  test('names in one corner do not cover each other', () {
    final taken = <Rect>[];
    for (var i = 0; i < 3; i++) {
      final box =
          labelOrigin(text, const Offset(20, 5), taken: taken, within: board)! &
          text;
      expect(taken.any(box.overlaps), isFalse);
      expect(area.contains(box.topLeft), isTrue);
      taken.add(box.inflate(2));
    }
  });
}
