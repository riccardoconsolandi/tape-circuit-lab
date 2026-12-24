import 'package:material_ui/material_ui.dart';

import 'design_system/dialog.dart';
import 'design_system/si.dart';
import 'l10n/app_localizations.dart';

/// The differences found by the backend, one line each.
List<String> revisionLines(AppLocalizations l, Map<String, dynamic> d) {
  String names(Object? list) => [
    for (final p in list as List? ?? const []) p is Map ? p['id'] : p,
  ].join(', ');
  final lines = <String>[
    if (names(d['added']) case final parts when parts != '')
      l.revisionAdded(parts),
    if (names(d['removed']) case final parts when parts != '')
      l.revisionRemoved(parts),
  ];
  for (final row in d['changed'] as List? ?? const []) {
    final String id = row['id'];
    final fields = Map<String, dynamic>.from(row['fields']);
    final value = fields.remove('value') as List?;
    if (value != null) {
      String shown(Object? v) => siValue(v, unitOf(id));
      lines.add(l.revisionValue(id, shown(value[0]), shown(value[1])));
    }
    final model = fields.remove('model') as List?;
    if (model != null) {
      // Pasted model cards are long: their first words are enough here.
      String shown(Object? v) => switch ('$v'.trim()) {
        '' => '—',
        final s when s.length > 24 => '${s.substring(0, 24)}…',
        final s => s,
      };
      lines.add(l.revisionValue(id, shown(model[0]), shown(model[1])));
    }
    final pins = fields.keys.where((k) => k.length == 1).toList();
    if (pins.isNotEmpty) lines.add(l.revisionWires(id));
    if (fields.length > pins.length) lines.add(l.revisionOther(id));
  }
  if (names(d['moved']) case final parts when parts != '') {
    lines.add(l.revisionMoved(parts));
  }
  final sections = (d['sections'] as List? ?? const []).cast<String>();
  if (sections.any(const {'notes', 'annotations'}.contains)) {
    lines.add(l.revisionNotes);
  }
  if (sections.contains('layouts')) lines.add(l.revisionBoards);
  if (sections.contains('audio')) lines.add(l.revisionAudio);
  if (sections.any(const {'analysis_settings', 'live', 'mains'}.contains)) {
    lines.add(l.revisionSettings);
  }
  return lines.isEmpty ? [l.revisionSame] : lines;
}

/// Shows what revision [target] would change and asks whether to restore it.
Future<bool> confirmRevision(
  BuildContext context,
  int target,
  Map<String, dynamic> changes,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) {
        final l = AppLocalizations.of(context);
        void close([bool ok = false]) => Navigator.pop(context, ok);
        return TapeDialog(
          title: l.recoverItem('$target'),
          description: l.revisionHelp,
          size: TapeDialogSize.compact,
          onClose: close,
          onSubmit: () => close(true),
          actions: [
            TapeSecondaryButton(label: l.uiCancel, onPressed: close),
            TapePrimaryButton(
              label: l.revisionRestore,
              onPressed: () => close(true),
            ),
          ],
          children: [
            for (final line in revisionLines(l, changes))
              Text(line, style: TapeTokens.of(context).control),
          ],
        );
      },
    ) ??
    false;
