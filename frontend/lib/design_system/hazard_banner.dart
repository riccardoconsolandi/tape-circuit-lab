import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'tokens.dart';

enum Hazard { tube, mains, highVoltage }

/// Why this circuit can hurt. Mirrors hazards() in backend/app/physical/placement.py;
/// the voltages ngspice measured arrive with the validation of a board.
Set<Hazard> hazardsOf(Map circuit) {
  final parts = [...?circuit['parts'] as List?].cast<Map>();
  final layouts = (circuit['layouts'] as Map? ?? const {}).values.cast<Map>();
  String id(Map p) => '${p['id']}';
  final sources = parts
      .where((p) => id(p).startsWith('V'))
      .fold<double>(0, (sum, p) => sum + ((p['value'] as num?)?.abs() ?? 0));
  bool stepsUp(Map p) {
    final ratio = (p['turns_ratio'] as num?)?.toDouble() ?? 1;
    return ratio > 0 && sources * (ratio > 1 ? ratio : 1 / ratio) > 24;
  }

  return {
    if (parts.any(
      (p) =>
          id(p).startsWith('T') ||
          id(p).startsWith('H') ||
          ('${p['model'] ?? ''}').trim().toLowerCase().startsWith('tubediode('),
    ))
      Hazard.tube,
    if (circuit['mains'] == true || layouts.any((b) => b['mains'] == true))
      Hazard.mains,
    if (sources > 24 ||
        parts.any((p) => id(p).startsWith('F') && stepsUp(p)) ||
        layouts.any(
          (b) =>
              ((b['validation'] as Map?)?['hazards'] as List? ?? const []).any(
                (h) =>
                    '$h'.contains('exceeds 24 V') ||
                    '$h'.contains('above 24 V'),
              ),
        ))
      Hazard.highVoltage,
  };
}

/// Stays on the page for as long as the circuit is dangerous: it cannot be closed.
/// In a low window it keeps the title and the reasons and scrolls to the advice.
class HazardBanner extends StatefulWidget {
  final Set<Hazard> hazards;
  final double maxHeight;
  const HazardBanner({super.key, required this.hazards, this.maxHeight = 210});

  @override
  State<HazardBanner> createState() => _HazardBannerState();
}

class _HazardBannerState extends State<HazardBanner> {
  final scroll = ScrollController();

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hazards = widget.hazards;
    if (hazards.isEmpty) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final tokens = TapeTokens.of(context);
    final reasons = [
      if (hazards.contains(Hazard.tube)) l.hazardReasonTube,
      if (hazards.contains(Hazard.mains)) l.hazardReasonMains,
      if (hazards.contains(Hazard.highVoltage)) l.hazardReasonVoltage,
    ].join(' · ');
    final advice = [
      l.hazardLive,
      l.hazardCapacitors,
      l.hazardSupply,
      l.hazardBoards,
      l.hazardParts,
      l.hazardLimits,
    ];
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        key: const ValueKey('hazard-banner'),
        width: double.infinity,
        constraints: BoxConstraints(maxHeight: widget.maxHeight),
        decoration: BoxDecoration(
          color: tokens.error.withValues(alpha: .14),
          border: Border.all(color: tokens.error, width: 3),
        ),
        child: Scrollbar(
          controller: scroll,
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: scroll,
            padding: const EdgeInsets.all(TapeSpace.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 44,
                  color: tokens.error,
                ),
                const SizedBox(width: TapeSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.hazardTitle,
                        style: tokens.dialogTitle.copyWith(
                          color: tokens.error,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(reasons, style: tokens.label),
                      const SizedBox(height: TapeSpace.sm),
                      LayoutBuilder(
                        builder: (context, box) {
                          final columns = box.maxWidth >= 760 ? 2 : 1;
                          final width =
                              (box.maxWidth - TapeSpace.lg * (columns - 1)) /
                              columns;
                          return Wrap(
                            spacing: TapeSpace.lg,
                            runSpacing: TapeSpace.xs,
                            children: [
                              for (final line in advice)
                                SizedBox(
                                  width: width,
                                  child: Text('• $line', style: tokens.control),
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
