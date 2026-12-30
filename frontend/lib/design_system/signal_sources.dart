/// The sources of a circuit, the one that most likely carries the signal first.
///
/// The same order as the engine uses when no source is chosen: a microphone,
/// a source left at 0 V, one that does not feed a supply rail, then the rest.
List<Map> signalFirst(Iterable parts) {
  final sources = [
    for (final part in parts)
      if (part is Map && RegExp('^[VIG]').hasMatch('${part['id']}')) part,
  ];
  final supply = RegExp(
    r'^(vcc|vdd|vee|vss|vbat|vbb|bplus|hv|[+-]?\d+v\d*)$',
    caseSensitive: false,
  );
  int rank(Map p) {
    if ('${p['id']}'.startsWith('G')) return 0;
    if (p['value'] == 0) return 1;
    return supply.hasMatch('${p['a']}') || supply.hasMatch('${p['b']}') ? 3 : 2;
  }

  return [
    for (var wanted = 0; wanted < 4; wanted++)
      ...sources.where((p) => rank(p) == wanted),
  ];
}
