import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/design_system/workspace_navigation.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';

void main() {
  testWidgets('the access tab spins only while the assistant works', (t) async {
    Future<void> show(bool working, [String? step]) => t.pumpWidget(
      MaterialApp(
        locale: const Locale('it'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: WorkspaceNavigation(
            current: 'schematic',
            onSelect: (_) {},
            onLab: () {},
            onAssistant: () {},
            assistantWorking: working,
            assistantStep: step,
          ),
        ),
      ),
    );
    await show(true);
    expect(find.byKey(const ValueKey('assistant-working')), findsOneWidget);
    expect(find.byIcon(Icons.smart_toy_outlined), findsNothing);
    await show(false);
    expect(find.byKey(const ValueKey('assistant-working')), findsNothing);
    expect(find.byIcon(Icons.smart_toy_outlined), findsOneWidget);
    await show(true, '2/5 · Controllo il punto di lavoro');
    expect(find.text('2/5 · Controllo il punto di lavoro'), findsOneWidget);
    await show(true, 'passo ' * 13);
    expect(t.takeException(), isNull);
    final step = t.getSize(find.byKey(const ValueKey('assistant-step')));
    expect(step.width, lessThanOrEqualTo(320));
    // Once the work is over nothing is left of it.
    await show(false, '2/5 · Controllo il punto di lavoro');
    expect(find.byKey(const ValueKey('assistant-step')), findsNothing);
  });
  testWidgets('switches editor and opens lab without losing selection', (
    tester,
  ) async {
    var current = 'schematic';
    var labOpened = false;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: StatefulBuilder(
          builder: (context, update) => Scaffold(
            body: WorkspaceNavigation(
              current: current,
              onSelect: (value) => update(() => current = value),
              onLab: () => labOpened = true,
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('workspace-stripboard')));
    await tester.pump();
    expect(current, 'stripboard');
    expect(
      tester
          .widget<Semantics>(
            find
                .ancestor(
                  of: find.byKey(const ValueKey('workspace-stripboard')),
                  matching: find.byType(Semantics),
                )
                .first,
          )
          .properties
          .selected,
      isTrue,
    );
    await tester.tap(find.byKey(const ValueKey('workspace-lab')));
    expect(labOpened, isTrue);
    expect(current, 'stripboard');
  });

  testWidgets('destinations wrap in a narrow window and remain reachable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(480, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    String? selected;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: WorkspaceNavigation(
            current: 'schematic',
            onSelect: (value) => selected = value,
            onLab: () {},
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('workspace-stripboard')));
    expect(selected, 'stripboard');
    expect(tester.takeException(), isNull);
  });
}
