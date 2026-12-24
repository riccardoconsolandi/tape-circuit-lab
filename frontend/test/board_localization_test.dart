import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';
import 'package:tape_circuit_lab/physical_editor/editor.dart';

void main() {
  testWidgets('the board editor reads Italian and keeps command values', (
    t,
  ) async {
    t.view.physicalSize = const Size(1600, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final ops = <String>[];

    await t.pumpWidget(
      MaterialApp(
        locale: const Locale('it'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: PhysicalEditor(
            kind: 'perfboard',
            circuit: const {'parts': [], 'layouts': {}},
            command: (op, args) async {
              ops.add(op);
              return op == 'list_physical_packages' ? {'packages': {}} : {};
            },
            select: (_) {},
            selected: null,
            presenting: false,
            result: null,
          ),
        ),
      ),
    );
    await t.pumpAndSettle();

    expect(find.text('Opzioni'), findsOneWidget);
    expect(find.text('Nuova ▾'), findsOneWidget);
    expect(find.textContaining('Non verificata'), findsOneWidget);
    expect(find.text('Generate Perfboard Layout'), findsNothing);
    // Two-word menu entries must translate as a whole, not word by word.
    await t.tap(find.text('Nuova ▾'));
    await t.pumpAndSettle();
    expect(find.text('Usa le opzioni'), findsOneWidget);
    await t.tapAt(const Offset(5, 800));
    await t.pumpAndSettle();
    await t.tap(find.text('Genera layout Millefori'));
    await t.pumpAndSettle();
    expect(ops, contains('generate_perfboard_layout'));
  });
}
