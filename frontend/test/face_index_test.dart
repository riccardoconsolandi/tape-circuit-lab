import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/face_index.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/scene.dart';

ProjectedFace3 face(double x, double y, double w, double h) => ProjectedFace3(
  [
    ProjectedPoint(Offset(x, y), 0),
    ProjectedPoint(Offset(x + w, y), 0),
    ProjectedPoint(Offset(x + w, y + h), 0),
    ProjectedPoint(Offset(x, y + h), 0),
  ],
  const Color(0xff000000),
  null,
);

List<ProjectedFace3> randomFaces(int n, int seed) {
  final r = math.Random(seed);
  return [
    for (var i = 0; i < n; i++)
      face(
        r.nextDouble() * 900,
        r.nextDouble() * 700,
        1 + r.nextDouble() * 60,
        1 + r.nextDouble() * 60,
      ),
  ];
}

bool overlaps(ProjectedFace3 f, Rect q) => f.bounds.inflate(.01).overlaps(q);

void main() {
  test('near contains every face whose bounds touch the query', () {
    final faces = randomFaces(300, 1);
    final index = FaceIndex(faces);
    final r = math.Random(2);
    for (var i = 0; i < 200; i++) {
      final q = Rect.fromLTWH(
        r.nextDouble() * 900,
        r.nextDouble() * 700,
        r.nextDouble() * 80,
        r.nextDouble() * 80,
      ).inflate(.01);
      final found = index.near(q).toSet();
      for (final f in faces.where((f) => overlaps(f, q))) {
        expect(found, contains(f), reason: 'query $q');
      }
    }
  });

  test('near returns each face at most once', () {
    final faces = randomFaces(200, 3);
    final index = FaceIndex(faces);
    final found = index.near(const Rect.fromLTWH(0, 0, 900, 700));
    expect(found.length, found.toSet().length);
  });

  test('near prunes faces that are far away', () {
    final faces = randomFaces(500, 4);
    final index = FaceIndex(faces);
    final found = index.near(const Rect.fromLTWH(10, 10, 5, 5));
    expect(found.length, lessThan(faces.length ~/ 5));
  });

  test('an empty index finds nothing', () {
    expect(
      FaceIndex(const []).near(const Rect.fromLTWH(0, 0, 10, 10)),
      isEmpty,
    );
  });

  test('a face with non-finite bounds is returned for every query', () {
    final bad = face(double.infinity, 0, 5, 5);
    final index = FaceIndex([bad, ...randomFaces(20, 5)]);
    expect(index.near(const Rect.fromLTWH(0, 0, 3, 3)), contains(bad));
  });

  test('a query as large as the scene returns every face', () {
    final faces = randomFaces(150, 6);
    final index = FaceIndex(faces);
    expect(
      index.near(const Rect.fromLTWH(-5000, -5000, 20000, 20000)).toSet(),
      faces.toSet(),
    );
  });

  test('a zero-size query behaves like a point lookup', () {
    final faces = [face(10, 10, 20, 20), face(200, 200, 5, 5)];
    final index = FaceIndex(faces);
    expect(index.near(const Rect.fromLTWH(15, 15, 0, 0)), contains(faces[0]));
  });
}
