import 'dart:math' as math;

const _prefixes = {
  -15: 'f',
  -12: 'p',
  -9: 'n',
  -6: 'µ',
  -3: 'm',
  0: '',
  3: 'k',
  6: 'M',
  9: 'G',
  12: 'T',
};

/// Unit of a part's principal value, or '' when it has none.
String unitOf(String id) => switch (id.isEmpty ? '' : id[0]) {
  'R' || 'P' || 'N' => 'Ω',
  'G' => 'Pa',
  'C' => 'F',
  'L' => 'H',
  'I' => 'A',
  'V' => 'V',
  _ => '',
};

/// Parts whose value counts identical devices in parallel (ngspice `m`).
bool countsDevices(String id) => id.isNotEmpty && 'QDJMT'.contains(id[0]);

/// What to print next to a part's reference: the model name for a device, with
/// the number of devices only when there is more than one, or the value with
/// its unit. Empty when there is nothing to say.
String partValue(Map? p) {
  if (p == null) return '';
  final id = '${p['id'] ?? ''}', value = p['value'];
  final model = '${p['model'] ?? ''}'.trim();
  // A custom audio model such as `speaker(re=…)` shows only its kind.
  final name = model.startsWith('.')
      ? ''
      // A card derived from the library names the device, not its numbers.
      : RegExp(r'^opamp\d?\(').hasMatch(model)
      ? '${p['device_name'] ?? ''}'
      : ('YG'.contains(id.isEmpty ? '-' : id[0])
                ? model.split('(').first
                : model)
            .toUpperCase();
  if (countsDevices(id)) {
    return [
      if (name.isNotEmpty) name,
      if (value is num && value != 1) '×${siValue(value, '')}',
    ].join(' ');
  }
  if (name.isNotEmpty && 'ASKHFYGNW'.contains(id.isEmpty ? '-' : id[0])) {
    return name;
  }
  return siValue(value, unitOf(id));
}

/// Engineering notation for reading only: 10000 Ω is written "10 kΩ".
/// Up to six significant digits; the stored value is never rounded.
String siValue(Object? value, String unit, {int digits = 6}) {
  if (value is! num) return value == null ? '' : '$value $unit'.trim();
  if (value == 0) return '0 $unit'.trim();
  if (!value.isFinite) return '$value $unit'.trim();
  var power = ((math.log(value.abs()) / math.ln10 + 1e-9) / 3).floor() * 3;
  power = power.clamp(-15, 12);
  var text = (value / math.pow(10, power)).toStringAsPrecision(digits);
  if (!text.contains('e') && text.contains('.')) {
    text = text.replaceFirst(RegExp(r'\.?0+$'), '');
  }
  return '$text ${_prefixes[power]}$unit'.trim();
}

const _suffixes = {
  '': 1.0,
  'T': 1e12,
  'G': 1e9,
  'meg': 1e6,
  'k': 1e3,
  'K': 1e3,
  'm': 1e-3,
  'u': 1e-6,
  'µ': 1e-6,
  'μ': 1e-6,
  'n': 1e-9,
  'p': 1e-12,
  'f': 1e-15,
};

/// Reads "10k", "2,5m", "1Meg" or "1e-6". Null when invalid. A lone capital M is
/// refused: component values read it as milli, as SPICE does, and people as mega.
num? siNumber(String text) {
  final m = RegExp(
    r'^([+-]?(?:\d+(?:[.,]\d*)?|[.,]\d+)(?:[eE][+-]?\d+)?)\s*([mM][eE][gG]|[TGkKmuµμnpf]?)$',
  ).firstMatch(text.trim());
  if (m == null) return null;
  final number = double.parse(m[1]!.replaceAll(',', '.'));
  final suffix = m[2]!;
  final scale = _suffixes[suffix.length == 3 ? 'meg' : suffix]!;
  // Dividing by the exact inverse avoids 2.0000000000000003e-6 for "2u".
  final value = scale < 1
      ? number / (1 / scale).roundToDouble()
      : number * scale;
  if (!value.isFinite) return null;
  return value == value.roundToDouble() && value.abs() < 1e15
      ? value.round()
      : value;
}
