import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

class WorkflowGuide extends StatelessWidget {
  final String? current;
  final ValueChanged<String> onSelect;

  const WorkflowGuide({super.key, this.current, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);

    final steps = <(String, String)>[
      ('design', l.workflowDesign),
      ('simulate', l.workflowSimulate),
      ('listen', l.workflowListen),
      ('prototype', l.workflowPrototype),
      ('validate', l.workflowValidate),
      ('build', l.workflowBuild),
    ];

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 2,
      runSpacing: 2,
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          TextButton(
            key: ValueKey('workflow-${steps[i].$1}'),
            onPressed: () => onSelect(steps[i].$1),
            child: Text(
              steps[i].$2,
              style: TextStyle(
                fontWeight: steps[i].$1 == current
                    ? FontWeight.bold
                    : FontWeight.normal,
              ),
            ),
          ),
          if (i < steps.length - 1)
            const Text('→', style: TextStyle(fontSize: 12)),
        ],
      ],
    );
  }
}
