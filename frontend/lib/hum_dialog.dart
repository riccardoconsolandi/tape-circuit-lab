import 'dart:async';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';

import 'design_system/backend_messages.dart';
import 'design_system/dialog.dart';
import 'design_system/tutorial.dart';
import 'design_system/error_text.dart';
import 'design_system/si.dart';
import 'design_system/signal_sources.dart';
import 'hum_marks.dart';
import 'hum_guide.dart';
import 'hum_text.dart';

typedef HumMap = Map<String, dynamic>;

/// One stretch where the wire to [end] runs beside another one.
class HumCable {
  String end, beside;
  num length = 100, distance = 10, back = 10, besideBack = 10;
  num? height;
  bool shielded = false;
  HumCable(this.end, this.beside);

  HumCable.from(Map saved)
    : end = '${saved['end']}',
      beside = '${saved['beside']}',
      length = saved['length'] as num,
      distance = saved['distance'] as num,
      back = saved['back'] as num,
      besideBack = saved['besideBack'] as num,
      height = saved['height'] as num?,
      shielded = saved['shielded'] == true;

  HumMap toJson() => {
    'end': end,
    'beside': beside,
    'length': length,
    'distance': distance,
    'back': back,
    'besideBack': besideBack,
    'height': ?height,
    'shielded': shielded,
  };
}

/// A mains transformer: where it stands and the field measured on its axis.
class HumTransformer {
  num x = 0, y = -100, z = 20, measured = 100, radius = 25;
  num? field;
  String axis = 'z';
  bool reversed = false;
  HumTransformer();

  HumTransformer.from(Map saved)
    : x = saved['x'] as num,
      y = saved['y'] as num,
      z = saved['z'] as num,
      measured = saved['measured'] as num,
      radius = saved['radius'] as num,
      field = saved['field'] as num?,
      axis = '${saved['axis']}',
      reversed = saved['reversed'] == true;

  HumMap toJson() => {
    'x': x,
    'y': y,
    'z': z,
    'measured': measured,
    'radius': radius,
    'field': ?field,
    'axis': axis,
    'reversed': reversed,
  };

  HumMap get request => {
    'at': [x, y, z],
    'axis': axis,
    'microtesla': ?field,
    'measured_mm': measured,
    'radius_mm': radius,
    if (reversed) 'reversed': true,
  };
}

/// A loop of wire, or a coil, that a field can reach.
class HumLoop {
  String end, normal = 'z';
  num x = 0, y = 0, z = 0, length = 50, width = 10, turns = 1;
  HumLoop(this.end);

  HumLoop.from(Map saved)
    : end = '${saved['end']}',
      normal = '${saved['normal']}',
      x = saved['x'] as num,
      y = saved['y'] as num,
      z = saved['z'] as num,
      length = saved['length'] as num,
      width = saved['width'] as num,
      turns = saved['turns'] as num;

  HumMap toJson() => {
    'end': end,
    'normal': normal,
    'x': x,
    'y': y,
    'z': z,
    'length': length,
    'width': width,
    'turns': turns,
  };

  HumMap get request => {
    'end': end,
    'at': [x, y, z],
    'normal': normal,
    'length_mm': length,
    'width_mm': width,
    'turns': turns,
  };
}

/// The effects that can be left out, in the order of the window.
const humEffects = [
  'level',
  'harmonics',
  'fluctuation',
  'tone',
  'ground_wiring',
  'earth_loop',
  'cables',
  'transformers',
];

/// Nominal voltage and frequency of the mains.
const humMains = {'europe': (230, 50), 'usa': (120, 60)};

/// What the window shows. The backend receives [options], built from it.
class HumSetup {
  String region = 'europe', quality = 'typical';

  /// The circuit runs from a battery: no source stands for the mains.
  bool battery = false, realistic = true;

  /// Effects switched off one by one.
  final off = <String>{};
  num? toneHertz;
  num tonePercent = 1;
  final transformers = <HumTransformer>[];
  final loops = <HumLoop>[];

  int get frequency => humMains[region]!.$2;

  final mains = <String, ({num rms, bool opposite})>{};
  String wiring = 'star', enclosure = 'none', join = 'direct', other = 'earth';
  String? joinAt, source;
  num length = 50, area = .5, cable = 3, shield = 47.6;
  num? earthVolts, leakage, amplitude;
  bool otherDevice = false;

  /// Ground terminals along the chain; empty means left to right.
  List<String> order = [];

  final cables = <HumCable>[];
  num heaterVolts = 6.3, heaterAmps = .3, heaterSpacing = 2.5, pitch = 20;
  bool twisted = false, grow = true;
  String? board;
  num seconds = 20;
  String heaterGround = 'centre';

  HumSetup();

  HumSetup.from(HumMap? saved) {
    if (saved == null) return;
    T? read<T>(String key) => saved[key] is T ? saved[key] as T : null;
    // Projects saved before the mains could be chosen have only a frequency.
    region =
        read<String>('region') ??
        (read<int>('frequency') == 60 ? 'usa' : 'europe');
    if (!humMains.containsKey(region)) region = 'europe';
    quality = read<String>('quality') ?? quality;
    battery = read<bool>('battery') ?? false;
    realistic = read<bool>('realistic') ?? true;
    off.addAll([
      for (final e in read<List>('off') ?? const [])
        if (humEffects.contains(e)) '$e',
    ]);
    toneHertz = read<num>('toneHertz');
    tonePercent = read<num>('tonePercent') ?? tonePercent;
    for (final t in read<List>('transformers') ?? const []) {
      transformers.add(HumTransformer.from(t as Map));
    }
    for (final l in read<List>('loops') ?? const []) {
      loops.add(HumLoop.from(l as Map));
    }
    for (final e in (read<Map>('mains') ?? const {}).entries) {
      mains['${e.key}'] = (
        rms: e.value['rms'] as num,
        opposite: e.value['opposite'] == true,
      );
    }
    wiring = read<String>('wiring') ?? wiring;
    enclosure = read<String>('enclosure') ?? enclosure;
    join = read<String>('join') ?? join;
    other = read<String>('other') ?? other;
    joinAt = read<String>('joinAt');
    source = read<String>('source');
    length = read<num>('length') ?? length;
    area = read<num>('area') ?? area;
    cable = read<num>('cable') ?? cable;
    shield = read<num>('shield') ?? shield;
    earthVolts = read<num>('earthVolts');
    leakage = read<num>('leakage');
    amplitude = read<num>('amplitude');
    otherDevice = read<bool>('otherDevice') ?? false;
    for (final c in read<List>('cables') ?? const []) {
      cables.add(HumCable.from(c as Map));
    }
    heaterVolts = read<num>('heaterVolts') ?? heaterVolts;
    heaterAmps = read<num>('heaterAmps') ?? heaterAmps;
    heaterSpacing = read<num>('heaterSpacing') ?? heaterSpacing;
    pitch = read<num>('pitch') ?? pitch;
    twisted = read<bool>('twisted') ?? false;
    grow = read<bool>('grow') ?? true;
    board = read<String>('board');
    seconds = read<num>('seconds') ?? seconds;
    heaterGround = read<String>('heaterGround') ?? heaterGround;
    order = [for (final t in read<List>('order') ?? const []) '$t'];
  }

  HumMap toJson() => {
    'region': region,
    'quality': quality,
    'battery': battery,
    'realistic': realistic,
    if (off.isNotEmpty) 'off': [...off],
    'toneHertz': ?toneHertz,
    'tonePercent': tonePercent,
    if (transformers.isNotEmpty)
      'transformers': [for (final t in transformers) t.toJson()],
    if (loops.isNotEmpty) 'loops': [for (final l in loops) l.toJson()],
    'mains': {
      for (final e in mains.entries)
        e.key: {'rms': e.value.rms, 'opposite': e.value.opposite},
    },
    'wiring': wiring,
    'enclosure': enclosure,
    'join': join,
    'other': other,
    'length': length,
    'area': area,
    'cable': cable,
    'shield': shield,
    'otherDevice': otherDevice,
    'grow': grow,
    'board': ?board,
    'seconds': seconds,
    if (order.isNotEmpty) 'order': order,
    if (cables.isNotEmpty) ...{
      'cables': [for (final c in cables) c.toJson()],
      'heaterVolts': heaterVolts,
      'heaterAmps': heaterAmps,
      'heaterSpacing': heaterSpacing,
      'pitch': pitch,
      'twisted': twisted,
      'heaterGround': heaterGround,
    },
    'joinAt': ?joinAt,
    'source': ?source,
    'earthVolts': ?earthVolts,
    'leakage': ?leakage,
    'amplitude': ?amplitude,
  };
}

const _pins = 'abcdefghijklmnopqr';

/// Ground terminals as `R1.b`, from left to right on the schematic.
List<String> groundTerminals(HumMap circuit) {
  final parts = [...circuit['parts'] as List]
    ..sort((a, b) => ((a['x'] ?? 0) as num).compareTo((b['x'] ?? 0) as num));
  return [
    for (final p in parts)
      for (final pin in _pins.split(''))
        if (p[pin] == '0') '${p['id']}.$pin',
  ];
}

/// The point a terminal sits on: its hole on a board, otherwise a point of its own.
Map<String, String> groundPoints(HumMap circuit, String wiring) {
  final terminals = groundTerminals(circuit);
  final placed = ((circuit['layouts'] as Map?)?[wiring] as Map?)?['placements'];
  return {
    for (final t in terminals)
      if (placed is! Map)
        t: t.replaceAll('.', '_').toLowerCase()
      else if (placed[t.split('.')[0]]?['pins']?[t.split('.')[1]]
          case final String hole)
        t: hole.toLowerCase(),
  };
}

/// Terminals a wire can reach, each with its net; grids and inputs first.
Map<String, String> wiredTerminals(HumMap circuit) {
  final found = <(int, String, String)>[];
  for (final p in circuit['parts'] as List) {
    for (final pin in _pins.split('')) {
      if (p[pin] case final String net when net != '0') {
        final id = '${p['id']}';
        final input = switch (id[0]) {
          'T' || 'Q' || 'J' || 'M' || 'F' => pin == 'b',
          'U' => pin == 'a' || pin == 'b',
          _ => false,
        };
        found.add((input ? 0 : 1, '$id.$pin', net));
      }
    }
  }
  final first = [...found.where((t) => t.$1 == 0)];
  final rest = [...found.where((t) => t.$1 == 1)];
  return {
    for (final t in [...first, ...rest]) t.$2: t.$3,
  };
}

/// Terminals of the chain in the chosen order. Parts added since go last.
List<String> chainOrder(HumMap circuit, HumSetup s) {
  final all = groundTerminals(circuit);
  final kept = s.order.where(all.contains).toSet();
  return [...kept, ...all.where((t) => !kept.contains(t))];
}

/// The mains and the sources that follow it.
HumMap supplyOptions(HumSetup s) => {
  'frequency': s.frequency,
  'grid': {
    'region': s.region,
    'quality': s.quality,
    if (s.toneHertz != null)
      'tone': {'frequency': s.toneHertz, 'percent': s.tonePercent},
  },
  'mains': {
    if (!s.battery)
      for (final e in s.mains.entries)
        e.key: {'rms': e.value.rms, if (e.value.opposite) 'phase': 180},
  },
};

/// The grid as the search needs it, without the effects switched off.
HumMap searchGrid(HumSetup s) {
  bool out(String effect) => !s.realistic || s.off.contains(effect);
  return {
    'region': s.region,
    'quality': s.quality,
    if (out('level')) 'level_percent': 0,
    if (out('harmonics')) 'harmonics': <String, dynamic>{},
  };
}

/// Request of the `hum` analysis for what the window shows.
HumMap humOptions(HumMap circuit, HumSetup s) {
  final board = s.wiring == 'turretboard' || s.wiring == 'perfboard';
  final points = groundPoints(circuit, s.wiring);
  final source = s.source;
  final sourceGround = points.keys
      .where((t) => source != null && t.startsWith('$source.'))
      .firstOrNull;
  final away = s.otherDevice && sourceGround != null;
  final entry = away ? points[sourceGround] : null;
  final here = s.wiring == 'chain'
      ? [for (final t in chainOrder(circuit, s)) points[t]!]
      : points.values.toSet().toList();
  HumMap wire(String a, String b) => {
    'a': a,
    'b': b,
    'length_mm': s.length,
    'area_mm2': s.area,
  };
  final joinPoint =
      points[s.joinAt] ?? points[sourceGround] ?? here.firstOrNull;
  final chassis = {
    if (s.enclosure != 'none')
      'chassis': {
        'metal': s.enclosure == 'earth',
        'protection': s.enclosure == 'earth' ? 'earth' : 'insulated',
        // This earth is the one the other device is compared with.
        if (s.enclosure == 'earth') 'earth_volts': 0 else 'leakage_ma': 0,
      },
    if (away)
      'other': {
        'metal': s.other == 'earth',
        'protection': s.other == 'earth' ? 'earth' : 'insulated',
        if (s.other == 'earth')
          'earth_volts': ?s.earthVolts
        else
          'leakage_ma': ?s.leakage,
      },
  };
  final tie = points[sourceGround] ?? here.firstOrNull;
  return {
    if (s.cables.any((c) => c.beside == 'heater') && tie != null)
      'heater': {
        'rms': s.heaterVolts,
        'amps': s.heaterAmps,
        'spacing_mm': s.heaterSpacing,
        if (s.twisted) 'pitch_mm': s.pitch,
        'reference': s.heaterGround,
        'point': tie,
      },
    if (s.cables.isNotEmpty && tie != null)
      'cables': [
        for (final c in s.cables)
          {
            'end': c.end,
            'beside': c.beside,
            'length_mm': c.length,
            'distance_mm': c.distance,
            'return_mm': c.back,
            'beside_return_mm': c.besideBack,
            'ground': tie,
            if (s.enclosure == 'earth' && c.height != null) ...{
              'chassis': 'chassis',
              'height_mm': c.height,
            },
            if (c.shielded) 'shield': {'point': tie},
          },
      ],
    ...supplyOptions(s),
    if (s.transformers.isNotEmpty && s.loops.isNotEmpty) ...{
      'transformers': [for (final t in s.transformers) t.request],
      'pickups': [for (final l in s.loops) l.request],
    },
    if (!s.realistic)
      'without': humEffects
    else if (s.off.isNotEmpty)
      'without': [...s.off],
    if (board) 'board': {'kind': s.wiring, 'area_mm2': s.area},
    'terminals': {if (!board) ...points, if (away) sourceGround: 'remote'},
    'wires': [
      if (s.wiring == 'star')
        for (final p in here) wire(p, 'star'),
      if (s.wiring == 'chain')
        for (var i = 1; i < here.length; i++) wire(here[i - 1], here[i]),
      if (away)
        {
          'a': 'remote',
          'b': entry,
          'length_mm': s.cable * 1000,
          'ohms': s.cable * s.shield / 1000,
        },
    ],
    'chassis': chassis,
    'joins': [
      if (s.enclosure == 'earth' && joinPoint != null)
        {
          'point': joinPoint,
          'chassis': 'chassis',
          if (s.join == 'network') ...{'ohms': 10, 'farads': 1e-7},
        },
      if (away) {'point': 'remote', 'chassis': 'other'},
    ],
    if (source != null && (s.amplitude ?? 0) > 0)
      'signal': {'source': source, 'amplitude': s.amplitude},
  };
}

/// Applies one computed correction to the window. Returns false for the ones
/// that change the schematic.
bool adoptIdea(HumSetup s, Map idea) {
  final i = (idea['index'] as int?) ?? 0;
  switch (idea['kind']) {
    case 'star':
      s
        ..wiring = 'star'
        ..length = idea['length_mm'] as num;
    case 'thicker_wires':
      s.area = idea['area_mm2'] as num;
    case 'join_resistor':
      s.join = 'network';
    case 'twist_heater':
      s
        ..twisted = true
        ..pitch = idea['pitch_mm'] as num;
    case 'balance_heater':
      s.heaterGround = 'centre';
    case 'cable_apart':
      s.cables[i].distance = idea['distance_mm'] as num;
    case 'cable_shield':
      s.cables[i].shielded = true;
    case 'turn_transformer':
      s.transformers[i].axis = '${idea['axis']}';
    case 'move_transformer':
      final [x, y, z] = [...idea['at'] as List].cast<num>();
      s.transformers[i]
        ..x = x
        ..y = y
        ..z = z;
    default:
      return false;
  }
  return true;
}

/// Opens the window. Returns the settings to store with the project, null when
/// nothing was computed, and the job whose board the user chose to apply. Both
/// change the project after closing: a new revision while a calculation runs
/// would make its result stale.
Future<({HumMap? settings, String? board, HumMarks? marks})> showHum(
  BuildContext context,
  Dio api, {
  required int revision,
  required String probe,
  required HumMap circuit,
  bool guided = false,
}) async {
  HumMap? pending;
  final chosen = await showDialog<Object>(
    context: context,
    barrierDismissible: false,
    builder: (_) => HumDialog(
      post: (op, data) async => Map<String, dynamic>.from(
        (await api.post(op, data: {'revision': revision, ...data})).data,
      ),
      revision: revision,
      probe: probe,
      circuit: circuit,
      saved: (circuit['analysis_settings'] as Map?)?['hum_window'],
      onSaved: (settings) => pending = settings,
      guided: guided,
    ),
  );
  return (
    settings: pending,
    board: chosen is String ? chosen : null,
    marks: chosen is HumMarks ? chosen : null,
  );
}

class HumDialog extends StatefulWidget {
  final Future<HumMap> Function(String op, HumMap data) post;
  final int revision;
  final String probe;
  final HumMap circuit;
  final HumMap? saved;

  /// Settings to store with the project: the window's own and the request.
  final ValueChanged<HumMap>? onSaved;

  /// Opens with the lesson on, as from the tutorial.
  final bool guided;
  const HumDialog({
    required this.post,
    required this.revision,
    required this.probe,
    required this.circuit,
    this.saved,
    this.onSaved,
    this.guided = false,
    super.key,
  });

  @override
  State<HumDialog> createState() => _HumDialogState();
}

class _HumDialogState extends State<HumDialog> {
  late final setup = HumSetup.from(widget.saved);
  late final parts = [
    for (final p in widget.circuit['parts'] as List) p as Map,
  ];
  late final supplies = [
    for (final p in parts)
      if ('${p['id']}'.startsWith('V')) '${p['id']}',
  ];
  late final built = {...?(widget.circuit['layouts'] as Map?)?.keys};
  late final boards = [
    for (final kind in const ['turretboard', 'perfboard'])
      if (built.contains(kind)) kind,
  ];
  static const kinds = ['turretboard', 'perfboard', 'stripboard', 'breadboard'];
  late final terminals = wiredTerminals(widget.circuit);
  late String probe = widget.probe;
  final typed = <String, String>{}, broken = <String>{};
  final shown = GlobalKey(debugLabel: 'hum result');
  final guideRoot = GlobalKey(debugLabel: 'hum guide');
  late bool guide = widget.guided;
  String? job, message;
  bool running = false, ordering = false;
  HumMap? result, before, placed, advice;
  String? placedJob;

  String get locale => Localizations.localeOf(context).languageCode;
  String t(String key) => humText(locale, key);

  @override
  void initState() {
    super.initState();
    setup.mains.removeWhere((id, _) => !supplies.contains(id));
    // A stretch whose part was deleted or joined to the other wire is dropped.
    setup.cables.removeWhere(
      (c) =>
          !terminals.containsKey(c.end) ||
          c.beside != 'heater' &&
              (!terminals.containsKey(c.beside) ||
                  terminals[c.beside] == terminals[c.end]),
    );
    setup.loops.removeWhere((l) => !terminals.containsKey(l.end));
    if (setup.cables.isEmpty) {
      final valves = parts.where((p) => '${p['id']}'.startsWith('T')).length;
      if (valves > 0) setup.heaterAmps = (3 * valves) / 10;
    }
    if (widget.saved == null && boards.isNotEmpty) setup.wiring = boards.first;
    if (!{...boards, 'star', 'chain'}.contains(setup.wiring)) {
      setup.wiring = 'star';
    }
    if (!signals.contains(setup.source)) {
      setup.source = signals.firstOrNull;
    }
  }

  List<String> get signals => [
    for (final p in signalFirst(parts))
      if (!'${p['id']}'.startsWith('I') &&
          (setup.battery || !setup.mains.containsKey(p['id'])))
        '${p['id']}',
  ];

  List<String> get nodes => {
    for (final p in parts)
      for (final pin in _pins.split(''))
        if (p[pin] is String && p[pin] != '0') p[pin] as String,
  }.toList()..sort();

  String get board => kinds.contains(setup.board)
      ? setup.board!
      : kinds.firstWhere(built.contains, orElse: () => kinds.first);

  void edit(VoidCallback change) => setState(() {
    change();
    // A board found with other settings must not be applied.
    placed = placedJob = advice = null;
    if (!signals.contains(setup.source)) setup.source = signals.firstOrNull;
  });

  Future<void> compute() =>
      work('hum', humOptions(widget.circuit, setup), (_, found) {
        // The first result stays the reference until another one is chosen.
        if (before?['probe'] != found['probe']) before = null;
        if (result?['probe'] == found['probe']) before ??= result;
        result = found;
        // The button stays in view while the result appears at the top.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (shown.currentContext case final view?) {
            Scrollable.ensureVisible(view);
          }
        });
      });

  Future<void> advise() =>
      work('hum_advice', humOptions(widget.circuit, setup), (_, found) {
        advice = found;
        if (before?['probe'] != found['probe']) before = null;
        result = found['now'] as HumMap;
      });

  Future<void> adopt(HumMap found) {
    final now = found['now'] as HumMap;
    edit(() {
      typed.clear();
      broken.clear();
      for (final idea in found['together']['changes'] as List) {
        adoptIdea(setup, idea as Map);
      }
      before = now;
    });
    return compute();
  }

  String ideaText(Map d) {
    final name = t('idea-${d['kind']}');
    final pair = d['end'] == null
        ? ''
        : ': ${terminalName('${d['end']}')} – ${terminalName('${d['beside']}')}';
    return switch (d['kind']) {
      'star' => '$name, ${d['length_mm']} mm',
      'thicker_wires' => '$name ${d['area_mm2']} mm²',
      'twist_heater' => '$name, ${d['pitch_mm']} mm',
      'cable_apart' => '$name ${d['distance_mm']} mm$pair',
      'cable_shield' => '$name$pair',
      'turn_transformer' =>
        '$name ${(d['index'] as int) + 1}: ${t('axis-${d['axis']}')}',
      'move_transformer' =>
        '$name ${(d['index'] as int) + 1}: ${d['by_mm']} mm',
      'larger_capacitor' =>
        '$name: ${d['id']}, ${siValue(d['farads'], 'F', digits: 3)}',
      _ => name,
    };
  }

  Widget adviceSection() {
    String volts(Object? v) => siValue(v, 'V', digits: 3);
    final d = advice;
    final ideas = [...?(d?['ideas'] as List?)];
    final useful = [
      for (final i in ideas)
        if (i['helps'] == true) i as Map,
    ];
    final together = d?['together'] as Map?;
    return TapeSection(
      title: t('advice'),
      description: t('adviceHelp'),
      child: TapeRows(
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TapeSecondaryButton(
              key: const ValueKey('hum-advise'),
              label: t('tryIdeas'),
              onPressed: running || broken.isNotEmpty ? null : advise,
            ),
          ),
          if (d != null && useful.isEmpty)
            TapeNote(t(ideas.isEmpty ? 'nothingToTry' : 'noIdeas')),
          if (useful.isNotEmpty) ...[
            Text(t('eachAlone'), style: Theme.of(context).textTheme.titleSmall),
            for (final i in useful.take(8))
              TapeFigure(
                i['schematic'] == true
                    ? '${ideaText(i)} · ${t('schematicIdea')}'
                    : ideaText(i),
                volts(i['hum_V']),
              ),
            if (useful.any((i) => i['kind'] == 'larger_capacitor'))
              TapeNote(t('capacitorNote')),
          ],
          if (together != null) ...[
            TapeFigure(
              t('together'),
              '${volts(d!['now']['hum_V'])} → '
              '${volts(together['result']['hum_V'])}',
              strong: true,
            ),
            for (final c in together['changes'] as List)
              Text('• ${ideaText(c as Map)}'),
            if ((together['changes'] as List).any(
              (c) => c['kind'] == 'join_resistor',
            ))
              TapeNote(t('joinNote'), tone: TapeTone.warning),
            if (together['lucky'] == true) TapeNote(t('lucky')),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TapeSecondaryButton(
                key: const ValueKey('hum-adopt'),
                label: t('useIdeas'),
                onPressed: running ? null : () => adopt(d),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Hole of a terminal on a board, null for one that is not placed.
  String? holeOf(String kind, String terminal) {
    final [id, pin] = terminal.split('.');
    final placed = ((widget.circuit['layouts'] as Map?)?[kind] as Map?);
    return placed?['placements']?[id]?['pins']?[pin] as String?;
  }

  /// The worst wires and stretches of a result, on the board they belong to.
  HumMarks? marksOf(HumMap d) {
    final wired = boards.contains(setup.wiring);
    final kind = wired ? setup.wiring : board;
    if (!built.contains(kind)) return null;
    final holes =
        (widget.circuit['layouts'][kind]['holes'] as Map?) ?? const {};
    String size(Object? v) => siValue(v, 'V', digits: 3);
    final marks = [
      if (wired)
        for (final w
            in (d['wires'] as List).where((w) => w['resolved'] == true).take(3))
          if (('${w['a']}'.toUpperCase(), '${w['b']}'.toUpperCase()) case (
            final a,
            final b,
          ) when holes.containsKey(a) && holes.containsKey(b))
            HumMark('${t('wire')} $a – $b: ${size(w['rms_V'])}', {a}, {b}),
      for (final c in d['cables'] as List? ?? const [])
        if (c['resolved'] == true)
          if (holeOf(kind, '${c['end']}') case final end?)
            HumMark(
              '${terminalName('${c['end']}')} – '
              '${terminalName('${c['beside']}')}: ${size(c['rms_V'])}',
              {end},
              {if (c['beside'] != 'heater') ?holeOf(kind, '${c['beside']}')},
            ),
      for (final f in d['fields'] as List? ?? const [])
        if (f['resolved'] == true)
          if (holeOf(kind, '${f['end']}') case final end?)
            HumMark(
              '${t('loop')} ${terminalName('${f['end']}')}: '
              '${size(f['rms_V'])}',
              {end},
            ),
    ];
    return marks.isEmpty ? null : HumMarks(kind, marks, bodies);
  }

  List<HumBody> get bodies => [
    if (setup.realistic && !setup.off.contains('transformers'))
      for (final (i, m) in setup.transformers.indexed)
        (
          label: '${t('transformer')} ${i + 1}',
          x: m.x.toDouble(),
          y: m.y.toDouble(),
          z: m.z.toDouble(),
          radius: m.radius.toDouble(),
          axis: m.axis,
        ),
  ];

  /// The closest pairs of nets on the board as it is now.
  HumMarks? marksOfBoard(HumMap d) {
    if (!built.contains(board)) return null;
    Set<String> of(Object? net) => {
      for (final e in terminals.entries)
        if (e.value == net) ?holeOf(board, e.key),
    };
    final marks = [
      for (final p in (d['now']['pairs'] as List).take(2))
        HumMark(
          '${p['net']} – ${p['beside']}: '
          '${siValue(p['rms_V'], 'V', digits: 3)}',
          of(p['net']),
          of(p['beside']),
        ),
    ];
    return marks.isEmpty ? null : HumMarks(board, marks, bodies);
  }

  Widget showOnBoard(String key, HumMarks marks) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: TapeSecondaryButton(
      key: ValueKey(key),
      label: t('showBoard'),
      onPressed: running ? null : () => Navigator.pop(context, marks),
    ),
  );

  Future<void> positions({required bool search}) =>
      work('hum_board', boardOptions(search: search), (id, found) {
        placed = found;
        placedJob = id;
      });

  HumMap boardOptions({required bool search}) => {
    'kind': board,
    'grid': searchGrid(setup),
    'mains': supplyOptions(setup)['mains'],
    if (setup.realistic &&
        !setup.off.contains('transformers') &&
        setup.transformers.isNotEmpty)
      'transformers': [for (final t in setup.transformers) t.request],
    'search': search,
    if (search) 'seconds': setup.seconds,
    if (search && board == 'turretboard') 'grow': setup.grow,
  };

  /// Runs one calculation and hands over its result if the circuit is the same.
  Future<void> work(
    String mode,
    HumMap options,
    void Function(String id, HumMap found) store,
  ) async {
    if (running || broken.isNotEmpty) return;
    setState(() {
      running = true;
      message = null;
    });
    widget.onSaved?.call({
      'hum': humOptions(widget.circuit, setup),
      'hum_window': setup.toJson(),
    });
    try {
      final start = await widget.post('start', {
        'mode': mode,
        'probe': probe,
        'options': options,
      });
      final id = job = start['job'] as String;
      while (mounted) {
        final state = await widget.post('job', {'job': id});
        if (state['status'] == 'running') {
          await Future<void>.delayed(const Duration(milliseconds: 200));
          continue;
        }
        if (!mounted) return;
        final current = (await widget.post('state', {}))['revision'];
        if (!mounted) return;
        setState(() {
          if (state['status'] == 'cancelled') {
            message = t('cancelled');
          } else if (state['status'] != 'done') {
            message = backendText(
              locale,
              '${state['error'] ?? state['status']}',
            );
          } else if (current != widget.revision) {
            message = t('stale');
          } else {
            store(id, state['result'] as HumMap);
          }
        });
        return;
      }
    } catch (e) {
      if (mounted) setState(() => message = errorText(e));
    } finally {
      job = null;
      if (mounted) setState(() => running = false);
    }
  }

  Future<void> stop() async {
    if (job == null) return;
    try {
      await widget.post('cancel', {'job': job});
    } catch (_) {
      // The job poll reports how the calculation ended.
    }
  }

  Widget number(
    String key,
    String label,
    num? value,
    void Function(num?) store, {
    String? unit,
    String? hint,
    String? helper,
    bool optional = false,
    num low = 0,
    num high = 1000,
  }) {
    final text = typed[key] ?? (value == null ? '' : '$value');
    return TapeNumericField(
      key: ValueKey('hum-$key'),
      label: label,
      value: text,
      unit: unit,
      hint: hint,
      helper: helper,
      enabled: !running,
      error: broken.contains(key) ? '$low – $high' : null,
      onSubmitted: compute,
      onChanged: (v) => edit(() {
        typed[key] = v;
        final parsed = siNumber(v);
        final blank = v.trim().isEmpty;
        final good = blank
            ? optional
            : parsed != null && parsed >= low && parsed <= high;
        good ? broken.remove(key) : broken.add(key);
        if (good) store(blank ? null : parsed);
      }),
    );
  }

  /// A hidden field must not keep the button disabled.
  void forget(String key) {
    typed.remove(key);
    broken.remove(key);
  }

  String pointName(String point) {
    for (final e in groundPoints(widget.circuit, setup.wiring).entries) {
      if (e.value == point) {
        return boards.contains(setup.wiring) ? point.toUpperCase() : e.key;
      }
    }
    return switch (point) {
      'star' => t('star'),
      'remote' => t('other'),
      _ => point.toUpperCase(),
    };
  }

  /// Sources at the old nominal voltage follow the new one; windings keep theirs.
  void chooseRegion(String region) {
    final old = humMains[setup.region]!.$1, now = humMains[region]!.$1;
    for (final e in [...setup.mains.entries]) {
      if (e.value.rms == old) {
        setup.mains[e.key] = (rms: now, opposite: e.value.opposite);
        forget('rms-${e.key}');
      }
    }
    setup.region = region;
  }

  Widget effectsSection() => TapeSection(
    key: const ValueKey('hum-effects'),
    title: t('effects'),
    description: t('effectsHelp'),
    child: TapeRows(
      children: [
        TapeToggle(
          switchKey: const ValueKey('hum-realistic'),
          label: t('realistic'),
          description: t('realisticHelp'),
          value: setup.realistic,
          onChanged: running ? null : (v) => edit(() => setup.realistic = v),
        ),
        if (setup.realistic)
          TapeGrid(
            children: [
              for (final k in humEffects)
                TapeToggle(
                  switchKey: ValueKey('hum-effect-$k'),
                  label: t('effect-$k'),
                  value: !setup.off.contains(k),
                  onChanged: running
                      ? null
                      : (on) => edit(
                          () => on ? setup.off.remove(k) : setup.off.add(k),
                        ),
                ),
            ],
          ),
      ],
    ),
  );

  /// Three coordinates in millimetres from the first hole of the board.
  List<Widget> place(
    String key,
    (num, num, num) at,
    void Function(num x, num y, num z) store,
  ) => [
    number(
      '$key-x',
      t('placeX'),
      at.$1,
      (v) => store(v!, at.$2, at.$3),
      unit: 'mm',
      low: -2000,
      high: 2000,
    ),
    number(
      '$key-y',
      t('placeY'),
      at.$2,
      (v) => store(at.$1, v!, at.$3),
      unit: 'mm',
      low: -2000,
      high: 2000,
    ),
    number(
      '$key-z',
      t('placeZ'),
      at.$3,
      (v) => store(at.$1, at.$2, v!),
      unit: 'mm',
      low: -2000,
      high: 2000,
    ),
  ];

  Widget axisField(
    String key,
    String label,
    String value,
    ValueChanged<String> store,
  ) => TapeSelect<String>(
    fieldKey: ValueKey('hum-$key'),
    label: label,
    value: value,
    items: [
      for (final k in ['x', 'y', 'z']) (k, t('axis-$k')),
    ],
    onChanged: running ? null : (v) => edit(() => store(v!)),
  );

  Widget heading(String text, String key, VoidCallback remove) => Row(
    children: [
      Expanded(
        child: Text(text, style: Theme.of(context).textTheme.titleSmall),
      ),
      TapeSecondaryButton(
        key: ValueKey(key),
        label: t('removeCable'),
        onPressed: running ? null : () => edit(remove),
      ),
    ],
  );

  /// Typed text belongs to a position in the list, which has changed.
  void forgetAll(String prefix) {
    typed.removeWhere((key, _) => key.startsWith(prefix));
    broken.removeWhere((key) => key.startsWith(prefix));
  }

  Widget transformersSection() => TapeSection(
    title: t('transformers'),
    description: t('transformersHelp'),
    child: TapeRows(
      children: [
        for (final (i, m) in setup.transformers.indexed) ...[
          heading(
            '${t('transformer')} ${i + 1}',
            'hum-remove-transformer-$i',
            () {
              setup.transformers.removeAt(i);
              forgetAll('transformer-');
            },
          ),
          TapeGrid(
            children: [
              ...place('transformer-$i', (m.x, m.y, m.z), (x, y, z) {
                m
                  ..x = x
                  ..y = y
                  ..z = z;
              }),
              axisField(
                'transformer-axis-$i',
                t('coilAxis'),
                m.axis,
                (v) => m.axis = v,
              ),
              number(
                'transformer-$i-field',
                t('field'),
                m.field,
                (v) => m.field = v,
                unit: 'µT',
                hint: t('unknownField'),
                helper: t('fieldHelp'),
                optional: true,
                low: .001,
                high: 100000,
              ),
              number(
                'transformer-$i-measured',
                t('measured'),
                m.measured,
                (v) => m.measured = v!,
                unit: 'mm',
                low: 10,
                high: 2000,
              ),
              number(
                'transformer-$i-radius',
                t('coilRadius'),
                m.radius,
                (v) => m.radius = v!,
                unit: 'mm',
                low: 2,
                high: 300,
              ),
              TapeToggle(
                label: t('reversed'),
                description: t('reversedHelp'),
                value: m.reversed,
                onChanged: running ? null : (v) => edit(() => m.reversed = v),
              ),
            ],
          ),
        ],
        if (setup.transformers.length < 8)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TapeSecondaryButton(
              key: const ValueKey('hum-add-transformer'),
              label: t('addTransformer'),
              onPressed: running
                  ? null
                  : () => edit(() => setup.transformers.add(HumTransformer())),
            ),
          ),
        if (setup.transformers.isNotEmpty) ...[
          Text(t('loopsHelp')),
          for (final (i, l) in setup.loops.indexed) ...[
            heading('${t('loop')} ${i + 1}', 'hum-remove-loop-$i', () {
              setup.loops.removeAt(i);
              forgetAll('loop-');
            }),
            TapeGrid(
              children: [
                TapeSelect<String>(
                  fieldKey: ValueKey('hum-loop-end-$i'),
                  label: t('end'),
                  value: l.end,
                  items: [for (final k in terminals.keys) (k, terminalName(k))],
                  onChanged: running ? null : (v) => edit(() => l.end = v!),
                ),
                ...place('loop-$i', (l.x, l.y, l.z), (x, y, z) {
                  l
                    ..x = x
                    ..y = y
                    ..z = z;
                }),
                axisField(
                  'loop-normal-$i',
                  t('loopNormal'),
                  l.normal,
                  (v) => l.normal = v,
                ),
                number(
                  'loop-$i-length',
                  t('loopLength'),
                  l.length,
                  (v) => l.length = v!,
                  unit: 'mm',
                  low: .1,
                  high: 5000,
                ),
                number(
                  'loop-$i-width',
                  t('loopWidth'),
                  l.width,
                  (v) => l.width = v!,
                  unit: 'mm',
                  low: .1,
                  high: 5000,
                ),
                number(
                  'loop-$i-turns',
                  t('turns'),
                  l.turns,
                  (v) => l.turns = v!,
                  low: 1,
                  high: 100000,
                ),
              ],
            ),
          ],
          if (setup.loops.length < 8 && terminals.isNotEmpty)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TapeSecondaryButton(
                key: const ValueKey('hum-add-loop'),
                label: t('addLoop'),
                onPressed: running
                    ? null
                    : () => edit(
                        () => setup.loops.add(HumLoop(terminals.keys.first)),
                      ),
              ),
            ),
        ],
      ],
    ),
  );

  /// The same field with the axes turned: the quietest direction is named.
  String turnedText(Map axes, String unit) {
    final sorted = [...axes.entries]
      ..sort((a, b) => (a.value as num).compareTo(b.value as num));
    return '${t('bestAxis')} ${t('axis-${sorted.first.key}')}: '
        '${siValue(sorted.first.value, unit, digits: 3).replaceAll(' ', '\u00a0')}';
  }

  Widget supplySection() => TapeSection(
    title: t('supply'),
    description: t('supplyHelp'),
    child: TapeRows(
      children: [
        TapeGrid(
          column: TapeSize.row,
          children: [
            TapeSegmentedControl<bool>(
              key: const ValueKey('hum-supply'),
              label: t('power'),
              value: setup.battery,
              items: [(false, t('fromMains')), (true, t('fromBattery'))],
              onChanged: running ? null : (v) => edit(() => setup.battery = v),
            ),
            TapeSelect<String>(
              fieldKey: const ValueKey('hum-region'),
              label: t('region'),
              value: setup.region,
              items: [for (final k in humMains.keys) (k, t(k))],
              onChanged: running ? null : (v) => edit(() => chooseRegion(v!)),
            ),
          ],
        ),
        if (setup.battery) TapeNote(t('batteryHelp')),
        TapeGrid(
          column: TapeSize.row,
          children: [
            TapeSegmentedControl<String>(
              key: const ValueKey('hum-quality'),
              label: t('quality'),
              value: setup.quality,
              items: [
                for (final k in ['ideal', 'typical', 'poor']) (k, t(k)),
              ],
              onChanged: running ? null : (v) => edit(() => setup.quality = v),
            ),
            number(
              'tone',
              t('toneHertz'),
              setup.toneHertz,
              (v) => setup.toneHertz = v,
              unit: 'Hz',
              hint: t('noTone'),
              helper: t('toneHelp'),
              optional: true,
              low: 20,
              high: 950,
            ),
            if (setup.toneHertz != null)
              number(
                'tone-percent',
                t('tonePercent'),
                setup.tonePercent,
                (v) => setup.tonePercent = v!,
                unit: '%',
                low: .01,
                high: 20,
              ),
          ],
        ),
        Text(t('quality-${setup.quality}-${setup.region}')),
        if (!setup.battery)
          TapeRows(
            key: const ValueKey('hum-sources'),
            children: [
              Text(t('supplySources')),
              for (final id in supplies)
                TapeGrid(
                  children: [
                    TapeToggle(
                      switchKey: ValueKey('hum-mains-$id'),
                      label: '$id ${t('isMains')}',
                      value: setup.mains.containsKey(id),
                      onChanged: running
                          ? null
                          : (on) => edit(() {
                              if (on) {
                                final value = parts.firstWhere(
                                  (p) => p['id'] == id,
                                )['value'];
                                setup.mains[id] = (
                                  rms:
                                      value is num && value > 0 && value <= 1000
                                      ? value
                                      : humMains[setup.region]!.$1,
                                  opposite: false,
                                );
                              } else {
                                setup.mains.remove(id);
                                forget('rms-$id');
                              }
                            }),
                    ),
                    if (setup.mains[id] case final supply?) ...[
                      number(
                        'rms-$id',
                        t('rms'),
                        supply.rms,
                        (v) => setup.mains[id] = (
                          rms: v!,
                          opposite: supply.opposite,
                        ),
                        unit: 'V',
                        low: .001,
                      ),
                      TapeToggle(
                        label: t('opposite'),
                        description: t('oppositeHelp'),
                        value: supply.opposite,
                        onChanged: running
                            ? null
                            : (v) => edit(
                                () => setup.mains[id] = (
                                  rms: supply.rms,
                                  opposite: v,
                                ),
                              ),
                      ),
                    ],
                  ],
                ),
            ],
          ),
      ],
    ),
  );

  Widget wiresSection() => TapeSection(
    key: const ValueKey('hum-wires'),
    title: t('wires'),
    description: t('wiresHelp'),
    child: TapeRows(
      children: [wiresGrid(), if (setup.wiring == 'chain') chainSection()],
    ),
  );

  Widget chainSection() {
    final order = chainOrder(widget.circuit, setup);
    void move(int from, int by) => edit(() {
      order.insert(from + by, order.removeAt(from));
      setup.order = order;
    });
    return TapeDisclosure(
      title: t('order'),
      description: t('orderHelp'),
      open: ordering,
      onToggle: (v) => setState(() => ordering = v),
      child: Column(
        children: [
          for (final (i, terminal) in order.indexed)
            Row(
              children: [
                Expanded(child: Text('${i + 1}. $terminal')),
                IconButton(
                  key: ValueKey('hum-earlier-$terminal'),
                  tooltip: '${t('earlier')}: $terminal',
                  icon: const Icon(Icons.arrow_upward, size: 18),
                  onPressed: running || i == 0 ? null : () => move(i, -1),
                ),
                IconButton(
                  key: ValueKey('hum-later-$terminal'),
                  tooltip: '${t('later')}: $terminal',
                  icon: const Icon(Icons.arrow_downward, size: 18),
                  onPressed: running || i == order.length - 1
                      ? null
                      : () => move(i, 1),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget wiresGrid() => TapeGrid(
    children: [
      TapeSelect<String>(
        fieldKey: const ValueKey('hum-wiring'),
        label: t('layout'),
        value: setup.wiring,
        items: [
          for (final kind in [...boards, 'star', 'chain']) (kind, t(kind)),
        ],
        onChanged: running
            ? null
            : (v) => edit(() {
                setup.wiring = v!;
                setup.joinAt = null;
                forget('length');
              }),
      ),
      if (!boards.contains(setup.wiring))
        number(
          'length',
          t('length'),
          setup.length,
          (v) => setup.length = v!,
          unit: 'mm',
          low: 1,
          high: 10000,
        ),
      number(
        'area',
        t('area'),
        setup.area,
        (v) => setup.area = v!,
        unit: 'mm²',
        low: .01,
        high: 100,
      ),
    ],
  );

  Widget chassisSection() {
    final points = groundPoints(widget.circuit, setup.wiring);
    return TapeSection(
      key: const ValueKey('hum-chassis'),
      title: t('chassis'),
      description: t('chassisHelp'),
      child: TapeRows(
        children: [
          TapeSegmentedControl<String>(
            label: t('enclosure'),
            value: setup.enclosure,
            items: [
              ('none', t('noChassis')),
              ('earth', t('earthed')),
              ('insulated', t('insulated')),
            ],
            onChanged: running
                ? null
                : (v) => edit(() {
                    setup.enclosure = v;
                    for (var i = 0; i < setup.cables.length; i++) {
                      forget('cable-height-$i');
                    }
                  }),
          ),
          if (setup.enclosure == 'earth') ...[
            TapeSegmentedControl<String>(
              label: t('join'),
              value: setup.join,
              items: [('direct', t('direct')), ('network', t('network'))],
              onChanged: running ? null : (v) => edit(() => setup.join = v),
            ),
            TapeGrid(
              children: [
                TapeSelect<String>(
                  fieldKey: const ValueKey('hum-join-at'),
                  label: t('joinAt'),
                  value: points.containsKey(setup.joinAt)
                      ? setup.joinAt
                      : points.keys
                                .where((k) => k.startsWith('${setup.source}.'))
                                .firstOrNull ??
                            points.keys.firstOrNull,
                  items: [for (final k in points.keys) (k, k)],
                  onChanged: running
                      ? null
                      : (v) => edit(() => setup.joinAt = v),
                ),
              ],
            ),
            if (setup.join == 'network') TapeNote(t('joinHelp')),
          ],
        ],
      ),
    );
  }

  Widget otherSection() => TapeSection(
    title: t('other'),
    description: t('otherHelp'),
    child: TapeRows(
      children: [
        TapeToggle(
          switchKey: const ValueKey('hum-other'),
          label: t('otherOn'),
          value: setup.otherDevice,
          onChanged: running
              ? null
              : (v) => edit(() {
                  setup.otherDevice = v;
                  for (final key in ['cable', 'shield', 'volts', 'leakage']) {
                    forget(key);
                  }
                }),
        ),
        if (setup.otherDevice) ...[
          TapeSegmentedControl<String>(
            label: t('otherEarth'),
            value: setup.other,
            items: [('earth', t('earthed')), ('insulated', t('insulated'))],
            onChanged: running
                ? null
                : (v) => edit(() {
                    setup.other = v;
                    forget('volts');
                    forget('leakage');
                  }),
          ),
          TapeGrid(
            children: [
              number(
                'cable',
                t('cable'),
                setup.cable,
                (v) => setup.cable = v!,
                unit: 'm',
                low: .1,
                high: 100,
              ),
              number(
                'shield',
                t('shield'),
                setup.shield,
                (v) => setup.shield = v!,
                unit: 'mΩ/m',
                low: .1,
                high: 10000,
              ),
              if (setup.other == 'earth')
                number(
                  'volts',
                  t('earthVolts'),
                  setup.earthVolts,
                  (v) => setup.earthVolts = v,
                  unit: 'V',
                  hint: t('unknown'),
                  helper: t('unknownHelp'),
                  optional: true,
                  high: 100,
                )
              else
                number(
                  'leakage',
                  t('leakage'),
                  setup.leakage,
                  (v) => setup.leakage = v,
                  unit: 'mA',
                  hint: t('unknown'),
                  helper: t('unknownHelp'),
                  optional: true,
                  high: 100,
                ),
            ],
          ),
        ],
      ],
    ),
  );

  String terminalName(String terminal) =>
      terminal == 'heater' ? t('heater') : '$terminal (${terminals[terminal]})';

  Widget cablesSection() => TapeSection(
    title: t('cables'),
    description: t('cablesHelp'),
    child: TapeRows(
      children: [
        for (final (i, c) in setup.cables.indexed) ...cableFields(i, c),
        if (setup.cables.any((c) => c.beside == 'heater')) ...heaterFields(),
        if (setup.cables.length < 8 && terminals.isNotEmpty)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TapeSecondaryButton(
              key: const ValueKey('hum-add-cable'),
              label: t('addCable'),
              onPressed: running
                  ? null
                  : () => edit(
                      () => setup.cables.add(
                        HumCable(terminals.keys.first, 'heater'),
                      ),
                    ),
            ),
          ),
      ],
    ),
  );

  /// Typed text belongs to a position, which changes when a stretch goes away.
  void removeCable(int index) => edit(() {
    setup.cables.removeAt(index);
    typed.removeWhere((key, _) => key.startsWith('cable-'));
    broken.removeWhere((key) => key.startsWith('cable-'));
    if (!setup.cables.any((c) => c.beside == 'heater')) {
      broken.removeWhere((key) => key.startsWith('heater-'));
      typed.removeWhere((key, _) => key.startsWith('heater-'));
    }
  });

  List<Widget> cableFields(int i, HumCable c) => [
    Row(
      children: [
        Expanded(
          child: Text(
            '${t('stretch')} ${i + 1}',
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
        TapeSecondaryButton(
          key: ValueKey('hum-remove-cable-$i'),
          label: t('removeCable'),
          onPressed: running ? null : () => removeCable(i),
        ),
      ],
    ),
    TapeGrid(
      children: [
        TapeSelect<String>(
          fieldKey: ValueKey('hum-cable-end-$i'),
          label: t('end'),
          value: c.end,
          items: [for (final k in terminals.keys) (k, terminalName(k))],
          onChanged: running
              ? null
              : (v) => edit(() {
                  c.end = v!;
                  if (terminals[c.beside] == terminals[v]) c.beside = 'heater';
                }),
        ),
        TapeSelect<String>(
          fieldKey: ValueKey('hum-cable-beside-$i'),
          label: t('beside'),
          value: c.beside,
          items: [
            ('heater', t('heater')),
            for (final k in terminals.keys)
              if (terminals[k] != terminals[c.end])
                (k, '${t('wireOf')} ${terminalName(k)}'),
          ],
          onChanged: running
              ? null
              : (v) => edit(() {
                  c.beside = v!;
                  forget('cable-beside-back-$i');
                  if (!setup.cables.any((c) => c.beside == 'heater')) {
                    for (final key in ['volts', 'amps', 'spacing', 'pitch']) {
                      forget('heater-$key');
                    }
                  }
                }),
        ),
        number(
          'cable-length-$i',
          t('parallel'),
          c.length,
          (v) => c.length = v!,
          unit: 'mm',
          low: 1,
          high: 10000,
        ),
        number(
          'cable-distance-$i',
          t('distance'),
          c.distance,
          (v) => c.distance = v!,
          unit: 'mm',
          low: 1,
          high: 10000,
        ),
        if (!c.shielded)
          number(
            'cable-back-$i',
            t('returnAt'),
            c.back,
            (v) => c.back = v!,
            unit: 'mm',
            helper: t('returnHelp'),
            low: 1,
            high: 10000,
          ),
        if (c.beside != 'heater')
          number(
            'cable-beside-back-$i',
            t('besideReturn'),
            c.besideBack,
            (v) => c.besideBack = v!,
            unit: 'mm',
            low: 1,
            high: 10000,
          ),
        if (setup.enclosure == 'earth')
          number(
            'cable-height-$i',
            t('height'),
            c.height,
            (v) => c.height = v,
            unit: 'mm',
            helper: t('heightHelp'),
            optional: true,
            low: 1,
          ),
      ],
    ),
    TapeToggle(
      switchKey: ValueKey('hum-cable-shield-$i'),
      label: t('shielded'),
      description: t('shieldedHelp'),
      value: c.shielded,
      onChanged: running
          ? null
          : (v) => edit(() {
              c.shielded = v;
              forget('cable-back-$i');
            }),
    ),
  ];

  List<Widget> heaterFields() => [
    Text(t('heaters'), style: Theme.of(context).textTheme.titleSmall),
    TapeGrid(
      children: [
        number(
          'heater-volts',
          t('heaterVolts'),
          setup.heaterVolts,
          (v) => setup.heaterVolts = v!,
          unit: 'V',
          low: .1,
          high: 100,
        ),
        number(
          'heater-amps',
          t('heaterAmps'),
          setup.heaterAmps,
          (v) => setup.heaterAmps = v!,
          unit: 'A',
          helper: t('heaterAmpsHelp'),
          low: .001,
          high: 50,
        ),
        number(
          'heater-spacing',
          t('spacing'),
          setup.heaterSpacing,
          (v) => setup.heaterSpacing = v!,
          unit: 'mm',
          low: 1,
        ),
        if (setup.twisted)
          number(
            'heater-pitch',
            t('pitch'),
            setup.pitch,
            (v) => setup.pitch = v!,
            unit: 'mm',
            low: 2,
          ),
      ],
    ),
    TapeToggle(
      switchKey: const ValueKey('hum-twisted'),
      label: t('twisted'),
      value: setup.twisted,
      onChanged: running
          ? null
          : (v) => edit(() {
              setup.twisted = v;
              forget('heater-pitch');
            }),
    ),
    TapeSegmentedControl<String>(
      label: t('heaterGround'),
      value: setup.heaterGround,
      items: [
        for (final k in ['centre', 'resistors', 'side']) (k, t(k)),
      ],
      onChanged: running ? null : (v) => edit(() => setup.heaterGround = v),
    ),
  ];

  Widget positionsSection() => TapeSection(
    key: const ValueKey('hum-positions'),
    title: t('positions'),
    description: t('positionsHelp'),
    child: TapeRows(
      children: [
        TapeGrid(
          children: [
            TapeSelect<String>(
              fieldKey: const ValueKey('hum-board'),
              label: t('boardKind'),
              value: board,
              items: [
                for (final k in kinds)
                  (k, built.contains(k) ? t(k) : '${t(k)} (${t('notMade')})'),
              ],
              onChanged: running ? null : (v) => edit(() => setup.board = v),
            ),
            number(
              'seconds',
              t('seconds'),
              setup.seconds,
              (v) => setup.seconds = v!,
              unit: 's',
              low: 1,
              high: 60,
            ),
          ],
        ),
        if (board == 'turretboard')
          TapeToggle(
            label: t('grow'),
            description: t('growHelp'),
            value: setup.grow,
            onChanged: running ? null : (v) => edit(() => setup.grow = v),
          ),
        if (setup.mains.isEmpty || setup.battery)
          TapeNote(t('positionsMains'))
        else
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              for (final search in [false, true])
                TapeSecondaryButton(
                  key: ValueKey(search ? 'hum-search' : 'hum-analyse'),
                  label: t(search ? 'searchBoard' : 'analyseBoard'),
                  onPressed: running || broken.isNotEmpty
                      ? null
                      : () => positions(search: search),
                ),
            ],
          ),
        if (placed case final d?) ...placedFields(d),
      ],
    ),
  );

  List<Widget> placedFields(HumMap d) {
    String volts(Object? v) => siValue(v, 'V', digits: 3);
    final now = d['now'] as Map, best = d['best'] as Map?;
    final moved = [...?(d['moved'] as List?)];
    final better = best != null && moved.isNotEmpty;
    return [
      TapeFigure(t('nowHum'), volts(now['hum_V']), strong: !better),
      if (better) TapeFigure(t('bestHum'), volts(best['hum_V']), strong: true),
      TapeFigure(t('supplyOnly'), volts(d['supply_V'])),
      TapeFigure(
        t('worst'),
        better
            ? '${volts(now['worst_V'])} → ${volts(best['worst_V'])}'
            : volts(now['worst_V']),
      ),
      Text(t('worstHelp')),
      for (final (i, m) in ((d['transformers'] as List?) ?? const []).indexed)
        TapeFigure(
          '${t('transformer')} ${i + 1}',
          '${volts(m['rms_V'])} · ${turnedText(m['axes'] as Map, 'V')}',
        ),
      Text(t('closest'), style: Theme.of(context).textTheme.titleSmall),
      for (final p in ((better ? best : now)['pairs'] as List).take(3))
        TapeFigure('${p['net']} – ${p['beside']}', volts(p['rms_V'])),
      if (marksOfBoard(d) case final marks?)
        showOnBoard('hum-show-pairs', marks),
      if (best != null && !better) TapeNote(t('alreadyGood')),
      if (better) ...[
        for (final wires in [false, true])
          if (moved.where((m) => m['wires'] == wires).toList() case final parts
              when parts.isNotEmpty) ...[
            Text(
              t(wires ? 'rewired' : 'moved'),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Wrap(
              spacing: 20,
              runSpacing: 6,
              children: [
                for (final m in parts)
                  Text(
                    wires
                        ? '${m['id']}'
                        : m['before'] == m['after']
                        ? '${m['id']}: ${m['after']}, ${t('turned')}'
                        : '${m['id']}: ${m['before']} → ${m['after']}',
                  ),
              ],
            ),
          ],
      ],
      if (d['warnings'] case final List found when found.isNotEmpty)
        TapeNote(
          [for (final w in found) backendText(locale, '$w')].join('\n'),
          tone: TapeTone.warning,
          toneLabel: t('missing'),
        ),
      TapeNote(t('positionsScope')),
      if (better)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TapeSecondaryButton(
            key: const ValueKey('hum-apply'),
            label: t('applyBoard'),
            onPressed: running ? null : () => Navigator.pop(context, placedJob),
          ),
        ),
    ];
  }

  Widget signalSection() => TapeSection(
    title: t('signal'),
    description: t('signalHelp'),
    child: TapeGrid(
      children: [
        TapeSelect<String>(
          label: t('probe'),
          value: probe,
          items: [for (final n in nodes) (n, 'V($n)')],
          onChanged: running ? null : (v) => edit(() => probe = v!),
        ),
        TapeSelect<String>(
          label: t('source'),
          value: setup.source,
          items: [for (final id in signals) (id, id)],
          onChanged: running ? null : (v) => edit(() => setup.source = v),
        ),
        number(
          'amplitude',
          t('amplitude'),
          setup.amplitude,
          (v) => setup.amplitude = v,
          unit: 'V',
          hint: t('noSignal'),
          optional: true,
        ),
      ],
    ),
  );

  Widget resultSection(HumMap d) {
    final colors = Theme.of(context).colorScheme;
    String volts(Object? v) => siValue(v, 'V', digits: 3);
    // A number and its unit stay on one line.
    String tied(Object? v) => volts(v).replaceAll(' ', '\u00a0');
    String level(HumMap r) => r['resolved'] == true
        ? volts(r['hum_V'])
        : '< ${volts(3 * (r['numerical_floor_V'] as num))}';
    final rows = [
      for (final r in d['rows'] as List)
        if ((r[0] as num) <= 10 * (d['frequency'] as num)) r as List,
    ];
    final top = rows.fold<num>(1e-30, (m, r) => math.max(m, r[1] as num));
    final causes = [
      for (final c in d['causes'] as List)
        if (c['resolved'] == true) c,
    ];
    final last = before?['probe'] == d['probe'] ? before : null;
    final earlier = {
      if (last != null && !identical(last, d))
        for (final c in last['causes'] as List) '${c['cause']}': c['rms_V'],
    };
    final wires = [
      for (final w in d['wires'] as List)
        if (w['resolved'] == true) w,
    ];
    final warnings = [
      for (final w in d['warnings'] as List)
        backendText(
          locale,
          '$w',
        ).replaceFirst(RegExp('^other:'), '${t('other')}:'),
    ];
    return TapeSection(
      key: shown,
      title: t('hum'),
      child: TapeRows(
        children: [
          TapeFigure(
            '${t('hum')} · V(${d['probe']})',
            level(d),
            strong: true,
            key: const ValueKey('hum-total'),
          ),
          if (d['hum_dB'] is num && d['resolved'] == true)
            TapeFigure(
              t('against'),
              '${(d['hum_dB'] as num).toStringAsFixed(1)} dB',
            ),
          if (last != null && !identical(last, d))
            TapeFigure(t('before'), level(last)),
          if (d['resolved'] != true)
            TapeNote(t('quiet'))
          else ...[
            TapeRows(
              key: const ValueKey('hum-causes'),
              children: [
                Text(
                  t('causes'),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                for (final c in causes)
                  TapeFigure(
                    t('cause-${c['cause']}'),
                    switch (earlier['${c['cause']}']) {
                      final old? => '${tied(old)} → ${tied(c['rms_V'])}',
                      _ => volts(c['rms_V']),
                    },
                  ),
                for (final w in wires)
                  TapeFigure(
                    '${t('wire')} ${pointName('${w['a']}')} – ${pointName('${w['b']}')}',
                    '${volts(w['rms_V'])} · ${t('without')} ${tied(w['without_V'])}',
                  ),
                for (final c in d['cables'] as List? ?? const [])
                  if (c['resolved'] == true)
                    TapeFigure(
                      '${t('stretch')} ${terminalName('${c['end']}')} – ${terminalName('${c['beside']}')}',
                      '${volts(c['rms_V'])} · ${t('without')} ${tied(c['without_V'])}',
                    ),
                for (final f in d['fields'] as List? ?? const [])
                  TapeFigure(
                    '${t('loop')} ${terminalName('${f['end']}')} · '
                        '${siValue((f['microtesla'] as num) * 1e-6, 'T', digits: 3)}',
                    '${siValue(f['volts'], 'V', digits: 3)} · '
                        '${turnedText(f['axes'] as Map, 'V')}',
                  ),
                if (causes.length > 1) Text(t('causesHelp')),
              ],
            ),
            if ((d['other_V'] as num? ?? 0) >
                3 * (d['numerical_floor_V'] as num))
              TapeFigure(t('otherTones'), volts(d['other_V'])),
            TapeRows(
              key: const ValueKey('hum-spectrum'),
              children: [
                Text(
                  t('spectrum'),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                for (final r in rows)
                  if ((r[1] as num) > (d['numerical_floor_V'] as num))
                    Row(
                      children: [
                        SizedBox(width: 72, child: Text('${r[0]} Hz')),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: ((r[1] as num) / top)
                                  .clamp(.004, 1)
                                  .toDouble(),
                              child: Container(
                                height: 8,
                                color: colors.primary,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 96,
                          child: Text(volts(r[1]), textAlign: TextAlign.end),
                        ),
                      ],
                    ),
              ],
            ),
          ],
          if (warnings.isNotEmpty)
            TapeNote(
              warnings.join('\n'),
              tone: TapeTone.warning,
              toneLabel: t('missing'),
            ),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              if (!identical(before, d))
                TapeSecondaryButton(
                  key: const ValueKey('hum-reference'),
                  label: t('useAsBefore'),
                  onPressed: running ? null : () => setState(() => before = d),
                ),
              if (marksOf(d) case final marks?)
                showOnBoard('hum-show-result', marks),
            ],
          ),
          TapeNote(t('scope')),
        ],
      ),
    );
  }

  /// Settings on the left; result, corrections and switches stay on the right.
  Widget form({required bool wide}) => TapeDialog(
    size: wide ? TapeDialogSize.workspace : TapeDialogSize.standard,
    side: wide
        ? TapeStack(
            children: [
              if (result case final d?) resultSection(d),
              if (result != null) adviceSection(),
              effectsSection(),
            ],
          )
        : null,
    title: t('title'),
    description: t('help'),
    onClose: () {
      unawaited(stop());
      Navigator.pop(context);
    },
    onSubmit: compute,
    status: running
        ? TapeStatusIndicator(t('computing'))
        : message == null
        ? null
        : TapeStatusIndicator(message!, tone: TapeTone.error),
    actions: [
      if (!guide)
        TapeSecondaryButton(
          key: const ValueKey('hum-guide'),
          label: t('guide'),
          onPressed: () => setState(() => guide = true),
        ),
      if (running)
        TapeSecondaryButton(label: t('stop'), onPressed: stop)
      else
        TapeSecondaryButton(
          key: const ValueKey('hum-close'),
          label: t('close'),
          onPressed: () => Navigator.pop(context),
        ),
      TapePrimaryButton(
        key: const ValueKey('hum-compute'),
        label: t('compute'),
        onPressed: running || broken.isNotEmpty ? null : compute,
      ),
    ],
    children: [
      if (!wide) ...[
        if (result case final d?) resultSection(d),
        if (result != null) adviceSection(),
        effectsSection(),
      ],
      supplySection(),
      wiresSection(),
      chassisSection(),
      otherSection(),
      // Two titles with one button each share a row until they are used.
      if (setup.cables.isEmpty && setup.transformers.isEmpty)
        TapeGrid(
          column: TapeSize.row,
          children: [cablesSection(), transformersSection()],
        )
      else ...[
        cablesSection(),
        transformersSection(),
      ],
      signalSection(),
      positionsSection(),
    ],
  );

  @override
  Widget build(BuildContext context) {
    // Beside the window where there is room, so it never hides a setting.
    final width = MediaQuery.sizeOf(context).width;
    final wide =
        TapeDialog.twoColumns(context) &&
        (!guide ||
            width >= TapeDialogSize.workspace.width + TutorialOverlay.dock);
    final window =
        (wide ? TapeDialogSize.workspace : TapeDialogSize.standard).width;
    final docked = guide && width >= window + TutorialOverlay.dock;
    return Stack(
      fit: StackFit.expand,
      children: [
        Padding(
          padding: EdgeInsets.only(right: docked ? TutorialOverlay.dock : 0),
          child: KeyedSubtree(
            key: guideRoot,
            child: form(wide: wide),
          ),
        ),
        if (guide)
          TutorialOverlay(
            steps: humGuideSteps,
            facts: TutorialFacts(
              result: running ? null : result,
              flags: {
                if (setup.mains.isNotEmpty) 'mains',
                if (setup.battery) 'battery',
                if (advice != null) 'advice',
              },
            ),
            root: guideRoot,
            docked: docked ? (width + window - TutorialOverlay.dock) / 2 : null,
            onClose: () => setState(() => guide = false),
          ),
      ],
    );
  }
}
