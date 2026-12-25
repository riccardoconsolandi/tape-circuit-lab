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

  test('a drawn piece is what the plain definition calls visible', () {
    // Independent reference: the graphics engine's outline and every face.
    bool hidden(Offset at, double depth, List<ProjectedFace3> faces) =>
        faces.any((f) {
          final d = f.path.contains(at) ? f.depthAt(at) : null;
          return d != null && d > depth + 1e-6;
        });
    final faces = scene(31);
    final index = FaceIndex(faces);
    final r = math.Random(32);
    var seen = 0, covered = 0;
    for (var i = 0; i < 200; i++) {
      final a = ProjectedPoint(
        Offset(r.nextDouble() * 900, r.nextDouble() * 700),
        r.nextDouble() * 12,
      );
      final b = ProjectedPoint(
        a.position + Offset(r.nextDouble() * 160 - 80, r.nextDouble() * 160),
        r.nextDouble() * 12,
      );
      final pieces = visibleIntervals(a, b, faces, index: index);
      for (var k = 0; k < 40; k++) {
        final t = r.nextDouble();
        // Too close to a cut the two answers differ by rounding alone.
        if (pieces.any(
          (p) => (p.$1 - t).abs() < 1e-6 || (p.$2 - t).abs() < 1e-6,
        )) {
          continue;
        }
        final drawn = pieces.any((p) => p.$1 < t && t < p.$2);
        drawn ? seen++ : covered++;
        expect(
          drawn,
          !hidden(
            a.position + (b.position - a.position) * t,
            a.depth + (b.depth - a.depth) * t,
            faces,
          ),
          reason: 'segment $i at $t',
        );
      }
    }
    expect(math.min(seen, covered), greaterThan(500));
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
