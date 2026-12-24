import 'package:material_ui/material_ui.dart';
import 'scene.dart';

double screenCross(Offset a, Offset b) => a.dx * b.dy - a.dy * b.dx;

/// Projected convex face. Depth increases toward the camera and is affine in
/// screen space (reciprocal camera distance for perspective projection).
class ProjectedFace3 {
  final List<ProjectedPoint> points;
  final Color color;
  final String? part;

  /// A facet of a curved surface: drawn without its own outline.
  final bool smooth;
  late final Path path;
  late final Rect bounds;
  late final double depth;

  ProjectedFace3(this.points, this.color, this.part, {this.smooth = false}) {
    path = Path()..moveTo(points.first.position.dx, points.first.position.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.position.dx, p.position.dy);
    }
    path.close();
    bounds = path.getBounds();
    depth = points.map((p) => p.depth).reduce((a, b) => a + b) / points.length;
  }

  /// Plane depth at screen position, including points outside the polygon.
  double? depthAt(Offset position) {
    final a = points.first;
    for (var i = 1; i < points.length - 1; i++) {
      final b = points[i], c = points[i + 1];
      final u = b.position - a.position, v = c.position - a.position;
      final determinant = screenCross(u, v);
      if (determinant.abs() < 1e-9) continue;
      final q = position - a.position;
      return a.depth +
          screenCross(q, v) / determinant * (b.depth - a.depth) +
          screenCross(u, q) / determinant * (c.depth - a.depth);
    }
    return null;
  }
}

/// Uniform-grid spatial index over screen-space faces.
class FaceIndex {
  final List<ProjectedFace3> _faces;
  final double _cell;
  final Map<int, List<int>> _grid = {};
  final List<ProjectedFace3> _nonFinite = [];

  FaceIndex(List<ProjectedFace3> faces, {double cell = 48})
    : _faces = faces,
      _cell = cell {
    for (var i = 0; i < faces.length; i++) {
      final b = faces[i].bounds;
      if (!b.isFinite) {
        _nonFinite.add(faces[i]);
        continue;
      }
      final inflated = b.inflate(.01);
      final c0 = _clampCol(inflated.left);
      final c1 = _clampCol(inflated.right);
      final r0 = _clampRow(inflated.top);
      final r1 = _clampRow(inflated.bottom);
      // A face this large is cheaper to test every time than to register.
      if ((c1 - c0 + 1) * (r1 - r0 + 1) > 4096) {
        _nonFinite.add(faces[i]);
        continue;
      }
      for (var c = c0; c <= c1; c++) {
        for (var r = r0; r <= r1; r++) {
          final key = _key(c, r);
          (_grid[key] ??= <int>[]).add(i);
        }
      }
    }
  }

  int _clampCol(double x) {
    final v = (x / _cell).floor();
    return v.clamp(-32000, 32000).toInt();
  }

  int _clampRow(double y) {
    final v = (y / _cell).floor();
    return v.clamp(-32000, 32000).toInt();
  }

  int _key(int col, int row) => (col + 32768) * 65536 + (row + 32768);

  List<ProjectedFace3> near(Rect query) {
    if (!query.isFinite) return List.of(_faces);

    final c0 = _clampCol(query.left);
    final c1 = _clampCol(query.right);
    final r0 = _clampRow(query.top);
    final r1 = _clampRow(query.bottom);

    final cellCount = (c1 - c0 + 1) * (r1 - r0 + 1);
    if (cellCount > 4096) return List.of(_faces);

    final seen = <int>{};
    final result = <ProjectedFace3>[];

    for (var c = c0; c <= c1; c++) {
      for (var r = r0; r <= r1; r++) {
        final indices = _grid[_key(c, r)];
        if (indices == null) continue;
        for (final i in indices) {
          if (seen.add(i)) result.add(_faces[i]);
        }
      }
    }

    result.addAll(_nonFinite);
    return result;
  }
}
