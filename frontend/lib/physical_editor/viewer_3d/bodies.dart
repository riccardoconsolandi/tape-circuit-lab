import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../render.dart' show bands;
import 'point3.dart';

/// Where the drawn size of a body comes from.
enum BodySource { documented, indicative, unknown }

/// Drawing sizes for kinds whose dimensions the catalogue does not give. They
/// only make the part recognisable and are always reported as unknown.
const _placeholders = <String, List<double>>{
  'pot': [17, 17, 9],
  'jack': [18, 12, 12],
  'connector': [10, 6, 8],
  'power': [24, 16, 12],
  'switch': [12, 8, 9],
  'footswitch': [17, 17, 24],
  'transformer': [30, 24, 24],
  'speaker': [22, 22, 10],
  'microphone': [9.7, 9.7, 4.7],
  'meter': [22, 8, 18],
  'tube': [20, 20, 48],
  'socket': [24, 24, 12],
};

typedef BodySize = ({List<double> size, BodySource source});

String bodyKind(Map package, Object? fallback) =>
    '${package['package_type'] ?? fallback ?? ''}'.toLowerCase();

BodySize bodySize(Map package, String kind, double pitch) {
  final raw = package['body_mm'];
  bool good(Object? v) => v is num && v.isFinite && v > 0;
  if (raw is List && raw.length == 3 && good(raw[0]) && good(raw[1])) {
    final height = good(raw[2]) ? (raw[2] as num).toDouble() : 3.3;
    return (
      size: [(raw[0] as num).toDouble(), (raw[1] as num).toDouble(), height],
      // A `body:` package holds the measurements a component record took from its sheet.
      source:
          (package['verification_status'] == 'documented' ||
                  package['body_measured'] == true ||
                  '${package['package_id']}'.startsWith('body:')) &&
              good(raw[2])
          ? BodySource.documented
          : BodySource.indicative,
    );
  }
  return (
    size: _placeholders[kind] ?? [pitch * 1.6, pitch * .8, pitch],
    source: BodySource.unknown,
  );
}

/// Faces that are facets of a curved surface: the view does not outline them.
final smoothFaces = Expando<bool>();

/// One ring of a surface of revolution: where it sits along the axis, its
/// radius as a fraction of the full one, and the colour up to the next ring.
typedef Station = (double at, double radius, Color color);

/// Convex solids of one body in its own frame: X along the pins, Z up from 0.
class BodyBuilder {
  final List<(List<Point3>, Color)> faces = [];

  static Point3 _at(String axis, (double, double) p, double along) =>
      switch (axis) {
        'x' => Point3(along, p.$1, p.$2),
        'y' => Point3(p.$1, along, p.$2),
        _ => Point3(p.$1, p.$2, along),
      };

  void face(List<Point3> vertices, Color color, {bool smooth = false}) {
    if (smooth) smoothFaces[vertices] = true;
    faces.add((vertices, color));
  }

  void prism(
    List<(double, double)> outline,
    double from,
    double to,
    Color color, {
    String axis = 'z',
    bool caps = true,
    Color? cap,
  }) =>
      loft(outline, from, outline, to, color, axis: axis, caps: caps, cap: cap);

  /// The solid between two outlines with the same number of points.
  void loft(
    List<(double, double)> start,
    double from,
    List<(double, double)> end,
    double to,
    Color color, {
    String axis = 'z',
    bool caps = true,
    Color? cap,
  }) {
    for (var i = 0; i < start.length; i++) {
      final j = (i + 1) % start.length;
      face(
        [
          _at(axis, start[i], from),
          _at(axis, start[j], from),
          _at(axis, end[j], to),
          _at(axis, end[i], to),
        ],
        color,
        smooth: start.length > 9,
      );
    }
    if (caps) {
      face([for (final p in start) _at(axis, p, from)], cap ?? color);
      face([for (final p in end) _at(axis, p, to)], cap ?? color);
    }
  }

  /// A surface of revolution with elliptical rings of radii [rx] by [ry]
  /// around ([cx], [cy]). [paint] may recolour single facets.
  void turned(
    List<Station> stations, {
    required double rx,
    required double ry,
    required int sides,
    double cx = 0,
    double cy = 0,
    String axis = 'z',
    bool caps = true,
    Color? Function(int ring, int side)? paint,
  }) {
    List<(double, double)> ring(double r) =>
        ellipse(cx, cy, rx * r, ry * r, sides);
    for (var k = 0; k + 1 < stations.length; k++) {
      final (from, r0, color) = stations[k];
      final (to, r1, _) = stations[k + 1];
      final a = ring(r0), b = ring(r1);
      for (var i = 0; i < sides; i++) {
        final j = (i + 1) % sides;
        face(
          [
            _at(axis, a[i], from),
            _at(axis, a[j], from),
            _at(axis, b[j], to),
            _at(axis, b[i], to),
          ],
          paint?.call(k, i) ?? color,
          smooth: true,
        );
      }
    }
    if (caps) {
      for (final (at, r, color) in [stations.first, stations.last]) {
        face([for (final p in ring(r)) _at(axis, p, at)], color);
      }
    }
  }

  static List<(double, double)> ellipse(
    double cx,
    double cy,
    double rx,
    double ry,
    int sides,
  ) => [
    for (var i = 0; i < sides; i++)
      (
        cx + rx * math.cos(2 * math.pi * i / sides),
        cy + ry * math.sin(2 * math.pi * i / sides),
      ),
  ];

  static List<(double, double)> rect(
    double w,
    double h, [
    double cy = 0,
    double cx = 0,
  ]) => [
    (cx - w / 2, cy - h / 2),
    (cx + w / 2, cy - h / 2),
    (cx + w / 2, cy + h / 2),
    (cx - w / 2, cy + h / 2),
  ];

  void box(double w, double d, double z0, double z1, Color color) =>
      prism(rect(w, d), z0, z1, color);

  void block(
    double x0,
    double x1,
    double y0,
    double y1,
    double z0,
    double z1,
    Color color,
  ) => prism(
    rect(x1 - x0, y1 - y0, (y0 + y1) / 2, (x0 + x1) / 2),
    z0,
    z1,
    color,
  );

  /// A moulded case: straight sides and a bevelled top edge.
  void moulded(double w, double d, double z0, double z1, Color color) {
    final bevel = math.min(math.min(w, d), z1 - z0) * .12;
    prism(rect(w, d), z0, z1 - bevel, color);
    loft(rect(w, d), z1 - bevel, rect(w - bevel * 2, d - bevel * 2), z1, color);
  }
}

const _black = Color(0xff262c32);
const _silver = Color(0xffc3ccd6);
const _steel = Color(0xff7d868f);
const _darkSteel = Color(0xff4d555d);
const _blue = Color(0xff23609c);
const _brass = Color(0xffd0a44c);
const _copper = Color(0xffc8793a);
const _red = Color(0xffd8433d);
const _bakelite = Color(0xff33261f);
const _ceramic = Color(0xffe6dfce);
const _glass = Color(0x3acfeaf2);

List<(List<Point3>, Color)> partBody(
  String kind,
  List<double> size, {
  Map part = const {},
  bool detailed = true,
}) {
  final b = BodyBuilder();
  final w = size[0], d = size[1], h = size[2];
  // Multiples of four, so that round bodies reach their declared sizes.
  final n = detailed ? 12 : 4;

  /// On a crowded board only the rings that change the shape or colour stay.
  List<Station> rings(List<Station> all) {
    if (detailed) return all;
    final kept = [all.first];
    for (final station in all.skip(1).take(all.length - 2)) {
      final (_, radius, color) = kept.last;
      if (station.$3 != color || (station.$2 - radius).abs() >= .25) {
        kept.add(station);
      }
    }
    return kept..add(all.last);
  }

  /// A turned solid standing on the board, its radii as fractions of the body.
  void standing(List<Station> stations, {int? sides, double scale = 1}) =>
      b.turned(
        rings(stations),
        rx: w / 2 * scale,
        ry: d / 2 * scale,
        sides: sides ?? n,
      );

  /// A turned solid lying along the pins, between the two leads.
  void lying(List<Station> stations) => b.turned(
    rings(stations),
    rx: d / 2,
    ry: h / 2,
    cy: h / 2,
    sides: n,
    axis: 'x',
  );

  switch (kind) {
    case 'axial':
      final value = part['value'], tolerance = part['tolerance'] ?? .05;
      final colors = detailed && value is num && tolerance is num
          ? bands(value, tolerance * 100)
          : const <Color>[];
      const body = Color(0xffd9bd8b);
      final marks = [
        for (var i = 0; i < colors.length; i++)
          (w * ([.19, .31, .43, .55, .74][i] - .5), colors[i]),
      ];
      // Swollen ends and a slightly narrower waist, as on a real film resistor.
      double radius(double x) {
        final t = (x / w).abs();
        if (t >= .5) return .55;
        if (t >= .43) return .55 + (.5 - t) / .07 * .45;
        if (t >= .31) return 1;
        if (t >= .25) return .86 + (t - .25) / .06 * .14;
        return .86;
      }
      final cuts = <double>{
        -w / 2,
        -w * .43,
        -w * .31,
        -w * .25,
        w * .25,
        w * .31,
        w * .43,
        w / 2,
        for (final (at, _) in marks) ...[at, at + w * .06],
      }.toList()..sort();
      lying([
        for (final (i, x) in cuts.indexed)
          (
            x,
            radius(x),
            marks
                    .where(
                      (m) =>
                          i + 1 < cuts.length &&
                          (x + cuts[i + 1]) / 2 > m.$1 &&
                          (x + cuts[i + 1]) / 2 < m.$1 + w * .06,
                    )
                    .firstOrNull
                    ?.$2 ??
                body,
          ),
      ]);
    case 'diode':
      lying([
        (-w / 2, .72, _black),
        (-w * .44, 1, _black),
        (w * .24, 1, _silver),
        (w * .36, 1, _black),
        (w * .44, 1, _black),
        (w / 2, .72, _black),
      ]);
    case 'inductor':
      const core = Color(0xff3b4650);
      final turns = detailed ? 8 : 2;
      lying([
        (-w / 2, .9, core),
        (-w * .4, 1, core),
        for (var i = 0; i < turns; i++) ...[
          (-w * .36 + i * w * .72 / turns, .8, _copper),
          (-w * .36 + (i + .5) * w * .72 / turns, .96, _copper),
        ],
        (w * .36, .8, core),
        (w * .4, 1, core),
        (w / 2, .9, core),
      ]);
    case 'ceramic':
      const glaze = Color(0xffdc8f45);
      b.turned(
        [
          (-.5 * d, .74, glaze),
          (-.3 * d, .97, glaze),
          (0.0, 1, glaze),
          (.3 * d, .97, glaze),
          (.5 * d, .74, glaze),
        ],
        rx: w / 2,
        ry: h / 2,
        cy: h / 2,
        sides: n,
        axis: 'y',
      );
    case 'film':
      b.moulded(w, d, 0, h, _blue);
      if (detailed) {
        b.box(w * .7, d * .45, h, h + .05, const Color(0xff9fc3e6));
      }
    case 'electrolytic':
      const sleeve = Color(0xff1f3f72), stripe = Color(0xffc9d6e6);
      final sides = detailed ? 16 : 8;
      b.turned(
        [
          (0.0, .9, sleeve),
          (h * .05, 1, sleeve),
          (h * .8, 1, sleeve),
          (h * .84, .92, sleeve),
          (h * .88, 1, sleeve),
          (h, .94, _silver),
        ],
        rx: w / 2,
        ry: d / 2,
        sides: sides,
        // The minus stripe, down the side of the negative lead.
        paint: (ring, side) =>
            side >= sides * 7 ~/ 16 && side < sides * 9 ~/ 16 ? stripe : null,
      );
      standing([(h, .8, _silver), (h + .08, .8, _silver)]);
      if (detailed) {
        b.box(w * .5, d * .05, h + .08, h + .12, _darkSteel);
        b.box(w * .05, d * .5, h + .08, h + .12, _darkSteel);
      }
    case 'led':
      const lens = Color(0xd9e8473f);
      standing([(0, 1, _red), (h * .12, 1, _red)]);
      standing([
        (h * .12, .86, lens),
        (h * .42, .86, lens),
        (h * .62, .84, lens),
        (h * .76, .74, lens),
        (h * .88, .57, lens),
        (h * .96, .35, lens),
        (h, .1, lens),
      ]);
    case 'to-92':
      // The flat side faces the pin-label side, as in the 2D view.
      final outline = [
        (-w / 2, d * .3),
        (-w / 2, 0.0),
        (-w * .42, -d * .28),
        (-w * .25, -d * .45),
        (0.0, -d / 2),
        (w * .25, -d * .45),
        (w * .42, -d * .28),
        (w / 2, 0.0),
        (w / 2, d * .3),
        (w * .34, d / 2),
        (-w * .34, d / 2),
      ];
      b.prism(outline, 0, h * .9, _black);
      b.loft(
        outline,
        h * .9,
        [for (final (x, y) in outline) (x * .88, y * .88)],
        h,
        _black,
      );
      if (detailed) {
        b.face([
          Point3(-w * .24, d / 2, h * .42),
          Point3(w * .24, d / 2, h * .42),
          Point3(w * .24, d / 2, h * .62),
          Point3(-w * .24, d / 2, h * .62),
        ], const Color(0xff8d969f));
      }
    case 'to-18':
      standing([(0, 1, _silver), (h * .14, 1, _silver)]);
      standing([
        (h * .14, .82, _silver),
        (h * .9, .82, _silver),
        (h, .72, _silver),
      ]);
    case 'sip':
      // One row of pins under a thin upright case.
      b.moulded(w, d, h * .25, h, _black);
      standing([(h, 1, _darkSteel), (h + .05, 1, _darkSteel)], scale: .07);
      final pins = math.max(2, (w / 2.54).round());
      for (var i = 0; i < pins; i++) {
        final x = -w / 2 + (i + .5) * w / pins;
        b.block(x - .25, x + .25, -.25, .25, 0, h * .25, _darkSteel);
      }
    case 'to-220':
      b.block(-w / 2, w / 2, -d * .15, d * .15, 0, h, _silver);
      b.block(-w / 2, w / 2, -d / 2, -d * .15, 0, h * .6, _black);
      b.block(-w / 2, w / 2, d * .15, d / 2, 0, h * .6, _black);
      b.turned(
        [(d * .15, 1, _black), (d * .15 + .06, 1, _black)],
        rx: w * .16,
        ry: w * .16,
        cy: h * .8,
        sides: n,
        axis: 'y',
      );
    case 'to-3':
      // The flange that bolts to the heatsink, then the round can.
      b.prism(
        [
          (-w / 2, -d * .14),
          (-w * .18, -d / 2),
          (w * .18, -d / 2),
          (w / 2, -d * .14),
          (w / 2, d * .14),
          (w * .18, d / 2),
          (-w * .18, d / 2),
          (-w / 2, d * .14),
        ],
        0,
        h * .2,
        _silver,
      );
      b.turned(
        [(h * .2, 1, _silver), (h * .85, 1, _silver), (h, .8, _silver)],
        rx: d * .4,
        ry: d * .4,
        sides: n,
      );
    case 'dip':
      // The catalogue width spans the pins; the moulded body is narrower.
      b.moulded(w * .67, d, h * .25, h, _black);
      standing([(h, 1, _darkSteel), (h + .05, 1, _darkSteel)], scale: .07);
      final legs = math.max(2, (d / 2.54).round());
      for (var i = 0; i < legs; i++) {
        final y = -d / 2 + (i + .5) * d / legs;
        for (final s in const [-1.0, 1.0]) {
          b.block(
            math.min(s * w * .335, s * w / 2),
            math.max(s * w * .335, s * w / 2),
            y - .3,
            y + .3,
            h * .3,
            h * .42,
            _silver,
          );
          b.block(
            math.min(s * (w / 2 - .4), s * w / 2),
            math.max(s * (w / 2 - .4), s * w / 2),
            y - .3,
            y + .3,
            0,
            h * .3,
            _silver,
          );
        }
      }
    case 'pot':
      const can = Color(0xff8d97a1);
      standing([(0, .94, can), (h * .06, 1, can), (h * .46, 1, can)]);
      standing([(h * .46, .92, _darkSteel), (h * .52, .92, _darkSteel)]);
      standing([
        for (var i = 0; i <= (detailed ? 6 : 2); i++)
          (
            h * .52 + i * h * .16 / (detailed ? 6 : 2),
            i.isEven ? .42 : .37,
            _silver,
          ),
      ]);
      standing([
        (h * .68, .26, _silver),
        (h * .96, .26, _silver),
        (h, .2, _silver),
      ]);
      b.box(w * .06, d * .22, h, h + .1, _black);
    case 'trimmer':
      b.moulded(w, d, 0, h * .82, _blue);
      standing([
        (h * .82, .36, _brass),
        (h * .96, .36, _brass),
        (h, .3, _brass),
      ]);
      b.box(w * .3, d * .06, h, h + .08, _bakelite);
    case 'jack' || 'connector':
      b.block(-w / 2, w / 4, -d / 2, d / 2, 0, h, _black);
      // Hex nut, then the threaded sleeve.
      for (final (from, to, r, color, sides) in [
        (w * .25, w * .32, .42, _silver, 6),
        (w * .32, w / 2, .3, _steel, n),
      ]) {
        b.turned(
          [(from, 1, color), (to, 1, color)],
          rx: d * r,
          ry: h * r,
          cy: h / 2,
          sides: sides,
          axis: 'x',
        );
      }
      b.turned(
        [(w / 2, 1, _black), (w / 2 + .001, 1, _black)],
        rx: d * .16,
        ry: h * .16,
        cy: h / 2,
        sides: n,
        axis: 'x',
      );
    case 'switch':
      b.moulded(w, d, 0, h * .55, const Color(0xff3a4f8a));
      standing([(h * .55, 1, _silver), (h * .68, 1, _silver)], scale: .42);
      b.loft(
        BodyBuilder.ellipse(0, 0, d * .12, d * .12, n),
        h * .68,
        BodyBuilder.ellipse(w * .24, 0, d * .15, d * .15, n),
        h,
        _silver,
      );
    case 'footswitch':
      standing([(0, .96, _steel), (h * .08, 1, _steel), (h * .52, 1, _steel)]);
      standing(
        [(h * .52, 1, _silver), (h * .64, 1, _silver)],
        sides: 6,
        scale: .62,
      );
      standing([
        (h * .64, .34, _silver),
        (h * .86, .34, _silver),
        (h * .86, .46, _silver),
        (h * .95, .44, _silver),
        (h, .24, _silver),
      ]);
    case 'transformer':
      // Steel feet, a stack of laminations and the winding showing each side.
      b.box(w, d * .66, 0, h * .07, _darkSteel);
      final core = d * .56, slices = detailed ? 9 : 1;
      for (var i = 0; i < slices; i++) {
        b.block(
          -w * .42,
          w * .42,
          -core / 2 + i * core / slices,
          -core / 2 + (i + 1) * core / slices,
          h * .07,
          h * .93,
          i.isEven ? const Color(0xff878f97) : const Color(0xff626a72),
        );
      }
      b.block(-w * .44, w * .44, -core / 2, core / 2, h * .93, h, _black);
      for (final s in const [-1.0, 1.0]) {
        List<(double, double)> coil(double k) => [
          (-w * .24 * k, h * .2),
          (-w * .17 * k, h * .16),
          (w * .17 * k, h * .16),
          (w * .24 * k, h * .2),
          (w * .24 * k, h * .8),
          (w * .17 * k, h * .84),
          (-w * .17 * k, h * .84),
          (-w * .24 * k, h * .8),
        ];
        b.prism(
          coil(1),
          s * core / 2,
          s * (d / 2 - .8),
          const Color(0xffe0a62f),
          axis: 'y',
        );
        if (detailed) {
          for (final x in const [-.14, .14]) {
            b.block(
              w * x - .6,
              w * x + .6,
              math.min(s * (d / 2 - .8), s * d / 2),
              math.max(s * (d / 2 - .8), s * d / 2),
              h * .66,
              h * .72,
              _silver,
            );
          }
        }
      }
      if (detailed) {
        for (final x in const [-.45, .45]) {
          for (final y in const [-.22, .22]) {
            b.turned(
              [(h * .07, 1, _silver), (h * .11, 1, _silver)],
              rx: w * .03,
              ry: w * .03,
              cx: w * x,
              cy: d * y,
              sides: 6,
            );
          }
        }
      }
    case 'tube':
      // Socket base, then the glass envelope with its electrodes inside.
      standing([
        (0, .96, _bakelite),
        (h * .02, 1, _bakelite),
        (h * .075, 1, _bakelite),
        (h * .09, .92, _bakelite),
      ]);
      standing([(h * .09, .9, _silver), (h * .125, .9, _silver)]);
      if (detailed) {
        const mica = Color(0xffe2dccb), plate = Color(0xff6a727a);
        for (final x in const [-.2, .2]) {
          b.turned(
            [(h * .125, 1, _silver), (h * .28, 1, _silver)],
            rx: w * .022,
            ry: w * .022,
            cx: w * x,
            sides: 6,
          );
        }
        standing([(h * .28, .62, mica), (h * .295, .62, mica)]);
        standing([
          (h * .31, .44, plate),
          (h * .47, .44, plate),
          (h * .63, .44, plate),
        ], sides: 8);
        standing([(h * .645, .62, mica), (h * .66, .62, mica)]);
        standing([
          (h * .66, .1, const Color(0xffff9a3c)),
          (h * .72, .08, const Color(0xffff9a3c)),
        ]);
        standing([(h * .74, .24, _silver), (h * .755, .24, _silver)]);
      }
      standing([
        for (var i = 0; i <= (detailed ? 7 : 1); i++)
          (h * (.125 + i * .675 / (detailed ? 7 : 1)), .8, _glass),
        (h * .86, .76, _glass),
        (h * .91, .62, _glass),
        (h * .945, .42, _glass),
        (h * .965, .16, _glass),
        (h, .08, _glass),
      ], sides: detailed ? 16 : 8);
    case 'socket':
      standing([
        (0, .96, _ceramic),
        (h * .1, 1, _ceramic),
        (h * .88, 1, _ceramic),
        (h, .93, _ceramic),
      ]);
      standing([(h, .1, _darkSteel), (h + .05, .1, _darkSteel)]);
      for (var i = 0; i < (detailed ? 9 : 0); i++) {
        final angle = math.pi * 2 * i / 10;
        b.turned(
          [(h, 1, _brass), (h + .05, 1, _brass)],
          rx: w * .035,
          ry: d * .035,
          cx: w * .28 * math.cos(angle),
          cy: d * .28 * math.sin(angle),
          sides: 6,
        );
      }
    case 'power':
      // A supply module: its two binding posts face the board.
      b.block(
        -w / 2 + 2.4,
        w / 2,
        -d / 2,
        d / 2,
        0,
        h,
        const Color(0xff2f3943),
      );
      b.block(
        -w / 2 + 2,
        -w / 2 + 2.4,
        -d * .46,
        d * .46,
        h * .08,
        h * .92,
        _steel,
      );
      for (final (y, color) in [(-d * .16, _red), (d * .16, _black)]) {
        b.turned(
          [
            (-w / 2, .7, color),
            (-w / 2 + .4, 1, color),
            (-w / 2 + 1.3, 1, color),
          ],
          rx: 1.3,
          ry: 1.3,
          cx: y,
          cy: h * .42,
          sides: n,
          axis: 'x',
        );
        b.turned(
          [(-w / 2 + 1.3, 1, _brass), (-w / 2 + 2, 1, _brass)],
          rx: .75,
          ry: .75,
          cx: y,
          cy: h * .42,
          sides: 6,
          axis: 'x',
        );
      }
      b.block(
        -w * .1,
        w * .34,
        -d * .3,
        d * .3,
        h,
        h + .12,
        const Color(0xff0f3d33),
      );
      b.block(
        -w * .02,
        w * .24,
        -d * .1,
        d * .1,
        h + .12,
        h + .16,
        const Color(0xff70e0b0),
      );
      b.block(-w * .28, -w * .2, -d * .34, -d * .2, h, h + .3, _red);
    case 'speaker':
      // Lying on its magnet: basket, surround and dust cap.
      standing([
        (0, .5, _darkSteel),
        (h * .35, .5, _darkSteel),
        (h * .36, .4, _steel),
        (h * .85, 1, _black),
        (h * .95, 1, _black),
        (h * .951, .85, _bakelite),
        (h * .952, .3, _steel),
        (h, .12, _steel),
      ]);
    case 'microphone':
      standing([(0, 1, _silver), (h * .97, 1, _silver), (h, .9, _black)]);
    case 'meter':
      b.box(w, d, 0, h, _black);
      b.block(
        -w * .42,
        w * .42,
        d / 2,
        d / 2 + .2,
        h * .3,
        h * .92,
        Colors.white,
      );
    default:
      b.box(w, d, 0, h, const Color(0xffc49a66));
  }
  return b.faces;
}
