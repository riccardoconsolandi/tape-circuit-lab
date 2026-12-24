import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/l10n/app_localizations_it.dart';
import 'package:tape_circuit_lab/physical_editor/board_options.dart';
import 'package:tape_circuit_lab/physical_editor/render.dart';
import 'package:tape_circuit_lab/physical_editor/step_text.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/preview.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/scene.dart';

Map<String, dynamic> board() => {
  'kind': 'turretboard',
  'pitch_mm': 10.0,
  'turret_mm': 4.0,
  'gap': 3,
  'holes': {
    for (var x = 0; x < 4; x++)
      for (var y = 0; y < 2; y++)
        '${String.fromCharCode(65 + x)}${y + 1}': [x, y * 3],
  },
  'groups': <dynamic>[],
  'placements': {
    'R1': {
      'pins': {'a': 'A1', 'b': 'A2'},
      'package': 'axial',
      'rotation': 90,
      'external': false,
    },
    'T1': {
      'pins': {'a': 'B1', 'b': 'A1', 'c': 'B2'},
      'package': 'tube',
      'rotation': 0,
      'external': true,
    },
    'V1': {
      'pins': {'a': 'A1', 'b': 'A2'},
      'package': 'power',
      'rotation': 0,
      'external': true,
    },
  },
  'jumpers': [
    ['A2', 'B2'],
  ],
  'cuts': <dynamic>[],
  'solders': <dynamic>[],
};

const catalog = {
  'axial': {
    'package_type': 'axial',
    'body_mm': [6, 2.5, 2.5],
    'verification_status': 'template',
  },
  'tube': {
    'package_type': 'tube',
    'body_mm': [22, 22, 56],
    'verification_status': 'documented',
  },
  'power': {'package_type': 'power', 'verification_status': 'template'},
};

void main() {
  test('chassis under the board, turrets only where used', () {
    final scene = PreviewScene.fromBoard(board(), catalog: catalog);
    final groups = {for (final f in scene.faces) ?f.group};
    expect(groups, {
      '#plate',
      '#chassis',
      '#standoff',
      '#turretA1',
      '#turretA2',
      '#turretB1',
      '#turretB2',
    });
    double extreme(String group, bool top) {
      final z = [
        for (final f in scene.faces)
          if (f.group == group)
            for (final p in f.vertices) p.z,
      ]..sort();
      return top ? z.last : z.first;
    }

    expect(extreme('#chassis', true), lessThan(extreme('#plate', false)));
    expect(extreme('#turretA1', false), 0);
    expect(scene.external, {'T1', 'V1'});
    // The tube stands behind the plate and the supply in front of it.
    expect(scene.externalAnchors['T1']!.y, lessThan(scene.plateY));
    expect(scene.externalAnchors['V1']!.y, greaterThan(scene.plateY));
    // Every terminal keeps its own conductor, and board wires stay below.
    expect(scene.wires.where((w) => w.part == 'R1'), hasLength(2));
    final under = scene.wires.singleWhere((w) => w.jumperKey != null);
    expect(under.points.every((p) => p.z < -2), isTrue);
    expect(scene.crossings, isEmpty);
    expect(scene.collisions, isEmpty);
  });

  test('chassis bodies never overlap each other', () {
    final many = board();
    final placements = many['placements'] = <String, dynamic>{
      ...many['placements'] as Map,
    };
    for (var i = 2; i < 6; i++) {
      placements['T$i'] = {...placements['T1'] as Map};
    }
    final scene = PreviewScene.fromBoard(many, catalog: catalog);
    final x = [
      for (final e in scene.externalAnchors.entries)
        if (e.key.startsWith('T')) e.value.x,
    ]..sort();
    for (var i = 1; i < x.length; i++) {
      expect(x[i] - x[i - 1], greaterThanOrEqualTo(22));
    }
  });

  test('an empty board shows all turret positions', () {
    final empty = board()
      ..['placements'] = <String, dynamic>{}
      ..['jumpers'] = <dynamic>[];
    expect(PreviewScene.fromBoard(empty).holes, hasLength(8));
  });

  test('a shared turret gives the selected part and its nearest wire', () {
    final geo = BoardGeometry(board(), false);
    final a1 = geo.holes['A1']!;
    expect(geo.hit(a1, selected: 'V1'), 'V1');
    expect(geo.hit(a1, selected: 'T1'), 'T1');
    expect(geo.pinAt('T1', a1), 'b');
    // The body between the turrets belongs to the resistor.
    expect(geo.hit(geo.center(geo.placements['R1'])), 'R1');
  });

  testWidgets('every view draws from above and below', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PhysicalPreview3D(
            board: board(),
            catalog: catalog,
            parts: const {},
            selected: null,
            select: (_) {},
          ),
        ),
      ),
    );
    for (final view in ['Top', 'Bottom', 'Front', 'Left', 'Isometric']) {
      await tester.tap(find.textContaining('View ▾'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(view).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: view);
    }
  });

  testWidgets('empty sizes are automatic and the distance has no default', (
    tester,
  ) async {
    Map<String, dynamic>? chosen;
    Future<void> open(Map<String, dynamic> initial) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async =>
                  chosen = await showDialog<Map<String, dynamic>>(
                    context: context,
                    builder: (_) => BoardOptionsDialog(
                      kind: 'turretboard',
                      initial: initial,
                    ),
                  ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    await open({});
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(chosen, {'pitch_mm': 10.0, 'turret_mm': 4.0, 'clearance_mm': null});
    await open({'clearance_mm': 6.0});
    await tester.enterText(find.byKey(const ValueKey('board-rows')), '3');
    await tester.enterText(
      find.byKey(const ValueKey('board-clearance_mm')),
      '7.5',
    );
    await tester.pump();
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(chosen!['rows'], 3);
    expect(chosen!['clearance_mm'], 7.5);
    expect(chosen!.containsKey('cols'), isFalse);
  });

  test('assembly steps read in Italian', () {
    final l = AppLocalizationsIt();
    expect(
      stepText(l, {
        'kind': 'turrets',
        'count': 9,
        'width': 120.0,
        'height': 40.0,
      }),
      startsWith('Taglia una lastra isolante di 120 × 40 mm e fissa 9'),
    );
    expect(
      stepText(l, {
        'kind': 'under',
        'holes': ['A1', 'B2'],
      }),
      contains('sotto la scheda da A1 a B2'),
    );
    expect(stepText(l, {'kind': 'chassis'}), contains('terra di protezione'));
  });
}
