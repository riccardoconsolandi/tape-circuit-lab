import 'package:material_ui/material_ui.dart';

import '../design_system/dialog.dart';
import 'board_text.dart';
import 'package_text.dart';

/// Recorded mounting data of one package, with an optional drawing.
class PackageDialog extends StatelessWidget {
  final String title;
  final Map package;
  final Widget? drawing;
  const PackageDialog({
    required this.title,
    required this.package,
    this.drawing,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final l = boardStrings(context);
    final t = TapeTokens.of(context);
    return TapeDialog(
      title: title,
      description: l.pinoutHelp,
      onClose: () => Navigator.pop(context),
      actions: [
        TapeSecondaryButton(
          label: l.uiClose,
          onPressed: () => Navigator.pop(context),
        ),
      ],
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (drawing != null) ...[
              drawing!,
              const SizedBox(width: TapeSpace.xl),
            ],
            Expanded(
              child: SelectableText(
                packageCard(l, package),
                style: t.control.copyWith(height: 1.5),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
