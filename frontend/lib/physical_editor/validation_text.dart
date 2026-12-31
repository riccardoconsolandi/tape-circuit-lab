import '../design_system/pin_names.dart';
import '../design_system/si.dart';
import '../l10n/app_localizations.dart';

const _template =
    ': template dimensions and polarity require bench verification';

/// Readable report of a board check: outcome, problems, nominal stresses and
/// what still needs the bench. Every number comes from [report]; the complete
/// data stays available through the API and the exports.
String validationReport(
  AppLocalizations l,
  Map? report,
  String status,
  String Function(String) tr,
) {
  if (report == null) return l.checkNotRun;
  final screen = report['rating_screen'];
  final components = screen is Map ? screen['components'] : null;
  final errors = [for (final e in report['errors'] ?? const []) '$e'];
  final warnings = [for (final w in report['warnings'] ?? const []) '$w'];
  final indicative = [
    for (final w in warnings)
      if (w.endsWith(_template)) w.substring(0, w.length - _template.length),
  ];
  String section(String title, List<String> lines) =>
      '$title\n${lines.map((s) => '• $s').join('\n')}';
  return [
    errors.isEmpty ? status : tr('Layout needs attention'),
    if (errors.isNotEmpty)
      section(l.checkProblems, [for (final e in errors) terminalNames(tr(e))]),
    if (screen is Map)
      section(l.checkNominal, [
        if (screen['node_span_V'] is num)
          l.checkSpan(siValue(screen['node_span_V'], 'V', digits: 4)),
        if (components is Map)
          for (final entry in components.entries)
            '${entry.key}: ${_stress(l, entry.value as Map)}',
        l.checkScope,
      ]),
    section(l.checkBench, [
      if (indicative.isNotEmpty) l.checkIndicative(indicative.join(', ')),
      for (final w in warnings)
        if (!w.endsWith(_template)) tr(w),
    ]),
  ].join('\n\n');
}

String _stress(AppLocalizations l, Map values) {
  final volts = <num>[
    for (final key in ['V_ab', 'V_ac', 'V_bc'])
      if (values[key] is num) (values[key] as num).abs(),
  ];
  final nodes = values['terminal_voltages_V'];
  if (nodes is Map && nodes.isNotEmpty) {
    final all = nodes.values.cast<num>().toList()..sort();
    volts.add(all.last - all.first);
  }
  volts.sort();
  final amps = values['peak_terminal_A'], watts = values['mean_W'];
  return [
    if (volts.isNotEmpty) l.checkVoltage(siValue(volts.last, 'V', digits: 4)),
    if (amps is num) l.checkCurrent(siValue(amps, 'A', digits: 4)),
    if (watts is num)
      l.checkPower(
        siValue(watts.abs() < 1e-9 ? 0 : watts.abs(), 'W', digits: 4),
      ),
  ].join(' · ');
}

/// "Q1.a" reads as "Q1.C": the letters printed on the schematic symbol.
String terminalNames(String text) => text.replaceAllMapped(
  RegExp(r'\b(([A-Z])\w*)\.([abc])\b'),
  (m) {
    final names = pinNames[m[2]];
    final at = 'abc'.indexOf(m[3]!);
    return names == null || at >= names.length ? m[0]! : '${m[1]}.${names[at]}';
  },
);
