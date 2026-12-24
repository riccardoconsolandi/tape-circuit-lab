import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'brand.dart';
import 'example_menu.dart';

export 'choose_from.dart' show chooseFrom;

/// Starting point: projects, didactic examples, help and settings.
/// Every entry calls an existing command; nothing runs by itself.
class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.projects,
    required this.examples,
    required this.settings,
    required this.onNew,
    required this.onOpen,
    required this.onExample,
    required this.onRecover,
    required this.onImport,
    required this.onGuide,
    this.onTutorial,
    required this.onContinue,
    this.enabled = true,
  });

  /// Saved projects, or null while they are being read.
  final List<String>? projects;
  final List<String> examples;
  final List<Widget> settings;
  final VoidCallback onNew, onRecover, onImport, onGuide, onContinue;
  final VoidCallback? onTutorial;
  final ValueChanged<String> onOpen, onExample;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final saved = projects;
    VoidCallback? when(VoidCallback f) => enabled ? f : null;
    Widget section(String title, List<Widget> children) => SizedBox(
      width: 340,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: 10),
              ...children,
            ],
          ),
        ),
      ),
    );
    Widget action(IconData icon, String label, VoidCallback f) =>
        TextButton.icon(
          onPressed: when(f),
          icon: Icon(icon, size: 18),
          label: Text(label),
        );
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 12, bottom: 32),
              child: TapeBrand(size: 34),
            ),
            Wrap(
              spacing: 18,
              runSpacing: 18,
              children: [
                section(l.homeProject, [
                  FilledButton.icon(
                    onPressed: when(onContinue),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: Text(l.homeContinue),
                  ),
                  action(Icons.add, l.newAction, onNew),
                  action(Icons.file_open_outlined, l.importZip, onImport),
                  action(Icons.history, l.recoverAction, onRecover),
                ]),
                section(l.homeSaved, [
                  if (saved == null)
                    const LinearProgressIndicator()
                  else if (saved.isEmpty)
                    Text(l.homeNoProjects)
                  else
                    for (final name in saved.take(12))
                      action(
                        Icons.description_outlined,
                        name,
                        () => onOpen(name),
                      ),
                  if (saved != null && saved.length > 12)
                    Text(l.homeMoreProjects('${saved.length - 12}')),
                ]),
                section(l.homeExamples, [
                  for (final name in ExampleMenu.essentials)
                    if (examples.contains(name))
                      action(
                        Icons.school_outlined,
                        ExampleMenu.label(l, name),
                        () => onExample(name),
                      ),
                ]),
                section(l.homeHelp, [
                  if (onTutorial case final start?)
                    FilledButton.icon(
                      key: const ValueKey('home-tutorial'),
                      onPressed: when(start),
                      icon: const Icon(Icons.school_outlined, size: 18),
                      label: Text(l.tutStartHome),
                    ),
                  action(Icons.menu_book_outlined, l.helpTitle, onGuide),
                  const SizedBox(height: 6),
                  Wrap(children: settings),
                ]),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
