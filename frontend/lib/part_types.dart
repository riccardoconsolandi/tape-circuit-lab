/// Types a part can take from the inspector, and what each terminal is for.
library;

import 'design_system/pin_names.dart';

/// Role of each terminal of a connector or microphone, in terminal order.
/// XLR: 1 shield, 2 hot, 3 cold. Jacks: tip hot, ring cold, sleeve shield.
const _connectors = <String, List<String>>{
  'ts': ['hot', 'shield'],
  'trs': ['hot', 'cold', 'shield'],
  'ts-3.5': ['hot', 'shield'],
  'trs-3.5': ['hot', 'cold', 'shield'],
  'trrs-3.5': ['hot', 'cold', 'shield', 'mic'],
  'xlr3': ['shield', 'hot', 'cold'],
  'rca': ['hot', 'shield'],
};
const _switches = {
  'spst': 2,
  'spdt': 3,
  'dpdt': 6,
  '3pdt': 9,
  'rotary4': 5,
  'rotary6': 7,
  'rotary12': 13,
};
const connectorTypes = [
  'ts',
  'trs',
  'ts-3.5',
  'trs-3.5',
  'trrs-3.5',
  'xlr3',
  'rca',
];
const switchTypes = [
  'spst',
  'spdt',
  'dpdt',
  '3pdt',
  'rotary4',
  'rotary6',
  'rotary12',
];

/// Internal resistance given to a meter when its type is chosen.
const meterTypes = <String, num>{'voltmeter': 1e7, 'ammeter': .1, 'vu': 7500};

/// Electret capsules have two terminals, every other microphone has three.
bool isElectret(Object? model) {
  final name = '${model ?? ''}'.toLowerCase();
  return name.startsWith('electret') || name == 'cui-cma-4544pf-w';
}

bool isCondenser(Object? model) {
  final name = '${model ?? ''}'.toLowerCase();
  return name.startsWith('condenser') || name == 'neumann-km184';
}

List<String> terminalRoles(String kind, Object? model) => switch (kind) {
  'K' => _connectors['${model ?? ''}'.toLowerCase()] ?? _connectors['ts']!,
  'G' =>
    isElectret(model)
        ? const ['hot', 'shield']
        : const ['shield', 'hot', 'cold'],
  _ => const ['hot', 'shield'],
};

/// What a switch shows as its position, and the value that moves it on. A
/// selector counts its contacts from 1 and goes round.
(String, num) switchPosition(Map part) {
  final at = (part['position'] ?? 0) as num;
  final model = '${part['model'] ?? ''}';
  if (!model.startsWith('rotary')) {
    return at >= .5 ? ('1', 0) : ('0', 1);
  }
  final ways = int.parse(model.substring(6));
  final chosen = (at * (ways - 1)).round();
  return ('${chosen + 1}', ((chosen + 1) % ways) / (ways - 1));
}

/// Terminals of a newly placed part.
/// How many op amps the package of an A part holds, as its model says.
int amplifiers(Object? model) {
  final name = '${model ?? ''}'.toLowerCase();
  if (name == 'single-opamp' || name.startsWith('opamp1(')) return 1;
  if (name == 'quad-opamp' || name.startsWith('opamp4(')) return 4;
  return 2;
}

/// The built-in integrated circuits and their pins, in package order.
const chipPins = <String, List<String>>{
  'lm393': ['OUT1', 'IN1−', 'IN1+', 'GND', 'IN2+', 'IN2−', 'OUT2', 'VCC'],
  'lm311': ['EMIT', 'IN+', 'IN−', 'V−', 'BAL', 'STRB', 'COL', 'V+'],
  'lm13700': [
    'IABC1',
    'DIODE1',
    'IN1+',
    'IN1−',
    'OUT1',
    'V−',
    'BUFIN1',
    'BUFOUT1',
    'BUFOUT2',
    'BUFIN2',
    'V+',
    'OUT2',
    'IN2−',
    'IN2+',
    'DIODE2',
    'IABC2',
  ],
  'ne555': ['GND', 'TRIG', 'OUT', 'RESET', 'CONT', 'THRES', 'DISCH', 'VCC'],
  'tlc555': ['GND', 'TRIG', 'OUT', 'RESET', 'CONT', 'THRES', 'DISCH', 'VCC'],
  '7805': ['IN', 'GND', 'OUT'],
  '7812': ['IN', 'GND', 'OUT'],
  '7815': ['IN', 'GND', 'OUT'],
  '7824': ['IN', 'GND', 'OUT'],
  '7905': ['GND', 'IN', 'OUT'],
  '7912': ['GND', 'IN', 'OUT'],
  '7915': ['GND', 'IN', 'OUT'],
  '78l05': ['OUT', 'GND', 'IN'],
  'lm317': ['ADJ', 'OUT', 'IN'],
  'lm337': ['ADJ', 'IN', 'OUT'],
  'tl431': ['CATHODE', 'ANODE', 'REF'],
};

/// Pin names on the .subckt line of an imported model; empty without one.
List<String> subcircuitPins(Object? model) {
  final words = '$model'
      .trimLeft()
      .split('\n')
      .first
      .trim()
      .split(RegExp(r'\s+'));
  if (words.length < 3 || words.first.toLowerCase() != '.subckt') {
    return const [];
  }
  return words
      .skip(2)
      .takeWhile((w) => !w.contains('=') && !w.endsWith(':'))
      .toList();
}

/// Whether an H part is a pentode: the virtual one or a fitted korenp card.
bool isPentode(Object? model) =>
    model == 'pentode' || '$model'.startsWith('korenp(');

int terminalCount(String kind, [Object? model]) => switch (kind) {
  'X' when subcircuitPins(model).isNotEmpty => subcircuitPins(model).length,
  'A' => amplifiers(model) == 4 ? 14 : 8,
  'H' => 9,
  'W' => chipPins['$model']?.length ?? (model == 'that2180' ? 8 : 18),
  'F' => 4,
  'S' => _switches['$model'] ?? 2,
  'K' || 'G' => terminalRoles(kind, model).length,
  'Q' || 'J' || 'M' || 'P' || 'T' || 'U' || 'X' => 3,
  _ => 2,
};

/// Fields that turn [part] into [model]. A net follows the role of its
/// terminal: the shield stays the shield when a jack becomes an XLR.
Map<String, dynamic> retype(
  Map part,
  String model,
  Iterable<String> usedNets, {
  Map? entry,
}) {
  final kind = '${part['id']}'[0];
  final fields = <String, dynamic>{'model': model};
  if (kind == 'N') fields['value'] = meterTypes[model];
  if (kind == 'Y') fields['watts'] = entry?['watts'];
  if (!'SKG'.contains(kind)) return fields;
  const keys = terminalKeys;
  final prior = [
    for (final key in keys)
      if (part[key] != null) part[key],
  ];
  final before = terminalRoles(kind, part['model']);
  final after = terminalRoles(kind, model);
  for (final (i, key) in keys.indexed) {
    if (i >= terminalCount(kind, model)) {
      fields[key] = null;
      continue;
    }
    final from = kind == 'S' ? i : before.indexOf(after[i]);
    if (from >= 0 && from < prior.length) {
      fields[key] = prior[from];
      continue;
    }
    var net = 'n${'${part['id']}'.toLowerCase()}$key';
    while (usedNets.contains(net) || fields.containsValue(net)) {
      net = '${net}x';
    }
    fields[key] = net;
  }
  return fields;
}
