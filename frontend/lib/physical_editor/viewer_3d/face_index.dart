import 'dart:typed_data';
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
  late final Path path = Path()
    ..addPolygon([for (final p in points) p.position], true);
  final Rect bounds;

  /// Mean depth, and the depth of the vertex closest to the viewer.
  final double depth, nearest;

  factory ProjectedFace3(
    List<ProjectedPoint> points,
    Color color,
    String? part, {
    bool smooth = false,
  }) {
    final first = points.first;
    var left = first.position.dx, right = left;
    var top = first.position.dy, bottom = top;
    var sum = 0.0, closest = first.depth;
    for (final p in points) {
      final x = p.position.dx, y = p.position.dy;
      if (x < left) left = x;
      if (x > right) right = x;
      if (y < top) top = y;
      if (y > bottom) bottom = y;
      if (p.depth > closest) closest = p.depth;
      sum += p.depth;
    }
    return ProjectedFace3._(
      points,
      color,
      part,
      smooth,
      Rect.fromLTRB(left, top, right, bottom),
      sum / points.length,
      closest,
    );
  }

  ProjectedFace3._(
    this.points,
    this.color,
    this.part,
    this.smooth,
    this.bounds,
    this.depth,
    this.nearest,
  );

  /// Whether [at] is inside the outline. Asked thousands of times in a frame:
  /// computed here instead of calling the graphics engine with a [Path].
  bool covers(Offset at) {
    if (at.dx < bounds.left ||
        at.dx > bounds.right ||
        at.dy < bounds.top ||
        at.dy > bounds.bottom) {
      return false;
    }
    var inside = false;
    var a = points.last.position;
    for (final p in points) {
      final b = p.position;
      if ((a.dy > at.dy) != (b.dy > at.dy) &&
          at.dx < (b.dx - a.dx) * (at.dy - a.dy) / (b.dy - a.dy) + a.dx) {
        inside = !inside;
      }
      a = b;
    }
    return inside;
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

  /// The query that last returned each face, so that none is returned twice.
  final Int32List _seen;

  /// Left, top, right, bottom and nearest depth of each face, side by side:
  /// a query rejects most faces from these alone.
  final Float64List _box;
  int _query = 0;

  FaceIndex(List<ProjectedFace3> faces, {double cell = 12})
    : _faces = faces,
      _cell = cell,
      _seen = Int32List(faces.length),
      _box = Float64List(faces.length * 5) {
    for (var i = 0; i < faces.length; i++) {
      final b = faces[i].bounds;
      _box[i * 5] = b.left;
      _box[i * 5 + 1] = b.top;
      _box[i * 5 + 2] = b.right;
      _box[i * 5 + 3] = b.bottom;
      _box[i * 5 + 4] = faces[i].nearest;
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

  /// Faces that touch [query] and have a point closer than [behind].
  List<ProjectedFace3> near(
    Rect query, {
    double behind = double.negativeInfinity,
  }) {
    if (!query.isFinite) return List.of(_faces);

    final c0 = _clampCol(query.left);
    final c1 = _clampCol(query.right);
    final r0 = _clampRow(query.top);
    final r1 = _clampRow(query.bottom);

    final cellCount = (c1 - c0 + 1) * (r1 - r0 + 1);
    if (cellCount > 4096) return List.of(_faces);

    _query++;
    final result = <ProjectedFace3>[];

    for (var c = c0; c <= c1; c++) {
      for (var r = r0; r <= r1; r++) {
        final indices = _grid[_key(c, r)];
        if (indices == null) continue;
        for (final i in indices) {
          if (_seen[i] == _query) continue;
          _seen[i] = _query;
          final k = i * 5;
          if (_box[k + 4] <= behind ||
              _box[k] > query.right ||
              _box[k + 1] > query.bottom ||
              _box[k + 2] < query.left ||
              _box[k + 3] < query.top) {
            continue;
          }
          result.add(_faces[i]);
        }
      }
    }

    result.addAll(_nonFinite);
    return result;
  }
}
