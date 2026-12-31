import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'dialog.dart';

/// Which analyses follow each change. Pops the modes and the delay.
class LiveSettingsDialog extends StatefulWidget {
  static const modes = [
    'op',
    'ac',
    'tran',
    'fft',
    'power',
    'energy',
    'impedance',
    'zout',
    'headroom',
    'dc',
    'audio',
  ];
  final Set<String> enabled;
  final double delay;
  final String Function(AppLocalizations, String) name;
  const LiveSettingsDialog({
    required this.enabled,
    required this.delay,
    required this.name,
    super.key,
  });

  @override
  State<LiveSettingsDialog> createState() => _LiveSettingsDialogState();
}

class _LiveSettingsDialogState extends State<LiveSettingsDialog> {
  late final enabled = {...widget.enabled};
  late double delay = widget.delay;

  void apply() => Navigator.pop(context, (enabled.toList(), delay.round()));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return TapeDialog(
      title: l.uiLiveTitle,
      description: l.uiLiveHint,
      onClose: () => Navigator.pop(context),
      onSubmit: apply,
      actions: [
        TapeSecondaryButton(
          label: l.uiCancel,
          onPressed: () => Navigator.pop(context),
        ),
        TapePrimaryButton(label: l.uiApply, onPressed: apply),
      ],
      children: [
        TapeSection(
          title: l.liveModes,
          description: l.liveModesHelp,
          child: TapeGrid(
            column: TapeSize.column,
            children: [
              for (final mode in LiveSettingsDialog.modes)
                TapeToggle(
                  label: widget.name(l, mode),
                  value: enabled.contains(mode),
                  onChanged: (on) => setState(
                    () => on ? enabled.add(mode) : enabled.remove(mode),
                  ),
                ),
            ],
          ),
        ),
        TapeSection(
          title: l.liveDelay,
          description: l.liveDelayHelp,
          child: Row(
            children: [
              Expanded(
                child: Slider(
                  value: delay,
                  min: 150,
                  max: 500,
                  divisions: 14,
                  semanticFormatterCallback: (v) => '${v.round()} ms',
                  onChanged: (v) => setState(() => delay = v),
                ),
              ),
              SizedBox(
                width: 64,
                child: Text(
                  '${delay.round()} ms',
                  textAlign: TextAlign.end,
                  style: TapeTokens.of(context).value,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
