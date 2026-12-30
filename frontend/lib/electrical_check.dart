import 'package:material_ui/material_ui.dart';

import 'design_system/dialog.dart';
import 'l10n/app_localizations.dart';

String findingText(AppLocalizations l, Map f) {
  final parts = (f['parts'] as List).join(', ');
  final nets = (f['nets'] as List).join(', ');
  return switch (f['code']) {
    'empty' => l.ercEmpty,
    'no_ground' => l.ercNoGround,
    'no_source' => l.ercNoSource,
    'part_shorted' => l.ercPartShorted(parts, nets),
    'generic_model' => l.ercGenericModel(parts),
    'ideal_loop' => l.ercIdealLoop(parts, nets),
    'loose_terminal' => l.ercLooseTerminal(parts, nets),
    'no_dc_path' => l.ercNoDcPath(nets, parts),
    'source_nearly_shorted' => l.ercNearlyShorted(parts, '${f['detail']}'),
    'balanced_tied' => l.ercBalancedTied(parts, nets),
    'balanced_grounded' => l.ercBalancedGrounded(parts),
    'shield_open' => l.ercShieldOpen(parts, nets),
    'no_phantom' => l.ercNoPhantom(parts),
    'phantom_unequal' => l.ercPhantomUnequal(parts),
    'no_bias' => l.ercNoBias(parts, nets),
    'led_unlimited' => l.ercLedUnlimited(parts),
    'reverse_polarity' => l.ercReversePolarity(parts, '${f['detail']}'),
    _ => '${f['detail'] ?? f['code']}',
  };
}

/// Every finding of the electrical check. Pops with the reference to select.
class ElectricalCheckDialog extends StatelessWidget {
  const ElectricalCheckDialog({super.key, required this.findings});
  final List findings;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return TapeDialog(
      title: l.ercTitle,
      description: l.ercHelp,
      onClose: () => Navigator.pop(context),
      status: TapeStatusIndicator(l.ercScope),
      actions: [
        TapeSecondaryButton(
          label: l.uiClose,
          onPressed: () => Navigator.pop(context),
        ),
      ],
      children: [
        TapeSection(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, f) in findings.indexed) ...[
                if (i > 0) const Divider(),
                TapeNote(
                  findingText(l, f),
                  tone: switch (f['severity']) {
                    'error' => TapeTone.error,
                    'warning' => TapeTone.warning,
                    _ => TapeTone.neutral,
                  },
                  toneLabel: switch (f['severity']) {
                    'error' => l.ercError,
                    'warning' => l.ercWarning,
                    _ => l.ercInfo,
                  },
                  child: (f['parts'] as List).isEmpty
                      ? null
                      : Padding(
                          padding: const EdgeInsets.only(top: TapeSpace.sm),
                          child: Wrap(
                            spacing: TapeSpace.sm,
                            runSpacing: TapeSpace.sm,
                            children: [
                              for (final id in f['parts'])
                                TapeSecondaryButton(
                                  label: l.ercShow('$id'),
                                  onPressed: () => Navigator.pop(context, id),
                                ),
                            ],
                          ),
                        ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
