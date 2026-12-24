import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import 'component_guides.dart';
import 'si.dart';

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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (part == null)
          Text(l.beginnerPick)
        else ...[
          _partInfo(l),
          const SizedBox(height: 8),
          _connections(l),
        ],
        const SizedBox(height: 8),
        _actions(l),
      ],
    );
  }

  Widget _partInfo(AppLocalizations l) {
    final id = part!['id'] as String;
    final guide = componentGuide(l, id[0]);
    final name = guide != null ? guide.split('\n').first : id;
    final function = guide?.split('\n').skip(1).join('\n');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$id · $name'),
        if (function != null && function.isNotEmpty) Text(function),
        if (partValue(part) case final String s when s.isNotEmpty)
          Text(countsDevices(id) ? s : l.beginnerValue(s)),
      ],
    );
  }

  Widget _connections(AppLocalizations l) {
    final children = <Widget>[];
    const keys = ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i'];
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
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }

  Widget _actions(AppLocalizations l) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _action(l, l.beginnerVoltages, l.beginnerVoltagesHint, 'op'),
        _action(l, l.beginnerCurrents, l.beginnerCurrentsHint, 'op_details'),
        _action(l, l.beginnerResponse, l.beginnerResponseHint, 'ac'),
        _action(l, l.beginnerTime, l.beginnerTimeHint, 'tran'),
        TextButton(
          onPressed: canRun ? onOpenLab : null,
          child: Text(l.beginnerSound),
        ),
        Text(l.beginnerSoundHint, style: const TextStyle(fontSize: 11)),
        const SizedBox(height: 8),
        Text(l.beginnerAssembly),
      ],
    );
  }

  Widget _action(AppLocalizations l, String label, String hint, String mode) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        TextButton(
          onPressed: canRun ? () => onRun(mode) : null,
          child: Text(label),
        ),
        Text(hint, style: const TextStyle(fontSize: 11)),
      ],
    );
  }
}
