import 'package:material_ui/material_ui.dart';
import 'face_index.dart';
import 'scene.dart';

export 'face_index.dart' show ProjectedFace3;

bool isOccluded(ProjectedPoint point, List<ProjectedFace3> faces) {
  for (final face in faces) {
    if (!face.bounds.inflate(.01).contains(point.position) ||
        !face.path.contains(point.position)) {
      continue;
    }
    final depth = face.depthAt(point.position);
    if (depth != null && depth > point.depth + 1e-6) return true;
  }
  return false;
}

/// Clip a projected line against opaque face polygons and their depth planes.
List<(double, double)> visibleIntervals(
  ProjectedPoint start,
  ProjectedPoint end,
  List<ProjectedFace3> faces, {
  FaceIndex? index,
}) {
  final direction = end.position - start.position;
  final lineBounds = Rect.fromPoints(start.position, end.position).inflate(.01);
  final cuts = <double>[0, 1];
  // Every face that can cut or hide this segment overlaps its bounds.
  final candidates = index?.near(lineBounds) ?? faces;
  for (final face in candidates) {
    if (!face.bounds.inflate(.01).overlaps(lineBounds)) continue;
    for (var i = 0; i < face.points.length; i++) {
      final a = face.points[i].position;
      final edge = face.points[(i + 1) % face.points.length].position - a;
      final determinant = screenCross(direction, edge);
      if (determinant.abs() < 1e-9) continue;
      final t = screenCross(a - start.position, edge) / determinant;
      final u = screenCross(a - start.position, direction) / determinant;
      if (t > 0 && t < 1 && u >= 0 && u <= 1) cuts.add(t);
    }
    final d0 = face.depthAt(start.position), d1 = face.depthAt(end.position);
    if (d0 == null || d1 == null) continue;
    final before = start.depth - d0, after = end.depth - d1;
    if (before * after < 0) cuts.add(before / (before - after));
  }
  cuts.sort();
  final result = <(double, double)>[];
  for (var i = 1; i < cuts.length; i++) {
    final a = cuts[i - 1], b = cuts[i];
    if (b - a < 1e-8) continue;
    final t = (a + b) / 2;
    final position = start.position + direction * t;
    final depth = start.depth + (end.depth - start.depth) * t;
    if (!isOccluded(ProjectedPoint(position, depth), candidates)) {
      result.add((a, b));
    }
  }
  return result;
}
