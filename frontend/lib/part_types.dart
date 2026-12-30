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

int terminalCount(String kind, [Object? model]) => switch (kind) {
  'A' => amplifiers(model) == 4 ? 14 : 8,
  'H' => 9,
  'W' => model == 'that2180' ? 8 : 18,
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
