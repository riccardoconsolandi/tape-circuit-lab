import 'pin_names.dart';
import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import 'component_guides.dart';
import 'controls.dart';
import 'side_panel.dart';
import 'si.dart';
import 'tokens.dart';

class BeginnerPanel extends StatelessWidget {
  const BeginnerPanel({
    super.key,
    required this.part,
    required this.parts,
    required this.canRun,
    required this.onRun,
    required this.onOpenLab,
    this.terminals = const {},
  });

  final Map<String, dynamic>? part;
  final List<dynamic> parts;
  final bool canRun;
  final void Function(String mode) onRun;
  final VoidCallback onOpenLab;

  /// Names printed beside the selected symbol, by terminal key: a BJT's
  /// `a` is its collector. A key with no name here is shown as it is.
  final Map<String, String> terminals;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = TapeTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (part == null)
          Text(l.beginnerPick, style: t.description)
        else
          SideCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: TapeSpace.sm,
              children: [_partInfo(l, t), _connections(l, t)],
            ),
          ),
        const SizedBox(height: TapeSpace.md),
        _actions(l, t),
      ],
    );
  }

  Widget _partInfo(AppLocalizations l, TapeTokens t) {
    final id = part!['id'] as String;
    final guide = componentGuide(l, id[0]);
    final name = guide != null ? guide.split('\n').first : id;
    final function = guide?.split('\n').skip(1).join('\n');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$id · $name', style: t.sectionTitle),
        if (function != null && function.isNotEmpty)
          Text(function, style: t.description),
        if (partValue(part) case final String s when s.isNotEmpty)
          Text(countsDevices(id) ? s : l.beginnerValue(s), style: t.control),
      ],
    );
  }

  Widget _connections(AppLocalizations l, TapeTokens t) {
    final children = <Widget>[];
    const keys = terminalKeys;
    for (final key in keys) {
      final node = part![key];
      if (node == null) continue;
      final name = terminals[key] ?? key;
      final shownNode = node == '0' ? 'GND' : node as String;
      final others = parts
          .where((p) => p['id'] != part!['id'])
          .where((p) => keys.any((k) => p[k] == node))
          .map((p) => p['id'] as String)
          .join(', ');
      children.add(
        Text(
          others.isNotEmpty
              ? l.beginnerConnection(name, shownNode, others)
              : l.beginnerAlone(name, shownNode),
          style: t.description,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }

  Widget _actions(AppLocalizations l, TapeTokens t) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (icon, label, hint, mode) in [
          (Icons.bolt, l.beginnerVoltages, l.beginnerVoltagesHint, 'op'),
          (Icons.equalizer, l.anSpectrum, l.beginnerSpectrumHint, 'spectrum'),
          (
            Icons.battery_charging_full,
            l.beginnerCurrents,
            l.beginnerCurrentsHint,
            'op_details',
          ),
          (Icons.show_chart, l.beginnerResponse, l.beginnerResponseHint, 'ac'),
          (Icons.timeline, l.beginnerTime, l.beginnerTimeHint, 'tran'),
        ])
          _row(icon, label, hint, () => onRun(mode)),
        _row(Icons.graphic_eq, l.beginnerSound, l.beginnerSoundHint, onOpenLab),
        const SizedBox(height: TapeSpace.xs),
        Text(l.beginnerAssembly, style: t.description),
      ],
    );
  }

  Widget _row(IconData icon, String name, String hint, VoidCallback run) =>
      Padding(
        padding: const EdgeInsets.only(bottom: TapeSpace.sm),
        child: TapeActionRow(
          icon: icon,
          name: name,
          description: hint,
          onPressed: canRun ? run : null,
        ),
      );
}
