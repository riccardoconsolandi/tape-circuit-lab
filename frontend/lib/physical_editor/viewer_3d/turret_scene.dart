part of 'scene.dart';

const _standoff = 10.0, _turretHeight = 6.0, _aluminium = Color(0xffa3abb3);
const _wireColors = [Color(0xffd84f42), Color(0xff37474f), Color(0xffe0b83c)];

/// A turret board over its chassis. Turrets, parts and nets are those of the
/// layout; positions on the chassis, standoffs and wire routes are indicative.
PreviewScene turretScene(
  Map board, {
  Map catalog = const {},
  Map parts = const {},
}) {
  final pitch = (board['pitch_mm'] as num).toDouble();
  final radius = (board['turret_mm'] as num).toDouble() / 2;
  final all = {
    for (final e in (board['holes'] as Map).entries)
      '${e.key}': Point3(
        (e.value[0] as num) * pitch,
        (e.value[1] as num) * pitch,
        0,
      ),
  };
  if (all.isEmpty) throw ArgumentError('Board has no holes');
  final placements = board['placements'] as Map? ?? {};
  final used = <Object?>{
    for (final p in placements.values) ...((p as Map)['pins'] as Map).values,
    for (final pair in board['jumpers'] as List? ?? []) ...pair,
  };
  // Only the turrets in use are fitted; an empty board shows every position.
  final holes = {
    for (final e in all.entries)
      if (used.isEmpty || used.contains(e.key)) e.key: e.value,
  };
  final maxX = all.values.map((p) => p.x).reduce(math.max);
  final maxY = all.values.map((p) => p.y).reduce(math.max);
  final scene = PreviewScene._(maxX + pitch, maxY + pitch, pitch, holes, false)
    ..turretTop = _turretHeight;
  final left = -pitch / 2, right = maxX + pitch / 2;
  final near = maxY + pitch / 2, far = -pitch / 2;
  scene._box(
    left,
    far,
    -2,
    right,
    near,
    0,
    const Color(0xff9c7a45),
    null,
    0,
    0,
    0,
    '#plate',
  );
  final detailed = placements.length <= 48;
  void turned(
    String group,
    double x,
    double y,
    double z,
    double radius,
    List<Station> stations,
    int sides,
  ) {
    final builder = BodyBuilder()
      ..turned(stations, rx: radius, ry: radius, sides: sides);
    for (final (vertices, color) in builder.faces) {
      scene.faces.add(
        Face3(
          [for (final p in vertices) Point3(x + p.x, y + p.y, z + p.z)],
          color,
          null,
          smoothFaces[vertices] ?? false,
          group,
        ),
      );
    }
  }

  const tin = Color(0xffd9dde2), neck = Color(0xffb4bbc2);
  for (final e in holes.entries) {
    turned('#turret${e.key}', e.value.x, e.value.y, 0, radius, const [
      (0, 1, tin),
      (_turretHeight * .15, 1, tin),
      (_turretHeight * .2, .62, neck),
      (_turretHeight * .5, .62, neck),
      (_turretHeight * .55, 1, tin),
      (_turretHeight * .65, 1, tin),
      (_turretHeight * .7, .62, neck),
      (_turretHeight * .88, .62, neck),
      (_turretHeight * .92, .9, tin),
      (_turretHeight, .9, tin),
    ], detailed ? 12 : 8);
  }

  // Parts between turrets: leads leave from the upper neck.
  const leadZ = _turretHeight * .6;
  final chassis = <_ChassisPart>[];
  for (final entry in placements.entries) {
    final id = '${entry.key}';
    final placement = entry.value as Map;
    final names = [
      for (final h in (placement['pins'] as Map).values)
        if (all.containsKey(h)) '$h',
    ];
    if (names.isEmpty) continue;
    final pins = [for (final h in names) all[h]!];
    final pkg = catalog[placement['package']] as Map? ?? {};
    final kind = bodyKind(pkg, placement['package']);
    final drawn = bodySize(pkg, kind, 5);
    final body = drawn.size;
    scene.sources[id] = drawn.source;
    final solids = partBody(
      kind,
      body,
      part: parts[id] as Map? ?? const {},
      detailed: detailed,
    );
    if (placement['external'] == true) {
      chassis.add(_ChassisPart(id, kind, body, solids, names, pins));
      continue;
    }
    final x = pins.map((p) => p.x).reduce((a, b) => a + b) / pins.length;
    final y = pins.map((p) => p.y).reduce((a, b) => a + b) / pins.length;
    final rotation = ((placement['rotation'] as num?) ?? 0) * math.pi / 180;
    final c = math.cos(rotation), s = math.sin(rotation);
    // Three leads run along a row: the body clears the turret in the middle.
    final base = pins.length > 2
        ? _turretHeight + 1.5
        : math.max(.8, leadZ - body[2] / 2);
    final height = math.min(base + body[2] / 2, base + 3);
    for (var i = 0; i < pins.length; i++) {
      final px = pins[i].x - x, py = pins[i].y - y;
      final ax = (px * c + py * s).clamp(-body[0] / 2, body[0] / 2).toDouble();
      final ay = (-px * s + py * c).clamp(-body[1] / 2, body[1] / 2).toDouble();
      scene.wires.add(
        Wire3(
          [
            Point3(pins[i].x, pins[i].y, _turretHeight),
            Point3(
              x + ax * c - ay * s,
              y + ax * s + ay * c,
              pins.length > 2 ? base : height,
            ),
          ],
          const Color(0xffd5d9db),
          part: id,
          net: names[i],
        ),
      );
    }
    scene._solid(solids, id, x, y, base, rotation);
  }

  // Tubes and transformers behind the board, everything else in front.
  const floor = -2 - _standoff, clear = 14.0;
  var minX = left, maxRight = right, minY = far, maxNear = near;
  var order = 0;
  for (final behind in const [true, false]) {
    final row = [
      for (final p in chassis)
        if (p.behind == behind) p,
    ]..sort((a, b) => a.wish.compareTo(b.wish));
    if (row.isEmpty) continue;
    final depth = row.map((p) => p.body[1]).reduce(math.max);
    final y = behind ? far - clear - depth / 2 : near + clear + depth / 2;
    var cursor = double.negativeInfinity;
    for (final p in row) {
      p.x = math.max(p.wish, cursor + p.body[0] / 2);
      cursor = p.x + p.body[0] / 2 + 8;
    }
    // Packing only pushes right: bring the row back over its turrets.
    final shift =
        row.map((p) => p.x - p.wish).reduce((a, b) => a + b) / row.length;
    for (final p in row) {
      final x = p.x - shift;
      minX = math.min(minX, x - p.body[0] / 2);
      maxRight = math.max(maxRight, x + p.body[0] / 2);
      minY = math.min(minY, y - p.body[1] / 2);
      maxNear = math.max(maxNear, y + p.body[1] / 2);
      scene.external.add(p.id);
      scene.externalAnchors[p.id] = Point3(x, y, floor + p.body[2]);
      scene._solid(p.solids, p.id, x, y, floor, 0);
      final step = math.min(2.5, p.body[0] * .8 / p.pins.length);
      for (var i = 0; i < p.pins.length; i++) {
        final pin = p.pins[i];
        final end = Point3(
          x + (i - (p.pins.length - 1) / 2) * step,
          y + (behind ? 1 : -1) * p.body[1] / 2,
          floor + math.min(3, p.body[2] / 2),
        );
        final rise = 7.0 + order % 3 * 2;
        scene.wires.add(
          Wire3(
            [
              for (var k = 0; k <= 12; k++)
                Point3(
                  pin.x + (end.x - pin.x) * k / 12,
                  pin.y + (end.y - pin.y) * k / 12,
                  _turretHeight +
                      (end.z - _turretHeight) * k / 12 +
                      rise * math.sin(math.pi * k / 12),
                ),
            ],
            _wireColors[i % 3],
            net: p.names[i],
          ),
        );
      }
      order++;
    }
  }
  const edge = 10.0;
  minX -= edge;
  minY -= edge;
  maxRight += edge;
  maxNear += edge;
  scene
    .._box(
      minX,
      minY,
      floor - 2,
      maxRight,
      maxNear,
      floor,
      _aluminium,
      null,
      0,
      0,
      0,
      '#chassis',
    )
    .._minX = minX
    .._maxX = maxRight
    .._minY = minY
    .._maxY = maxNear;
  // At the ends, between the rows: as far from the turrets as the plate allows.
  final rows = (all.values.map((p) => p.y).toSet().toList()..sort());
  final heights = rows.length < 2
      ? [rows.first]
      : [(rows[0] + rows[1]) / 2, (rows.last + rows[rows.length - 2]) / 2];
  for (final y in heights.toSet()) {
    for (final x in [left + 2.5, right - 2.5]) {
      turned('#standoff', x, y, floor, 2.4, const [
        (0, 1, Color(0xffe9e4d6)),
        (_standoff, 1, Color(0xffe9e4d6)),
      ], 8);
    }
  }
  for (final pair in board['jumpers'] as List? ?? []) {
    final a = all[pair[0]], b = all[pair[1]];
    if (a == null || b == null) continue;
    scene.wires.add(
      Wire3(
        [
          for (var i = 0; i <= 8; i++)
            Point3(
              a.x + (b.x - a.x) * i / 8,
              a.y + (b.y - a.y) * i / 8,
              -2.1 - 1.6 * math.sin(math.pi * i / 8),
            ),
        ],
        const Color(0xff4f93d6),
        width: 3,
        fromHole: '${pair[0]}',
        toHole: '${pair[1]}',
        net: '${pair[0]}',
      ),
    );
  }
  scene.joints.addAll(holes.keys);
  scene._findInterference(placements);
  return scene;
}

class _ChassisPart {
  final String id, kind;
  final List<double> body;
  final List<(List<Point3>, Color)> solids;
  final List<String> names;
  final List<Point3> pins;

  /// Where it would stand if it were alone: over its turrets.
  late final double wish =
      pins.map((p) => p.x).reduce((a, b) => a + b) / pins.length;
  double x = 0;
  _ChassisPart(
    this.id,
    this.kind,
    this.body,
    this.solids,
    this.names,
    this.pins,
  );

  bool get behind =>
      const {'tube', 'socket', 'transformer', 'electrolytic'}.contains(kind);
}
