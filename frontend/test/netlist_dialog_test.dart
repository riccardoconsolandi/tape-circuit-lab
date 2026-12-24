import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/backend_messages.dart';
import 'package:tape_circuit_lab/design_system/themes.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';
import 'package:tape_circuit_lab/netlist_dialog.dart';

void main() {
  final calls = <(String, Map<String, dynamic>)>[];
  final imported = <Map<String, dynamic>>[];
  Object? refusal;

  Future<dynamic> post(String op, Map<String, dynamic> data) async {
    calls.add((op, data));
    if (refusal != null) {
      final request = RequestOptions(path: op);
      throw DioException(
        requestOptions: request,
        response: Response(
          requestOptions: request,
          statusCode: 422,
          data: {'error': refusal},
        ),
      );
    }
    return {
      'revision': 3,
      'report': {
        'title': 't',
        'components': 2,
        'renamed': {'Rload': 'R1'},
        'warnings': ['Line 4: .ac not run. Choose the analysis in the app'],
      },
    };
  }

  Future<void> open(WidgetTester t, {String locale = 'en'}) async {
    t.view.physicalSize = const Size(1200, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    calls.clear();
    imported.clear();
    refusal = null;
    await t.pumpWidget(
      MaterialApp(
        theme: TapeTheme.dark,
        locale: Locale(locale),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: NetlistDialog(post: post, onImported: imported.add),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('sends the text as written and reports what happened', (t) async {
    await open(t);
    await t.tap(find.text('Import'));
    expect(calls, isEmpty, reason: 'nothing to import yet');
    await t.enterText(find.byKey(const Key('netlist-text')), 't\nR1 a 0 1k');
    await t.pump();
    await t.tap(find.text('Import'));
    await t.pumpAndSettle();
    expect(calls.single.$1, 'import_netlist');
    expect(calls.single.$2['text'], 't\nR1 a 0 1k');
    expect(imported.single['revision'], 3);
    expect(find.textContaining('Components imported: 2'), findsOneWidget);
    expect(find.textContaining('Rload → R1'), findsOneWidget);
    expect(find.textContaining('.ac not run'), findsOneWidget);
  });

  testWidgets('a refusal is shown in Italian and nothing is imported', (
    t,
  ) async {
    await open(t, locale: 'it');
    refusal = 'Line 2: directive .include is not supported';
    await t.enterText(find.byKey(const Key('netlist-text')), 't\n.include x');
    await t.pump();
    await t.tap(find.text('Importa'));
    await t.pumpAndSettle();
    expect(
      find.textContaining('Riga 2: la direttiva .include non è supportata'),
      findsOneWidget,
    );
    expect(imported, isEmpty);
  });

  test('every warning of the import has an Italian wording', () {
    for (final message in [
      'Line 3: AC stimulus of V1 not imported. Set it in the analysis setup',
      'Line 4: .tran not run. Choose the analysis in the app',
      'Line 5: "1f" means femtofarads in SPICE, not farads',
    ]) {
      expect(backendText('it', message), startsWith('Riga '), reason: message);
      expect(backendText('en', message), message);
    }
  });
}
