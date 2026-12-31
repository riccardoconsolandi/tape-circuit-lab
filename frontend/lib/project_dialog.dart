import 'package:material_ui/material_ui.dart';

import 'design_system/dialog.dart';
import 'l10n/app_localizations.dart';

typedef ProjectTarget = ({String name, String? folder});

/// Name of the project and folder of its file. Null when the person cancels.
class SaveProjectDialog extends StatefulWidget {
  final String initialName;

  /// Null when the backend does not say where: the project is then saved
  /// inside the application only.
  final String? initialFolder;
  final Future<String?> Function(String current) pickFolder;
  const SaveProjectDialog({
    required this.initialName,
    required this.initialFolder,
    required this.pickFolder,
    super.key,
  });

  @override
  State<SaveProjectDialog> createState() => _SaveProjectDialogState();
}

class _SaveProjectDialogState extends State<SaveProjectDialog> {
  late final text = TextEditingController(text: widget.initialName)
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.initialName.length,
    );
  late String? folder = widget.initialFolder;

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  String get name => text.text.trim();
  bool get valid =>
      RegExp(r'^[a-zA-Z0-9_-]{1,48}$').hasMatch(name) && name != 'current';

  void accept() {
    if (valid) Navigator.pop(context, (name: name, folder: folder));
  }

  Future<void> change() async {
    final chosen = await widget.pickFolder(folder!);
    if (mounted && chosen != null) setState(() => folder = chosen);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final style = TapeTokens.of(context).control;
    return TapeDialog(
      title: l.askSaveName,
      size: TapeDialogSize.compact,
      autofocus: false,
      onClose: () => Navigator.pop(context),
      onSubmit: accept,
      actions: [
        TapeSecondaryButton(
          label: l.uiCancel,
          onPressed: () => Navigator.pop(context),
        ),
        TapePrimaryButton(
          label: l.saveAction,
          onPressed: valid ? accept : null,
        ),
      ],
      children: [
        TapeNumericField(
          label: l.saveNameLabel,
          numeric: false,
          fieldKey: const Key('project-name'),
          controller: text,
          autofocus: true,
          onChanged: (_) => setState(() {}),
          onSubmitted: accept,
        ),
        if (name.isNotEmpty && !valid) Text(l.saveNameRule, style: style),
        if (folder != null) ...[
          const SizedBox(height: TapeSpace.md),
          Text(l.saveFileIn, style: style),
          Text(
            name.isEmpty ? folder! : '$folder/$name.zip',
            key: const Key('project-path'),
            style: style,
          ),
          const SizedBox(height: TapeSpace.sm),
          Align(
            alignment: Alignment.centerLeft,
            child: TapeSecondaryButton(
              label: l.saveChangeFolder,
              onPressed: change,
            ),
          ),
        ],
      ],
    );
  }
}

enum QuitChoice { save, discard }

/// Asked before the application closes on unsaved work. Null stays open.
Future<QuitChoice?> askBeforeQuit(BuildContext context, String? name) =>
    showDialog<QuitChoice>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        final l = AppLocalizations.of(ctx);
        return TapeDialog(
          title: name == null ? l.quitTitle : l.quitTitleNamed(name),
          size: TapeDialogSize.compact,
          onClose: () => Navigator.pop(ctx),
          onSubmit: () => Navigator.pop(ctx, QuitChoice.save),
          actions: [
            TapeSecondaryButton(
              label: l.uiCancel,
              onPressed: () => Navigator.pop(ctx),
            ),
            TapeSecondaryButton(
              label: l.quitDiscard,
              onPressed: () => Navigator.pop(ctx, QuitChoice.discard),
            ),
            TapePrimaryButton(
              label: name == null ? l.quitCreate : l.saveAction,
              onPressed: () => Navigator.pop(ctx, QuitChoice.save),
            ),
          ],
          children: [
            Text(
              name == null ? l.quitTextNew : l.quitText,
              style: TapeTokens.of(ctx).control,
            ),
          ],
        );
      },
    );

Future<void> showSaveFailed(BuildContext context, String reason) =>
    showDialog<void>(
      context: context,
      builder: (ctx) => TapeDialog(
        title: AppLocalizations.of(ctx).saveFailed,
        size: TapeDialogSize.compact,
        onClose: () => Navigator.pop(ctx),
        actions: [
          TapePrimaryButton(
            label: AppLocalizations.of(ctx).labClose,
            onPressed: () => Navigator.pop(ctx),
          ),
        ],
        children: [Text(reason, style: TapeTokens.of(ctx).control)],
      ),
    );
