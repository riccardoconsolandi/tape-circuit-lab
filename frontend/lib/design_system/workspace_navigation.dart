import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import 'tokens.dart';

/// Persistent navigation between the areas of the laboratory.
class WorkspaceNavigation extends StatelessWidget {
  const WorkspaceNavigation({
    super.key,
    required this.current,
    required this.onSelect,
    required this.onLab,
    this.onAssistant,
    this.assistantWorking = false,
    this.assistantStep,
    this.enabled = true,
  });

  final String current;
  final ValueChanged<String> onSelect;
  final VoidCallback onLab;
  final VoidCallback? onAssistant;

  /// An assistant is still at work: its tab turns into a spinner.
  final bool assistantWorking;

  /// What the assistant says it is doing now, written beside the spinner.
  final String? assistantStep;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final tokens = TapeTokens.of(context);
    final destinations = [
      ('home', l.navHome, Icons.home_outlined),
      ('schematic', l.schematic, Icons.account_tree_outlined),
      ('simulation', l.navSimulation, Icons.show_chart),
      ('breadboard', l.breadboard, Icons.grid_on),
      ('perfboard', l.perfboard, Icons.apps),
      ('stripboard', l.stripboard, Icons.view_week_outlined),
      ('turretboard', l.navTurrets, Icons.linear_scale),
      ('assembly', l.navAssembly, Icons.build_outlined),
    ];
    Widget tab(
      Key key,
      String label,
      IconData icon,
      bool selected,
      VoidCallback action, {
      Widget? lead,
    }) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Semantics(
        selected: selected,
        child: TextButton.icon(
          key: key,
          onPressed: enabled ? action : null,
          icon: lead ?? Icon(icon, size: 18),
          label: Text(label),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            minimumSize: const Size(0, 40),
            backgroundColor: selected ? tokens.selected : null,
            foregroundColor: selected ? tokens.text : tokens.secondary,
            iconColor: selected ? tokens.accent : tokens.faint,
          ),
        ),
      ),
    );
    final assistant = onAssistant;
    return Material(
      color: colors.surfaceContainerLow,
      child: Row(
        children: [
          Expanded(
            child: Wrap(
              children: [
                for (final (id, label, icon) in destinations)
                  tab(
                    ValueKey('workspace-$id'),
                    label,
                    icon,
                    current == id,
                    () => onSelect(id),
                  ),
                if (assistant != null)
                  tab(
                    const ValueKey('workspace-assistant'),
                    l.accessMenu,
                    Icons.smart_toy_outlined,
                    false,
                    assistant,
                    lead: assistantWorking
                        ? Tooltip(
                            message: l.accessWorking,
                            child: SizedBox(
                              key: const ValueKey('assistant-working'),
                              width: 18,
                              height: 18,
                              child: Padding(
                                padding: const EdgeInsets.all(2),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  semanticsLabel: l.accessWorking,
                                ),
                              ),
                            ),
                          )
                        : null,
                  ),
                if (assistant != null && assistantWorking)
                  if (assistantStep case final step?)
                    Tooltip(
                      message: step,
                      excludeFromSemantics: true,
                      child: Container(
                        constraints: const BoxConstraints(
                          maxWidth: 320,
                          minHeight: 40,
                        ),
                        padding: const EdgeInsets.only(right: 8),
                        child: Center(
                          widthFactor: 1,
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              step,
                              key: const ValueKey('assistant-step'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: tokens.secondary),
                            ),
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            key: const ValueKey('workspace-lab'),
            onPressed: enabled ? onLab : null,
            icon: const Icon(Icons.graphic_eq, size: 18),
            label: Text(l.signalLab),
          ),
        ],
      ),
    );
  }
}
