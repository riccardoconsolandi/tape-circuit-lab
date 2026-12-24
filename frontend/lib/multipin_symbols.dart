import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'part_types.dart';

/// Textbook symbols for the transformer, the multi-electrode tubes, the audio
/// transducers, the meters and the connectors.
/// The canvas and the SVG export both draw from this one description.
class MultipinSymbol {
  /// Terminal positions, relative to the centre of the part.
  final Map<String, Offset> pins;

  /// Area the wires keep out of.
  final Size halfSize;
  final List<List<Offset>> lines;

  /// Winding polarity marks.
  final List<Offset> dots;

  /// Terminal names, by the top left corner of the text.
  final Map<String, Offset> names;
  final Offset id;

  /// The side lead is on the right, so the name ends left of the symbol.
  final bool nameLeft;

  /// Written upright in the middle of a meter.
  final String letters;
  const MultipinSymbol({
    required this.pins,
    required this.halfSize,
    required this.lines,
    required this.names,
    required this.id,
    this.dots = const [],
    this.letters = '',
    this.nameLeft = false,
  });

  /// Whether a lead leaves this terminal sideways rather than up or down.
  bool sideways(String key) => pins[key]!.dx.abs() > halfSize.width;
}

/// Null for the parts that stay a labelled box.
MultipinSymbol? multipinSymbol(Map part) {
  final id = '${part['id']}';
  if (id.startsWith('F')) return _transformer;
  final model = '${part['model'] ?? ''}'.toLowerCase();
  switch (id.isEmpty ? '' : id[0]) {
    case 'Y':
      return model.startsWith('headphone') ? _headphone : _speaker;
    case 'G':
      return isElectret(model)
          ? _electret
          : isCondenser(model)
          ? _condenser
          : _dynamicMicrophone;
    case 'N':
      return switch (model) {
        'ammeter' => _ammeter,
        'vu' => _vuMeter,
        _ => _voltmeter,
      };
    case 'K':
      return switch (model) {
        'trs' || 'trs-3.5' => _stereoJack,
        'trrs-3.5' => _headsetJack,
        'xlr3' => _xlr,
        'rca' => _rca,
        _ => _monoJack,
      };
  }
  if (!id.startsWith('H')) return null;
  return part['model'] == 'pentode' ? _pentode : _dualTriode(part['i'] != null);
}

List<Offset> _path(List<num> xy) => [
  for (var i = 0; i < xy.length; i += 2)
    Offset(xy[i].toDouble(), xy[i + 1].toDouble()),
];

List<Offset> _arc(Offset centre, double r, double from, double sweep, int n) =>
    [
      for (var i = 0; i <= n; i++)
        centre +
            Offset(
              r * math.cos(from + sweep * i / n),
              r * math.sin(from + sweep * i / n),
            ),
    ];

/// A vertical winding of four humps from y = -24 to 24.
List<Offset> _winding(double x, bool bulgeRight) => [
  for (var hump = 0; hump < 4; hump++)
    ..._arc(
      Offset(x, -18.0 + hump * 12),
      6,
      -math.pi / 2,
      bulgeRight ? math.pi : -math.pi,
      8,
    ),
];

final _transformer = MultipinSymbol(
  pins: const {
    'a': Offset(-60, -24),
    'b': Offset(-60, 24),
    'c': Offset(60, 24),
    'd': Offset(60, -24),
  },
  halfSize: const Size(30, 30),
  lines: [
    _path([-60, -24, -14, -24]),
    _path([-60, 24, -14, 24]),
    _path([60, -24, 14, -24]),
    _path([60, 24, 14, 24]),
    _winding(-14, true),
    _winding(14, false),
    _path([-2, -26, -2, 26]),
    _path([2, -26, 2, 26]),
  ],
  // Dots at P1 and S1, the first node of each coupled inductor in the netlist.
  dots: const [Offset(-21, -17), Offset(21, 17)],
  names: const {
    'a': Offset(-40, -22),
    'b': Offset(-40, 26),
    'c': Offset(28, 26),
    'd': Offset(28, -22),
  },
  id: const Offset(-7, -46),
);

/// A grid: three dashes across a tube centred on [x].
List<List<Offset>> _grid(double x, double y) => [
  _path([x - 14, y, x - 8, y]),
  _path([x - 3, y, x + 3, y]),
  _path([x + 8, y, x + 14, y]),
];

/// A cathode sleeve: the bar with its two turned-down ends.
List<Offset> _cathode(double x, double y) =>
    _path([x - 11, y + 5, x - 11, y, x + 11, y, x + 11, y + 5]);

final _pentode = MultipinSymbol(
  pins: const {
    'a': Offset(0, -60),
    'b': Offset(-60, 12),
    'c': Offset(60, 0),
    'd': Offset(60, -24),
    'e': Offset(-48, 80),
    'f': Offset(0, 80),
    'g': Offset(48, 80),
  },
  halfSize: const Size(46, 46),
  lines: [
    _arc(Offset.zero, 44, 0, 2 * math.pi, 48),
    _path([0, -60, 0, -24]),
    _path([-13, -24, 13, -24]),
    ..._grid(0, -12),
    ..._grid(0, 0),
    ..._grid(0, 12),
    _cathode(0, 22),
    _path([-60, 12, -14, 12]),
    _path([14, 0, 60, 0]),
    _path([14, -12, 36, -12, 36, -24, 60, -24]),
    _path([-11, 27, -24, 27, -24, 46, -48, 66, -48, 80]),
    _path([-7, 37, 0, 29, 7, 37]),
    _path([-7, 37, -7, 46, 0, 54, 0, 80]),
    _path([7, 37, 16, 42, 48, 62, 48, 80]),
  ],
  names: const {
    'a': Offset(5, -58),
    'b': Offset(-58, 14),
    'c': Offset(46, 2),
    'd': Offset(46, -22),
    'e': Offset(-60, 46),
    'f': Offset(-16, 52),
    'g': Offset(36, 44),
  },
  id: const Offset(34, -56),
);

MultipinSymbol _dualTriode(bool tap) => MultipinSymbol(
  pins: const {
    'a': Offset(-30, -60),
    'b': Offset(-80, 0),
    'c': Offset(-80, 80),
    'd': Offset(-40, 80),
    'e': Offset(40, 80),
    'f': Offset(30, -60),
    'g': Offset(80, 0),
    'h': Offset(80, 80),
    'i': Offset(0, 80),
  },
  halfSize: const Size(64, 42),
  lines: [
    // One envelope holding both sections.
    [
      ..._arc(const Offset(22, 0), 40, -math.pi / 2, math.pi, 24),
      ..._arc(const Offset(-22, 0), 40, math.pi / 2, math.pi, 24),
      const Offset(22, -40),
    ],
    for (final side in const [-1.0, 1.0]) ...[
      _path([30 * side, -60, 30 * side, -20]),
      _path([30 * side - 13, -20, 30 * side + 13, -20]),
      ..._grid(30 * side, 0),
      _cathode(30 * side, 16),
      _path([80 * side, 0, 44 * side, 0]),
      _path([
        41 * side,
        21,
        52 * side,
        21,
        52 * side,
        40,
        80 * side,
        62,
        80 * side,
        80,
      ]),
      _path([23 * side, 34, 30 * side, 26, 37 * side, 34]),
      _path([37 * side, 34, 37 * side, 44, 40 * side, 60, 40 * side, 80]),
    ],
    // The two heaters in series, with the centre tap when it is used.
    _path([-23, 34, 23, 34]),
    if (tap) _path([0, 34, 0, 80]),
  ],
  names: const {
    'a': Offset(-48, -58),
    'b': Offset(-78, 2),
    'c': Offset(-82, 44),
    'd': Offset(-36, 48),
    'e': Offset(22, 48),
    'f': Offset(34, -58),
    'g': Offset(66, 2),
    'h': Offset(68, 44),
    'i': Offset(-16, 48),
  },
  id: const Offset(56, -46),
);

/// Coil box and cone, with the leads on the left.
List<List<Offset>> _cone(double width) => [
  _path([-60, -20, -30, -20, -30, -8, -14, -8]),
  _path([-60, 20, -30, 20, -30, 8, -14, 8]),
  _path([-14, -14, 0, -14, 0, 14, -14, 14, -14, -14]),
  _path([0, -14, width, -30, width, 30, 0, 14]),
];

const _speakerPins = {'a': Offset(-60, -20), 'b': Offset(-60, 20)};
const _speakerNames = {'a': Offset(-54, -18), 'b': Offset(-54, 22)};

final _speaker = MultipinSymbol(
  pins: _speakerPins,
  halfSize: const Size(26, 32),
  lines: _cone(20),
  names: _speakerNames,
  id: const Offset(-18, -50),
);

/// A capsule against the ear: the cone is replaced by a cushion.
final _headphone = MultipinSymbol(
  pins: _speakerPins,
  halfSize: const Size(26, 32),
  lines: [
    ..._cone(0).take(3),
    _path([0, -22, 8, -22, 8, 22, 0, 22, 0, -22]),
    _arc(const Offset(8, 0), 20, -math.pi / 2, math.pi, 16),
  ],
  names: _speakerNames,
  id: const Offset(-18, -50),
);

/// Diaphragm bar against the round capsule.
final _capsule = [
  _arc(Offset.zero, 18, 0, 2 * math.pi, 32),
  _path([-18, -20, -18, 20]),
];

/// The two plates of a capacitor capsule.
final _plates = [
  _path([-4, -10, -4, 10]),
  _path([4, -10, 4, 10]),
];

MultipinSymbol _balancedMicrophone(List<List<Offset>> inside) => MultipinSymbol(
  pins: const {'a': Offset(0, 60), 'b': Offset(60, -20), 'c': Offset(60, 20)},
  halfSize: const Size(24, 24),
  lines: [
    ..._capsule,
    ...inside,
    _path([15, -10, 30, -10, 30, -20, 60, -20]),
    _path([15, 10, 30, 10, 30, 20, 60, 20]),
    _path([0, 18, 0, 60]),
  ],
  names: const {
    'a': Offset(-14, 40),
    'b': Offset(34, -36),
    'c': Offset(34, 22),
  },
  id: const Offset(-24, -56),
);

final _dynamicMicrophone = _balancedMicrophone([
  for (var turn = 0; turn < 3; turn++)
    _arc(Offset(0, -8.0 + turn * 8), 4, -math.pi / 2, math.pi, 8),
]);
final _condenser = _balancedMicrophone(_plates);
final _electret = MultipinSymbol(
  pins: const {'a': Offset(60, 0), 'b': Offset(0, 60)},
  halfSize: const Size(24, 24),
  lines: [
    ..._capsule,
    ..._plates,
    _path([18, 0, 60, 0]),
    _path([0, 18, 0, 60]),
  ],
  names: const {'a': Offset(30, -18), 'b': Offset(-34, 40)},
  id: const Offset(-24, -42),
  nameLeft: true,
);

MultipinSymbol _meter(String letters) => MultipinSymbol(
  pins: const {'a': Offset(-60, 0), 'b': Offset(60, 0)},
  halfSize: const Size(24, 24),
  lines: [
    _arc(Offset.zero, 20, 0, 2 * math.pi, 32),
    _path([-60, 0, -20, 0]),
    _path([20, 0, 60, 0]),
  ],
  names: const {'a': Offset(-36, 2), 'b': Offset(26, -18)},
  id: const Offset(-24, -42),
  letters: letters,
);
final _voltmeter = _meter('V'), _ammeter = _meter('A'), _vuMeter = _meter('VU');

/// A spring contact at height [y], bent up or down against the plug.
List<Offset> _contact(double y, double bend) =>
    _path([-80, y, -14, y, -7, y + bend, 0, y]);

/// The sleeve: the bush the plug goes through.
final _bush = _path([16, -28, 24, -28, 24, 28, 16, 28, 16, -28]);

final _monoJack = MultipinSymbol(
  pins: const {'a': Offset(-80, 0), 'b': Offset(80, 0)},
  halfSize: const Size(36, 30),
  lines: [
    _contact(0, 9),
    _bush,
    _path([24, 0, 80, 0]),
  ],
  names: const {'a': Offset(-60, 2), 'b': Offset(32, -18)},
  id: const Offset(-24, -48),
);
final _stereoJack = MultipinSymbol(
  pins: const {'a': Offset(-80, -20), 'b': Offset(-80, 20), 'c': Offset(80, 0)},
  halfSize: const Size(36, 30),
  lines: [
    _contact(-20, 9),
    _contact(20, -9),
    _bush,
    _path([24, 0, 80, 0]),
  ],
  names: const {
    'a': Offset(-60, -18),
    'b': Offset(-60, 22),
    'c': Offset(32, -18),
  },
  id: const Offset(-24, -48),
);
final _headsetJack = MultipinSymbol(
  pins: const {
    'a': Offset(-80, -40),
    'b': Offset(-80, 0),
    'c': Offset(-80, 40),
    'd': Offset(80, 0),
  },
  halfSize: const Size(36, 50),
  lines: [
    _contact(-40, 7),
    _contact(0, 7),
    _contact(40, -7),
    _path([16, -48, 24, -48, 24, 48, 16, 48, 16, -48]),
    _path([24, 0, 80, 0]),
  ],
  names: const {
    'a': Offset(-60, -38),
    'b': Offset(-60, 2),
    'c': Offset(-60, 42),
    'd': Offset(32, -18),
  },
  id: const Offset(-24, -68),
);
final _xlr = MultipinSymbol(
  pins: const {'a': Offset(80, 0), 'b': Offset(-80, -20), 'c': Offset(-80, 20)},
  halfSize: const Size(36, 32),
  lines: [
    _arc(Offset.zero, 30, 0, 2 * math.pi, 40),
    _path([-80, -20, -10, -14]),
    _path([-80, 20, -10, 14]),
    _path([80, 0, 14, 0]),
  ],
  dots: const [Offset(14, 0), Offset(-10, -14), Offset(-10, 14)],
  names: const {
    'a': Offset(38, -18),
    'b': Offset(-74, -17),
    'c': Offset(-74, 22),
  },
  id: const Offset(-24, -50),
);
final _rca = MultipinSymbol(
  pins: const {'a': Offset(-80, 0), 'b': Offset(80, 0)},
  halfSize: const Size(36, 24),
  lines: [
    _arc(Offset.zero, 18, 0, 2 * math.pi, 32),
    _path([-80, 0, 0, 0]),
    _path([18, 0, 80, 0]),
  ],
  dots: const [Offset.zero],
  names: const {'a': Offset(-70, 2), 'b': Offset(32, -18)},
  id: const Offset(-24, -40),
);
