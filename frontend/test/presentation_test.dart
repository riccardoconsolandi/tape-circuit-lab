import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/main.dart';

void main() {
  test('SVG uses vector paths and escapes untrusted notes', () {
    final svg = schematicSvg([
      {
        'id': 'R1',
        'a': 'out',
        'b': '0',
        'x': 100,
        'y': 80,
        'vertical': true,
        'value': 10,
      },
    ], '<script>&');
    expect(svg, contains('&lt;script&gt;&amp;'));
    expect(svg, contains('<path'));
    expect(svg, contains('rotate(90)'));
    expect(svg, isNot(contains('<image')));
  });
  test('display follows adaptive sample times and OP node order', () {
    final tr = <String, dynamic>{
      'mode': 'tran',
      'probe': 'out',
      'rows': [
        [0, 0],
        [.001, 2],
        [.002, 3],
        [.01, 5],
      ],
    };
    expect(
      Board([], null, null, '', tr, .25).readings()['out'],
      startsWith('3.0000 V @ 2.000 ms'),
    );
    final op = <String, dynamic>{
      'mode': 'op',
      'nodes': ['a', 'b'],
      'rows': [
        [9, 1, 2],
      ],
    };
    expect(Board([], null, null, '', op).readings()['b'], '2.0000 V');
  });
}
