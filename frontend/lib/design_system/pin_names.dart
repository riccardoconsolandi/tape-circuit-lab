import '../part_types.dart';

/// Letters printed at the terminals a, b, c of a schematic symbol.
const pinNames = {
  'Q': ['C', 'B', 'E'],
  'M': ['D', 'G', 'S'],
  'J': ['D', 'G', 'S'],
  'P': ['A', 'B', 'W'],
  'U': ['+', '−', 'OUT'],
  'X': ['1', '2', '3'],
  'T': ['P', 'G', 'K'],
  'D': ['A', 'K'],
  'Y': ['+', '−'],
  'N': ['+', '−'],
};

const terminalKeys = ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i'];

/// Names of the terminals a, b, c… of a part, as printed on its symbol.
List<String> terminalLabels(Map p) {
  final model = p['model'] ?? '';
  switch (p['id'][0]) {
    case 'A':
      return ['OUT1', '−1', '+1', 'V−', '+2', '−2', 'OUT2', 'V+'];
    case 'F':
      return ['P1', 'P2', 'S1', 'S2'];
    case 'H':
      return model == 'pentode'
          ? ['P', 'G1', 'G2', 'G3', 'K', 'H1', 'H2']
          : ['P1', 'G1', 'K1', 'H1', 'H2', 'P2', 'G2', 'K2', 'HT'];
    case 'K':
      return switch (model) {
        'trs' || 'trs-3.5' => ['Tip', 'Ring', 'Sleeve'],
        'trrs-3.5' => ['Tip', 'Ring 1', 'Ring 2', 'Sleeve'],
        'xlr3' => ['1', '2 +', '3 −'],
        'rca' => ['+', 'GND'],
        _ => ['Tip', 'Sleeve'],
      };
    case 'G':
      return isElectret(model) ? ['OUT', 'GND'] : ['1', '2 +', '3 −'];
    case 'S':
      if (model == 'spst' || model == '') return ['COM', 'NO'];
      final poles = terminalKeys.where((k) => p[k] != null).length ~/ 3;
      return [
        for (int i = 1; i <= poles; i++) ...['C$i', '1.$i', '2.$i'],
      ];
    default:
      return pinNames[p['id'][0]] ?? ['a', 'b'];
  }
}

/// The printed name of one terminal; the key itself when the part has none.
String terminalName(Map part, String key) {
  if ('${part['id'] ?? ''}'.isEmpty) return key;
  final names = terminalLabels(part), at = terminalKeys.indexOf(key);
  return at < 0 || at >= names.length ? key : names[at];
}
