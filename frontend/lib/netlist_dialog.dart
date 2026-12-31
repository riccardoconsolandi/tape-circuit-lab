import 'package:material_ui/material_ui.dart';

import 'design_system/backend_messages.dart';
import 'design_system/dialog.dart';
import 'design_system/error_text.dart';
import 'l10n/app_localizations.dart';

/// Pastes a SPICE netlist. The backend reads a documented subset and writes its
/// own deck, so nothing typed here reaches the simulator.
class NetlistDialog extends StatefulWidget {
  /// Sends an operation for the revision in view and returns the reply.
  final Future<dynamic> Function(String op, Map<String, dynamic> data) post;

  /// Receives the reply that carries the new draft.
  final ValueChanged<Map<String, dynamic>> onImported;
  const NetlistDialog({
    required this.post,
    required this.onImported,
    super.key,
  });

  @override
  State<NetlistDialog> createState() => _NetlistDialogState();
}

class _NetlistDialogState extends State<NetlistDialog> {
  final text = TextEditingController();
  bool busy = false;
  String? error;
  Map<String, dynamic>? report;

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  Future<void> run() async {
    if (busy || text.text.trim().isEmpty) return;
    setState(() {
      busy = true;
      error = null;
      report = null;
    });
    try {
      final reply = Map<String, dynamic>.from(
        await widget.post('import_netlist', {'text': text.text}),
      );
      widget.onImported(reply);
      if (mounted) {
        setState(() => report = Map<String, dynamic>.from(reply['report']));
      }
    } catch (e) {
      if (!mounted) return;
      final locale = AppLocalizations.of(context).localeName;
      setState(() => error = backendText(locale, errorText(e)));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  List<Widget> outcome(AppLocalizations l) {
    final d = report;
    if (d == null) return const [];
    final renamed = Map<String, dynamic>.from(d['renamed']);
    final warnings = List<String>.from(d['warnings']);
    return [
      TapeNote(
        [
          l.netlistImported('${d['components']}'),
          if (renamed.isNotEmpty)
            l.netlistRenamed(
              renamed.entries.map((e) => '${e.key} → ${e.value}').join(', '),
            ),
        ].join('\n'),
      ),
      if (warnings.isNotEmpty)
        TapeNote(
          warnings.map((w) => backendText(l.localeName, w)).join('\n'),
          tone: TapeTone.warning,
          toneLabel: l.netlistCheck,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return TapeDialog(
      autofocus: false,
      title: l.netlistTitle,
      description: l.netlistHelp,
      onClose: busy ? null : () => Navigator.pop(context),
      status: error == null
          ? null
          : TapeStatusIndicator(error!, tone: TapeTone.error),
      actions: [
        TapeSecondaryButton(
          label: l.labClose,
          onPressed: busy ? null : () => Navigator.pop(context),
        ),
        TapePrimaryButton(
          label: l.netlistImport,
          onPressed: busy || text.text.trim().isEmpty ? null : run,
        ),
      ],
      children: [
        TapeNumericField(
          label: l.netlistField,
          numeric: false,
          maxLines: 12,
          fieldKey: const Key('netlist-text'),
          controller: text,
          enabled: !busy,
          autofocus: true,
          onChanged: (_) => setState(() {}),
        ),
        ...outcome(l),
      ],
    );
  }
}
