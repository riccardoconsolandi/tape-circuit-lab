import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/hum_marks.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/scene.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/preview.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/visibility.dart';

void main() {
  final board = <String, dynamic>{
    'kind': 'perfboard',
    'pitch_mm': 2.54,
    'holes': {
      'A1': [0, 0],
      'A2': [0, 1],
      'B1': [1, 0],
      'B2': [1, 1],
    },
    'placements': {
      'R1': {
        'pins': {'a': 'A1', 'b': 'B2'},
      },
    },
    'jumpers': [
      ['A2', 'B1'],
    ],
  };

  test('scene uses physical hole positions and a real elevated wire path', () {
    final scene = PreviewScene.fromBoard(board);
    expect(scene.width, closeTo(5.08, 1e-10));
    expect(scene.height, closeTo(5.08, 1e-10));
    expect(scene.faces.where((face) => face.part == 'R1'), hasLength(6));
    final wire = scene.wires.last.points;
    expect(wire.first.x, 0);
    expect(wire.first.y, 2.54);
    expect(wire.last.x, 2.54);
    expect(wire.last.y, 0);
    expect(wire.first.z, 0);
    expect(wire.last.z, closeTo(0, 1e-10));
    expect(wire[8].z, greaterThan(0));
    const size = Size(400, 400);
    const position = Point3(2, 1, 5);
    final front = const PreviewCamera().project(position, scene, size);
    final side = const PreviewCamera(yaw: 1.57).project(position, scene, size);
    expect(front.position, isNot(side.position));
    expect(front.depth, isNot(side.depth));
    final shifted = const PreviewCamera(
      pan: Offset(20, -10),
    ).project(position, scene, size);
    expect(shifted.position, front.position + const Offset(20, -10));
    expect(shifted.depth, front.depth);
  });

  test('perspective preserves plane depth and occludes points behind it', () {
    final scene = PreviewScene.fromBoard(board);
    const camera = PreviewCamera(yaw: 0, pitch: 0, perspective: true);
    const size = Size(400, 400);
    ProjectedPoint project(double x, double y, double z) =>
        camera.project(Point3(x, y, z), scene, size);
    // A tilted planar face: z = 0.25x + 0.5y.
    final face = ProjectedFace3(
      [
        project(0, 0, 0),
        project(2, 0, .5),
        project(2, 2, 1.5),
        project(0, 2, 1),
      ],
      Colors.white,
      null,
    );
    final onPlane = project(1, 1, .75);
    expect(face.depthAt(onPlane.position), closeTo(onPlane.depth, 1e-10));
    final flat = ProjectedFace3(
      [
        project(0, 0, 0),
        project(2.54, 0, 0),
        project(2.54, 2.54, 0),
        project(0, 2.54, 0),
      ],
      Colors.white,
      null,
    );
    expect(isOccluded(project(1.27, 1.27, -1), [flat]), isTrue);
    expect(isOccluded(project(1.27, 1.27, 1), [flat]), isFalse);
    expect(
      project(2, 1.27, 1).position.dx,
      greaterThan(project(2, 1.27, -1).position.dx),
    );
  });

  test(
    'package dimensions, rotated envelope and independent leads use board data',
    () {
      final layout = {
        ...board,
        'placements': {
          'R1': {
            'package': 'axial',
            'rotation': 90,
            'pins': {'a': 'A1', 'b': 'B2'},
          },
        },
      };
      final scene = PreviewScene.fromBoard(
        layout,
        catalog: {
          'axial': {
            'body_mm': [4, 2, 3],
            'package_type': 'axial',
          },
        },
      );
      final vertices = scene.faces
          .where((face) => face.part == 'R1')
          .expand((face) => face.vertices);
      final xs = vertices.map((p) => p.x).toList();
      final ys = vertices.map((p) => p.y).toList();
      final zs = vertices.map((p) => p.z).toList();
      expect(
        xs.reduce((a, b) => a > b ? a : b) - xs.reduce((a, b) => a < b ? a : b),
        closeTo(2, 1e-9),
      );
      expect(
        ys.reduce((a, b) => a > b ? a : b) - ys.reduce((a, b) => a < b ? a : b),
        closeTo(4, 1e-9),
      );
      expect(
        zs.reduce((a, b) => a > b ? a : b) - zs.reduce((a, b) => a < b ? a : b),
        closeTo(3, 1e-9),
      );
      expect(scene.wires[0].points.last.x, isNot(scene.wires[1].points.last.x));
    },
  );

  test(
    'wire visibility clips behind the projected board and preserves crossing portions',
    () {
      final face = ProjectedFace3(
        [
          const ProjectedPoint(Offset(0, 0), 0),
          const ProjectedPoint(Offset(10, 0), 0),
          const ProjectedPoint(Offset(10, 10), 0),
          const ProjectedPoint(Offset(0, 10), 0),
        ],
        Colors.white,
        null,
      );
      final visible = visibleIntervals(
        const ProjectedPoint(Offset(-5, 5), -1),
        const ProjectedPoint(Offset(15, 5), -1),
        [face],
      );
      expect(visible.length, 2);
      expect(visible[0].$2, closeTo(.25, 1e-9));
      expect(visible[1].$1, closeTo(.75, 1e-9));
      final crossing = visibleIntervals(
        const ProjectedPoint(Offset(1, 5), -1),
        const ProjectedPoint(Offset(9, 5), 1),
        [face],
      );
      expect(crossing.length, 1);
      expect(crossing.single.$1, closeTo(.5, 1e-9));
      expect(crossing.single.$2, 1);
    },
  );

  test('a tall body beside the board stays inside the default view', () {
    final scene = PreviewScene.fromBoard(board);
    final x = scene.centerX, y = scene.centerY;
    scene.faces.add(
      Face3([
        Point3(x - 15, y, 0),
        Point3(x + 15, y, 0),
        Point3(x + 15, y, 100),
        Point3(x - 15, y, 100),
      ], const Color(0xff888888)),
    );
    const size = Size(600, 400);
    for (final camera in const [
      PreviewCamera(),
      PreviewCamera(yaw: 0, pitch: math.pi / 2),
    ]) {
      for (final point in scene.faces.expand((face) => face.vertices)) {
        final at = camera.project(point, scene, size).position;
        expect((Offset.zero & size).contains(at), isTrue, reason: '$at');
      }
    }
  });

  test('every lead and wire end has one joint on the copper side', () {
    final scene = PreviewScene.fromBoard({...board, 'kind': 'perfboard'});
    final ends = <Object?>{
      for (final p in (board['placements'] as Map).values)
        ...(p['pins'] as Map).values,
      for (final pair in board['jumpers'] as List? ?? []) ...pair,
    };
    expect(scene.joints, ends);
    final below = scene.faces.where((f) => f.vertices.every((v) => v.z < -2));
    expect(below, hasLength(greaterThanOrEqualTo(2 * ends.length)));
    // Contacts of a solderless breadboard are inside the board.
    expect(
      PreviewScene.fromBoard({...board, 'kind': 'breadboard'}).joints,
      isEmpty,
    );
  });

  test('copper cuts and solder follow the physical underside', () {
    final layout = {
      ...board,
      'kind': 'stripboard',
      'groups': [
        ['A1', 'A2'],
        ['B1', 'B2'],
      ],
      'cuts': [
        ['A1', 'A2'],
      ],
      'solders': [
        ['A2', 'B2'],
      ],
    };
    final scene = PreviewScene.fromBoard(layout);
    final underside = scene.wires
        .where((wire) => wire.points.every((p) => p.z < -2))
        .toList();
    expect(
      underside.length,
      4,
    ); // One intact strip, one solder and two cut strokes.
    expect(
      underside.any(
        (wire) =>
            wire.points.first.x == 0 &&
            wire.points.first.y == 0 &&
            wire.points.last.y == 2.54,
      ),
      isFalse,
    );
  });

  testWidgets('the 3D controls read Italian', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('it'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: PhysicalPreview3D(board: board, selected: null, select: (_) {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Vista 3D'), findsOneWidget);
    expect(find.text('Ripristina vista'), findsOneWidget);
    expect(find.text('Centra selezione'), findsOneWidget);
    expect(find.text('Vista ▾'), findsOneWidget);
    expect(find.text('Proiezione ▾'), findsOneWidget);
    expect(find.text('Reset camera'), findsNothing);
  });

  testWidgets('parts whose size is not real are named', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PhysicalPreview3D(board: board, selected: null, select: (_) {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text("Sizes that are not real, check the maker's manual: R1"),
      findsOneWidget,
    );
  });

  testWidgets('projection selection changes the actual camera', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PhysicalPreview3D(board: board, selected: null, select: (_) {}),
        ),
      ),
    );
    final viewport = find.byWidgetPredicate(
      (w) =>
          w is CustomPaint &&
          w.painter.runtimeType.toString() == '_ScenePainter',
    );
    bool perspective() =>
        (tester.widget<CustomPaint>(viewport).painter as dynamic)
            .camera
            .perspective;
    expect(perspective(), isFalse);
    await tester.tap(find.text('Projection ▾'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.ancestor(
        of: find.text('Perspective'),
        matching: find.byType(CheckedPopupMenuItem<bool>),
      ),
    );
    await tester.pumpAndSettle();
    expect(perspective(), isTrue);
    await tester.tap(find.text('Reset camera'));
    await tester.pumpAndSettle();
    expect(perspective(), isTrue);
  });

  testWidgets('the mode menu switches how bodies are drawn', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PhysicalPreview3D(board: board, selected: null, select: (_) {}),
        ),
      ),
    );
    final viewport = find.byWidgetPredicate(
      (w) =>
          w is CustomPaint &&
          w.painter.runtimeType.toString() == '_ScenePainter',
    );
    String mode() =>
        '${(tester.widget<CustomPaint>(viewport).painter as dynamic).mode}';
    expect(mode(), 'ViewMode.normal');
    await tester.tap(find.text('Mode ▾'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('X-ray'));
    await tester.pumpAndSettle();
    expect(mode(), 'ViewMode.xray');
    await tester.tap(find.text('Mode ▾'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wiring'));
    await tester.pumpAndSettle();
    expect(mode(), 'ViewMode.wiring');
  });

  testWidgets('x-ray and wiring modes really render differently', (
    tester,
  ) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RepaintBoundary(
            key: key,
            child: PhysicalPreview3D(
              board: board,
              selected: null,
              select: (_) {},
            ),
          ),
        ),
      ),
    );
    Future<List<int>> pixels() async => (await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      final data = await image.toByteData();
      return data!.buffer.asUint8List().toList();
    }))!;
    final normal = await pixels();
    Future<List<int>> inMode(String label) async {
      await tester.tap(find.text('Mode ▾'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      return pixels();
    }

    final xray = await inMode('X-ray');
    final wiring = await inMode('Wiring');
    expect(xray, isNot(normal));
    expect(wiring, isNot(normal));
    expect(wiring, isNot(xray));
  });

  testWidgets('hum marks are drawn and the camera takes in a transformer', (
    tester,
  ) async {
    final key = GlobalKey();
    const HumBody body = (
      label: 'Transformer 1',
      x: 0,
      y: -90,
      z: 20,
      radius: 25,
      axis: 'z',
    );
    Future<int> red(HumMarks? hum) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RepaintBoundary(
              key: key,
              child: PhysicalPreview3D(
                board: board,
                selected: null,
                select: (_) {},
                hum: hum,
              ),
            ),
          ),
        ),
      );
      return (await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final data = await (await boundary.toImage()).toByteData();
        final p = data!.buffer.asUint8List();
        var count = 0;
        for (var i = 0; i < p.length; i += 4) {
          if (p[i] > 230 && p[i + 1] < 110 && p[i + 2] < 110) count++;
        }
        return count;
      }))!;
    }

    const wire = HumMark('A1 – B2', {'A1'}, {'B2'});
    // The package of the resistor has some red of its own.
    final plain = await red(null);
    final marked = await red(const HumMarks('perfboard', [wire]));
    expect(marked, greaterThan(plain + 100));
    expect(
      await red(const HumMarks('perfboard', [], [body])),
      greaterThan(100),
    );
    final scene = PreviewScene.fromBoard(board)
      ..include([for (final ring in coilRings(body)) ...ring]);
    const size = Size(400, 300);
    for (final ring in coilRings(body)) {
      for (final p in ring) {
        expect(
          (Offset.zero & size).contains(
            const PreviewCamera().project(p, scene, size).position,
          ),
          isTrue,
        );
        expect(math.sqrt(p.x * p.x + math.pow(p.y + 90, 2)), closeTo(25, 1e-9));
      }
    }
  });

  testWidgets('camera responds to drag and zoom controls', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PhysicalPreview3D(board: board, selected: null, select: (_) {}),
        ),
      ),
    );
    expect(find.textContaining('3D view'), findsOneWidget);
    final viewport = find.byWidgetPredicate(
      (w) =>
          w is CustomPaint &&
          w.painter.runtimeType.toString() == '_ScenePainter',
    );
    PreviewCamera camera() =>
        (tester.widget<CustomPaint>(viewport).painter as dynamic).camera
            as PreviewCamera;
    final initial = camera();
    await tester.drag(viewport, const Offset(50, 25));
    await tester.pump();
    expect(camera().yaw, isNot(initial.yaw));
    expect(camera().pitch, isNot(initial.pitch));
    final orbit = camera();
    final mouse = await tester.startGesture(
      tester.getCenter(viewport),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await mouse.moveBy(const Offset(35, -20));
    await mouse.up();
    await tester.pump();
    expect(camera().pan, const Offset(35, -20));
    // Panning slides the picture; it must not turn it.
    expect((camera().yaw, camera().pitch), (orbit.yaw, orbit.pitch));
    await tester.tap(find.text('+'));
    await tester.pump();
    expect(camera().zoom, greaterThan(1));
    await tester.tap(find.text('View ▾'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bottom').last);
    await tester.pumpAndSettle();
    expect(camera().pitch, closeTo(3.141592653589793, 1e-12));
    await tester.tap(find.text('Reset camera'));
    await tester.pump();
    expect(camera().pan, Offset.zero);
    expect(camera().zoom, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'focus centres the selected component without changing the board',
    (tester) async {
      final before = board.toString();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PhysicalPreview3D(
              board: board,
              selected: 'R1',
              select: (_) {},
            ),
          ),
        ),
      );
      final viewport = find.byWidgetPredicate(
        (w) =>
            w is CustomPaint &&
            w.painter.runtimeType.toString() == '_ScenePainter',
      );
      await tester.tap(find.text('Focus selection'));
      await tester.pump();
      final painter = tester.widget<CustomPaint>(viewport).painter as dynamic;
      final camera = painter.camera as PreviewCamera;
      final scene = painter.scene as PreviewScene;
      final size = tester.getSize(viewport);
      final positions = scene.faces
          .where((f) => f.part == 'R1')
          .expand((f) => f.vertices)
          .map((p) => camera.project(p, scene, size).position)
          .toList();
      final xs = positions.map((p) => p.dx).toList()..sort();
      final ys = positions.map((p) => p.dy).toList()..sort();
      expect((xs.first + xs.last) / 2, closeTo(size.width / 2, 1e-8));
      expect((ys.first + ys.last) / 2, closeTo(size.height / 2, 1e-8));
      expect(camera.zoom, 2);
      expect(board.toString(), before);
    },
  );
  testWidgets('selects a visible jumper without selecting a component', (
    tester,
  ) async {
    final layout = {...board, 'placements': <String, dynamic>{}};
    (String, String)? chosen;
    String? component;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PhysicalPreview3D(
            board: layout,
            selected: null,
            select: (id) => component = id,
            selectJumper: (pair) => chosen = pair,
          ),
        ),
      ),
    );
    final viewport = find.byWidgetPredicate(
      (w) =>
          w is CustomPaint &&
          w.painter.runtimeType.toString() == '_ScenePainter',
    );
    final painter = tester.widget<CustomPaint>(viewport).painter as dynamic;
    final scene = painter.scene as PreviewScene;
    final camera = painter.camera as PreviewCamera;
    final wire = scene.wires.firstWhere((w) => w.jumperKey != null);
    final position = camera
        .project(wire.points[8], scene, tester.getSize(viewport))
        .position;
    await tester.tapAt(tester.getTopLeft(viewport) + position);
    await tester.pump();
    expect(chosen, ('A2', 'B1'));
    expect(component, isNull);
    expect(find.text('Jumper: A2 → B1'), findsOneWidget);
    final nextPainter = tester.widget<CustomPaint>(viewport).painter as dynamic;
    expect(nextPainter.selectedJumper, wire.jumperKey);
    expect(nextPainter.shouldRepaint(painter), isTrue);
  });
}
