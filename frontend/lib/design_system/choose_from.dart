import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'dialog.dart';

/// Lets the user pick one of [items] instead of typing its name.
Future<T?> chooseFrom<T>(
  BuildContext context,
  String title,
  List<T> items,
  String Function(T) label, {
  String? empty,
}) => showDialog<T>(
  context: context,
  builder: (context) => TapeDialog(
    title: title,
    size: TapeDialogSize.compact,
    onClose: () => Navigator.pop(context),
    actions: [
      TapeSecondaryButton(
        label: AppLocalizations.of(context).uiCancel,
        onPressed: () => Navigator.pop(context),
      ),
    ],
    children: [
      if (items.isEmpty)
        Text(empty ?? '', style: TapeTokens.of(context).description)
      else
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final item in items)
              TapePressable(
                outlined: false,
                padding: const EdgeInsets.symmetric(
                  horizontal: TapeSpace.md,
                  vertical: TapeSpace.sm + 2,
                ),
                onPressed: () => Navigator.pop(context, item),
                builder: (context, color) => Text(
                  label(item),
                  style: TapeTokens.of(context).control.copyWith(color: color),
                ),
              ),
          ],
        ),
    ],
  ),
);
