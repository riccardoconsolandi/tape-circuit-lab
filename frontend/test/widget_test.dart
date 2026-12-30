import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/design_system/pin_names.dart';
import 'package:tape_circuit_lab/main.dart';

void main() {
  test('terminal rotation', () {
    final p = {'x': 120, 'y': 100, 'vertical': false};
    expect(pin(p, 'a'), const Offset(80, 100));
    p['vertical'] = true;
    expect(pin(p, 'a'), const Offset(120, 60));
  });

  test(
    'third terminal follows all four orientations without renaming nets',
    () {
      final p = <String, dynamic>{
        'x': 120,
        'y': 100,
        'a': 'in',
        'b': 'base',
        'c': 'out',
      };
      for (final (i, expected) in [
        const Offset(120, 140),
        const Offset(80, 100),
        const Offset(120, 60),
        const Offset(160, 100),
      ].indexed) {
        p['vertical'] = i.isOdd;
        p['reversed'] = i >= 2;
        expect(pin(p, 'c'), expected);
        expect(pins(p).map((k) => p[k]), ['in', 'base', 'out']);
      }
    },
  );
  test(
    'DIP8, 3PDT and nine-pin tube retain each terminal through rotations and SVG',
    () {
      for (final (kind, model, count) in [
        ('A', 'dual-opamp', 8),
        ('S', '3pdt', 9),
        ('H', 'dual-triode', 9),
        ('F', 'transformer', 4),
      ]) {
        final p = <String, dynamic>{
          'id': '${kind}1',
          'model': model,
          'value': 1,
          'x': 200,
          'y': 200,
          'vertical': false,
          for (final key in terminalKeys.take(count)) key: 'n$key',
        };
        final original = pins(p).map((key) => p[key]).toList();
        final offsets = pins(p).map((key) => pin(p, key) - center(p)).toList();
        expect(offsets.toSet(), hasLength(count));
        p['vertical'] = true;
        expect(
          pins(p).map((key) => pin(p, key) - center(p)).toList(),
          offsets.map((o) => Offset(-o.dy, o.dx)).toList(),
        );
        p['reversed'] = true;
        expect(pins(p).map((key) => p[key]).toList(), original);
        final export = schematicSvg([p], '');
        for (final name in terminalLabels(p)) {
          expect(export, contains(name));
        }
      }
    },
  );
  testWidgets('render component library and overlapping Bode traces', (
    tester,
  ) async {
    final parts = [
      for (final (i, kind) in components.keys.indexed)
        <String, dynamic>{
          'id': '${kind}1',
          'a': 'in',
          'b': '0',
          if ('QJMPTUX'.contains(kind)) 'c': 'out',
          if ('AHF'.contains(kind))
            for (final k
                in terminalKeys
                    .skip(2)
                    .take(
                      kind == 'A'
                          ? 6
                          : kind == 'H'
                          ? 7
                          : 2,
                    ))
              k: 'n$k',
          if (kind == 'A') 'model': 'dual-opamp',
          if (kind == 'H') 'model': 'dual-triode',
          if (kind == 'F') 'model': 'transformer',
          if (kind == 'S') 'model': 'spst',
          if (kind == 'K') 'model': 'ts',
          'x': 100 + i % 4 * 180,
          'y': 50 + i ~/ 4 * 100,
          'value': 1,
          'vertical': false,
        },
    ];
    final data = <String, dynamic>{
      'mode': 'ac',
      'probe': 'out',
      'rows': [
        [1.0, 1.0, 0.0],
        [100.0, 0.75, -40.0],
      ],
    };
    await tester.pumpWidget(
      Column(
        children: [
          CustomPaint(
            size: const Size(800, 390),
            painter: Board(parts, 'Q1', 'in', 'Equation'),
          ),
          CustomPaint(
            size: const Size(800, 210),
            painter: Plot(data, data, 100),
          ),
        ],
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
