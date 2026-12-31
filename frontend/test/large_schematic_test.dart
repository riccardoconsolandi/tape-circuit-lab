import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/main.dart';

/// Schematics of up to 1000 parts.
void main() {
  List<Map<String, dynamic>> ladder(int count) => [
    for (var i = 0; i < count; i++)
      {
        'id': i.isEven ? 'R${i ~/ 2 + 1}' : 'C${i ~/ 2 + 1}',
        'value': 1000,
        'a': i.isEven ? 'n${i ~/ 2}' : 'n${i ~/ 2 + 1}',
        'b': i.isEven ? 'n${i ~/ 2 + 1}' : '0',
        'x': 120 + 220 * (i ~/ 2 % 40),
        'y': 300 + 660 * (i ~/ 80) + (i.isEven ? 0 : 180),
        'vertical': i.isOdd,
      },
  ];

  test('500 parts get their wires in a reasonable time', () {
    final watch = Stopwatch()..start();
    final routes = schematicWires(ladder(500));
    expect(watch.elapsed, lessThan(const Duration(seconds: 10)));
    expect({for (final (net, _) in routes.wires) net}, hasLength(250));
  });

  test('1000 parts get their wires in a reasonable time', () {
    final watch = Stopwatch()..start();
    final routes = schematicWires(ladder(1000));
    expect(watch.elapsed, lessThan(const Duration(seconds: 20)));
    expect({for (final (net, _) in routes.wires) net}, hasLength(500));
  });

  test('a large schematic keeps its wires until the drag ends', () {
    for (final (count, waits) in [(100, false), (400, true)]) {
      final parts = ladder(count), before = schematicWires(parts);
      final moved = [
        {...parts.first, 'y': 120},
        ...parts.skip(1),
      ];
      expect(
        identical(schematicWires(moved, dragging: true), before),
        waits,
        reason: '$count parts',
      );
      expect(identical(schematicWires(moved), before), isFalse);
    }
  });
}
