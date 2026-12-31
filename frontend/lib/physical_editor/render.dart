import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../design_system/pin_names.dart';
import '../design_system/si.dart';

const mint = Color(0xff70f6c6), amber = Color(0xffffb662);
const pitch = 24.0;

/// Three significant figures, multiplier, tolerance. No fabricated band when
/// the entered value is outside the representable range or tolerance series.
List<Color> bands(num value, num tolerance) {
  const codes = [
    Color(0xff16171b),
    Color(0xff813727),
    Color(0xffdc2533),
    Color(0xffff8822),
    Color(0xffffdc42),
    Color(0xff288654),
    Color(0xff2263dd),
    Color(0xff9f56ce),
    Color(0xff94949d),
    Color(0xfffcfafa),
  ];
  const gold = Color(0xffd5a12a), silver = Color(0xffc7cfda);
  final tol = {
    1: codes[1],
    2: codes[2],
    .5: codes[5],
    .25: codes[6],
    .1: codes[7],
    .05: codes[8],
    5: gold,
    10: silver,
  }[tolerance];
  if (value <= 0 || !value.isFinite || tol == null) return [];
  final exponent =
      int.parse(value.toStringAsExponential(10).split('e').last) - 2;
  if (exponent < -2 || exponent > 9) return [];
  final sig = value / math.pow(10, exponent);
  if ((sig - sig.round()).abs() > 1e-6 || sig.round() > 999) return [];
  return [
    for (final d in sig.round().toString().split('')) codes[int.parse(d)],
    exponent == -2
        ? silver
        : exponent == -1
        ? gold
        : codes[exponent],
    tol,
  ];
}

class BoardGeometry {
  final Map board;
  final bool mirrored;
  late final Map<String, Offset> holes;
  late final Size size;
  BoardGeometry(this.board, this.mirrored) {
    final points = (board['holes'] as Map? ?? {});
    double x = 0, y = 0;
    for (final p in points.values) {
      x = math.max(x, p[0].toDouble());
      y = math.max(y, p[1].toDouble());
    }
    // Names of the chassis parts stand outside the rows of turrets.
    final edge = turrets ? 3.5 : 2.0;
    size = Size((x + 4) * pitch, (y + 2 * edge) * pitch);
    holes = {
      for (final e in points.entries)
        e.key: Offset(
          ((mirrored ? x - e.value[0] : e.value[0]) + 2) * pitch,
          (e.value[1] + edge) * pitch,
        ),
    };
  }
  String? nearest(Offset at) {
    String? id;
    double best = pitch * .52;
    for (final e in holes.entries) {
      final d = (e.value - at).distance;
      if (d < best) {
        best = d;
        id = e.key;
      }
    }
    return id;
  }

  Map get placements => board['placements'] ?? {};

  /// Converts physical grid coordinates to the current top/bottom canvas.
  Rect gridRect(Rect bounds) {
    final maxX = size.width / pitch - 4;
    double x(double value) => (mirrored ? maxX - value + 2 : value + 2) * pitch;
    final a = x(bounds.left), b = x(bounds.right);
    return Rect.fromLTRB(
      math.min(a, b),
      (bounds.top + 2) * pitch,
      math.max(a, b),
      (bounds.bottom + 2) * pitch,
    );
  }

  Map<String, Offset> pins(Map place) => {
    for (final e in (place['pins'] as Map).entries)
      if (holes.containsKey(e.value)) e.key: holes[e.value]!,
  };
  Offset center(Map place) {
    final pts = pins(place).values;
    return pts.isEmpty
        ? Offset.zero
        : pts.reduce((a, b) => a + b) / pts.length.toDouble();
  }

  bool get turrets => board['kind'] == 'turretboard';

  (double, double) bodySize(Map place, Map catalog) {
    final dims = catalog[place['package']]?['body_mm'];
    final mm = board['pitch_mm'] ?? 2.54;
    return dims == null
        ? (40, 20)
        : (
            (dims[0] * pitch / mm).toDouble(),
            (dims[1] * pitch / mm).toDouble(),
          );
  }

  Rect bodyBounds(Map place, Map catalog) {
    final (width, height) = bodySize(place, catalog);
    final angle = (place['rotation'] ?? 0) * math.pi / 180;
    final cos = math.cos(angle).abs(), sin = math.sin(angle).abs();
    return Rect.fromCenter(
      center: center(place),
      width: width * cos + height * sin,
      height: width * sin + height * cos,
    );
  }

  Rect occupiedBounds(Map catalog) {
    Rect? occupied;
    void include(Rect rect) =>
        occupied = occupied?.expandToInclude(rect) ?? rect;
    for (final place in placements.values) {
      final points = pins(place);
      for (final at in points.values) {
        include(Rect.fromCircle(center: at, radius: pitch / 2));
      }
      if (points.isNotEmpty && place['external'] != true) {
        include(bodyBounds(place, catalog));
      }
    }
    for (final key in ['jumpers', 'cuts', 'solders']) {
      for (final pair in board[key] ?? []) {
        for (final hole in pair) {
          if (holes[hole] case final at?) {
            include(Rect.fromCircle(center: at, radius: pitch / 2));
          }
        }
      }
    }
    return occupied?.inflate(2 * pitch) ?? (Offset.zero & size);
  }

  /// Terminal of a placed part nearest to [at], for moving one wire end.
  String? pinAt(String id, Offset at) {
    final ends = placements[id] == null
        ? const <String, Offset>{}
        : pins(placements[id]);
    if (ends.isEmpty) return null;
    return ends.keys.reduce(
      (a, b) => (ends[b]! - at).distance < (ends[a]! - at).distance ? b : a,
    );
  }

  /// The part under [at]. Several share a turret: the [selected] one wins there.
  String? hit(Offset at, {String? selected}) {
    if (turrets) {
      bool lands(String id) =>
          pins(placements[id]).values.any((q) => (q - at).distance < 9);
      if (selected != null &&
          placements.containsKey(selected) &&
          lands(selected)) {
        return selected;
      }
      final ids = placements.keys.cast<String>().toList().reversed;
      for (final id in ids) {
        if (placements[id]['external'] != true &&
            (center(placements[id]) - at).distance < 17) {
          return id;
        }
      }
      return ids.where(lands).firstOrNull;
    }
    for (final id in placements.keys.toList().reversed) {
      final p = placements[id];
      if ((center(p) - at).distance < 17 ||
          pins(p).values.any((q) => (q - at).distance < 8)) {
        return id;
      }
    }
    return null;
  }

  (String, String)? jumperAt(Offset at) {
    (String, String)? found;
    var best = 6.0;
    var ambiguous = false;
    for (final pair in board['jumpers'] as List? ?? []) {
      if (pair is! List ||
          pair.length != 2 ||
          pair[0] is! String ||
          pair[1] is! String) {
        continue;
      }
      final a = holes[pair[0]], b = holes[pair[1]];
      if (a == null || b == null) continue;
      final v = b - a, len = v.dx * v.dx + v.dy * v.dy;
      if (len == 0) continue;
      final t = (((at - a).dx * v.dx + (at - a).dy * v.dy) / len).clamp(
        0.0,
        1.0,
      );
      final distance = (at - (a + v * t)).distance;
      if (found != null && (distance - best).abs() < 1e-6) {
        ambiguous = true;
        continue;
      }
      if (distance < best) {
        best = distance;
        found = (pair[0] as String, pair[1] as String);
        ambiguous = false;
      }
    }
    return ambiguous ? null : found;
  }
}

/// Where a label centred on [at] starts: inside [within] when it fits, and in
/// a nearby slot that is clear of the occupied rectangles in [taken].
Offset? labelOrigin(Size text, Offset at, {List<Rect>? taken, Size? within}) {
  Offset inside(Offset o) => within == null
      ? o
      : Offset(
          o.dx.clamp(2, math.max(2.0, within.width - text.width - 2)),
          o.dy.clamp(2, math.max(2.0, within.height - text.height - 2)),
        );
  final first = inside(at - Offset(text.width / 2, text.height / 2));
  if (taken == null) return first;
  if (within != null &&
      (text.width + 4 > within.width || text.height + 4 > within.height)) {
    return null;
  }
  bool free(Offset origin) => !taken.any((origin & text).inflate(2).overlaps);
  if (free(first)) return first;
  // Try the closest positions first, including the narrow gaps between pads.
  for (final delta in _labelOffsets) {
    final origin = inside(first + delta);
    if (free(origin)) return origin;
  }
  return null;
}

final _labelOffsets = [
  for (var y = -40; y <= 40; y += 4)
    for (var x = -40; x <= 40; x += 4)
      if (x != 0 || y != 0) Offset(x.toDouble(), y.toDouble()),
]..sort((a, b) => a.distanceSquared.compareTo(b.distanceSquared));

void caption(
  Canvas c,
  String s,
  Offset at,
  Color color, {
  double font = 11,
  List<Rect>? taken,
  Size? within,
  Offset? leader,
  bool heading = false,
}) {
  TextPainter layout(double size) => TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.w600,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  var t = layout(font);
  if (heading && t.width > pitch - 5) {
    final smaller = layout(font * (pitch - 5) / t.width);
    t.dispose();
    t = smaller;
  }
  var origin = labelOrigin(
    t.size,
    at,
    taken: heading ? null : taken,
    within: within,
  );
  if (origin == null && font > 7) {
    t.dispose();
    t = layout(7);
    origin = labelOrigin(t.size, at, taken: taken, within: within);
  }
  if (origin == null && within != null && taken != null) {
    // Dense clusters can exhaust the local search. Check the rest of the
    // canvas in increasing distance from this part.
    var closest = double.infinity;
    for (var y = 2.0; y + t.height + 2 <= within.height; y += 4) {
      for (var x = 2.0; x + t.width + 2 <= within.width; x += 4) {
        final spot = Offset(x, y);
        final box = (spot & t.size).inflate(2);
        final distance = (box.center - at).distanceSquared;
        if (distance < closest && !taken.any(box.overlaps)) {
          closest = distance;
          origin = spot;
        }
      }
    }
  }
  if (origin == null) {
    t.dispose();
    return;
  }
  final box = (origin & t.size).inflate(2);
  taken?.add(box);
  if (leader != null && (box.center - at).distance > 10) {
    final edge = Offset(
      leader.dx.clamp(box.left, box.right),
      leader.dy.clamp(box.top, box.bottom),
    );
    c.drawLine(leader, edge, Paint()..color = color.withAlpha(145));
  }
  c.drawRRect(
    RRect.fromRectAndRadius(box, const Radius.circular(3)),
    Paint()..color = const Color(0xe5101722),
  );
  t.paint(c, origin);
  t.dispose();
}

class PhysicalPainter extends CustomPainter {
  final BoardGeometry geo;
  final Map parts, catalog;
  final String? selected, focus;
  final Set<String> lit;
  final bool copper;
  final Map? result;
  final double pulse;
  final Rect? areaGrid;
  final String? areaLabel;
  // Words that mark a part mounted away from the board.
  final String offBoard;
  PhysicalPainter(
    this.geo,
    this.parts,
    this.catalog,
    this.selected,
    this.lit,
    this.copper,
    this.result, {
    this.focus,
    this.pulse = 0,
    this.areaGrid,
    this.areaLabel,
    this.offBoard = '',
  });
  @override
  bool shouldRepaint(PhysicalPainter old) => true;
  @override
  void paint(Canvas c, Size size) {
    final board = geo.board, h = geo.holes;
    final bread = board['kind'] == 'breadboard',
        strip = board['kind'] == 'stripboard';
    final pen = Paint()..strokeCap = StrokeCap.round;
    void line(Offset a, Offset b, Color color, double w) => c.drawLine(
      a,
      b,
      pen
        ..color = color
        ..strokeWidth = w,
    );
    final bounds = (Offset.zero & size).deflate(9);
    c.drawRRect(
      RRect.fromRectAndRadius(bounds, const Radius.circular(13)),
      pen..color = bread ? const Color(0xffcbd6db) : const Color(0xff39504b),
    );
    final cut = <String>{
      for (final pair in board['cuts'] ?? []) ...[
        '${pair[0]}|${pair[1]}',
        '${pair[1]}|${pair[0]}',
      ],
    };
    for (final group in board['groups'] ?? []) {
      for (int i = 1; i < group.length; i++) {
        final a = group[i - 1], b = group[i];
        if (!h.containsKey(a) || !h.containsKey(b) || cut.contains('$a|$b')) {
          continue;
        }
        line(
          h[a]!,
          h[b]!,
          lit.contains(a)
              ? const Color(0xff1ab79a)
              : strip
              ? const Color(0xffc18351)
              : const Color(0xff91a9b5),
          strip ? 16 : 9,
        );
      }
    }
    final turrets = geo.turrets;
    final used = <Object?>{
      for (final p in geo.placements.values) ...(p['pins'] as Map).values,
      for (final pair in board['jumpers'] ?? []) ...pair,
    };
    final turretRadius =
        ((board['turret_mm'] as num?) ?? 4) /
        ((board['pitch_mm'] as num?) ?? 10) *
        pitch /
        2;
    if (turrets) {
      // Wires run under the plate: thinner, and below everything else.
      for (final pair in board['jumpers'] ?? []) {
        final a = h[pair[0]], b = h[pair[1]];
        if (a == null || b == null) continue;
        line(a, b, const Color(0xff16241f), 5);
        line(
          a,
          b,
          lit.contains(pair[0]) ? mint : const Color(0xff4f93d6),
          geo.mirrored ? 4 : 2.5,
        );
      }
    }
    final taken = <Rect>[];
    final labels = <VoidCallback>[];
    void partLabel(
      String text,
      Offset at,
      Color color, {
      required Offset anchor,
      double font = 11,
      bool priority = false,
    }) {
      void draw() => caption(
        c,
        text,
        at,
        color,
        font: font,
        taken: taken,
        within: size,
        leader: anchor,
      );
      if (priority) {
        labels.insert(0, draw);
      } else {
        labels.add(draw);
      }
    }

    final cols = <double>{}, rows = <double>{};
    final headings = <(String, Offset)>[];
    for (final e in h.entries) {
      final pt = e.value;
      if (!bread && !strip && !turrets) {
        c.drawCircle(pt, 8, pen..color = const Color(0xffdc9e62));
      }
      if (lit.contains(e.key)) {
        c.drawCircle(pt, 10 + pulse * 2, pen..color = const Color(0xff00c8a9));
      }
      if (turrets) {
        if (used.contains(e.key)) {
          c.drawCircle(pt, turretRadius, pen..color = const Color(0xffd9dde2));
          c.drawCircle(
            pt,
            turretRadius * .45,
            pen..color = const Color(0xff8d97a0),
          );
        } else {
          c.drawCircle(pt, 2, pen..color = const Color(0xff7f948d));
        }
      } else if (bread) {
        c.drawRect(
          Rect.fromCenter(center: pt, width: 9, height: 9),
          pen..color = const Color(0xff25313f),
        );
      } else {
        c.drawCircle(pt, 4, pen..color = const Color(0xff14212c));
      }
      if (cols.add(pt.dx)) headings.add((e.key, Offset(pt.dx, 24)));
      if (rows.add(pt.dy)) headings.add((e.key, Offset(25, pt.dy)));
    }
    for (final pair in board['cuts'] ?? []) {
      final a = h[pair[0]], b = h[pair[1]];
      if (a == null || b == null) continue;
      final mid = (a + b) / 2;
      c.drawCircle(mid, 9, pen..color = const Color(0xffc63a42));
      for (final x in [-5.0, 5.0]) {
        line(mid + Offset(x, -5), mid + Offset(-x, 5), Colors.white, 2);
      }
    }
    for (final key in ['solders', 'jumpers']) {
      if (key == 'jumpers' && (copper || turrets)) continue;
      int i = 0;
      for (final pair in board[key] ?? []) {
        final a = h[pair[0]], b = h[pair[1]];
        if (a == null || b == null) continue;
        final color = key == 'solders'
            ? const Color(0xffe6eceb)
            : [
                const Color(0xff1868c0),
                const Color(0xffd84f42),
                const Color(0xff08786a),
                const Color(0xff8153bf),
              ][i++ % 4];
        line(a, b, const Color(0x88313a44), 7);
        line(a, b, lit.contains(pair[0]) ? mint : color, 4);
        for (final q in [a, b]) {
          c.drawCircle(q, 5, pen..color = color);
        }
      }
    }
    // Chassis parts by the turret where their wires land.
    final landing = <Offset, List<String>>{};
    // Draw the selected body last. Captions are placed after all the bodies.
    final chosen = focus ?? selected;
    for (final entry in [
      ...geo.placements.entries.where((e) => e.key != chosen),
      ...geo.placements.entries.where((e) => e.key == chosen),
    ]) {
      final id = entry.key, p = entry.value;
      final pts = geo.pins(p);
      if (pts.isEmpty) continue;
      final center = geo.center(p);
      final active = id == chosen;
      final xs = [for (final q in pts.values) q.dx];
      final ys = [for (final q in pts.values) q.dy];
      final top = ys.reduce(math.min);
      final upright =
          ys.reduce(math.max) - top > xs.reduce(math.max) - xs.reduce(math.min);
      final away = p['external'] == true;
      if (turrets && away) {
        for (final point in pts.values.toSet()) {
          (landing[point] ??= []).add(id);
        }
      } else if (!copper && !geo.mirrored && away) {
        // Its body is elsewhere: mark only where its wires reach the board.
        var area = Rect.fromCenter(
          center: pts.values.first,
          width: 0,
          height: 0,
        );
        for (final point in pts.values) {
          area = area.expandToInclude(
            Rect.fromCenter(center: point, width: 0, height: 0),
          );
        }
        area = area.inflate(11);
        final dash = Paint()
          ..color = active ? amber : const Color(0xffc7d2da)
          ..strokeWidth = 1.5;
        for (final (a, b) in [
          (area.topLeft, area.topRight),
          (area.topRight, area.bottomRight),
          (area.bottomRight, area.bottomLeft),
          (area.bottomLeft, area.topLeft),
        ]) {
          final length = (b - a).distance;
          for (var start = 0.0; start < length; start += 8) {
            c.drawLine(
              a + (b - a) * (start / length),
              a + (b - a) * (math.min(start + 4, length) / length),
              dash,
            );
          }
        }
      } else if (!copper && !geo.mirrored) {
        if (focus != null && !active) {
          c.saveLayer(null, Paint()..color = const Color(0x6affffff));
        }
        for (final point in pts.values) {
          line(point, center, const Color(0xff47545c), 5);
          line(point, center, const Color(0xffccd1d7), 3);
        }
        c.save();
        c.translate(center.dx, center.dy);
        c.rotate((p['rotation'] ?? 0) * math.pi / 180);
        final part = parts[id] ?? {};
        final pkg = catalog[p['package']] ?? {};
        final (w, height) = geo.bodySize(p, catalog);
        final type = '${pkg['package_type'] ?? p['package']}'.toLowerCase();
        if (type == 'electrolytic' || type == 'led') {
          final angle = (p['rotation'] ?? 0) * math.pi / 180;
          final radius = math.min(w, height) / 4;
          final mark =
              center - Offset(math.cos(angle), math.sin(angle)) * radius;
          taken.add(Rect.fromCircle(center: mark, radius: 9));
        }
        body(c, id, part, type, w, height, active);
        c.restore();
        if (focus != null && !active) c.restore();
      }
      for (final pin in pts.entries) {
        if (turrets && !active) continue;
        c.drawCircle(
          pin.value,
          4,
          pen..color = active ? amber : const Color(0xffeff8fb),
        );
        if (active) {
          final inward = turrets && away && pin.value.dy > size.height / 2;
          partLabel(
            terminalName(parts[id] as Map? ?? const {}, pin.key),
            // Beside its hole when the leads run down, never between two.
            pin.value +
                (upright && !away
                    ? const Offset(14, 0)
                    : Offset(0, inward ? -12 : 12)),
            amber,
            anchor: pin.value,
          );
        }
      }
      // The names at its turrets already say where its wires land.
      if (turrets && away) continue;
      if (!copper || active) {
        final part = parts[id] ?? {};
        final label = active
            ? ['$id', partValue(part)].where((s) => s.isNotEmpty).join('  ')
            : id;
        partLabel(
          '${p['locked'] == true ? '• ' : ''}$label${away && active && offBoard.isNotEmpty ? ' · $offBoard' : ''}',
          // The chosen part shows its leads too: its name leaves them free.
          active && upright && !away
              ? Offset(center.dx, top - 16)
              : away
              ? pts.values.first - const Offset(0, 14)
              : active
              ? center - const Offset(0, 19)
              : center,
          active ? amber : Colors.white,
          font: turrets && !active ? 9 : 11,
          anchor: away ? pts.values.first : center,
          priority: active,
        );
        if (active && result?['mode'] == 'op') {
          final idx = (result!['nodes'] as List).indexOf(part['a']);
          if (idx >= 0) {
            partLabel(
              '${part['a']}  ${result!['rows'][0][idx + 1].toStringAsPrecision(4)} V',
              center + const Offset(0, 31),
              mint,
              anchor: center,
            );
          }
        }
      }
    }
    final middle = size.height / 2;
    for (final MapEntry(key: point, value: ids) in landing.entries) {
      // Outwards from the board, clear of the parts between the rows.
      final up = point.dy < middle;
      for (final (i, id) in ids.indexed) {
        partLabel(
          id,
          point + Offset(0, (up ? -1 : 1) * (turretRadius + 9 + i * 13)),
          id == (focus ?? selected) ? amber : const Color(0xffc7d2da),
          font: 9,
          anchor: point,
        );
      }
    }
    for (final (name, at) in headings) {
      caption(
        c,
        name,
        at,
        Colors.white,
        font: 9,
        heading: true,
        taken: taken,
        within: size,
      );
    }
    for (final draw in labels) {
      draw();
    }
    if (areaGrid case final grid?) {
      final rect = geo.gridRect(grid);
      final outline = Paint()
        ..color = amber
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.butt;
      void dashed(Offset a, Offset b) {
        final delta = b - a, length = delta.distance;
        if (length == 0) return;
        for (var start = 0.0; start < length; start += 12) {
          c.drawLine(
            a + delta * (start / length),
            a + delta * (math.min(start + 7, length) / length),
            outline,
          );
        }
      }

      dashed(rect.topLeft, rect.topRight);
      dashed(rect.topRight, rect.bottomRight);
      dashed(rect.bottomRight, rect.bottomLeft);
      dashed(rect.bottomLeft, rect.topLeft);
      if (areaLabel != null) {
        caption(
          c,
          areaLabel!,
          rect.topCenter + const Offset(0, -13),
          amber,
          taken: taken,
          within: size,
        );
      }
    }
  }

  void body(
    Canvas c,
    String id,
    Map part,
    String type,
    double width,
    double height,
    bool active,
  ) {
    final paint = Paint();
    final r = Rect.fromCenter(
      center: Offset.zero,
      width: width,
      height: height,
    );
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(5));
    c.save();
    const black = Color(0xff1a2531),
        silver = Color(0xffaebac7),
        blue = Color(0xff1d62a6);
    void circle(double radius, Color color) =>
        c.drawCircle(Offset.zero, radius, paint..color = color);
    void box(Color color) => c.drawRRect(rr, paint..color = color);
    void mark(double x, Color color, double w) => c.drawRect(
      Rect.fromLTWH(r.left + width * x - w / 2, r.top, w, height),
      paint..color = color,
    );
    final half = math.min(width, height) / 2;
    if (type == 'axial' || id.startsWith('R')) {
      box(const Color(0xffe6c499));
      final colors = bands(
        part['value'] ?? 0,
        (part['tolerance'] ?? .05) * 100,
      );
      for (int i = 0; i < colors.length; i++) {
        mark([.14, .28, .42, .56, .82][i], colors[i], width * .087);
      }
    } else if (type == 'diode') {
      box(black);
      mark(.8, silver, width * .13);
    } else if (type == 'electrolytic' || type == 'led') {
      circle(half, type == 'led' ? Colors.red : blue);
      caption(c, '+', Offset(-half / 2, 0), Colors.white);
    } else if (type == 'film' || type == 'ceramic') {
      if (type == 'film') {
        box(Colors.blue);
      } else {
        c.drawOval(r, paint..color = const Color(0xffe16f29));
      }
    } else if (type == 'to-92' || type == 'to-18') {
      circle(half, type == 'to-92' ? black : silver);
      c.drawRect(
        Rect.fromLTRB(-half * .73, half * .37, half * .73, half * .75),
        paint..color = const Color(0xff505864),
      );
    } else if (type == 'to-220' || type == 'dip' || type == 'sip') {
      box(black);
      if (type == 'to-220') {
        c.drawRect(
          Rect.fromLTWH(r.left, r.top, width, height * .3),
          paint..color = silver,
        );
      }
      c.drawCircle(
        r.topLeft + const Offset(5, 5),
        3,
        paint..color = Colors.white,
      );
    } else if (type == 'pot' || type == 'trimmer') {
      circle(half, blue);
      circle(half * .78, black);
      c.rotate(((part['position'] ?? .5) - .5) * math.pi * 1.5);
      c.drawLine(
        Offset.zero,
        Offset(0, -half * .75),
        paint
          ..color = Colors.white
          ..strokeWidth = 3,
      );
    } else if (type == 'inductor' || type == 'transformer') {
      box(black);
      for (int i = 1; i < 8; i++) {
        mark(i / 8, const Color(0xffd68636), width * .07);
      }
    } else if (type == 'tube' || type == 'socket') {
      circle(half, black);
      for (int i = 0; i < 9; i++) {
        c.rotate(math.pi / 5);
        c.drawCircle(Offset(0, -half * .7), 2, paint..color = silver);
      }
      if (type == 'tube') circle(half * .55, Colors.orange);
    } else if (type.contains('switch')) {
      box(silver);
      circle(half * .65, black);
      circle(half * .42, silver);
    } else {
      box(black);
      circle(half * .9, silver);
      circle(half * .6, black);
    }
    c.restore();
    if (active) {
      c.drawRRect(
        rr.deflate(1),
        Paint()
          ..color = amber
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
  }
}

class PackagePreview extends CustomPainter {
  final Map pkg;
  const PackagePreview(this.pkg);
  @override
  bool shouldRepaint(PackagePreview old) => old.pkg != pkg;
  @override
  void paint(Canvas canvas, Size size) {
    final painter = PhysicalPainter(
      BoardGeometry({}, false),
      {},
      {},
      null,
      {},
      false,
      null,
    );
    final dims = pkg['body_mm'];
    final double ratio = dims == null ? 2.0 : dims[0] / dims[1];
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    painter.body(
      canvas,
      pkg['kind'][0],
      {'value': 10000},
      pkg['package_type'].toLowerCase(),
      math.min(115.0, 90 * ratio),
      math.min(90.0, 115 / ratio),
      false,
    );
    canvas.restore();
  }
}
