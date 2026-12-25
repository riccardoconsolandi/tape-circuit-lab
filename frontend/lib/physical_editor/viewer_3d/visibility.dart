import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'face_index.dart';
import 'scene.dart';

export 'face_index.dart' show ProjectedFace3;

bool isOccluded(ProjectedPoint point, List<ProjectedFace3> faces) {
  for (final face in faces) {
    if (face.nearest <= point.depth + 1e-6 || !face.covers(point.position)) {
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
  final x0 = start.position.dx, y0 = start.position.dy;
  final dx = end.position.dx - x0, dy = end.position.dy - y0;
  final length2 = dx * dx + dy * dy;
  final lineBounds = Rect.fromPoints(start.position, end.position).inflate(.01);
  final behind = math.min(start.depth, end.depth) + 1e-6;
  final hidden = <(double, double)>[];
  for (final face in index?.near(lineBounds, behind: behind) ?? faces) {
    // A face beside the segment, or entirely behind it, hides nothing.
    if (face.nearest <= behind || !face.bounds.overlaps(lineBounds)) continue;
    final points = face.points;
    var left = false, right = false;
    for (final p in points) {
      final side = dx * (p.position.dy - y0) - dy * (p.position.dx - x0);
      if (side >= 0) left = true;
      if (side <= 0) right = true;
    }
    if (!left || !right) continue;
    final d0 = face.depthAt(start.position), d1 = face.depthAt(end.position);
    if (d0 == null || d1 == null) continue;
    final before = start.depth - d0, after = end.depth - d1;
    if (before >= -1e-6 && after >= -1e-6) continue;
    final cuts = <double>[0, 1];
    var a = points.last.position;
    var sideA = dx * (a.dy - y0) - dy * (a.dx - x0);
    for (final p in points) {
      final b = p.position;
      final sideB = dx * (b.dy - y0) - dy * (b.dx - x0);
      if ((sideA >= 0) != (sideB >= 0)) {
        final u = sideA / (sideA - sideB);
        final t =
            ((a.dx + (b.dx - a.dx) * u - x0) * dx +
                (a.dy + (b.dy - a.dy) * u - y0) * dy) /
            length2;
        if (t > 0 && t < 1) cuts.add(t);
      }
      a = b;
      sideA = sideB;
    }
    if (before * after < 0) cuts.add(before / (before - after));
    if (cuts.length > 2) cuts.sort();
    for (var i = 1; i < cuts.length; i++) {
      final from = cuts[i - 1], to = cuts[i];
      if (to - from < 1e-8) continue;
      final t = (from + to) / 2;
      if (before + (after - before) * t < -1e-6 &&
          face.covers(Offset(x0 + dx * t, y0 + dy * t))) {
        hidden.add((from, to));
      }
    }
  }
  if (hidden.isEmpty) return const [(0, 1)];
  // What no face hides, from start to end.
  hidden.sort((a, b) => a.$1.compareTo(b.$1));
  final result = <(double, double)>[];
  var reached = 0.0;
  for (final (from, to) in hidden) {
    if (from - reached >= 1e-8) result.add((reached, from));
    if (to > reached) reached = to;
  }
  if (1 - reached >= 1e-8) result.add((reached, 1));
  return result;
}
