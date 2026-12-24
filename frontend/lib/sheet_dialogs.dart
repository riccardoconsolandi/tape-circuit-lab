import 'package:material_ui/material_ui.dart';

import 'design_system/dialog.dart';
import 'l10n/app_localizations.dart';

/// How the sheet looks. None of it changes the circuit.
typedef SheetSettings = ({int grid, double wire, double text});

class SheetSettingsDialog extends StatefulWidget {
  final SheetSettings initial;
  final ValueChanged<SheetSettings> onChanged;
  const SheetSettingsDialog({
    required this.initial,
    required this.onChanged,
    super.key,
  });

  @override
  State<SheetSettingsDialog> createState() => _SheetSettingsDialogState();
}

class _SheetSettingsDialogState extends State<SheetSettingsDialog> {
  late SheetSettings value = widget.initial;

  void change(SheetSettings next) {
    setState(() => value = next);
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return TapeDialog(
      title: l.sheetTitle,
      size: TapeDialogSize.compact,
      onClose: () => Navigator.pop(context),
      actions: [
        TapePrimaryButton(
          label: l.labClose,
          onPressed: () => Navigator.pop(context),
        ),
      ],
      children: [
        TapeSegmentedControl<int>(
          label: l.sheetGrid,
          value: value.grid,
          items: const [(10, '10'), (20, '20'), (40, '40')],
          onChanged: (v) =>
              change((grid: v, wire: value.wire, text: value.text)),
        ),
        TapeSegmentedControl<double>(
          label: l.sheetWire,
          value: value.wire,
          items: [(1.6, l.sheetThin), (3, l.sheetMedium), (5, l.sheetThick)],
          onChanged: (v) =>
              change((grid: value.grid, wire: v, text: value.text)),
        ),
        TapeSegmentedControl<double>(
          label: l.sheetText,
          value: value.text,
          items: [(1, l.sheetNormal), (1.5, l.sheetLarge), (2, l.sheetHuge)],
          onChanged: (v) =>
              change((grid: value.grid, wire: value.wire, text: v)),
        ),
      ],
    );
  }
}

/// Returns the new text, or null when the window is dismissed.
class AnnotationDialog extends StatefulWidget {
  final String initial;
  const AnnotationDialog({this.initial = '', super.key});

  @override
  State<AnnotationDialog> createState() => _AnnotationDialogState();
}

class _AnnotationDialogState extends State<AnnotationDialog> {
  late final text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  void accept() => Navigator.pop(context, text.text);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return TapeDialog(
      title: l.annotationTitle,
      description: l.annotationHelp,
      size: TapeDialogSize.compact,
      autofocus: false,
      onClose: () => Navigator.pop(context),
      onSubmit: accept,
      actions: [
        TapeSecondaryButton(
          label: l.labClose,
          onPressed: () => Navigator.pop(context),
        ),
        TapePrimaryButton(label: l.annotationOk, onPressed: accept),
      ],
      children: [
        TapeNumericField(
          label: l.annotationField,
          numeric: false,
          fieldKey: const Key('annotation-text'),
          controller: text,
          autofocus: true,
          onSubmitted: accept,
        ),
      ],
    );
  }
}
