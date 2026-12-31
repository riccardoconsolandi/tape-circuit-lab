import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/physical_editor/editor.dart';
import 'package:tape_circuit_lab/physical_editor/render.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/scene.dart';

void main() {
  test('ambiguous wire crossings do not choose a jumper', () {
    final geometry = BoardGeometry({
      'holes': {
        'A': [0, 0],
        'B': [2, 2],
        'C': [0, 2],
        'D': [2, 0],
      },
      'jumpers': [
        ['A', 'B'],
        ['C', 'D'],
      ],
      'placements': {},
    }, false);
    expect(
      geometry.jumperAt((geometry.holes['A']! + geometry.holes['B']!) / 2),
      isNull,
    );
    expect(geometry.jumperAt(geometry.holes['A']!), ('A', 'B'));
  });
  testWidgets('3D jumper selection highlights 2D holes and clears on removal', (
    t,
  ) async {
    t.view.physicalSize = const Size(1400, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final board = <String, dynamic>{
      'kind': 'perfboard',
      'pitch_mm': 2.54,
      'holes': {
        'A1': [0, 0],
        'A2': [0, 1],
        'B1': [1, 0],
      },
      'placements': <String, dynamic>{},
      'jumpers': [
        ['A2', 'B1'],
      ],
      'cuts': [],
      'solders': [],
      'groups': [],
    };
    final before = board.toString();
    Widget app(Map b) => MaterialApp(
      home: Scaffold(
        body: PhysicalEditor(
          kind: 'perfboard',
          circuit: {
            'parts': [],
            'layouts': {'perfboard': b},
          },
          selected: null,
          select: (_) {},
          presenting: false,
          result: null,
          command: (op, args) async =>
              op == 'list_physical_packages' ? {'packages': {}} : null,
        ),
      ),
    );
    await t.pumpWidget(app(board));
    await t.pumpAndSettle();
    await t.tap(find.text('Show 3D'));
    await t.pumpAndSettle();
    final viewport = find.byWidgetPredicate(
      (w) =>
          w is CustomPaint &&
          w.painter.runtimeType.toString() == '_ScenePainter',
    );
    final painter = t.widget<CustomPaint>(viewport).painter as dynamic;
    final scene = painter.scene as PreviewScene;
    final camera = painter.camera as PreviewCamera;
    final wire = scene.wires.firstWhere((w) => w.jumperKey != null);
    final point = camera
        .project(wire.points[8], scene, t.getSize(viewport))
        .position;
    await t.tapAt(t.getTopLeft(viewport) + point);
    await t.pumpAndSettle();
    final boardPaint = find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is PhysicalPainter,
    );
    expect(
      (t.widget<CustomPaint>(boardPaint).painter as PhysicalPainter).lit,
      containsAll(['A2', 'B1']),
    );
    expect(board.toString(), before);
    await t.pumpWidget(app({...board, 'jumpers': []}));
    await t.pumpAndSettle();
    expect(
      (t.widget<CustomPaint>(boardPaint).painter as PhysicalPainter).lit,
      isNot(contains('A2')),
    );
    expect(find.text('Jumper: A2 → B1'), findsNothing);
    await t.pumpWidget(app(board));
    await t.pumpAndSettle();
    final geometry = BoardGeometry(board, false);
    final midpoint = (geometry.holes['A2']! + geometry.holes['B1']!) / 2;
    await t.tapAt(
      t.renderObject<RenderBox>(boardPaint).localToGlobal(midpoint),
    );
    await t.pumpAndSettle();
    expect(find.text('Jumper: A2 → B1'), findsWidgets);
    final next = t.widget<CustomPaint>(viewport).painter as dynamic;
    expect(next.selectedJumper, isNotNull);
  });
}
