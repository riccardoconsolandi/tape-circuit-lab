import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'dialog.dart';

/// Lines of a long log or netlist that are drawn; the clipboard gets all of them.
const consoleLines = 1500;

/// What ngspice printed for a result, its netlist, and the last failed run.
Future<void> showSimulationConsole(
  BuildContext context,
  Map? result, {
  ({String text, int revision})? failure,
}) => showDialog<void>(
  context: context,
  builder: (_) => SimulationConsole(result: result, failure: failure),
);

class SimulationConsole extends StatelessWidget {
  final Map? result;
  final ({String text, int revision})? failure;
  const SimulationConsole({required this.result, this.failure, super.key});

  /// A sweep keeps one log per run.
  static String text(Object? value) =>
      value is List ? value.join('\n') : '${value ?? ''}';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = TapeTokens.of(context);
    final log = text(result?['log']).trim();
    final netlist = text(result?['netlist']).trim();

    Widget block(String title, String content, String copy) {
      final lines = content.split('\n');
      final shown = lines.length <= consoleLines
          ? content
          : [
              l.consoleTail('$consoleLines', '${lines.length}'),
              ...lines.skip(lines.length - consoleLines),
            ].join('\n');
      return TapeSection(
        title: title,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(
              shown,
              style: t.description.copyWith(fontFamily: 'Menlo', color: t.text),
            ),
            const SizedBox(height: TapeSpace.sm),
            TapeSecondaryButton(
              label: copy,
              onPressed: () => Clipboard.setData(ClipboardData(text: content)),
            ),
          ],
        ),
      );
    }

    return TapeDialog(
      title: l.consoleTitle,
      description: result == null
          ? null
          : l.consoleRun(
              '${result!['revision'] ?? '?'}',
              '${result!['mode'] ?? '?'}',
              '${result!['probe'] ?? '?'}',
            ),
      size: TapeDialogSize.workspace,
      onClose: () => Navigator.pop(context),
      actions: [
        TapeSecondaryButton(
          label: l.uiClose,
          onPressed: () => Navigator.pop(context),
        ),
      ],
      children: [
        if (failure != null)
          block(
            l.consoleFailed('${failure!.revision}'),
            failure!.text,
            l.uiCopyLog,
          ),
        if (log.isNotEmpty) block(l.consoleLog, log, l.uiCopyLog),
        if (netlist.isNotEmpty)
          block(l.consoleNetlist, netlist, l.uiCopyNetlist),
        if (failure == null && log.isEmpty && netlist.isEmpty)
          Text(l.consoleEmpty, style: t.description),
      ],
    );
  }
}
