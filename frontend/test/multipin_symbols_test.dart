import 'dart:ui' show PictureRecorder;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/design_system/pin_names.dart';
import 'package:tape_circuit_lab/main.dart';
import 'package:tape_circuit_lab/multipin_symbols.dart';

Map<String, dynamic> part(String id, String model, int terminals) => {
  'id': id,
  'model': model,
  'value': 1.0,
  'x': 400,
  'y': 300,
  'vertical': false,
  for (var i = 0; i < terminals; i++) 'abcdefghi'[i]: 'n${'abcdefghi'[i]}',
};

void main() {
  final cases = [
    part('F1', 'transformer', 4),
    part('H1', 'dual-triode', 9),
    part('H2', 'dual-triode', 8),
    part('H3', 'pentode', 7),
    part('Y1', 'visaton-frs8', 2),
    part('Y2', 'headphone-32', 2),
    part('G1', 'dynamic', 3),
    part('G2', 'neumann-km184', 3),
    part('G3', 'electret', 2),
    part('N1', 'voltmeter', 2),
    part('N2', 'ammeter', 2),
    part('N3', 'vu', 2),
    part('K1', 'ts', 2),
    part('K2', 'trs', 3),
    part('K3', 'trrs-3.5', 4),
    part('K4', 'xlr3', 3),
    part('K5', 'rca', 2),
  ];

  test('every terminal has its own position and name in the symbol', () {
    for (final p in cases) {
      final symbol = multipinSymbol(p)!;
      final at = [for (final key in pins(p)) pin(p, key)];
      expect(at.toSet().length, pins(p).length, reason: '${p['id']}');
      for (final (i, a) in at.indexed) {
        for (final b in at.skip(i + 1)) {
          expect(
            (a - b).distance,
            greaterThanOrEqualTo(20),
            reason: '${p['id']}',
          );
        }
      }
      expect(symbol.names.keys, containsAll(pins(p)));
    }
  });

  test('terminal names of the audio parts stay clear of the net names', () {
    Rect words(String s, Offset at) => at & Size(s.length * 7.0, 13);
    for (final p in cases.where((p) => 'YGNK'.contains(p['id'][0]))) {
      final symbol = multipinSymbol(p)!;
      final nets = [
        for (final key in pins(p))
          words('hot', symbol.pins[key]! + const Offset(5, -18)),
      ];
      final names = [
        words('NEUMANN-KM184 G1', symbol.id),
        for (final (i, key) in pins(p).indexed)
          words(terminalLabels(p)[i], symbol.names[key]!),
      ];
      for (final (i, name) in names.indexed) {
        for (final other in [...nets, ...names.skip(i + 1)]) {
          expect(name.overlaps(other), isFalse, reason: '${p['id']} $i');
        }
      }
    }
  });

  test('the electret name stays off the side its lead leaves from', () {
    final p = part('G3', 'cui-cma-4544pf-w', 2)..['model'] = 'electret';
    for (final reversed in [false, true]) {
      final turned = {...p, 'reversed': reversed};
      final name = partNameRect(turned), lead = pin(turned, 'a');
      // A wire rising from the lead must not run through the writing.
      expect(
        lead.dx < name.left || lead.dx > name.right,
        isTrue,
        reason: 'reversed $reversed',
      );
      expect(name.center.dx < 400, !reversed);
    }
  });

  test('a turned audio part keeps its writing upright and clear', () {
    for (final p in cases.where((p) => 'YGNK'.contains(p['id'][0]))) {
      for (final reversed in [false, true]) {
        final svg = schematicSvg([
          {...p, 'vertical': true, 'reversed': reversed},
        ], '');
        // Nothing is written inside the rotated group.
        final group = svg.substring(
          svg.indexOf('rotate('),
          svg.indexOf('</g>', svg.indexOf('rotate(')),
        );
        expect(group, isNot(contains('<text')), reason: '${p['id']}');
      }
    }
  });

  test('the name of an upright meter reaches past its terminals', () {
    final p = {...part('N1', 'voltmeter', 2), 'vertical': true};
    final name = partNameRect(p);
    // Wider than the fixed margin the view keeps, so the fit must include it.
    expect(name.right - pin(p, 'a').dx, greaterThan(90));
    expect(name.height, lessThan(20));
  });

  test('meters show their reading and net tags avoid the part names', () {
    final meter = part('N1', 'voltmeter', 2);
    final board = Board(
      [meter],
      null,
      null,
      '',
      {
        'mode': 'op',
        'nodes': ['na', 'nb'],
        'rows': [
          [0.0, 2.5, 0.0],
        ],
        'meter_readings': {
          'N1': {'mean_V': 2.5},
        },
      },
    );
    final tags = board.readingTags();
    expect(tags, hasLength(2));
    final name = const Offset(376, 244) & const Size(170, 13);
    for (final (text, at) in tags) {
      expect(at.overlaps(name), isFalse, reason: text);
    }
    final recorder = PictureRecorder();
    board.paint(Canvas(recorder), const Size(800, 600));
    recorder.endRecording().dispose();
  });

  test('the exported drawing carries the symbol, not a box', () {
    for (final p in cases) {
      final svg = schematicSvg([p], '');
      expect(svg, isNot(contains('<rect x="-36"')), reason: '${p['id']}');
      for (final name in terminalLabels(p).take(pins(p).length)) {
        expect(svg, contains('>$name</text>'), reason: '${p['id']}');
      }
    }
  });

  test('other multi terminal parts stay boxes', () {
    expect(multipinSymbol({'id': 'S1', 'model': 'spst'}), isNull);
    expect(multipinSymbol({'id': 'A1', 'model': 'dual-opamp'}), isNull);
  });
}
