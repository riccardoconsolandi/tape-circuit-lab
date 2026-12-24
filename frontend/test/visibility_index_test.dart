import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/face_index.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/scene.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/visibility.dart';

List<ProjectedFace3> scene(int seed) {
  final r = math.Random(seed);
  return [
    for (var i = 0; i < 250; i++)
      () {
        final x = r.nextDouble() * 900, y = r.nextDouble() * 700;
        final w = 4 + r.nextDouble() * 70, h = 4 + r.nextDouble() * 70;
        final z = r.nextDouble() * 10, tilt = r.nextDouble() * 4 - 2;
        return ProjectedFace3(
          [
            ProjectedPoint(Offset(x, y), z),
            ProjectedPoint(Offset(x + w, y), z + tilt),
            ProjectedPoint(Offset(x + w, y + h), z + tilt * 2),
            ProjectedPoint(Offset(x, y + h), z + tilt),
          ],
          const Color(0xff000000),
          null,
        );
      }(),
  ];
}

void main() {
  test('the index changes speed, not the visible intervals of a segment', () {
    final faces = scene(11);
    final index = FaceIndex(faces);
    final r = math.Random(12);
    for (var i = 0; i < 300; i++) {
      final a = ProjectedPoint(
        Offset(r.nextDouble() * 900, r.nextDouble() * 700),
        r.nextDouble() * 12,
      );
      final b = ProjectedPoint(
        Offset(
          a.position.dx + r.nextDouble() * 160 - 80,
          a.position.dy + r.nextDouble() * 160 - 80,
        ),
        r.nextDouble() * 12,
      );
      expect(
        visibleIntervals(a, b, faces, index: index),
        visibleIntervals(a, b, faces),
        reason: 'segment $i',
      );
    }
  });

  test('the index changes speed, not whether a point is occluded', () {
    final faces = scene(21);
    final index = FaceIndex(faces);
    final r = math.Random(22);
    for (var i = 0; i < 400; i++) {
      final p = ProjectedPoint(
        Offset(r.nextDouble() * 900, r.nextDouble() * 700),
        r.nextDouble() * 12,
      );
      final near = index.near(
        Rect.fromPoints(p.position, p.position).inflate(.01),
      );
      expect(isOccluded(p, near), isOccluded(p, faces), reason: 'point $i');
    }
  });

  test('a face spanning an absurd area does not stall the index', () {
    final huge = ProjectedFace3(
      [
        const ProjectedPoint(Offset(-1e9, -1e9), 0),
        const ProjectedPoint(Offset(1e9, -1e9), 0),
        const ProjectedPoint(Offset(1e9, 1e9), 0),
      ],
      const Color(0xff000000),
      null,
    );
    final sw = Stopwatch()..start();
    final index = FaceIndex([huge]);
    expect(index.near(const Rect.fromLTWH(0, 0, 2, 2)), contains(huge));
    expect(sw.elapsedMilliseconds, lessThan(1000));
  });
}
