import 'package:material_ui/material_ui.dart';

import 'scene.dart';
import 'visibility.dart';

/// One jumper projected into viewport coordinates; no electrical data is inferred.
class ProjectedJumper {
  final String key;
  final List<ProjectedPoint> points;
  final double width;

  const ProjectedJumper({
    required this.key,
    required this.points,
    required this.width,
  });
}

/// Select a visible projected jumper without selecting through opaque faces.
String? pickVisibleJumper(
  Offset point,
  List<ProjectedJumper> wires,
  List<ProjectedFace3> faces, {
  double radius = 6,
}) {
  if (!radius.isFinite ||
      radius < 0 ||
      !point.dx.isFinite ||
      !point.dy.isFinite) {
    return null;
  }
  String? selected;
  var bestDistance = double.infinity;
  var bestDepth = double.negativeInfinity;
  for (final wire in wires) {
    if (!wire.width.isFinite || wire.width < 0) continue;
    for (var i = 1; i < wire.points.length; i++) {
      final a = wire.points[i - 1], b = wire.points[i];
      final direction = b.position - a.position;
      for (final (lo, hi) in visibleIntervals(a, b, faces)) {
        final start = a.position + direction * lo;
        final segment = direction * (hi - lo);
        final length2 = segment.dx * segment.dx + segment.dy * segment.dy;
        final t = length2 == 0
            ? 0.0
            : (((point - start).dx * segment.dx +
                          (point - start).dy * segment.dy) /
                      length2)
                  .clamp(0.0, 1.0);
        final distance = (point - (start + segment * t)).distance;
        final along = lo + (hi - lo) * t;
        final depth = a.depth + (b.depth - a.depth) * along;
        if (distance > radius + wire.width / 2 ||
            isOccluded(ProjectedPoint(point, depth), faces)) {
          continue;
        }
        if (distance < bestDistance - 1e-9 ||
            ((distance - bestDistance).abs() <= 1e-9 && depth > bestDepth)) {
          selected = wire.key;
          bestDistance = distance;
          bestDepth = depth;
        }
      }
    }
  }
  return selected;
}
