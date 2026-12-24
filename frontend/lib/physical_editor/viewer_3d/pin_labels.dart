/// A pin name to draw at a hole of the board.
class PinLabel {
  final String part, hole, text;
  const PinLabel(this.part, this.hole, this.text);
}

/// Labels for the pins of every placed part, or only of [only]. The text is
/// the package pin number plus its label when they differ; a pin the catalog
/// does not describe falls back to its terminal name. Nothing is invented.
List<PinLabel> pinLabels(
  Map board,
  Map catalog, {
  String? only,
  String Function(String) name = _asWritten,
}) {
  final labels = <PinLabel>[];
  final placements = board['placements'] as Map? ?? const {};
  for (final part in placements.keys.map((k) => '$k').toList()..sort()) {
    if (only != null && part != only) continue;
    final placement = placements[part] as Map;
    final pins = placement['pins'] as Map? ?? const {};
    final described = <String, Map>{
      for (final pin
          in ((catalog[placement['package']] as Map?)?['pins'] as List? ??
              const []))
        '${(pin as Map)['terminal']}': pin,
    };
    for (final terminal in pins.keys.map((k) => '$k').toList()..sort()) {
      final pin = described[terminal];
      final number = '${pin?['number'] ?? ''}',
          label = '${pin?['label'] ?? ''}';
      final text = pin == null
          ? terminal
          : (label.isEmpty || label == number
                ? number
                : '$number ${name(label)}');
      labels.add(PinLabel(part, '${pins[terminal]}', text));
    }
  }
  return labels;
}

String _asWritten(String label) => label;
