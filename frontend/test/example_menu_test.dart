import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/example_menu.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';

void main() {
  testWidgets('Italian essentials and the rest select unchanged server IDs', (
    t,
  ) async {
    final selected = <String>[];
    await t.pumpWidget(
      MaterialApp(
        locale: const Locale('it'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ExampleMenu(
            examples: const ['rc', 'bjt', 'tube', 'wien'],
            enabled: true,
            onSelected: selected.add,
          ),
        ),
      ),
    );
    await t.tap(find.text('Esempi ▾'));
    await t.pumpAndSettle();
    expect(find.text('Filtro RC passa-basso'), findsOneWidget);
    expect(find.text('tube'), findsNothing);
    await t.tap(find.text('Filtro RC passa-basso'));
    await t.pumpAndSettle();
    expect(selected, ['rc']);
    await t.tap(find.text('Esempi ▾'));
    await t.pumpAndSettle();
    await t.tap(find.text('Altri esempi…'));
    await t.pumpAndSettle();
    expect(find.text('Stadio a triodo (virtuale)'), findsOneWidget);
    expect(find.text('Rete di Wien'), findsOneWidget);
    await t.tap(find.text('Rete di Wien'));
    await t.pumpAndSettle();
    expect(selected, ['rc', 'wien']);
  });

  test('every shipped example has a name in both languages', () {
    final names = [
      for (final file in Directory('../examples/teaching').listSync())
        if (file.path.endsWith('.json'))
          file.uri.pathSegments.last.replaceAll('.json', ''),
    ];
    expect(names, isNotEmpty);
    for (final locale in AppLocalizations.supportedLocales) {
      final l = lookupAppLocalizations(locale);
      final labels = {for (final name in names) ExampleMenu.label(l, name)};
      expect(labels.length, names.length, reason: 'names must be distinct');
      expect(labels.intersection(names.toSet()), isEmpty);
    }
  });
}
