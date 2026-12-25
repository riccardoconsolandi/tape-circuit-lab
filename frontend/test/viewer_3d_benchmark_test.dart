// Measured, not asserted against targets: the figures are printed and the
// limits below only guard against a hang. Fixtures are real layouts produced by
// the backend for RC ladders (scripts in docs/evidence/rc-3d-benchmark.md).
//
// `flutter test` runs the Dart VM in debug/JIT mode without a GPU, so this is
// the CPU cost of building and recording a frame, not a displayed frame rate.
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/preview.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/scene.dart';

double median(List<double> v) => (v..sort())[v.length ~/ 2];

void main() {
  final catalog =
      jsonDecode(File('test/fixtures/packages.json').readAsStringSync()) as Map;
  const cases = [
    ('perfboard', 21),
    ('stripboard', 21),
    ('breadboard', 21),
    ('perfboard', 42), // The Big Muff example, with 65 crossing wires.
    ('perfboard', 51),
    ('stripboard', 51),
    ('breadboard', 51),
    ('perfboard', 101),
    ('stripboard', 101),
  ];
  for (final (kind, parts) in cases) {
    testWidgets('benchmark $kind with $parts parts', (tester) async {
      tester.view.physicalSize = const Size(900, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final board =
          jsonDecode(
                File(
                  'test/fixtures/board_${kind}_$parts.json',
                ).readAsStringSync(),
              )
              as Map;
      late PreviewScene scene;
      final build = <double>[];
      for (var i = 0; i < 15; i++) {
        final w = Stopwatch()..start();
        scene = PreviewScene.fromBoard(board, catalog: catalog);
        build.add(w.elapsedMicroseconds / 1000);
      }
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PhysicalPreview3D(
              board: board,
              catalog: catalog,
              selected: null,
              select: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final viewport = find.byWidgetPredicate(
        (w) =>
            w is CustomPaint &&
            w.painter.runtimeType.toString() == '_ScenePainter',
      );
      final frames = <double>[];
      final gesture = await tester.startGesture(tester.getCenter(viewport));
      for (var i = 0; i < 40; i++) {
        await gesture.moveBy(const Offset(4, 2));
        final w = Stopwatch()..start();
        await tester.pump();
        frames.add(w.elapsedMicroseconds / 1000);
      }
      await gesture.up();
      final frame = median(frames);
      // ignore: avoid_print
      print(
        'BENCH $kind parts=$parts faces=${scene.faces.length} '
        'wires=${scene.wires.length} holes=${scene.holes.length} '
        'scene_build_ms=${median(build).toStringAsFixed(2)} '
        'frame_cpu_ms_median=${frame.toStringAsFixed(2)} '
        'frame_cpu_ms_max=${(frames..sort()).last.toStringAsFixed(2)}',
      );
      expect(frame, lessThan(2000), reason: 'a frame must not hang');
    });
  }
}
