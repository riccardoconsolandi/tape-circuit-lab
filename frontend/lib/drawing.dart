part of 'main.dart';

const mint = TapeTheme.accent,
    ink = TapeTheme.canvas,
    panel = TapeTheme.surface,
    amber = TapeTheme.warning;
Offset center(Json p) => Offset(p['x'].toDouble(), p['y'].toDouble());
const components = <String, (String, num)>{
  'R': ('Resistor • Ω', 1000),
  'C': ('Capacitor • F', 1e-7),
  'L': ('Inductor • H', .001),
  'V': ('Voltage • V', 1),
  'I': ('Current • A', .001),
  'D': ('Diode', 1),
  'Q': ('BJT', 1),
  'J': ('JFET', 1),
  'M': ('MOSFET', 1),
  'P': ('Pot • Ω', 10000),
  'U': ('Op amp', 100000),
  'X': ('Subcircuit', 1),
  'T': ('Triode', 1),
  'A': ('Dual powered op amp', 100000),
  'S': ('Switch • Ω', .01),
  'K': ('Connector', 1),
  'F': ('Transformer • H', 1),
  'H': ('Virtual multisection tube', 1),
  'W': ('Integrated circuit', 1),
  'Y': ('Loudspeaker', 1),
  'G': ('Microphone • Pa', 1),
  'N': ('Meter • Ω', 1e7),
};

/// Ready-made variants: base kind and the fields that differ. All generic models.
const variants = <String, (String, Map<String, Object>)>{
  'zener': ('D', {'model': 'zener-5v1'}),
  'led': ('D', {'model': 'led-red'}),
  'schottky': ('D', {'model': 'schottky'}),
  'germanium': ('D', {'model': 'germanium'}),
  'pnp': ('Q', {'model': 'pnp'}),
  'ge-pnp': ('Q', {'model': 'germanium-pnp'}),
  'comparator': ('A', {'model': 'dual-opamp'}),
  'single-opamp': ('A', {'model': 'single-opamp'}),
  'quad-opamp': ('A', {'model': 'quad-opamp'}),
  'tl072': ('A', {'model': 'tl072'}),
  'comparator-ic': ('W', {'model': 'lm393'}),
  'ota-ic': ('W', {'model': 'lm13700'}),
  'vca-ic': ('W', {'model': 'that2180'}),
  'multiplier-ic': ('W', {'model': 'ad633'}),
  'compandor-ic': ('W', {'model': 'ne570'}),
  'power-amp-ic': ('W', {'model': 'lm386'}),
  'timer-ic': ('W', {'model': 'ne555'}),
  'oscillator-ic': ('W', {'model': 'icl8038'}),
  'bbd-ic': ('W', {'model': 'mn3207', 'value': 40000}),
  'bbd-clock-ic': ('W', {'model': 'mn3102'}),
  'digital-delay-ic': ('W', {'model': 'pt2399', 'value': 113}),
  '7805': ('W', {'model': '7805'}),
  '7812': ('W', {'model': '7812'}),
  '7815': ('W', {'model': '7815'}),
  '7824': ('W', {'model': '7824'}),
  '78l05': ('W', {'model': '78l05'}),
  '7905': ('W', {'model': '7905'}),
  '7912': ('W', {'model': '7912'}),
  '7915': ('W', {'model': '7915'}),
  'lm317': ('W', {'model': 'lm317'}),
  'lm337': ('W', {'model': 'lm337'}),
  'tl431': ('W', {'model': 'tl431'}),
  'logic-ic': ('W', {'model': 'cd4011b'}),
  'analog-switch': ('W', {'model': 'cd4066b'}),
  'optocoupler': ('W', {'model': '4n35'}),
  'temperature-sensor': ('W', {'model': 'lm35', 'value': 25}),
  'cable': ('W', {'model': 'cable', 'value': 3}),
  'rotary': ('S', {'model': 'rotary4', 'position': 0}),
  'rectifier': ('D', {'model': 'rectifier'}),
  'electrolytic': ('C', {'polarized': true}),
  'varicap': ('D', {'model': 'varicap'}),
  'subwoofer': ('Y', {'model': 'dayton-rss315hf-4', 'watts': 400}),
  'headphone': ('Y', {'model': 'headphone-32', 'watts': .05}),
  'condenser': ('G', {'model': 'condenser'}),
  'electret': ('G', {'model': 'electret'}),
  'jack-stereo': ('K', {'model': 'trs'}),
  'jack-mini': ('K', {'model': 'trs-3.5'}),
  'xlr': ('K', {'model': 'xlr3'}),
  'ammeter': ('N', {'model': 'ammeter', 'value': .1}),
  'vu-meter': ('N', {'model': 'vu', 'value': 7500}),
};

/// Folders of the palette, by what a part is for.
List<(String, String, List<String>)> paletteGroups(AppLocalizations l) => [
  ('passive', l.groupPassive, const ['R', 'C', 'electrolytic', 'L', 'P', 'F']),
  ('sources', l.groupSources, const ['V', 'I']),
  (
    'diodes',
    l.groupDiodes,
    const [
      'D',
      'zener',
      'led',
      'schottky',
      'germanium',
      'rectifier',
      'varicap',
    ],
  ),
  ('transistors', l.groupTransistors, const ['Q', 'pnp', 'ge-pnp', 'J', 'M']),
  (
    'amplifiers',
    l.groupAmplifiers,
    const [
      'U',
      'single-opamp',
      'A',
      'quad-opamp',
      'comparator',
      'comparator-ic',
      'ota-ic',
      'vca-ic',
      'multiplier-ic',
      'compandor-ic',
      'power-amp-ic',
      'timer-ic',
      'oscillator-ic',
      'bbd-ic',
      'bbd-clock-ic',
      'digital-delay-ic',
      'W',
      'X',
      '7805',
      '7812',
      '7815',
      '7824',
      '78l05',
      '7905',
      '7912',
      '7915',
      'lm317',
      'lm337',
      'tl431',
    ],
  ),
  (
    'digital',
    l.groupDigital,
    const ['logic-ic', 'analog-switch', 'optocoupler', 'temperature-sensor'],
  ),
  ('tubes', l.groupTubes, const ['T', 'H']),
  ('speakers', l.groupSpeakers, const ['Y', 'headphone']),
  ('microphones', l.groupMicrophones, const ['G', 'condenser', 'electret']),
  (
    'connections',
    l.groupConnections,
    const ['K', 'jack-stereo', 'jack-mini', 'xlr', 'S', 'rotary', 'cable'],
  ),
  ('meters', l.groupMeters, const ['N', 'ammeter', 'vu-meter']),
];

/// Tools that put a part on the sheet, as opposed to Select, Wire and GND.
bool placeable(String tool) =>
    components.containsKey(tool) || variants.containsKey(tool);

/// The name of a tool in the palette and in the status bar.
String toolName(AppLocalizations l, String tool) => switch (tool) {
  'Select' => l.select,
  'Wire' => l.wire,
  'VCC' => l.toolSupply,
  'TP' => l.toolTestPoint,
  'Text' => l.toolText,
  'Area' => l.toolArea,
  _ when variants.containsKey(tool) => variantName(l, tool),
  // The plain microphone of the palette is the dynamic one: say so.
  'G' => l.variantDynamic,
  _ when components.containsKey(tool) =>
    componentGuide(l, tool)?.split('\n').first ??
        components[tool]!.$1.split(' •').first,
  _ => tool,
};

/// Whether [at] is on the body of a part.
bool onPart(Json p, Offset at) {
  final symbol = multipinSymbol(p);
  final d = at - center(p);
  if (symbol == null) return d.distance < 42;
  final half = p['vertical'] == true
      ? symbol.halfSize.flipped
      : symbol.halfSize;
  return d.distance < 42 || d.dx.abs() < half.width && d.dy.abs() < half.height;
}

/// Terminals of every net, by position.
Map<String, List<Offset>> netPins(List parts) {
  final found = <String, List<Offset>>{};
  for (final p in parts) {
    for (final k in pins(p)) {
      found.putIfAbsent(p[k], () => []).add(pin(p, k));
    }
  }
  return found;
}

/// The drawn wire under [at], if any.
WirePiece? wireAt(List parts, Offset at, [double reach = 7]) {
  WirePiece? best;
  for (final piece in wirePieces(schematicWires(parts), netPins(parts))) {
    final gap = piece.nearest(at).$1;
    if (gap < reach) {
      reach = gap;
      best = piece;
    }
  }
  return best;
}

String variantName(AppLocalizations l, String key) => switch (key) {
  'zener' => l.variantZener,
  'led' => l.variantLed,
  'schottky' => l.variantSchottky,
  'germanium' => l.variantGermanium,
  'pnp' => l.variantPnp,
  'ge-pnp' => l.variantGePnp,
  'rectifier' => l.variantRectifier,
  'varicap' => l.variantVaricap,
  'subwoofer' => l.variantSubwoofer,
  'headphone' => l.variantHeadphone,
  'condenser' => l.variantCondenser,
  'electret' => l.variantElectret,
  'jack-stereo' => l.variantJackStereo,
  'jack-mini' => l.variantJackMini,
  'xlr' => l.variantXlr,
  'ammeter' => l.typeAmmeter,
  'vu-meter' => l.typeVu,
  'tl072' => 'TL072',
  'single-opamp' => l.variantSingleOpAmp,
  'quad-opamp' => l.variantQuadOpAmp,
  'comparator-ic' => l.variantAnalogComparator,
  'ota-ic' => l.variantOta,
  'vca-ic' => l.variantVca,
  'multiplier-ic' => l.variantAnalogMultiplier,
  'compandor-ic' => l.variantCompandor,
  'power-amp-ic' => l.variantAudioPowerAmp,
  'timer-ic' => l.variantAnalogTimer,
  'oscillator-ic' => l.variantAnalogOscillator,
  'bbd-ic' => l.variantBbd,
  'bbd-clock-ic' => l.variantBbdClock,
  'digital-delay-ic' => l.variantDigitalDelay,
  'logic-ic' => l.variantLogic,
  'analog-switch' => l.variantAnalogSwitch,
  'optocoupler' => l.variantOptocoupler,
  'temperature-sensor' => l.variantTemperatureSensor,
  'cable' => l.variantCable,
  _ when chipPins.containsKey(key) => key.toUpperCase(),
  'rotary' => l.variantRotary,
  'electrolytic' => l.variantElectrolytic,
  _ => l.variantComparator,
};
const numericFields = [
  'value',
  'position',
  'turns_ratio',
  'coupling',
  'primary_ohms',
  'secondary_ohms',
  'heater_ohms',
];

/// What the value of an integrated circuit stands for, or null when nothing.
String? chipValueName(AppLocalizations l, Object? model) {
  final name = chipBase(model);
  if (name == 'cable') return l.fieldCableMetres;
  if (bbdClocks.contains(name)) return l.fieldBbdFrequency;
  if (name == 'pt2399') return l.fieldDigitalDelay;
  return temperatureSensors.contains(name) ? l.fieldTemperature : null;
}

String fieldName(AppLocalizations l, String key, [String id = '']) =>
    switch (key) {
      'value' => countsDevices(id) ? l.fieldParallel : l.fieldValue,
      'position' => l.fieldPosition,
      'model' => l.fieldModel,
      'provenance' => l.fieldProvenance,
      'turns_ratio' => l.fieldTurnsRatio,
      'coupling' => l.fieldCoupling,
      'primary_ohms' => l.fieldPrimary,
      'secondary_ohms' => l.fieldSecondary,
      'heater_ohms' => l.fieldHeater,
      _ => key,
    };

/// Numbers in engineering notation; the stored value is never rounded.
String fieldText(Json p, String key) =>
    const {'position', 'coupling', 'turns_ratio'}.contains(key) && p[key] is num
    // Pure ratios read as written, not as "500 m".
    ? '${double.parse((p[key] as num).toStringAsPrecision(6))}'
    : numericFields.contains(key)
    ? siValue(
        p[key],
        key == 'value'
            ? unitOf(p['id'])
            : key.endsWith('_ohms')
            ? 'Ω'
            : '',
      )
    : '${p[key] ?? ''}';

int snap(double v) => (v / gridStep).round() * gridStep;

/// Colour of what an assistant asked to show.
const highlight = Color(0xff5bc8ff);

/// Net names drawn with the supply symbol.
final supplyNet = RegExp(r'^v(cc|dd|ee|ss|bb)$');

/// Where each supply symbol goes: the highest terminal of its net.
List<Offset> supplySymbols(List parts) {
  final best = <String, Offset>{};
  for (final p in parts) {
    for (final k in pins(p)) {
      final String n = p[k];
      if (!supplyNet.hasMatch(n)) continue;
      final q = pin(p, k);
      if (best[n] == null || q.dy < best[n]!.dy) best[n] = q;
    }
  }
  return best.values.toList();
}

/// Marked terminals, numbered in the order of the parts.
List<(String, Offset)> testPoints(List parts) => [
  for (final (i, at) in [
    for (final p in parts)
      for (final k in pins(p))
        if ('${p['probes'] ?? ''}'.contains(k)) pin(p, k),
  ].indexed)
    ('TP${i + 1}', at),
];

TextPainter annotationPainter(String text, [double scale = 1]) => TextPainter(
  text: TextSpan(
    text: text,
    style: TextStyle(color: amber, fontSize: 14 * scale),
  ),
  textDirection: TextDirection.ltr,
)..layout();

Rect annotationRect(Map a, [double scale = 1]) =>
    Offset((a['x'] as num).toDouble(), (a['y'] as num).toDouble()) &
    annotationPainter('${a['text']}', scale).size;
List<String> pins(Json p) => [
  for (final key in terminalKeys)
    if (p[key] != null) key,
];
bool multipin(Json p) =>
    p['id'] is String &&
    (p['id'] as String).isNotEmpty &&
    ('ASKHFYGNW'.contains(p['id'][0]) ||
        // An imported subcircuit with another count of pins is a labelled box.
        p['id'][0] == 'X' && (p['c'] == null || p['d'] != null));
double multiHeight(Json p) =>
    math.max(24, ((pins(p).length + 1) ~/ 2) * 10 + 6);
Offset multiPinOffset(Json p, String key) {
  final drawn = multipinSymbol(p)?.pins[key];
  if (drawn != null) return drawn;
  final keys = pins(p);
  final index = keys.indexOf(key), left = (keys.length + 1) ~/ 2;
  final right = keys.length - left;
  final isLeft = index < left;
  final row = isLeft ? index : keys.length - 1 - index;
  final count = isLeft ? left : right;
  return Offset(isLeft ? -chipReach : chipReach, (row - (count - 1) / 2) * 24);
}

/// How far a terminal is from the middle of a symbol with two or three leads.
const leadReach = 40.0;

/// The same for the terminals of the labelled box of a chip or a switch: its
/// pin names need the room, so these keep their length.
const chipReach = 80.0;

/// Terminals as in textbook symbols: control on the left, collector, drain or
/// plate on top, emitter, source or cathode below. The op amp reads from its
/// inputs on the left to the output on the right.
Offset _activeOffset(String kind, String k) => switch ((kind, k)) {
  ('U', 'a') => const Offset(-leadReach, 20),
  ('U', 'b') => const Offset(-leadReach, -20),
  ('U', _) => const Offset(leadReach, 0),
  (_, 'a') => const Offset(0, -leadReach),
  (_, 'b') => const Offset(-leadReach, 0),
  _ => const Offset(0, leadReach),
};
bool _active(Json p) =>
    p['c'] != null &&
    p['id'] is String &&
    (p['id'] as String).isNotEmpty &&
    'QJMTU'.contains(p['id'][0]);

/// The plus beside the positive plate of a polarized capacitor.
const _plusMark = [
  [-17, -11, -9, -11],
  [-13, -15, -13, -7],
];

String _diodeDisplayModel(Json part) {
  final model = (part['model'] ?? '').toString().trim().toLowerCase();
  return RegExp(
        r'^\.model\s+(led|zener|schottky)_library\s+d',
      ).firstMatch(model)?.group(1) ??
      model;
}

/// Cathode bar of the diode families, and the light arrows of a LED.
List<List<int>> _diodeBar(Json p) {
  final model = _diodeDisplayModel(p);
  return [
    if (model.startsWith('zener'))
      [11, -18, 16, -13, 16, 13, 21, 18]
    else if (model.startsWith('schottky'))
      [22, -8, 22, -13, 16, -13, 16, 13, 10, 13, 10, 8]
    else
      [16, -13, 16, 13],
    if (model.startsWith('varicap')) [22, -13, 22, 13],
    if (model.startsWith('led')) ...[
      [-4, -14, 4, -24],
      [-1, -23, 4, -24, 4, -19],
      [5, -14, 13, -24],
      [8, -23, 13, -24, 13, -19],
    ],
  ];
}

Offset pin(Json p, String k) {
  Offset delta = multipin(p)
      ? multiPinOffset(p, k)
      : _active(p)
      ? _activeOffset(p['id'][0], k)
      : switch (k) {
          'a' => const Offset(-leadReach, 0),
          'b' => const Offset(leadReach, 0),
          _ => const Offset(0, leadReach),
        };
  if (p['vertical'] == true) delta = Offset(-delta.dy, delta.dx);
  return center(p) + (p['reversed'] == true ? -delta : delta);
}

const groundSymbol = Rect.fromLTRB(-12, 4, 12, 24);
String _wireKey = '';
WireRoutes _wireRoutes = const WireRoutes([], []);

/// Above this many parts the editor says what gets slower.
const largeCircuit = 500;

/// Above this many parts the wires wait for the end of a drag.
const wiresWait = 150;

/// Wires of the drawing, recomputed only when a part moves or a net changes.
/// While [dragging] on a large schematic the last ones stay in place.
WireRoutes schematicWires(List parts, {bool dragging = false}) {
  if (dragging && parts.length > wiresWait && _wireKey.isNotEmpty) {
    return _wireRoutes;
  }
  final key = [
    for (final p in parts)
      '${p['x']},${p['y']},${p['vertical']},${p['reversed']},'
          '${[for (final k in pins(p)) p[k]].join(' ')}',
  ].join(';');
  if (key == _wireKey) return _wireRoutes;
  final nets = <String, List<Offset>>{};
  final obstacles = <WireObstacle>[];
  for (final p in parts) {
    final o = center(p), turned = p['vertical'] == true;
    final active = _active(p);
    final symbol = multipinSymbol(p);
    final along = symbol != null
        ? symbol.halfSize.width
        : active
        ? 24.0
        : multipin(p) || p['c'] != null
        ? 36.0
        : 26.0;
    final across = symbol != null
        ? symbol.halfSize.height
        : multipin(p)
        ? multiHeight(p)
        : active
        ? (p['id'][0] == 'U' ? 32.0 : 24.0)
        : p['c'] != null
        ? 22.0
        : 18.0;
    final leads = <(Offset, Offset)>[];
    for (final k in pins(p)) {
      final q = pin(p, k);
      if (p[k] == '0') {
        obstacles.add(WireObstacle(groundSymbol.shift(q), const []));
      }
      nets.putIfAbsent(p[k], () => []).add(q);
      final lying = symbol != null
          ? symbol.sideways(k)
          : active && p['id'][0] != 'U'
          ? k == 'b'
          : multipin(p) || active || k != 'c';
      final flat = lying != turned;
      leads.add((q, flat ? Offset(o.dx, q.dy) : Offset(q.dx, o.dy)));
    }
    obstacles.add(
      WireObstacle(
        Rect.fromCenter(
          center: o,
          width: 2 * (turned ? across : along),
          height: 2 * (turned ? along : across),
        ),
        leads,
      ),
    );
  }
  final routes = routeWires(
    nets,
    obstacles,
    focusedSearch: parts.length >= largeCircuit,
  );
  _wireKey = key;
  return _wireRoutes = routes;
}

/// Words already laid out: a large circuit writes thousands on every repaint.
final _words12 = <(String, Color?), TextPainter>{};
TextPainter _laidOut(String s, [Color? color]) {
  if (_words12.length > 8000) _words12.clear();
  return _words12[(s, color)] ??= TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(color: color, fontSize: 12),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
}

void label(Canvas c, String s, Offset o, [Color color = Colors.white]) =>
    _laidOut(s, color).paint(c, o);

// Shared symbol strokes in canonical terminal order. Rotating the geometry
// never changes the circuit's pin assignments.
List<List<int>> _symbol(Json part) {
  final String model = (part['model'] ?? '').toString().toLowerCase();
  switch (part['id'][0]) {
    case 'Q':
      return [
        [-40, 0, -8, 0],
        [-8, -11, -8, 11],
        [0, -40, 0, -13, -8, -5],
        [-8, 5, 0, 13, 0, 40],
        if (model.contains('pnp'))
          [-2, 7, -8, 5, -6, 11]
        else
          [-6, 11, 0, 13, -2, 7],
      ];
    case 'J':
      return [
        [-40, 0, -6, 0],
        [-6, -12, -6, 12],
        [0, -40, 0, -8, -6, -8],
        [-6, 8, 0, 8, 0, 40],
        if (model.contains('pjf'))
          [-8, -4, -14, 0, -8, 4]
        else
          [-13, -4, -7, 0, -13, 4],
      ];
    case 'M':
      // Enhancement device: broken channel, body tied to the source.
      return [
        [-40, 0, -13, 0],
        [-13, -10, -13, 10],
        [-8, -13, -8, -6],
        [-8, -3, -8, 3],
        [-8, 6, -8, 13],
        [0, -40, 0, -9, -8, -9],
        [-8, 9, 0, 9, 0, 40],
        [-8, 0, 0, 0, 0, 9],
        if (model.contains('pmos'))
          [-5, -3, 0, 0, -5, 3]
        else
          [-3, -3, -8, 0, -3, 3],
      ];
    case 'P':
      return [
        [-16, 0, -16, -6, 16, -6, 16, 6, -16, 6, -16, 0],
        [0, 16, 0, 6],
        [-4, 11, 0, 6, 4, 11],
      ];
    case 'U':
      return [
        [-40, -20, -20, -20],
        [-40, 20, -20, 20],
        [24, 0, 40, 0],
        [-20, -30, 24, 0, -20, 30, -20, -30],
        [-15, -14, -8, -14],
        [-15, 13, -8, 13],
        [-11, 10, -11, 17],
      ];
    case 'T':
      return [
        [0, -40, 0, -11],
        [-9, -11, 9, -11],
        [-40, 0, -9, 0],
        [-6, 0, -1, 0],
        [2, 0, 7, 0],
        [-8, 11, -8, 8, 8, 8, 8, 11],
        [0, 8, 0, 40],
      ];
    default:
      return [
        [-16, -16, 16, -16, 16, 16, -16, 16, -16, -16],
      ];
  }
}

Rect _wordRect(String s, Offset at) => at & _laidOut(s).size;

/// Parts whose writing stays upright when the symbol is turned.
bool _upright(Json p) => 'YGNK'.contains(p['id'][0]);

Offset _turned(Json p, Offset at) {
  final q = p['vertical'] == true ? Offset(-at.dy, at.dx) : at;
  return p['reversed'] == true ? -q : q;
}

/// Where a terminal name goes, relative to the centre of the part.
Offset _terminalNameAt(Json p, MultipinSymbol symbol, String key, String name) {
  final written = _wordRect(name, symbol.names[key]!);
  return _turned(p, written.center) -
      Offset(written.width / 2, written.height / 2);
}

/// Where the reference and model go: above, or beside a turned part or one
/// whose lead a wire would take through the name.
Offset _partNameAt(Json p, MultipinSymbol symbol) => p['vertical'] == true
    ? Offset(symbol.halfSize.height + 6, -7)
    : symbol.nameLeft
    ? Offset(
        p['reversed'] == true
            ? symbol.halfSize.width + 6
            : -symbol.halfSize.width -
                  6 -
                  _wordRect(_partLabel(p), Offset.zero).width,
        -7,
      )
    : p['reversed'] == true
    ? Offset(symbol.id.dx, symbol.halfSize.height + 6)
    : symbol.id;

Offset _labelOffset(Json p) => _active(p)
    ? Offset(26, p['id'][0] == 'U' ? -34 : -30)
    : p['vertical']
    ? Offset(
        p['id'][0] == 'D' && _diodeDisplayModel(p).startsWith('led') ? 32 : 22,
        -6,
      )
    : const Offset(-24, -40);

void _strokes(Canvas c, List<List<int>> strokes, Paint pen) {
  for (final stroke in strokes) {
    final path = Path()..moveTo(stroke[0].toDouble(), stroke[1].toDouble());
    for (int i = 2; i < stroke.length; i += 2) {
      path.lineTo(stroke[i].toDouble(), stroke[i + 1].toDouble());
    }
    c.drawPath(path, pen);
  }
}

String _partLabel(Json p) =>
    [p['id'], partValue(p)].where((s) => s != '').join('  ');

/// The space the reference and model of a part take on the sheet.
Rect partNameRect(Json p) {
  final symbol = _upright(p) ? multipinSymbol(p) : null;
  return _wordRect(
    _partLabel(p),
    center(p) + (symbol == null ? _labelOffset(p) : _partNameAt(p, symbol)),
  );
}

/// The project note, wrapped to the width of the circuit and placed above it.
(TextPainter, Offset)? noteBlock(List parts, String notes) {
  if (notes.trim().isEmpty) return null;
  var left = 22.0, top = 80.0, right = 422.0;
  for (final (i, p) in parts.indexed) {
    for (final k in pins(p)) {
      final q = pin(p, k);
      left = i == 0 ? q.dx : math.min(left, q.dx);
      top = i == 0 ? q.dy : math.min(top, q.dy);
      right = i == 0 ? q.dx : math.max(right, q.dx);
    }
    left = math.min(left, center(p).dx);
    top = math.min(top, center(p).dy - 22);
    right = math.max(right, center(p).dx);
  }
  final text = TextPainter(
    text: TextSpan(
      text: notes,
      style: const TextStyle(color: amber, fontSize: 12),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 4,
    ellipsis: '…',
  )..layout(maxWidth: math.max(400, right - left));
  return (text, Offset(left, top - 46 - text.height));
}

Size _dotSheet = Size.zero;
int _dotStep = 0;
List<Offset> _dotPoints = const [];
List<Offset> _dots(Size size, int step) {
  if (size != _dotSheet || step != _dotStep) {
    _dotSheet = size;
    _dotStep = step;
    _dotPoints = [
      for (double x = 0; x < size.width; x += step)
        for (double y = 0; y < size.height; y += step) Offset(x, y),
    ];
  }
  return _dotPoints;
}

class Board extends CustomPainter {
  final List parts;
  final String? selected, wire;
  final String notes;
  Set<String> group = const {};

  /// The wire picked with a click.
  WirePiece? picked;

  /// Only the symbols: the part that follows the pointer.
  bool bare = false;

  /// Parts are being moved: a large schematic keeps its wires until the end.
  bool dragging = false;
  Rect? box;
  final Json? experiment;
  final double progress;

  /// Presentation mode also colours the measured nets.
  bool emphasise = true;
  String Function(String)? regionName;

  /// Parts an assistant asked to show, drawn in a colour of their own.
  Set<String> lit = const {};
  double wireWidth = 1.6, textScale = 1;
  List annotations = const [];
  List areas = const [];
  int? pickedArea;
  final int grid = gridStep;
  Board(
    this.parts,
    this.selected,
    this.wire, [
    this.notes = '',
    this.experiment,
    this.progress = 0,
  ]);
  static Rect _words(String s, Offset at) => _wordRect(s, at);

  /// Reference, model and reading of an audio part or meter.
  String _symbolName(Json p) => p['id'][0] == 'K'
      ? p['id']
      : [
          _partLabel(p),
          ?_meterReading(p),
        ].join(p['vertical'] == true ? '\n' : '  ');

  /// A reading goes to the first terminal of its net where it hides no part
  /// name, symbol or other reading.
  List<(String, Rect)> readingTags() {
    final live = readings();
    if (live.isEmpty) return const [];
    final taken = [
      for (final p in parts) ...[
        if (multipinSymbol(p) case final symbol? when _upright(p)) ...[
          _words(_symbolName(p), center(p) + _partNameAt(p, symbol)),
          for (final (i, key) in pins(p).indexed)
            _words(
              terminalLabels(p)[i],
              center(p) + _terminalNameAt(p, symbol, key, terminalLabels(p)[i]),
            ),
        ] else
          _words(_partLabel(p), center(p) + _labelOffset(p)),
        Rect.fromCenter(center: center(p), width: 44, height: 44),
      ],
    ];
    final tags = <(String, Rect)>[];
    for (final entry in live.entries) {
      final text = '${entry.key}   ${entry.value}';
      final width = _words(text, Offset.zero).width;
      // Above or below, then on the left, then clear of the row of names.
      final shifts = [
        const Offset(5, -36),
        const Offset(5, 6),
        Offset(-width - 7, -36),
        Offset(-width - 7, 6),
        const Offset(5, -58),
        // Short leads leave less room: further out on either side.
        const Offset(5, 28),
        Offset(-width - 7, -58),
        Offset(-width - 7, 28),
      ];
      final spots = [
        for (final shift in shifts)
          for (final p in parts)
            for (final k in pins(p))
              if (p[k] == entry.key) _words(text, pin(p, k) + shift).inflate(2),
      ];
      if (spots.isEmpty) continue;
      final spot = spots.firstWhere(
        (r) => !taken.any(r.overlaps),
        orElse: () => spots.first,
      );
      taken.add(spot);
      tags.add((text, spot));
    }
    return tags;
  }

  /// Polarized capacitors that the last operating point finds the wrong way
  /// round, with the voltage from + to −.
  List<(Json, double)> reversedCapacitors() {
    final d = experiment;
    if (d?['mode'] != 'op') return const [];
    final List nodes = d!['nodes'];
    final List row = d['rows'][0];
    double? at(Object? node) {
      if (node == '0') return 0;
      final i = nodes.indexOf(node);
      return i < 0 ? null : (row[i + 1] as num).toDouble();
    }

    return [
      for (final p in parts)
        if (p['polarized'] == true)
          if ((at(p['a']), at(p['b'])) case (
            final a?,
            final b?,
          ) when a - b < -1e-3)
            (p, a - b),
    ];
  }

  /// What an instrument shows, taken from the last operating point.
  String? _meterReading(Json p) {
    final d = experiment;
    if (d?['mode'] != 'op') return null;
    final Map? shown = d?['meter_readings']?[p['id']];
    return shown == null ? null : meterFigures(shown).firstOrNull?.$2;
  }

  Map<String, String> readings() {
    final d = experiment;
    if (d == null || !['op', 'tran'].contains(d['mode'])) return {};
    final List rows = d['rows'];
    if (rows.isEmpty) return {};
    String volts(num v) => '${v.toStringAsPrecision(5)} V';
    if (d['mode'] == 'op') {
      final List nodes = d['nodes'];
      return {
        for (int i = 0; i < nodes.length; i++)
          nodes[i]: volts(rows.first[i + 1]),
      };
    }
    // Adaptive time steps: take the last sample at or before playback time.
    final t =
        rows.first[0] + progress.clamp(0, 1) * (rows.last[0] - rows.first[0]);
    int lo = 0, hi = rows.length;
    while (lo + 1 < hi) {
      final mid = (lo + hi) ~/ 2;
      if (rows[mid][0] <= t) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    final row = rows[lo];
    return {
      for (final (i, node) in ((d['probes'] as List?) ?? [d['probe']]).indexed)
        node:
            '${volts(row[i + 1])} @ ${(row[0] * 1000).toStringAsPrecision(4)} ms',
    };
  }

  @override
  void paint(Canvas c, Size size) {
    final pen = Paint()..color = sheetDot;
    if (!bare) {
      c.drawRect(Offset.zero & size, Paint()..color = ink);
      paintAreas(c, areas, textScale, pickedArea);
      if (noteBlock(parts, notes) case (final text, final at)) {
        c.save();
        c.translate(at.dx, at.dy);
        c.scale(textScale);
        text.paint(c, Offset.zero);
        c.restore();
      }
      for (final a in annotations) {
        annotationPainter(
          '${a['text']}',
          textScale,
        ).paint(c, annotationRect(a, textScale).topLeft);
      }
      // One call: the sheet of a large circuit holds hundreds of thousands of dots.
      c.drawPoints(
        ui.PointMode.points,
        _dots(size, grid),
        Paint()
          ..color = sheetDot
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }
    final live = readings();
    pen
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    final routes = bare
        ? const WireRoutes([], [])
        : schematicWires(parts, dragging: dragging);
    final shared = <String, int>{};
    for (final p in parts) {
      if (!lit.contains(p['id'])) continue;
      for (final n in {for (final k in pins(p)) p[k] as String}) {
        if (n != '0' && !supplyNet.hasMatch(n)) {
          shared[n] = (shared[n] ?? 0) + 1;
        }
      }
    }
    bool onPath(String net) => (shared[net] ?? 0) > 1;
    // One colour for each electrical node, on every wire and branch of it.
    final colours = netColours([
      for (final p in parts) [for (final k in pins(p)) p[k] as String],
    ], isSupply: supplyNet.hasMatch);
    Color shade(String net) => net == wire
        ? amber
        : onPath(net)
        ? highlight
        : emphasise && live.containsKey(net)
        ? amber
        : colours[net] ?? mint;
    for (final (net, points) in routes.wires) {
      c.drawPath(
        Path()..addPolygon(points, false),
        pen
          ..color = shade(net)
          ..strokeWidth = onPath(net) ? wireWidth + 1.6 : wireWidth,
      );
    }
    pen.strokeWidth = 1.6;
    if (picked case final piece?) {
      c.drawPath(
        Path()..addPolygon(piece.points, false),
        Paint()
          ..color = amber
          ..strokeWidth = 4
          ..style = PaintingStyle.stroke,
      );
    }
    for (final (net, point) in routes.junctions) {
      c.drawCircle(point, 5, Paint()..color = shade(net));
    }
    for (final p in parts) {
      for (final k in pins(p)) {
        final n = p[k], q = pin(p, k);
        pen.color = shade(n);
        if (n == '0') {
          c.drawLine(q, q + const Offset(0, 12), pen);
          for (double j = 0; j < 3; j++) {
            c.drawLine(
              q + Offset(-10 + j * 3, 12 + j * 4),
              q + Offset(10 - j * 3, 12 + j * 4),
              pen,
            );
          }
        } else if (!bare) {
          label(c, n, q + const Offset(5, -19), pen.color);
        }
        c.drawCircle(q, 4, pen);
      }
    }
    for (final p in parts) {
      final o = center(p), id = p['id'], kind = id[0];
      c.save();
      c.translate(o.dx, o.dy);
      if (p['vertical']) c.rotate(math.pi / 2);
      if (p['reversed'] == true) c.rotate(math.pi);
      pen
        ..color = id == selected || group.contains(id)
            ? amber
            : lit.contains(id)
            ? highlight
            : Colors.white
        ..strokeWidth = lit.contains(id) ? 3 : 1.6;
      if (multipinSymbol(p) case final symbol?) {
        for (final line in symbol.lines) {
          c.drawPath(Path()..addPolygon(line, false), pen);
        }
        for (final dot in symbol.dots) {
          c.drawCircle(dot, 3, Paint()..color = pen.color);
        }
        final names = terminalLabels(p);
        for (final (index, key) in pins(p).indexed) {
          if (!_upright(p)) label(c, names[index], symbol.names[key]!, mint);
        }
        if (!_upright(p)) label(c, id, symbol.id, amber);
        c.restore();
        if (_upright(p)) {
          for (final (index, key) in pins(p).indexed) {
            final name = names[index];
            label(c, name, o + _terminalNameAt(p, symbol, key, name), mint);
          }
          label(c, _symbolName(p), o + _partNameAt(p, symbol), amber);
        }
        if (symbol.letters.isNotEmpty) {
          final words = _words(symbol.letters, Offset.zero);
          label(c, symbol.letters, o - words.center);
        }
        continue;
      }
      if (multipin(p)) {
        final height = multiHeight(p);
        c.drawRect(
          Rect.fromLTRB(-36, -height, 36, height),
          Paint()..color = ink,
        );
        c.drawRect(Rect.fromLTRB(-36, -height, 36, height), pen);
        final names = terminalLabels(p);
        for (final (index, key) in pins(p).indexed) {
          final q = multiPinOffset(p, key), edge = q.dx < 0 ? -36.0 : 36.0;
          c.drawLine(q, Offset(edge, q.dy), pen);
          // Names inside the box sit on their pin, clear of its top edge.
          label(
            c,
            names[index],
            Offset(q.dx < 0 ? -32 : 38, q.dy - (q.dx < 0 ? 8 : 15)),
            mint,
          );
        }
        label(c, id, Offset(-10, -height - 16), amber);
        c.restore();
        continue;
      }
      final double w = kind == 'C'
          ? 5
          : kind == 'R' || kind == 'L'
          ? 24
          : 16;
      if (!_active(p)) {
        for (final s in [-1.0, 1.0]) {
          c.drawLine(Offset(s * leadReach, 0), Offset(s * w, 0), pen);
        }
      }
      if (kind == 'R') {
        c.drawRect(const Rect.fromLTRB(-24, -8, 24, 8), pen);
      } else if (kind == 'C' && p['polarized'] == true) {
        // Straight plate and a plus on the positive side, curved plate after.
        c.drawLine(const Offset(-5, -16), const Offset(-5, 16), pen);
        c.drawPath(
          Path()
            ..moveTo(10, -16)
            ..quadraticBezierTo(0, 0, 10, 16),
          pen,
        );
        _strokes(c, _plusMark, pen);
      } else if (kind == 'C') {
        for (final s in [-5.0, 5.0]) {
          c.drawLine(Offset(s, -16), Offset(s, 16), pen);
        }
      } else if (kind == 'L') {
        for (double x = -24; x < 24; x += 12) {
          c.drawArc(Rect.fromLTWH(x, -6, 12, 12), math.pi, math.pi, false, pen);
        }
      } else if (kind == 'D') {
        c.drawPath(
          Path()
            ..moveTo(-16, -13)
            ..lineTo(16, 0)
            ..lineTo(-16, 13)
            ..close(),
          pen,
        );
        _strokes(c, _diodeBar(p), pen);
      } else if (p['c'] != null) {
        if ('QJMT'.contains(kind)) {
          c.drawCircle(Offset.zero, 20, Paint()..color = ink);
          c.drawCircle(Offset.zero, 20, pen);
        }
        _strokes(c, _symbol(p), pen);
        if (!_active(p)) {
          c.drawLine(const Offset(0, 16), const Offset(0, leadReach), pen);
        }
        if (kind == 'X') label(c, kind, const Offset(-5, -9), amber);
        for (final k in pins(p)) {
          if (kind == 'U') break; // The symbol already says it.
          label(c, pinNames[kind]![pins(p).indexOf(k)], switch (k) {
            'a' when _active(p) => const Offset(5, -40),
            'b' when _active(p) => const Offset(-34, 3),
            _ when _active(p) => const Offset(-14, 22),
            'a' => const Offset(-38, 3),
            'b' => const Offset(26, 3),
            _ => const Offset(-14, 22),
          }, mint);
        }
      } else {
        c.drawCircle(Offset.zero, 16, pen);
        label(c, kind == 'V' ? '+  −' : '→', const Offset(-10, -8));
      }
      c.restore();
      label(c, _partLabel(p), o + _labelOffset(p), pen.color);
    }
    pen
      ..strokeWidth = 1.6
      ..color = supplyColour;
    for (final q in supplySymbols(parts)) {
      c.drawLine(q, q + const Offset(0, -22), pen);
      c.drawLine(q + const Offset(-10, -22), q + const Offset(10, -22), pen);
    }
    for (final (name, q) in testPoints(parts)) {
      c.drawCircle(q, 8, pen..color = amber);
      label(c, name, q + const Offset(8, 4), amber);
    }
    final details = experiment?['operating_point_details'];
    final solved = details is Map ? details['components'] : null;
    if (solved is Map) {
      for (final p in parts) {
        final region = (solved[p['id']] as Map?)?['region'];
        if (region is! String) continue;
        final text = regionName?.call(region) ?? region;
        final loc = center(p) + Offset(-26 - 8.0 * text.length, 22);
        c.drawRect(loc & Size(8.0 * text.length, 18), Paint()..color = panel);
        label(c, text, loc, amber);
      }
    }
    for (final (p, volts) in reversedCapacitors()) {
      final text = '${p['id']}  ${siValue(volts, 'V', digits: 3)}  !';
      final loc = center(p) + const Offset(-30, 22);
      final spot = _words(text, loc).inflate(2);
      c.drawRect(spot, Paint()..color = panel);
      label(c, text, loc, const Color(0xffff6b6b));
    }
    for (final (text, spot) in readingTags()) {
      c.drawRect(spot, Paint()..color = panel);
      label(c, text, spot.topLeft + const Offset(2, 2), amber);
    }
    final r = box;
    if (r != null) {
      c.drawRect(r, Paint()..color = amber.withAlpha(30));
      c.drawRect(
        r,
        Paint()
          ..color = amber
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
  }

  @override
  bool shouldRepaint(Board old) =>
      old.experiment != experiment ||
      old.dragging != dragging ||
      old.progress != progress ||
      old.notes != notes ||
      old.parts != parts ||
      old.selected != selected ||
      old.group != group ||
      old.box != box ||
      old.picked != picked ||
      old.lit != lit ||
      old.wireWidth != wireWidth ||
      old.textScale != textScale ||
      old.annotations != annotations ||
      old.areas != areas ||
      old.grid != grid ||
      old.wire != wire;
}

/// What the active tool holds: the part about to be placed, the wire being
/// drawn or the ground symbol. It follows the pointer without a rebuild.
class ToolGhost extends CustomPainter {
  ToolGhost({
    required this.tool,
    required this.pointer,
    required this.pins,
    required this.part,
    required this.from,
  }) : super(repaint: pointer);
  final String tool;
  final ValueListenable<Offset?> pointer;
  final Map<String, List<Offset>> pins;
  final Json Function(Offset at) part;
  final Offset? from;

  @override
  void paint(Canvas c, Size size) {
    final at = pointer.value;
    if (at == null) return;
    if (placeable(tool)) {
      final held = part(at);
      c.saveLayer(
        Rect.fromCenter(center: center(held), width: 480, height: 360),
        Paint()..color = Colors.white.withValues(alpha: .7),
      );
      (Board([held], held['id'], null)..bare = true).paint(c, size);
      c.restore();
      return;
    }
    if (!const ['Wire', 'GND', 'VCC', 'TP'].contains(tool)) return;
    final pen = Paint()
      ..color = amber
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    Offset? target;
    for (final q in pins.values.expand((v) => v)) {
      if ((q - at).distance < 15) target = q;
    }
    if (target != null) c.drawCircle(target, 9, pen);
    final end = target ?? at;
    if (tool == 'GND') {
      c.drawLine(end, end + const Offset(0, 12), pen);
      for (double j = 0; j < 3; j++) {
        c.drawLine(
          end + Offset(-10 + j * 3, 12 + j * 4),
          end + Offset(10 - j * 3, 12 + j * 4),
          pen,
        );
      }
      return;
    }
    final start = from;
    if (tool == 'Wire' && start != null) {
      c.drawCircle(start, 9, pen);
      c.drawPath(
        Path()..addPolygon([start, Offset(end.dx, start.dy), end], false),
        pen,
      );
    }
  }

  @override
  bool shouldRepaint(ToolGhost old) => true;
}

/// The raw rows stay untouched. Each occupied logical pixel column retains
/// its first sample, both extrema and its final sample in acquisition order.
List plotEnvelope(List rows, int channel, double Function(List) px) {
  final display = [];
  for (int first = 0; first < rows.length;) {
    final bin = px(rows[first]).floor();
    int low = first, high = first, end = first + 1;
    while (end < rows.length && px(rows[end]).floor() == bin) {
      final num y = rows[end][channel];
      if (y < rows[low][channel]) low = end;
      if (y > rows[high][channel]) high = end;
      end++;
    }
    display.add(rows[first]);
    final a = math.min(low, high), b = math.max(low, high);
    if (a > first && a < end - 1) display.add(rows[a]);
    if (b > a && b < end - 1) display.add(rows[b]);
    if (end - 1 > first) display.add(rows[end - 1]);
    first = end;
  }
  return display;
}

// Immutable API rows are shared across cursor repaints. Keep a single viewport
// per channel, released together with the original result.
typedef _Viewport = (double, double, double, double);
final _envelopes = Expando<Map<int, (_Viewport, List)>>();

List _visible(
  List rows,
  int column,
  _Viewport viewport,
  double Function(List) px,
) {
  final cache = _envelopes[rows] ??= {};
  if (cache[column]?.$1 != viewport) {
    // One sample beyond each edge keeps the line running to the border.
    final low = 88.0, high = 88 + viewport.$1;
    var first = 0, last = rows.length;
    while (first + 1 < last && px(rows[first + 1]) < low) {
      first++;
    }
    while (last - 1 > first && px(rows[last - 2]) > high) {
      last--;
    }
    final window = first == 0 && last == rows.length
        ? rows
        : rows.sublist(first, last);
    cache[column] = (
      viewport,
      window.length <= viewport.$1 * 2 || window.any((r) => r[column] == null)
          ? window
          : plotEnvelope(window, column, px),
    );
  }
  return cache[column]!.$2;
}

/// Axis reading: rounding noise beside [span] is zero, and very large or small
/// numbers use engineering prefixes instead of exponents.
String axisNumber(num v, num span) {
  if (v == 0 || v.abs() < span.abs() * 1e-6) return '0';
  // Nearly equal values need more digits, or every tick reads the same.
  final digits = span == 0
      ? 4
      : (math.log(v.abs() / span.abs()) / math.ln10 + 3).ceil().clamp(4, 10);
  // A tick just under 10000 rounds up into an exponent: the prefix reads better.
  final plain = v.toStringAsPrecision(digits);
  return v.abs() >= 1e4 || v.abs() < 1e-3 || plain.contains('e')
      ? siValue(v, '', digits: digits)
      : plain;
}

class Plot extends CustomPainter {
  final Json data;
  final Json? reference;
  final double? cursor;
  final PlotView view;

  /// Reading under the pointer at a horizontal value, set by the panel that
  /// knows the units of the channels.
  final String Function(double)? read;
  Plot(
    this.data, [
    this.reference,
    this.cursor,
    this.view = const PlotView(),
    this.read,
  ]);

  /// Interface wording of the header, set by the panel that shows the plot.
  static String Function(String) say = (text) => text;
  static String Function(String) modeName = (mode) => mode.toUpperCase();
  static Map<String, String> lineNames = const {};

  /// The header as it was worded for this painter: a new language repaints it.
  final String _wording = modeName('ac');

  /// Modes whose first channel is never negative, so a log scale applies.
  static const positive = {'noise', 'fft', 'imd', 'impedance', 'zout'};

  static Color colourOf(int channel, PlotView view) =>
      view.colors[channel] ?? plotColors[(channel - 1) % plotColors.length];

  /// The result and, when comparable, the pinned one.
  static List<List> tracesOf(Json data, Json? reference) => [
    data['rows'],
    if (reference != null &&
        reference['mode'] == data['mode'] &&
        (reference['rows'] as List).isNotEmpty &&
        reference['rows'][0].length == data['rows'].first.length &&
        jsonEncode(reference['probes']) == jsonEncode(data['probes']) &&
        jsonEncode(reference['series']) == jsonEncode(data['series']))
      reference['rows'],
  ];

  @override
  void paint(Canvas c, Size s) {
    c.clipRect(Offset.zero & s);
    c.drawRect(Offset.zero & s, Paint()..color = ink);
    final mode = data['mode'];
    final List rows = data['rows'];
    final rev = data['revision'] ?? '–';
    if (rows.isEmpty) return;
    if (mode == 'op') {
      final List nodes = data['nodes'];
      label(c, 'OP   ·   Rev $rev', const Offset(14, 4), mint);
      final n = math.max(1, ((s.height - 24) / 23).floor());
      for (int i = 0; i < nodes.length; i++) {
        label(
          c,
          'V(${nodes[i]})   ${rows.first[i + 1].toStringAsPrecision(7)} V',
          Offset(20 + (i ~/ n) * 240, 26 + (i % n) * 22),
          mint,
        );
      }
      return;
    }
    const units = {
      'dc': 'V → V',
      'noise': 'Hz → V/√Hz',
      'hum': 'Hz → V rms',
      'spectrum': 'Hz → dBV, noise in 1 Hz bands',
      'parameter': 'SI → V',
      'temperature': '°C → V',
      'monte': 'Trial → V',
      'current': 'ms → A',
      'ac': 'Hz → dB / °',
      'impedance': 'Hz → Ω / °',
      'tran': 'ms → V',
      'audio': 'ms → V',
      'fft': 'Hz (log shifted by one bin) → V peak',
      'imd': 'Hz (log shifted by one bin) → V peak',
      'group_delay': 'Hz → s',
      'sensitivity': 'Component → relative sensitivity',
      'zout': 'Hz → Ω / °',
      'power': 'ms → W',
      'energy': 'ms → J',
      'headroom': 'ms → V',
      'curves': 'V → A',
    };
    final unit = say(
      mode == 'fft' && data['spectrum_unit'] == 'V² rms'
          ? 'Hz (log shifted by one bin) → V² rms'
          : units[mode] ?? '',
    );
    final traces = tracesOf(data, reference);
    final multi = _pairModes.contains(mode);
    final shared = !multi && rows.first.length > 2;
    final decibels = const {'ac', 'spectrum'}.contains(resultKind(data));
    final lines = plotLines(data);
    final List murmur = data['disturbance']?['rows'] ?? const [];
    final channels = plotChannels(data);
    if (s.width - 178 <= 0 || s.height < 100) return;
    final axis = PlotAxis(data, traces, view, s.width);
    final PlotAxis(:left, :right, :width, :shift, :time) = axis;
    double px(List r) => axis.pixel(r[0]);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final tickCount = math.max(1, (width / 95).floor());
    final decades = axis.log && shift == 0
        ? decadeTicks(left, right)
        : const <double>[];
    final stride = math.max(1, (decades.length / (tickCount + 1)).ceil());
    final xTicks = decades.length < 2
        ? niceTicks(left, right, tickCount)
        : [for (var i = 0; i < decades.length; i += stride) decades[i]];
    for (final v in xTicks) {
      final dx = 88 + width * (v - left) / math.max(1e-14, right - left);
      label(
        c,
        axis.log ? axisNumber(axis.raw(v), 0) : axisNumber(v, right - left),
        Offset(dx - 18, s.height - 21),
      );
      c.drawLine(Offset(dx, 40), Offset(dx, s.height - 28), pen..color = panel);
    }
    // Load line of the external circuit and the solved operating point.
    final overlay = <List>[...?(data['load_line'] as List?)?.cast<List>()];
    final point = data['operating_point'] as List?;
    final plotted = [
      for (final (j, _) in channels)
        if (!view.hidden.contains(j)) j,
    ];
    for (final j in plotted) {
      final logY = view.logY && j == 1 && positive.contains(mode);
      double value(List r, int j) => decibels && (j == 1 || !multi)
          ? _decibel(r[j])
          : logY
          ? math.log(math.max(1e-18, r[j])) / math.ln10
          : (r[j] ?? double.nan).toDouble();
      double y(List r) => value(r, j);
      String level(double v, double span) => mode == 'curves'
          ? siValue(v, 'A', digits: 4)
          : logY
          ? axisNumber(math.pow(10, v), 0)
          : axisNumber(v, span);
      final shown = [
        for (final source in traces)
          _visible(source, j, (width, left, right, shift), px),
      ];
      // One vertical scale for simultaneous voltages, over the visible samples.
      final vs = shared
          ? [
              for (final k in plotted)
                for (final source in traces)
                  for (final r in _visible(source, k, (
                    width,
                    left,
                    right,
                    shift,
                  ), px))
                    value(r, k),
              for (final p in overlay)
                if (p[0] >= left && p[0] <= right) (p[1] as num).toDouble(),
            ]
          : [
              for (final r in shown.expand((r) => r))
                if (y(r).isFinite) y(r),
            ];
      if (vs.isEmpty) continue;
      // Disturbances share the scale of the first curve.
      final beside = j == 1 && plotted.first == 1;
      double scaled(num v) => decibels
          ? _decibel(v)
          : logY
          ? math.log(math.max(1e-18, v)) / math.ln10
          : v.toDouble();
      if (beside) {
        for (final (f, v, _) in lines) {
          final dx = axis.pixel(f);
          if (dx >= 88 && dx <= 88 + width) vs.add(scaled(v));
        }
        for (final row in murmur) {
          final dx = px(row);
          if (dx >= 88 && dx <= 88 + width) vs.add(scaled(row[1]));
        }
      }
      var lo = vs.reduce(math.min), hi = vs.reduce(math.max);
      (lo, hi) = readableAxisRange(lo, hi, zeroSpan: decibels || multi ? 2 : 1);
      (lo, hi) = (lo + (hi - lo) * view.y.$1, lo + (hi - lo) * view.y.$2);
      final color = colourOf(j, view);
      final dx = j == 1 || shared ? 10.0 : s.width - 80;
      final scale = !shared || j == plotted.first;
      if (scale) {
        final count = math.max(2, ((s.height - 68) / 35).floor());
        final ticks = niceTicks(lo, hi, count);
        for (final tick in ticks) {
          final y = 40 + (s.height - 68) * (hi - tick) / (hi - lo);
          label(c, level(tick, hi - lo), Offset(dx, y - 7), color);
          if (j == plotted.first) {
            c.drawLine(
              Offset(88, y),
              Offset(88 + width, y),
              pen..color = panel,
            );
          }
        }
      }
      if (shared) {
        label(c, channels[j - 1].$2, Offset(14.0 + 95 * (j - 1), 20), color);
      }
      c.save();
      c.clipRect(Rect.fromLTRB(88, 38, 88 + width, s.height - 26));
      for (final trace in shown.reversed) {
        final path = Path();
        var open = false;
        for (final row in trace) {
          final v = y(row);
          if (!v.isFinite) {
            open = false; // Undefined samples leave a gap.
            continue;
          }
          final b = 40 + (s.height - 68) * (hi - v) / math.max(1e-18, hi - lo);
          open ? path.lineTo(px(row), b) : path.moveTo(px(row), b);
          open = true;
        }
        c.drawPath(
          path,
          pen
            ..color = trace == shown.first ? color : color.withAlpha(100)
            ..strokeWidth = 1.8,
        );
      }
      if (beside && (lines.isNotEmpty || murmur.isNotEmpty)) {
        double down(num v) =>
            40 + (s.height - 68) * (hi - scaled(v)) / math.max(1e-18, hi - lo);
        if (murmur.isNotEmpty) {
          c.drawPath(
            Path()..addPolygon([
              for (final row in murmur) Offset(px(row), down(row[1])),
            ], false),
            pen
              ..color = lineColors['hum']!.withAlpha(170)
              ..strokeWidth = 1.2,
          );
        }
        for (final (f, v, kind) in lines) {
          final dx = axis.pixel(f), top = down(v);
          c.drawLine(
            Offset(dx, top),
            Offset(dx, s.height - 28),
            pen
              ..color = lineColors[kind]!
              ..strokeWidth = kind == 'signal' ? 2.4 : 1.6,
          );
          c.drawCircle(
            Offset(dx, top),
            2.4,
            Paint()..color = lineColors[kind]!,
          );
        }
      }
      if (j == plotted.first && mode == 'curves') {
        Offset at(List p) => Offset(
          px(p),
          40 + (s.height - 68) * (hi - p[1]) / math.max(1e-18, hi - lo),
        );
        if (overlay.length > 1) {
          c.drawPath(
            Path()..addPolygon([for (final p in overlay) at(p)], false),
            pen
              ..color = Colors.white
              ..strokeWidth = 1.2,
          );
        }
        if (point != null) {
          c.drawCircle(at(point), 5, Paint()..color = Colors.white);
        }
      }
      c.restore();
    }
    for (final (name, at) in [('A', view.a), ('B', view.b)]) {
      if (at == null) continue;
      final dx = axis.pixel(at);
      if (dx < 87 || dx > 89 + width) continue;
      c.drawLine(
        Offset(dx, 40),
        Offset(dx, s.height - 28),
        pen
          ..color = name == 'A' ? mint : amber
          ..strokeWidth = 1,
      );
      label(c, name, Offset(dx + 3, 40), pen.color);
    }
    if (lines.isNotEmpty && cursor == null) {
      var dx = 88.0;
      for (final kind in lineColors.keys) {
        if (!lines.any((line) => line.$3 == kind)) continue;
        final name = '●  ${lineNames[kind] ?? kind}';
        label(c, name, Offset(dx, 21), lineColors[kind]!);
        dx += 24 + name.length * 7;
      }
    }
    String target(Json d) {
      if (mode == 'current' || mode == 'impedance') return say('drive port');
      if (mode == 'curves') {
        return '${d['part']}';
      }
      if (mode == 'family') return '${d['part']} → V(${d['probe']})';
      return 'V(${d["probe"]})';
    }

    final comparison = traces.length == 2
        ? '  ·  dim  ${target(reference!)}  Rev ${reference!["revision"] ?? "–"}'
        : '';
    // Name of the analysis, what it reads, then the details, each its own style.
    TextPainter(
        text: TextSpan(
          style: const TextStyle(fontSize: 10, color: Color(0xff9fb4c8)),
          children: [
            TextSpan(
              text: modeName('$mode'),
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            TextSpan(
              text: '   ${target(data)}',
              style: const TextStyle(fontWeight: FontWeight.w600, color: mint),
            ),
            TextSpan(text: '   Rev $rev    $unit$comparison'),
          ],
        ),
        textDirection: TextDirection.ltr,
      )
      ..layout()
      ..paint(c, const Offset(14, 5));
    if (cursor != null && cursor! >= 88 && cursor! <= 88 + width) {
      final row = plotRow(rows, axis.raw(axis.axisAt(cursor!)))!;
      c.drawLine(
        Offset(px(row), 40),
        Offset(px(row), s.height - 28),
        pen..color = Colors.white54,
      );
      final readout = read?.call(row[0].toDouble()) ?? '';
      label(c, readout, const Offset(14, 21));
    }
  }

  @override
  bool shouldRepaint(Plot old) =>
      old._wording != _wording ||
      old.data != data ||
      old.reference != reference ||
      old.cursor != cursor ||
      old.view != view;
}

/// The part of the sheet that holds the drawing, with room for names, values and
/// ground symbols. Null when there is nothing on it.
Rect? drawingBounds(
  List parts,
  String note,
  List annotations, [
  double textScale = 1,
  List areas = const [],
]) {
  final points = [
    for (final p in parts)
      if (p['x'] is num && p['y'] is num)
        for (final k in pins(p)) pin(p, k),
  ];
  if (points.isEmpty) return null;
  var box = Rect.fromPoints(points.first, points.first);
  for (final q in points) {
    box = box.expandToInclude(Rect.fromPoints(q, q));
  }
  if (noteBlock(parts, note) case (final text, final at)) {
    box = box.expandToInclude(at & text.size);
  }
  for (final a in annotations) {
    box = box.expandToInclude(annotationRect(a, textScale));
  }
  for (final a in areas) {
    box = box.expandToInclude(areaRect(a));
  }
  box = Rect.fromLTRB(
    box.left - 40,
    box.top - 40,
    box.right + 90,
    box.bottom + 40,
  );
  for (final p in parts) {
    if (p['x'] is num && p['y'] is num) {
      box = box.expandToInclude(partNameRect(p).inflate(10));
    }
  }
  return box;
}

String schematicSvg(
  List parts,
  String notes, [
  List annotations = const [],
  double wireWidth = 1.6,
  double textScale = 1,
  List areas = const [],
]) {
  final width = parts.fold(
    2000.0,
    (double extent, p) => math.max(extent, center(p).dx + 400),
  );
  final height = parts.fold(
    1400.0,
    (double extent, p) => math.max(extent, center(p).dy + 400),
  );
  var frame =
      drawingBounds(parts, '', annotations, textScale, areas) ??
      Rect.fromLTWH(0, 0, width, height);
  if (notes.isNotEmpty) {
    final lines = notes.split('\n');
    final longest = lines.map((line) => line.length).reduce(math.max);
    frame = frame.expandToInclude(
      Rect.fromLTWH(2, 8, 40 + longest * 7, 20 + lines.length * 16),
    );
  }
  final Rect(left: x0, top: y0, width: w0, height: h0) = frame;
  final xml = StringBuffer(
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="$x0 $y0 $w0 $h0" width="$w0" height="$h0"><rect x="$x0" y="$y0" width="$w0" height="$h0" fill="#10171f"/>',
  );
  const green = '#78e6c1';
  void path(String d) => xml.write('<path d="$d"/>');
  void text(
    String s,
    num x,
    num y, [
    String color = 'white',
    double size = 12,
  ]) {
    final safe = const HtmlEscape().convert(
      s.replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), ''),
    );
    xml.write(
      '<text x="$x" y="$y" font-family="sans-serif" font-size="$size" stroke="none" fill="$color">$safe</text>',
    );
  }

  for (final a in areas) {
    final box = areaRect(a);
    final colour = areaColours[a['color']] ?? areaColours['blue']!;
    final hex =
        '#${(colour.toARGB32() & 0xffffff).toRadixString(16).padLeft(6, '0')}';
    final line = a['border'] == 'thin' ? 1.2 : 3;
    final dash = a['border'] == 'dashed' ? ' stroke-dasharray="11 7"' : '';
    xml.write(
      '<rect x="${box.left}" y="${box.top}" width="${box.width}" height="${box.height}" rx="10" fill="$hex" fill-opacity="0.1" stroke="$hex" stroke-width="$line"$dash/>',
    );
    text('${a['name']}', box.left + 8, box.top + 19, hex, 13 * textScale);
  }

  for (final (i, line) in notes.split('\n').indexed) {
    text(line, 22, 28 + i * 16, '#ffb567');
  }
  for (final a in annotations) {
    text(
      '${a['text']}',
      a['x'],
      (a['y'] as num) + 13 * textScale,
      '#ffb567',
      12 * textScale,
    );
  }
  xml.write('<g fill="none" stroke="$green" stroke-width="1.6">');
  for (final q in supplySymbols(parts)) {
    path('M${q.dx} ${q.dy} v-22 M${q.dx - 10} ${q.dy - 22} h20');
  }
  for (final (name, q) in testPoints(parts)) {
    xml.write('<circle cx="${q.dx}" cy="${q.dy}" r="8" stroke="#ffb567"/>');
    text(name, q.dx + 8, q.dy + 16, '#ffb567');
  }
  final routes = schematicWires(parts);
  xml.write('<g stroke-width="$wireWidth">');
  for (final (_, points) in routes.wires) {
    path('M${[for (final p in points) '${p.dx} ${p.dy}'].join(' L')}');
  }
  xml.write('</g>');
  for (final (_, point) in routes.junctions) {
    xml.write(
      '<circle cx="${point.dx}" cy="${point.dy}" r="5" fill="$green"/>',
    );
  }
  for (final p in parts) {
    for (final k in pins(p)) {
      final q = pin(p, k), n = p[k];
      final x = q.dx, y = q.dy;
      xml.write('<circle cx="$x" cy="$y" r="4"/>');
      if (n == '0') {
        path('M$x $y v12 h-10 h20 m-17 4 h14 m-11 4 h8');
      } else {
        text(n, x + 5, y - 7, green);
      }
    }
  }
  xml.write('</g>');
  for (final p in parts) {
    final id = p['id'], kind = id[0], o = center(p);
    final angle = (p['vertical'] ? 90 : 0) + (p['reversed'] == true ? 180 : 0);
    xml.write(
      '<g transform="translate(${o.dx} ${o.dy}) rotate($angle)" stroke="white" fill="none" stroke-width="1.6">',
    );
    if (multipinSymbol(p) case final symbol?) {
      for (final line in symbol.lines) {
        final points = [
          for (final q in line)
            '${q.dx.toStringAsFixed(2)} ${q.dy.toStringAsFixed(2)}',
        ];
        path('M${points.join(' L')}');
      }
      for (final dot in symbol.dots) {
        xml.write(
          '<circle cx="${dot.dx}" cy="${dot.dy}" r="3" fill="white" stroke="none"/>',
        );
      }
      final names = terminalLabels(p);
      for (final (index, key) in pins(p).indexed) {
        if (_upright(p)) continue;
        final at = symbol.names[key]!;
        text(names[index], at.dx, at.dy + 11, green);
      }
      xml.write('</g>');
      var called = symbol.id;
      if (_upright(p)) {
        for (final (index, key) in pins(p).indexed) {
          final at = o + _terminalNameAt(p, symbol, key, names[index]);
          text(names[index], at.dx, at.dy + 11, green);
        }
        called = _partNameAt(p, symbol);
      }
      text(_partLabel(p), o.dx + called.dx, o.dy + called.dy + 11);
      if (symbol.letters.isNotEmpty) {
        text(symbol.letters, o.dx - 4 * symbol.letters.length, o.dy + 4);
      }
      continue;
    }
    if (multipin(p)) {
      final height = multiHeight(p);
      xml.write(
        '<rect x="-36" y="${-height}" width="72" height="${2 * height}" fill="#10171f"/>',
      );
      final names = terminalLabels(p);
      for (final (index, key) in pins(p).indexed) {
        final q = multiPinOffset(p, key), edge = q.dx < 0 ? -36 : 36;
        path('M${q.dx} ${q.dy} H$edge');
        text(
          names[index],
          q.dx < 0 ? -32 : 38,
          q.dy + (q.dx < 0 ? 4 : -4),
          green,
        );
      }
      xml.write('</g>');
      text(_partLabel(p), o.dx - 24, o.dy - height - 16);
      continue;
    }
    final w = kind == 'C'
        ? 5
        : 'RL'.contains(kind)
        ? 24
        : 16;
    if (!_active(p)) path('M-40 0 H-$w M40 0 H$w');
    if (kind == 'C' && p['polarized'] == true) {
      path('M-5 -16 v32 M10 -16 Q0 0 10 16');
      for (final stroke in _plusMark) {
        path('M${stroke.join(" ")}');
      }
    } else if (kind == 'C') {
      path('M-5 -16 v32 M5 -16 v32');
    } else if (kind == 'R') {
      path('M-24 -8 h48 v16 h-48 Z');
    } else if (kind == 'L') {
      path('M-24 0 ${"a6 6 0 0 1 12 0 " * 4}');
    } else if (kind == 'D') {
      path('M-16 -13 L16 0 L-16 13 Z');
      for (final stroke in _diodeBar(p)) {
        path('M${stroke.join(" ")}');
      }
    } else if (p['c'] != null) {
      if ('QJMT'.contains(kind)) xml.write('<circle r="20"/>');
      if (!_active(p)) path('M0 16 V40');
      for (final stroke in _symbol(p)) {
        path('M${stroke.join(" ")}');
      }
      if (kind == 'X') text(kind, -5, 4);
      final labels = pinNames[kind]!;
      if (kind == 'U') {
        // The symbol already says it.
      } else if (_active(p)) {
        text(labels[0], 5, -28, green);
        text(labels[1], -34, 14, green);
        text(labels[2], -14, 34, green);
      } else {
        text(labels[0], -38, 14, green);
        text(labels[1], 26, 14, green);
        text(labels[2], -14, 34, green);
      }
    } else {
      xml.write('<circle r="16"/>');
      text(kind == 'V' ? '+  −' : '→', -10, 4);
    }
    xml.write('</g>');
    text(
      _partLabel(p),
      o.dx + _labelOffset(p).dx,
      o.dy + _labelOffset(p).dy + 12,
    );
  }
  return (xml..write('</svg>')).toString();
}
