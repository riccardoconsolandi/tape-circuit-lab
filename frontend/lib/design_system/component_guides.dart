import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';

/// Localized educational summaries do not replace device datasheets.
String? componentGuide(AppLocalizations l, String kind) => switch (kind) {
  'R' => l.guideR,
  'C' => l.guideC,
  'L' => l.guideL,
  'V' => l.guideV,
  'I' => l.guideI,
  'D' => l.guideD,
  'Q' => l.guideQ,
  'J' => l.guideJ,
  'M' => l.guideM,
  'P' => l.guideP,
  'U' => l.guideU,
  'W' => l.guideW,
  'A' => l.guideA,
  'S' => l.guideS,
  'K' => l.guideK,
  'F' => l.guideF,
  'T' => l.guideT,
  'H' => l.guideH,
  'X' => l.guideX,
  'Y' => l.guideY,
  'G' => l.guideG,
  'N' => l.guideN,
  _ => null,
};

class ComponentGuide extends StatelessWidget {
  const ComponentGuide({super.key, required this.message, required this.child});

  final String message;
  final Widget child;

  @override
  Widget build(BuildContext context) => Tooltip(message: message, child: child);
}
