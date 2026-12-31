import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/bodies.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/preview.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/scene.dart';

Map<String, dynamic> grid(
  Map<String, dynamic> placements, {
  List jumpers = const [],
}) => {
  'kind': 'perfboard',
  'pitch_mm': 2.54,
  'holes': {
    for (var c = 0; c < 8; c++)
      for (var r = 0; r < 8; r++)
        '${String.fromCharCode(65 + c)}${r + 1}': [c, r],
  },
  'placements': placements,
  'jumpers': jumpers,
};

Map<String, dynamic> place(String package, String a, String b) => {
  'package': package,
  'pins': {'a': a, 'b': b},
};

void main() {
  final catalog =
      jsonDecode(File('../library/packages/catalog.json').readAsStringSync())
          as Map;

  test('every catalogued body stays inside its declared envelope', () {
    for (final entry in catalog.entries) {
      final package = entry.value as Map;
      final kind = bodyKind(package, null);
      final (:size, :source) = bodySize(package, kind, 2.54);
      final points = [for (final (face, _) in partBody(kind, size)) ...face];
      expect(points, isNotEmpty, reason: '${entry.key}');
      for (final p in points) {
        expect(p.x.abs(), lessThanOrEqualTo(size[0] / 2 + 1e-6));
        expect(p.y.abs(), lessThanOrEqualTo(size[1] / 2 + 1e-6));
        expect(p.z, greaterThanOrEqualTo(-1e-6));
        // Printed marks may stand up to 0.4 mm proud of the top.
        expect(p.z, lessThanOrEqualTo(size[2] + .4 + 1e-6));
      }
      if (package['body_mm'] == null) expect(source, BodySource.unknown);
      if (source == BodySource.documented) {
        expect(
          package['verification_status'] == 'documented' ||
              package['body_measured'] == true,
          isTrue,
        );
      }
    }
    final that = catalog['chip-that2181'] as Map;
    expect(that['verification_status'], 'template');
    expect(bodySize(that, 'sip', 2.54).source, BodySource.documented);
    final pt = catalog['chip-pt2399'] as Map;
    expect(bodySize(pt, 'dip', 2.54).source, BodySource.indicative);
    final dip = catalog['tl072-pdip8-footprint'] as Map;
    // The footprint is documented but its height is not.
    expect(bodySize(dip, 'dip', 2.54).source, BodySource.indicative);
  });

  test('overlapping bodies and links through a body are reported', () {
    final clear = PreviewScene.fromBoard(
      grid({
        'R1': place('axial', 'A1', 'D1'),
        'R2': place('axial', 'A4', 'D4'),
      }),
      catalog: catalog,
    );
    expect(clear.collisions, isEmpty);
    final close = PreviewScene.fromBoard(
      grid(
        {
          'C1': place('electrolytic', 'A1', 'B1'),
          'C2': place('electrolytic', 'A2', 'B2'),
          'C3': place('electrolytic', 'F6', 'G6'),
        },
        jumpers: [
          ['D6', 'H6'],
        ],
      ),
      catalog: catalog,
    );
    expect(close.collisions, [('C1', 'C2')]);
    expect(close.crossings, [('D6-H6', 'C3')]);
  });

  test('an external part is drawn beside the board and wired to its holes', () {
    final scene = PreviewScene.fromBoard(
      grid({
        'P1': {
          'package': 'pot',
          'external': true,
          'pins': {'a': 'A1', 'b': 'B1', 'c': 'C1'},
        },
      }),
      catalog: catalog,
    );
    expect(scene.external, {'P1'});
    expect(scene.sources['P1'], BodySource.unknown);
    // Its name goes over the drawn body, beside the board.
    expect(scene.externalAnchors.keys, ['P1']);
    expect(scene.externalAnchors['P1']!.x, greaterThan(7 * 2.54));
    final left = scene.faces
        .where((f) => f.part == 'P1')
        .expand((f) => f.vertices)
        .map((p) => p.x)
        .reduce((a, b) => a < b ? a : b);
    expect(left, greaterThan(7 * 2.54));
    final flying = scene.wires.where((w) => w.net != null).toList();
    expect(flying.map((w) => w.net).toSet(), {'A1', 'B1', 'C1'});
    expect(scene.collisions, isEmpty);
  });

  testWidgets('sizes, interference, net and hole picking reach the view', (
    tester,
  ) async {
    final board = grid({
      'C1': place('electrolytic', 'A1', 'B1'),
      'C2': place('electrolytic', 'A2', 'B2'),
    });
    final before = jsonEncode(board);
    String? hole;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PhysicalPreview3D(
            board: board,
            catalog: catalog,
            selected: null,
            select: (_) {},
            selectHole: (h) => hole = h,
            netHoles: const {'A1'},
          ),
        ),
      ),
    );
    expect(find.textContaining('2 indicative'), findsOneWidget);
    expect(find.textContaining('C1 / C2'), findsOneWidget);
    final viewport = find.byWidgetPredicate(
      (w) =>
          w is CustomPaint &&
          w.painter.runtimeType.toString() == '_ScenePainter',
    );
    dynamic painter() => tester.widget<CustomPaint>(viewport).painter;
    final scene = painter().scene as PreviewScene;
    final at = (painter().camera as PreviewCamera).project(
      Point3(scene.holes['G7']!.x, scene.holes['G7']!.y, .02),
      scene,
      tester.getSize(viewport),
    );
    await tester.tapAt(tester.getTopLeft(viewport) + at.position);
    await tester.pump();
    expect(hole, 'G7');
    for (final mode in ['Copper', 'Net highlight', 'Exploded']) {
      await tester.tap(find.text('Mode ▾'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(mode), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(painter().lift('C1'), mode == 'Exploded' ? 14 : 0);
      expect(tester.takeException(), isNull);
    }
    expect(jsonEncode(board), before);
  });

  testWidgets('a step seats its part and solder steps turn the board over', (
    tester,
  ) async {
    final board = grid({'R1': place('axial', 'A1', 'D1')});
    Widget view({String? part, bool solder = false}) => MaterialApp(
      home: Scaffold(
        body: PhysicalPreview3D(
          board: board,
          catalog: catalog,
          selected: null,
          select: (_) {},
          assemblyPart: part,
          solderSide: solder,
        ),
      ),
    );
    final viewport = find.byWidgetPredicate(
      (w) =>
          w is CustomPaint &&
          w.painter.runtimeType.toString() == '_ScenePainter',
    );
    dynamic painter() => tester.widget<CustomPaint>(viewport).painter;
    await tester.pumpWidget(view());
    await tester.pumpWidget(view(part: 'R1'));
    await tester.pump();
    expect(painter().lift('R1'), greaterThan(10));
    await tester.pumpAndSettle();
    expect(painter().lift('R1'), 0);
    await tester.pumpWidget(view(solder: true));
    expect((painter().camera as PreviewCamera).pitch, greaterThan(1.6));
    await tester.pumpWidget(view());
    expect((painter().camera as PreviewCamera).pitch, .8);
  });
}
