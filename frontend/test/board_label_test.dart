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

  testWidgets('crowded part names leave the grid headings aligned', (
    tester,
  ) async {
    final geo = BoardGeometry({
      'kind': 'stripboard',
      'holes': {
        'A1': [0, 0],
        'B1': [1, 0],
        'A12': [0, 1],
        'B12': [1, 1],
      },
      'placements': {
        for (var i = 1; i <= 8; i++)
          'R$i': {
            'package': 'axial',
            'pins': {'a': 'B1', 'b': 'B12'},
          },
      },
    }, false);
    final canvas = TestRecordingCanvas();
    PhysicalPainter(
      geo,
      {},
      {
        'axial': {
          'body_mm': [8, 2],
        },
      },
      null,
      {},
      false,
      null,
    ).paint(canvas, geo.size);
    final boxes = [
      for (final record in canvas.invocations)
        if (record.invocation.memberName == #drawRRect &&
            (record.invocation.positionalArguments[1] as Paint).color
                    .toARGB32() ==
                0xe5101722)
          (record.invocation.positionalArguments[0] as RRect).outerRect,
    ];
    expect(boxes, hasLength(12)); // Four headings and all eight names.
    expect(boxes.take(4).map((box) => box.center), const [
      Offset(48, 24),
      Offset(25, 48),
      Offset(72, 24),
      Offset(25, 72),
    ]);
    expect(boxes[4].center, const Offset(72, 60));
    for (var i = 0; i < boxes.length; i++) {
      expect(
        boxes.take(i).any(boxes[i].overlaps),
        isFalse,
        reason: 'Caption $i',
      );
    }
  });
}
