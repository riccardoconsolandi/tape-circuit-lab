import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/scene.dart';

void main() {
  group('Wire3 jumper metadata', () {
    final board = <String, dynamic>{
      'kind': 'perfboard',
      'pitch_mm': 2.54,
      'holes': {
        'A1': [0, 0],
        'A2': [0, 1],
        'B1': [1, 0],
      },
      'placements': {},
      'jumpers': [
        ['A1', 'A2'],
        ['B1', 'A2'],
      ],
    };

    test('jumper wires expose fromHole, toHole and jumperKey', () {
      final scene = PreviewScene.fromBoard(board);
      final jumperWires = scene.wires.where((w) => w.fromHole != null).toList();
      expect(jumperWires, hasLength(2));

      final wire0 = jumperWires[0];
      final wire1 = jumperWires[1];

      // Endpoints match the declared jumper pairs.
      expect(wire0.fromHole, anyOf('A1', 'A2'));
      expect(wire0.toHole, anyOf('A1', 'A2'));
      expect(wire0.fromHole, isNot(wire0.toHole));

      expect(wire1.fromHole, anyOf('B1', 'A2'));
      expect(wire1.toHole, anyOf('B1', 'A2'));
      expect(wire1.fromHole, isNot(wire1.toHole));

      // jumperKey is deterministic for an unordered pair.
      expect(wire0.jumperKey, isNotNull);
      expect(wire1.jumperKey, isNotNull);
      expect(wire0.jumperKey, isNot(wire1.jumperKey));
    });

    test('swapping endpoints does not change jumperKey', () {
      final scene = PreviewScene.fromBoard(board);
      final jumperWires = scene.wires.where((w) => w.fromHole != null).toList();
      final wire = jumperWires.first;

      // Build a reversed board to verify key stability.
      final reversedBoard = <String, dynamic>{
        ...board,
        'jumpers': [
          [wire.toHole!, wire.fromHole!],
          board['jumpers'][1],
        ],
      };
      final reversedScene = PreviewScene.fromBoard(reversedBoard);
      final reversedWires = reversedScene.wires
          .where((w) => w.fromHole != null)
          .toList();

      // Find the wire for the same pair in the reversed scene.
      final reversedMatch = reversedWires.firstWhere(
        (w) =>
            (w.fromHole == wire.fromHole && w.toHole == wire.toHole) ||
            (w.fromHole == wire.toHole && w.toHole == wire.fromHole),
      );
      expect(reversedMatch.jumperKey, wire.jumperKey);
    });

    test('scene generation does not mutate the input board', () {
      final boardCopy = <String, dynamic>{
        'kind': 'perfboard',
        'pitch_mm': 2.54,
        'holes': {
          'A1': [0, 0],
          'A2': [0, 1],
          'B1': [1, 0],
        },
        'placements': {},
        'jumpers': [
          ['A1', 'A2'],
          ['B1', 'A2'],
        ],
      };
      final snapshot = boardCopy.toString();
      PreviewScene.fromBoard(boardCopy);
      expect(boardCopy.toString(), snapshot);
    });

    test('reordering jumpers keeps their endpoint identities', () {
      final before = PreviewScene.fromBoard(
        board,
      ).wires.where((w) => w.fromHole != null).map((w) => w.jumperKey).toSet();
      final changed = {
        ...board,
        'jumpers': [
          ['B1', 'A2'],
          ['A1', 'A2'],
        ],
      };
      final after = PreviewScene.fromBoard(
        changed,
      ).wires.where((w) => w.fromHole != null).map((w) => w.jumperKey).toSet();
      expect(after, before);
      expect(after, hasLength(2));
    });

    test('non-jumper component lead wires have null metadata', () {
      final fixture = <String, dynamic>{
        'kind': 'perfboard',
        'pitch_mm': 2.54,
        'holes': {
          'A1': [0, 0],
          'A2': [0, 1],
          'B1': [1, 0],
        },
        'placements': {
          'R1': {
            'pins': {'a': 'A1', 'b': 'B1'},
          },
        },
        'jumpers': [],
      };
      final scene = PreviewScene.fromBoard(fixture);
      expect(scene.wires, isNotEmpty);
      for (final wire in scene.wires) {
        expect(wire.fromHole, isNull);
        expect(wire.toHole, isNull);
        expect(wire.jumperKey, isNull);
      }
    });
  });
}
