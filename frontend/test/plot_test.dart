import 'dart:convert';
import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/main.dart';
import 'package:tape_circuit_lab/interactive_lab/axis_ticks.dart';

void main() {
  test('zero and constant nonzero series get distinct, round readings', () {
    final (low, high) = readableAxisRange(0, 0, zeroSpan: 2);
    expect(niceTicks(low, high, 4), [-1, -.5, 0, .5, 1]);
    expect(
      niceTicks(low, high, 4).map((v) => axisNumber(v, high - low)).toSet(),
      hasLength(5),
    );
    final (smallLow, smallHigh) = readableAxisRange(1e-9, 1e-9);
    expect(smallLow, lessThan(1e-9));
    expect(smallHigh, greaterThan(1e-9));
  });

  test(
    'Display compression preserves both peaks, endpoints and cursor source',
    () {
      final rows = List.generate(
        250000,
        (i) => [
          i.toDouble(),
          i == 145
              ? 10.0
              : i == 146
              ? -9.0
              : 0.0,
        ],
      );
      final snapshot = rows.map((r) => r.toList()).toList();
      final display = plotEnvelope(rows, 1, (r) => r[0] / 250);
      expect(display.length, lessThanOrEqualTo(4000));
      expect(display.take(4), [rows.first, rows[145], rows[146], rows[249]]);
      expect(display.last, rows.last);
      expect(rows, snapshot);
    },
  );
  test(
    'Extrema retain acquisition order for uneven sample times and separate channels',
    () {
      final rows = [
        [0.0, 1.0, 1.0],
        [.001, -1.0, 2.0],
        [.002, 4.0, 7.0],
        [.5, 2.0, -6.0],
        [.7, 1.0, 2.0],
        [3.1, 2.0, 2.0],
      ];
      expect(plotEnvelope(rows, 1, (r) => r[0]), [
        rows.first,
        rows[1],
        rows[2],
        rows[4],
        rows.last,
      ]);
      expect(plotEnvelope(rows, 2, (r) => r[0]), [
        rows.first,
        rows[2],
        rows[3],
        rows[4],
        rows.last,
      ]);
    },
  );
  testWidgets(
    'FFT includes DC, extreme bins and pinned reference across resizes',
    (tester) async {
      final data = <String, dynamic>{
        'mode': 'fft',
        'probe': 'out',
        'revision': 10,
        'rows': List.generate(4097, (i) => [62.5 * i, i == 16 ? 1.0 : 0.0]),
      };
      for (final width in [650.0, 420.0]) {
        await tester.pumpWidget(
          Center(
            child: CustomPaint(
              size: Size(width, 210),
              painter: Plot(data, {...data, 'revision': 9}, width - 20),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
      }
    },
  );
  test('Symbols stay vector-based across all three-pin devices', () {
    final parts = [
      for (final k in 'QJMPTUX'.split(''))
        {
          'id': '${k}1',
          'a': 'a',
          'b': 'b',
          'c': 'c',
          'x': 120,
          'y': 120,
          'vertical': false,
          'value': 1.0,
        },
    ];
    final svg = schematicSvg(parts, '');
    expect(svg, contains('M0 -40 0 -13 -8 -5'));
    expect(svg, contains('M-20 -30 24 0 -20 30 -20 -30'));
    expect(svg, isNot(contains('NaN')));
  });

  test('Voltage tags hide no part name, symbol or other tag', () {
    Map<String, dynamic> part(
      String id,
      Map<String, String> nets,
      int x,
      int y,
    ) => {
      'id': id,
      ...nets,
      'x': x,
      'y': y,
      'vertical': true,
      'value': 1000.0,
      'model': '',
    };
    final board = Board(
      [
        part('Q1', {'a': 'out', 'b': 'base', 'c': 'emit'}, 400, 300),
        part('R3', {'a': 'rail', 'b': 'out'}, 400, 180),
        part('R4', {'a': 'emit', 'b': '0'}, 400, 420),
        part('R2', {'a': 'base', 'b': '0'}, 260, 360),
      ],
      null,
      null,
      '',
      {
        'mode': 'op',
        'nodes': ['base', 'emit', 'out', 'rail'],
        'rows': [
          [0, 1.526633, .8660532, 4.959369, 9.0],
        ],
      },
    );
    final tags = board.readingTags();
    expect(tags.map((t) => t.$1.split(' ').first), [
      'base',
      'emit',
      'out',
      'rail',
    ]);
    for (final (i, a) in tags.indexed) {
      for (final b in tags.skip(i + 1)) {
        expect(a.$2.overlaps(b.$2), isFalse, reason: '${a.$1} / ${b.$1}');
      }
      for (final p in board.parts) {
        final body = Rect.fromCenter(center: center(p), width: 44, height: 44);
        expect(a.$2.overlaps(body), isFalse, reason: '${a.$1} / ${p['id']}');
      }
    }
  });
  test('Voltage tags stay clear in the teaching circuits', () {
    for (final (name, nodes) in [
      ('bjt', ['base', 'emit', 'out', 'rail', 'vin']),
      ('fuzz', ['base', 'emit', 'out', 'rail', 'vin']),
      ('rc', ['out', 'vin']),
    ]) {
      final project = jsonDecode(
        File('../examples/teaching/$name.json').readAsStringSync(),
      );
      final board = Board(project['parts'], null, null, '', {
        'mode': 'op',
        'nodes': nodes,
        'rows': [
          [0, for (final _ in nodes) 1.526633],
        ],
      });
      final tags = board.readingTags();
      expect(tags, hasLength(nodes.length), reason: name);
      for (final (text, spot) in tags) {
        for (final p in board.parts) {
          final body = Rect.fromCenter(
            center: center(p),
            width: 44,
            height: 44,
          );
          expect(
            spot.overlaps(body),
            isFalse,
            reason: '$name $text ${p['id']}',
          );
        }
      }
    }
  });
  test('Axis numbers are readable near zero and at high values', () {
    expect(axisNumber(1.776e-15, 4), '0');
    expect(axisNumber(-2.397e-7, 1.3), '0');
    expect(axisNumber(.6626, 1.3), '0.6626');
    expect(axisNumber(1e6, 0), '1 M');
    expect(axisNumber(31622.8, 0), '31.62 k');
    expect(axisNumber(9999.999999999998, 0), '10 k');
    expect(axisNumber(2e-6, 4e-6), '2 µ');
    // Three ticks 5 µV apart around 4.62 V must not read the same.
    final ticks = {
      for (final v in [4.619995, 4.62, 4.620005]) axisNumber(v, 1e-5),
    };
    expect(ticks, hasLength(3));
  });
  test('The project note sits above every teaching circuit', () {
    for (final file in Directory(
      '../examples/teaching',
    ).listSync().whereType<File>()) {
      final project = jsonDecode(file.readAsStringSync());
      final List parts = project['parts'];
      final note = noteBlock(parts, project['notes'] ?? '');
      if (note == null) continue;
      final area = note.$2 & note.$1.size;
      for (final p in parts) {
        for (final k in pins(p)) {
          expect(area.contains(pin(p, k)), isFalse, reason: file.path);
          expect(pin(p, k).dy, greaterThan(area.bottom), reason: file.path);
        }
      }
    }
  });
  test('Active devices follow textbook orientation and polarity', () {
    Map<String, dynamic> part(String id, [String model = '']) => {
      'id': id,
      'a': 'a',
      'b': 'b',
      if (id[0] != 'D') 'c': 'c',
      'x': 200,
      'y': 200,
      'vertical': false,
      'value': 1.0,
      'model': model,
    };
    // Collector, drain and plate above; control on the left; emitter below.
    for (final id in ['Q1', 'J1', 'M1', 'T1']) {
      final p = part(id);
      expect(pin(p, 'a'), const Offset(200, 160), reason: id);
      expect(pin(p, 'b'), const Offset(160, 200), reason: id);
      expect(pin(p, 'c'), const Offset(200, 240), reason: id);
    }
    final amp = part('U1');
    expect(pin(amp, 'a'), const Offset(160, 220)); // non-inverting input
    expect(pin(amp, 'b'), const Offset(160, 180)); // inverting input
    expect(pin(amp, 'c'), const Offset(240, 200)); // output
    String svg(String id, String model) => schematicSvg([part(id, model)], '');
    // The arrow leaves the emitter of an NPN and enters the emitter of a PNP.
    expect(svg('Q1', '2n3904'), contains('M-6 11 0 13 -2 7'));
    for (final model in ['pnp', 'germanium-pnp', '.model x PNP(bf=80)']) {
      expect(svg('Q1', model), contains('M-2 7 -8 5 -6 11'), reason: model);
    }
    expect(svg('M1', 'pmos'), isNot(svg('M1', 'nmos').replaceAll('NMOS', '')));
    final bars = {
      for (final m in ['', 'zener-5v1', 'schottky', 'led-red'])
        svg('D1', m).split('<g transform').last.split('</g>').first,
    };
    expect(bars, hasLength(4));
  });
}
