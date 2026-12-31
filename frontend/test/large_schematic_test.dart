import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/design_system/schematic_wires.dart';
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

  List<Map<String, dynamic>> irregularLadder() {
    final parts = ladder(1000);
    // Break the shared grid lines and keep the long nets between rows.
    for (final (i, part) in parts.indexed) {
      part['x'] += (i * 73 % 91) - 45;
      part['y'] += (i * 51 % 109) - 54;
    }
    return parts;
  }

  void expectConnectedPins(
    List<Map<String, dynamic>> parts,
    WireRoutes routes,
  ) {
    final pieces = <String, List<(Offset, Offset)>>{};
    for (final (net, points) in routes.wires) {
      final segments = pieces.putIfAbsent(net, () => []);
      for (var i = 1; i < points.length; i++) {
        segments.add((points[i - 1], points[i]));
      }
    }
    for (final part in parts) {
      for (final key in pins(part)) {
        final net = part[key];
        if (net == '0' || net == 'n0') continue;
        final p = pin(part, key);
        expect(
          pieces[net]?.any((segment) {
            final (a, b) = segment;
            return (a.dx == p.dx &&
                    b.dx == p.dx &&
                    (p.dy - a.dy) * (p.dy - b.dy) <= 0) ||
                (a.dy == p.dy &&
                    b.dy == p.dy &&
                    (p.dx - a.dx) * (p.dx - b.dx) <= 0);
          }),
          isTrue,
          reason: '${part['id']}.$key on $net',
        );
      }
    }
  }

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

  test('an irregular 1000-part schematic reroutes a moved part', () {
    final parts = irregularLadder();
    var before = schematicWires(parts);
    for (final (axis, position) in [('y', 120), ('x', 147)]) {
      parts.first[axis] = position;
      expect(schematicWires(parts, dragging: true), same(before));
      final watch = Stopwatch()..start();
      final after = schematicWires(parts);
      watch.stop();
      expect(watch.elapsed, lessThan(const Duration(milliseconds: 750)));
      expect(after, isNot(same(before)));
      expectConnectedPins(parts, after);
      before = after;
    }
  });

  test('a new connection reaches the added pin on a large schematic', () {
    final parts = irregularLadder();
    final before = schematicWires(parts);
    parts.first['a'] = 'n40';
    final watch = Stopwatch()..start();
    final after = schematicWires(parts);
    watch.stop();
    expect(watch.elapsed, lessThan(const Duration(milliseconds: 750)));
    expect(after.wires, hasLength(before.wires.length + 1));
    expectConnectedPins(parts, after);
  });
}
