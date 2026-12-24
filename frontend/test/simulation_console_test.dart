import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/model_catalog.dart';
import 'package:tape_circuit_lab/design_system/simulation_console.dart';
import 'package:tape_circuit_lab/design_system/themes.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';
import 'package:tape_circuit_lab/l10n/app_localizations_en.dart';

Widget host(Widget child, [Locale locale = const Locale('en')]) => MaterialApp(
  locale: locale,
  theme: TapeTheme.dark,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

void main() {
  testWidgets('shows the log, the netlist and a failed run', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      host(
        const SimulationConsole(
          result: {
            'revision': 7,
            'mode': 'ac',
            'probe': 'out',
            'log': ['first run', 'second run'],
            'netlist': '* deck\n.end',
          },
          failure: (text: 'ngspice did not converge', revision: 7),
        ),
      ),
    );
    expect(find.text('Revision 7 · ac · probe out'), findsOneWidget);
    expect(find.text('first run\nsecond run'), findsOneWidget);
    expect(find.text('* deck\n.end'), findsOneWidget);
    expect(find.text('ngspice did not converge'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('says so before any run, in Italian too', (tester) async {
    await tester.pumpWidget(
      host(const SimulationConsole(result: null), const Locale('it')),
    );
    expect(find.text('Console di simulazione'), findsOneWidget);
    expect(find.textContaining('Nessuna simulazione'), findsOneWidget);
  });

  testWidgets('keeps a long log short on screen', (tester) async {
    final log = List.generate(consoleLines + 100, (i) => 'line $i').join('\n');
    await tester.pumpWidget(host(SimulationConsole(result: {'log': log})));
    final shown = tester
        .widget<SelectableText>(find.byType(SelectableText))
        .data!;
    expect(shown.split('\n'), hasLength(consoleLines + 1));
    expect(shown, endsWith('line ${consoleLines + 99}'));
  });

  test('a model is graded by the backend, a typed card by its source', () {
    final l = AppLocalizationsEn();
    const data = {
      'levels': {'2n3904': 2, 'germanium': 1},
    };
    String level(String model, [String source = '']) =>
        ModelCatalogDialog.level(l, data, model, source);
    expect(level('2N3904'), l.levelDocumented);
    expect(level('germanium'), l.levelIdeal);
    expect(level(''), l.levelIdeal);
    expect(level('.model q1 npn(bf=100)', 'datasheet'), l.levelDeclared);
    expect(level('.model q1 npn(bf=100)'), l.levelIdeal);
  });
}
