import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

import 'bodies.dart';
import 'point3.dart';

export 'point3.dart';

part 'turret_scene.dart';

class Face3 {
  final List<Point3> vertices;
  final Color color;
  final String? part;

  /// A facet of a curved surface.
  final bool smooth;

  /// What the face belongs to when it is not a component: '#plate',
  /// '#chassis', '#standoff' or '#turret' followed by its name.
  final String? group;
  late final normal = normalOf(vertices);
  Face3(
    this.vertices,
    this.color, [
    this.part,
    this.smooth = false,
    this.group,
  ]);
}

class Wire3 {
  final List<Point3> points;
  final Color color;
  final double width;
  final String? fromHole, toHole;

  /// Lead of a mounted part: it follows the body when the view is exploded.
  final String? part;

  /// Any hole of the net this conductor belongs to, for net highlighting.
  final String? net;
  const Wire3(
    this.points,
    this.color, {
    this.width = 2,
    this.fromHole,
    this.toHole,
    this.part,
    this.net,
  });

  String? get jumperKey {
    final a = fromHole, b = toHole;
    if (a == null || b == null) return null;
    final first = a.compareTo(b) <= 0 ? a : b;
    final second = a.compareTo(b) <= 0 ? b : a;
    return '${first.length}:$first${second.length}:$second';
  }
}

/// Scene geometry derives exclusively from the existing physical layout.
/// Package positions and wire shapes are indicative pending specimen checks.
class PreviewScene {
  final List<Face3> faces = [];
  final List<Wire3> wires = [];
  final Map<String, Point3> holes;
  final double width, height, pitch;
  final bool breadboard;

  /// Height of the turret tops, or null on a board with holes.
  double? turretTop;

  /// Middle of the plate across the rows; chassis parts stand beyond its edges.
  double get plateY => (height - pitch) / 2;

  /// Where a hole, or the head of a turret, is seen from above or below.
  double holeZ(bool top) => top ? (turretTop ?? 0) + .02 : -2.02;

  /// Source of the drawn size of every body.
  final Map<String, BodySource> sources = {};

  /// Parts wired from beside the board; their position is illustrative.
  final Set<String> external = {};

  /// Where the name of a part beside the board goes: over its body.
  final Map<String, Point3> externalAnchors = {};

  /// Holes with a solder joint on the copper side.
  final Set<String> joints = {};

  /// Pairs of bodies whose drawn envelopes overlap, and links through a body.
  final List<(String, String)> collisions = [];
  final List<(String, String)> crossings = [];

  /// Points drawn over the scene that the camera must also show.
  final List<Point3> beside = [];

  /// Call before the first drawing: the camera size is computed only once.
  void include(Iterable<Point3> points) {
    for (final p in points) {
      beside.add(p);
      _minX = math.min(_minX, p.x);
      _maxX = math.max(_maxX, p.x);
      _minY = math.min(_minY, p.y);
      _maxY = math.max(_maxY, p.y);
    }
  }

  double _minX = 0, _maxX = 0, _minY = 0, _maxY = 0;

  /// Centre and largest side of what the camera must show.
  double get centerX => (_minX + _maxX) / 2;
  double get centerY => (_minY + _maxY) / 2;

  /// Size the camera must fit. A tall body, such as a power valve beside the
  /// board, rises from the board plane at the centre of the view.
  late final double span = () {
    final side = math.max(_maxX - _minX, _maxY - _minY);
    var top = 0.0;
    for (final face in faces) {
      for (final p in face.vertices) {
        top = math.max(top, p.z);
      }
    }
    return [side, 1.4 * top, 1.2 * top + side / 2].reduce(math.max);
  }();

  /// Bounds all actual geometry for every camera orientation, in millimetres.
  late final double cameraRadius = () {
    final cx = centerX, cy = centerY;
    var radius = pitch;
    for (final p in [
      ...faces.expand((face) => face.vertices),
      ...wires.expand((wire) => wire.points),
      ...beside,
    ]) {
      final x = p.x - cx, y = p.y - cy;
      radius = math.max(radius, math.sqrt(x * x + y * y + p.z * p.z));
    }
    return radius;
  }();

  PreviewScene._(
    this.width,
    this.height,
    this.pitch,
    this.holes,
    this.breadboard,
  ) {
    _minX = _minY = -pitch / 2;
    _maxX = width - pitch / 2;
    _maxY = height - pitch / 2;
  }

  factory PreviewScene.fromBoard(
    Map board, {
    Map catalog = const {},
    Map parts = const {},
  }) {
    if (board['kind'] == 'turretboard') {
      return turretScene(board, catalog: catalog, parts: parts);
    }
    final pitch = (board['pitch_mm'] as num).toDouble();
    final holes = (board['holes'] as Map).map<String, Point3>((key, value) {
      final point = value as List;
      return MapEntry(
        key as String,
        Point3((point[0] as num) * pitch, (point[1] as num) * pitch, 0),
      );
    });
    if (holes.isEmpty) throw ArgumentError('Board has no holes');
    final maxX = holes.values.map((p) => p.x).reduce(math.max);
    final maxY = holes.values.map((p) => p.y).reduce(math.max);
    final breadboard = board['kind'] == 'breadboard';
    final scene = PreviewScene._(
      maxX + pitch,
      maxY + pitch,
      pitch,
      holes,
      breadboard,
    );
    final boardColor = breadboard
        ? const Color(0xffcbd6db)
        : const Color(0xff395b4d);
    scene._box(
      -pitch / 2,
      -pitch / 2,
      -2,
      maxX + pitch / 2,
      maxY + pitch / 2,
      0,
      boardColor,
    );
    final placements = board['placements'] as Map? ?? {};
    final detailed = placements.length <= 48;
    if (breadboard) {
      for (final rail in (board['power'] as Map? ?? {}).entries) {
        final line = [
          for (final h in rail.value as List)
            if (holes[h] case final p?) Point3(p.x, p.y, .03),
        ];
        if (line.length > 1) {
          final dx = pitch * .45 * ('${rail.key}'.endsWith('+') ? -1 : 1);
          scene.wires.add(
            Wire3([
              Point3(line.first.x + dx, line.first.y, .03),
              Point3(line.last.x + dx, line.last.y, .03),
            ], Color('${rail.key}'.endsWith('+') ? 0xffd84f42 : 0xff1868c0)),
          );
        }
      }
    }
    var besideY = 0.0, outside = 0;
    for (final entry in placements.entries) {
      final id = entry.key as String;
      final placement = entry.value as Map;
      final pinHoles = (placement['pins'] as Map? ?? {}).values
          .where(holes.containsKey)
          .toList();
      final pins = [for (final h in pinHoles) holes[h]!];
      if (pins.isEmpty) continue;
      final pkg = catalog[placement['package']] as Map? ?? {};
      final kind = bodyKind(pkg, placement['package']);
      final drawn = bodySize(pkg, kind, pitch);
      final body = drawn.size;
      scene.sources[id] = drawn.source;
      final solids = partBody(
        kind,
        body,
        part: parts[id] as Map? ?? const {},
        detailed: detailed,
      );
      if (placement['external'] == true) {
        // Not on the board: draw it alongside, joined by flexible wires.
        scene.external.add(id);
        final x = maxX + pitch * 3 + body[0] / 2;
        final y = besideY + body[1] / 2;
        besideY += math.max(body[1], pins.length * 2.0) + pitch;
        scene._maxX = math.max(scene._maxX, x + body[0] / 2);
        scene._maxY = math.max(scene._maxY, y + body[1] / 2);
        scene._solid(solids, id, x, y, -2, 0);
        scene.externalAnchors[id] = Point3(x, y, body[2]);
        for (var i = 0; i < pins.length; i++) {
          final pin = pins[i];
          final end = Point3(
            x - body[0] / 2,
            y + (i - (pins.length - 1) / 2) * 2,
            -2 + body[2] * .3,
          );
          final rise = 6.0 + outside % 3 * 2;
          scene.wires.add(
            Wire3(
              [
                for (var k = 0; k <= 12; k++)
                  Point3(
                    pin.x + (end.x - pin.x) * k / 12,
                    pin.y + (end.y - pin.y) * k / 12,
                    end.z * k / 12 + rise * math.sin(math.pi * k / 12),
                  ),
              ],
              const [
                Color(0xffd84f42),
                Color(0xff37474f),
                Color(0xffe0b83c),
              ][i % 3],
              net: '${pinHoles[i]}',
            ),
          );
        }
        outside++;
        continue;
      }
      final x = pins.map((p) => p.x).reduce((a, b) => a + b) / pins.length;
      final y = pins.map((p) => p.y).reduce((a, b) => a + b) / pins.length;
      final rotation =
          ((placement['rotation'] as num?)?.toDouble() ?? 0) * math.pi / 180;
      const clearance = .8;
      // Each lead terminates independently at the body envelope. Joining them
      // at a shared central point would imply an electrical short in the view.
      for (var i = 0; i < pins.length; i++) {
        final pin = pins[i];
        final px = pin.x - x, py = pin.y - y;
        final localX = px * math.cos(rotation) + py * math.sin(rotation);
        final localY = -px * math.sin(rotation) + py * math.cos(rotation);
        final attachX = localX.clamp(-body[0] / 2, body[0] / 2).toDouble();
        final attachY = localY.clamp(-body[1] / 2, body[1] / 2).toDouble();
        final ax =
            x + attachX * math.cos(rotation) - attachY * math.sin(rotation);
        final ay =
            y + attachX * math.sin(rotation) + attachY * math.cos(rotation);
        scene.wires.add(
          Wire3(
            [pin, Point3(pin.x, pin.y, clearance), Point3(ax, ay, clearance)],
            const Color(0xffd5d9db),
            part: id,
            net: '${pinHoles[i]}',
          ),
        );
      }
      scene._solid(solids, id, x, y, clearance, rotation);
    }
    const colors = [
      Color(0xff1868c0),
      Color(0xffd84f42),
      Color(0xff08786a),
      Color(0xff8153bf),
    ];
    var wireIndex = 0;
    for (final pair in board['jumpers'] as List? ?? []) {
      final a = holes[pair[0]], b = holes[pair[1]];
      if (a == null || b == null) continue;
      final span = math.sqrt(math.pow(a.x - b.x, 2) + math.pow(a.y - b.y, 2));
      final arc = math.max(3.0, math.min(15.0, span * .25));
      scene.wires.add(
        Wire3(
          [
            for (var i = 0; i <= 16; i++)
              Point3(
                a.x + (b.x - a.x) * i / 16,
                a.y + (b.y - a.y) * i / 16,
                arc * math.sin(math.pi * i / 16),
              ),
          ],
          colors[wireIndex++ % colors.length],
          width: 3,
          fromHole: pair[0] as String,
          toHole: pair[1] as String,
          net: pair[0] as String,
        ),
      );
    }
    if (!breadboard) {
      final cut = <String>{
        for (final pair in board['cuts'] as List? ?? []) ...[
          '${pair[0]}|${pair[1]}',
          '${pair[1]}|${pair[0]}',
        ],
      };
      if (board['kind'] == 'stripboard') {
        for (final group in board['groups'] as List? ?? []) {
          for (var i = 1; i < group.length; i++) {
            if (cut.contains('${group[i - 1]}|${group[i]}')) continue;
            final a = holes[group[i - 1]], b = holes[group[i]];
            if (a != null && b != null) {
              scene.wires.add(
                Wire3(
                  [Point3(a.x, a.y, -2.02), Point3(b.x, b.y, -2.02)],
                  const Color(0xffb78650),
                  width: 3,
                  net: group[i] as String,
                ),
              );
            }
          }
        }
      }
      // One joint wherever a lead or wire end goes through the board, so the
      // copper side shows where to solder. Size and shape are indicative.
      final ends = <Object?>{
        for (final p in placements.values)
          ...((p as Map)['pins'] as Map).values,
        for (final pair in board['jumpers'] as List? ?? []) ...pair,
      };
      for (final hole in ends) {
        final at = holes[hole];
        if (at == null) continue;
        List<Point3> ring(double radius, double z) => [
          for (var i = 0; i < 8; i++)
            Point3(
              at.x + radius * math.cos(math.pi * i / 4),
              at.y + radius * math.sin(math.pi * i / 4),
              z,
            ),
        ];
        scene.joints.add('$hole');
        scene.faces
          ..add(Face3(ring(.85, -2.05), const Color(0xffaeb6bb), null, true))
          ..add(Face3(ring(.4, -2.6), const Color(0xffe4e8ea), null, true));
      }
      for (final pair in board['solders'] as List? ?? []) {
        final a = holes[pair[0]], b = holes[pair[1]];
        if (a != null && b != null) {
          scene.wires.add(
            Wire3(
              [Point3(a.x, a.y, -2.04), Point3(b.x, b.y, -2.04)],
              const Color(0xffd5d9db),
              width: 3,
              net: pair[0] as String,
            ),
          );
        }
      }
      for (final pair in board['cuts'] as List? ?? []) {
        final a = holes[pair[0]], b = holes[pair[1]];
        if (a == null || b == null) continue;
        final x = (a.x + b.x) / 2, y = (a.y + b.y) / 2, d = pitch * .3;
        scene.wires.add(
          Wire3(
            [Point3(x - d, y - d, -2.06), Point3(x + d, y + d, -2.06)],
            const Color(0xfff07272),
            width: 3,
          ),
        );
        scene.wires.add(
          Wire3(
            [Point3(x - d, y + d, -2.06), Point3(x + d, y - d, -2.06)],
            const Color(0xfff07272),
            width: 3,
          ),
        );
      }
    }
    scene._findInterference(placements);
    return scene;
  }

  void _solid(
    List<(List<Point3>, Color)> solids,
    String part,
    double x,
    double y,
    double z,
    double rotation,
  ) {
    final c = math.cos(rotation), s = math.sin(rotation);
    for (final (vertices, color) in solids) {
      faces.add(
        Face3(
          [
            for (final p in vertices)
              Point3(x + p.x * c - p.y * s, y + p.x * s + p.y * c, z + p.z),
          ],
          color,
          part,
          smoothFaces[vertices] ?? false,
        ),
      );
    }
  }

  /// Footprints of the mounted bodies, for the contact shadows on the board.
  late final List<List<Point3>> shadows = () {
    final boxes = <String, List<double>>{};
    for (final face in faces) {
      final id = face.part;
      if (id == null || external.contains(id)) continue;
      final box = boxes[id] ??= [
        double.infinity,
        double.infinity,
        double.negativeInfinity,
        double.negativeInfinity,
      ];
      for (final p in face.vertices) {
        box[0] = math.min(box[0], p.x);
        box[1] = math.min(box[1], p.y);
        box[2] = math.max(box[2], p.x);
        box[3] = math.max(box[3], p.y);
      }
    }
    const spread = .5, corner = .9;
    return [
      for (final b in boxes.values)
        [
          Point3(b[0] - spread + corner, b[1] - spread, .01),
          Point3(b[2] + spread - corner, b[1] - spread, .01),
          Point3(b[2] + spread, b[1] - spread + corner, .01),
          Point3(b[2] + spread, b[3] + spread - corner, .01),
          Point3(b[2] + spread - corner, b[3] + spread, .01),
          Point3(b[0] - spread + corner, b[3] + spread, .01),
          Point3(b[0] - spread, b[3] + spread - corner, .01),
          Point3(b[0] - spread, b[1] - spread + corner, .01),
        ],
    ];
  }();

  /// Envelopes of the drawn bodies only: a hint, as reliable as their sizes.
  void _findInterference(Map placements) {
    final boxes = <String, List<double>>{};
    for (final face in faces) {
      final id = face.part;
      if (id == null || external.contains(id)) continue;
      final box = boxes[id] ??= [
        double.infinity,
        double.infinity,
        double.negativeInfinity,
        double.negativeInfinity,
        double.negativeInfinity,
      ];
      for (final p in face.vertices) {
        box[0] = math.min(box[0], p.x);
        box[1] = math.min(box[1], p.y);
        box[2] = math.max(box[2], p.x);
        box[3] = math.max(box[3], p.y);
        box[4] = math.max(box[4], p.z);
      }
    }
    const slack = .05;
    final ids = boxes.keys.toList()..sort();
    for (var i = 0; i < ids.length; i++) {
      final a = boxes[ids[i]]!;
      for (var j = i + 1; j < ids.length; j++) {
        final b = boxes[ids[j]]!;
        if (a[0] + slack < b[2] &&
            b[0] + slack < a[2] &&
            a[1] + slack < b[3] &&
            b[1] + slack < a[3]) {
          collisions.add((ids[i], ids[j]));
        }
      }
      final own = ((placements[ids[i]] as Map)['pins'] as Map).values.toSet();
      for (final wire in wires) {
        if (wire.jumperKey == null ||
            own.contains(wire.fromHole) ||
            own.contains(wire.toHole)) {
          continue;
        }
        if (wire.points.any(
          (p) =>
              // Wires under the plate pass below every body.
              p.z > -1 &&
              p.x > a[0] + slack &&
              p.x < a[2] - slack &&
              p.y > a[1] + slack &&
              p.y < a[3] - slack &&
              p.z < a[4],
        )) {
          crossings.add(('${wire.fromHole}-${wire.toHole}', ids[i]));
        }
      }
    }
  }

  void _box(
    double x0,
    double y0,
    double z0,
    double x1,
    double y1,
    double z1,
    Color color, [
    String? part,
    double centerX = 0,
    double centerY = 0,
    double rotation = 0,
    String? group,
  ]) {
    Point3 point(double x, double y, double z) => Point3(
      centerX + x * math.cos(rotation) - y * math.sin(rotation),
      centerY + x * math.sin(rotation) + y * math.cos(rotation),
      z,
    );
    final p = [
      point(x0, y0, z0),
      point(x1, y0, z0),
      point(x1, y1, z0),
      point(x0, y1, z0),
      point(x0, y0, z1),
      point(x1, y0, z1),
      point(x1, y1, z1),
      point(x0, y1, z1),
    ];
    for (final face in const [
      [0, 1, 2, 3],
      [0, 1, 5, 4],
      [1, 2, 6, 5],
      [2, 3, 7, 6],
      [3, 0, 4, 7],
      [4, 5, 6, 7],
    ]) {
      faces.add(Face3([for (final i in face) p[i]], color, part, false, group));
    }
  }
}

class ProjectedPoint {
  final Offset position;
  final double depth;
  const ProjectedPoint(this.position, this.depth);
}

/// Normal of a face and its length: it depends on the board, not on the camera.
(double, double, double, double) normalOf(List<Point3> face) {
  var nx = 0.0, ny = 0.0, nz = 0.0;
  for (var i = 0; i < face.length; i++) {
    final a = face[i], b = face[(i + 1) % face.length];
    nx += (a.y - b.y) * (a.z + b.z);
    ny += (a.z - b.z) * (a.x + b.x);
    nz += (a.x - b.x) * (a.y + b.y);
  }
  return (nx, ny, nz, math.sqrt(nx * nx + ny * ny + nz * nz));
}

/// The sixteenth power, by squaring.
double _shine(double v) {
  final v4 = v * v * v * v;
  return v4 * v4 * v4 * v4;
}

class PreviewCamera {
  final double yaw, pitch, zoom;
  final Offset pan;
  final bool perspective;
  const PreviewCamera({
    this.yaw = -.65,
    this.pitch = .8,
    this.zoom = 1,
    this.pan = Offset.zero,
    this.perspective = false,
  });

  /// The projection of one frame. Its angles are resolved once, because a frame
  /// projects thousands of points.
  CameraView view(PreviewScene scene, Size size) => viewBounds(
    size,
    centerX: scene.centerX,
    centerY: scene.centerY,
    span: scene.span,
    radius: scene.cameraRadius,
  );

  /// The same orbit projection for non-board geometries with their own bounds.
  CameraView viewBounds(
    Size size, {
    required double centerX,
    required double centerY,
    required double span,
    double radius = 1,
  }) => CameraView._(this, size, centerX, centerY, span, radius);

  Color lit(List<Point3> face, Color color) =>
      _Lamp(this).lit(normalOf(face), color);

  ProjectedPoint project(Point3 p, PreviewScene scene, Size size) =>
      view(scene, size).project(p);
}

/// A lamp that travels with the camera, above and to the left of the viewer.
class _Lamp {
  final double sy, cy, sp, cp;
  _Lamp(PreviewCamera camera)
    : sy = math.sin(camera.yaw),
      cy = math.cos(camera.yaw),
      sp = math.sin(camera.pitch),
      cp = math.cos(camera.pitch);

  /// The colour of a face under the lamp.
  Color lit((double, double, double, double) normal, Color color) {
    final (nx, ny, nz, length) = normal;
    if (length < 1e-12) return color;
    // World directions toward the viewer, to screen right and to screen up.
    final view = (sy * sp, cy * sp, cp);
    final right = (cy, -sy, 0.0);
    final up = (-sy * cp, -cy * cp, sp);
    // Faces are two sided: use the side the viewer sees.
    final side = nx * view.$1 + ny * view.$2 + nz * view.$3 < 0 ? -1 : 1;
    double toward((double, double, double) v) =>
        side * (nx * v.$1 + ny * v.$2 + nz * v.$3) / length;
    final facing = toward(view), across = toward(right), above = toward(up);
    final diffuse = math.max(0.0, .72 * facing - .46 * across + .52 * above);
    final shade = .5 + .62 * diffuse;
    final shine = _shine(math.min(1.0, diffuse)) * .22;
    double channel(double c) =>
        (c * math.min(shade, 1.0) + (1 - c) * math.max(0.0, shade - 1) + shine)
            .clamp(0.0, 1.0);
    return Color.from(
      alpha: color.a,
      red: channel(color.r),
      green: channel(color.g),
      blue: channel(color.b),
    );
  }
}

/// The camera on one scene in a viewport of one size.
class CameraView extends _Lamp {
  final double _centerX, _centerY, _scale, _focal;
  final Offset _middle;
  final bool _perspective;

  CameraView._(
    super.camera,
    Size size,
    this._centerX,
    this._centerY,
    double span,
    double radius,
  ) : _scale = math.min(size.width, size.height) / span * .68 * camera.zoom,
      _focal = radius * 3,
      _middle = Offset(size.width / 2, size.height / 2) + camera.pan,
      _perspective = camera.perspective;

  ProjectedPoint project(Point3 p) {
    final x = p.x - _centerX, y = p.y - _centerY;
    final a = x * cy - y * sy;
    final b = x * sy + y * cy;
    final vertical = b * cp - p.z * sp;
    final depth = b * sp + p.z * cp;
    // Reciprocal camera distance is affine in screen space, so the existing
    // plane and wire occlusion interpolation also works in perspective.
    final factor = _perspective ? _focal / (_focal - depth) : 1.0;
    return ProjectedPoint(
      Offset(
        _middle.dx + a * _scale * factor,
        _middle.dy + vertical * _scale * factor,
      ),
      _perspective ? factor : depth,
    );
  }
}
