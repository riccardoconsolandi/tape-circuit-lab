import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/beginner_panel.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';

const parts = [
  {'id': 'V1', 'a': 'vin', 'b': '0', 'c': null, 'value': 1.0},
  {'id': 'R1', 'a': 'vin', 'b': 'out', 'c': null, 'value': 10000.0},
  {'id': 'C1', 'a': 'out', 'b': '0', 'c': null, 'value': 1e-7},
  {'id': 'R9', 'a': 'out', 'b': 'stray', 'c': null, 'value': 5.0},
];

Future<List<String>> pump(
  WidgetTester t, {
  Map<String, dynamic>? part,
  Map<String, String> terminals = const {},
  bool canRun = true,
}) async {
  t.view.physicalSize = const Size(400, 1600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final ran = <String>[];
  await t.pumpWidget(
    MaterialApp(
      locale: const Locale('it'),
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SingleChildScrollView(
          child: BeginnerPanel(
            part: part,
            terminals: terminals,
            parts: parts,
            canRun: canRun,
            onRun: ran.add,
            onOpenLab: () => ran.add('lab'),
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  return ran;
}

void main() {
  testWidgets('a transistor names its terminals as the drawing does', (
    t,
  ) async {
    await pump(
      t,
      part: {'id': 'Q1', 'a': 'out', 'b': 'vin', 'c': '0', 'value': 1.0},
      terminals: {'a': 'C', 'b': 'B', 'c': 'E'},
    );
    expect(find.text('Terminale C → nodo out, con R1, C1, R9'), findsOneWidget);
    expect(find.text('Terminale B → nodo vin, con V1, R1'), findsOneWidget);
    expect(find.text('Terminale E → nodo GND, con V1, C1'), findsOneWidget);
  });

  testWidgets('without a selection it says what to do', (t) async {
    await pump(t);
    expect(
      find.text(
        'Seleziona un componente per capire cosa fa e a cosa è collegato.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a part shows name, function, value and connections', (t) async {
    await pump(t, part: parts[1]);
    expect(find.text('R1 · Resistore'), findsOneWidget);
    expect(find.textContaining('Limita la corrente'), findsOneWidget);
    expect(find.text('Valore: 10 kΩ'), findsOneWidget);
    expect(find.text('Terminale a → nodo vin, con V1'), findsOneWidget);
    expect(find.text('Terminale b → nodo out, con C1, R9'), findsOneWidget);
    expect(find.textContaining('Terminale c'), findsNothing);
  });

  testWidgets('ground is named GND and a lone node is said so', (t) async {
    await pump(t, part: parts[3]);
    expect(
      find.text('Terminale b → nodo stray, nient\'altro collegato'),
      findsOneWidget,
    );
    await pump(t, part: parts[2]);
    expect(find.text('Terminale b → nodo GND, con V1'), findsOneWidget);
  });

  testWidgets('the five actions run the right analyses', (t) async {
    final ran = await pump(t);
    for (final label in [
      'Tensioni',
      'Correnti e consumo',
      'Risposta in frequenza',
      'Segnale nel tempo',
      'Suono e distorsione',
    ]) {
      await t.tap(find.text(label));
    }
    expect(ran, ['op', 'op_details', 'ac', 'tran', 'lab']);
    expect(find.textContaining('Per costruirlo'), findsOneWidget);
  });

  testWidgets('analyses are disabled when there is nothing to probe', (
    t,
  ) async {
    final ran = await pump(t, canRun: false);
    await t.tap(find.text('Tensioni'), warnIfMissed: false);
    await t.tap(find.text('Suono e distorsione'), warnIfMissed: false);
    expect(ran, isEmpty);
  });
}
