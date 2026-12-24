import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';
import 'package:tape_circuit_lab/l10n/app_localizations_it.dart';
import 'package:tape_circuit_lab/physical_editor/package_catalog.dart';
import 'package:tape_circuit_lab/physical_editor/package_text.dart';

void main() {
  final catalog =
      jsonDecode(File('test/fixtures/packages.json').readAsStringSync()) as Map;

  Future<List<Object?>> open(WidgetTester tester, {String? part}) async {
    final log = <Object?>[];
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('it'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => log.add(
              await showDialog<String>(
                context: context,
                builder: (_) => PackageCatalogDialog(
                  catalog: catalog,
                  keys: catalog.keys.cast<String>().toList(),
                  part: part,
                  onDetails: (key) => log.add('details $key'),
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return log;
  }

  testWidgets('a search finds a real part and its details', (tester) async {
    final log = await open(tester);
    expect(find.text('${catalog.length} di ${catalog.length}'), findsOneWidget);
    expect(find.text('Usa'), findsNothing);
    await tester.enterText(find.byType(TextField), 'ONSEMI 2n3055');
    await tester.pumpAndSettle();
    expect(find.text('1 di ${catalog.length}'), findsOneWidget);
    expect(find.textContaining('VCEO: 60 V'), findsOneWidget);
    await tester.tap(find.text('Dettagli'));
    expect(log, ['details onsemi-2n3055']);
    await tester.enterText(find.byType(TextField), 'nulla di simile');
    await tester.pumpAndSettle();
    expect(find.textContaining('Nessun contenitore'), findsOneWidget);
  });

  testWidgets('choosing returns the catalog key', (tester) async {
    final log = await open(tester, part: 'Q1');
    await tester.enterText(find.byType(TextField), '2n3055');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Usa'));
    await tester.pumpAndSettle();
    expect(log, ['onsemi-2n3055']);
  });

  test('a metal case pin reads as one Italian label', () {
    expect(
      pinText(AppLocalizationsIt(), 'Collector-case'),
      'Collettore (involucro)',
    );
  });
}
