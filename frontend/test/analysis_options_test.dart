import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/analysis_options.dart';
import 'package:tape_circuit_lab/design_system/si.dart';
import 'package:tape_circuit_lab/electrical_check.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

const parts = [
  {'id': 'V1'},
  {'id': 'R1'},
  {'id': 'C1'},
  {'id': 'Q1'},
];

Widget host(
  Widget Function(BuildContext) dialog,
  void Function(Object?) done,
) => MaterialApp(
  locale: const Locale('it'),
  localizationsDelegates: const [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: Builder(
    builder: (context) => TextButton(
      onPressed: () async =>
          done(await showDialog<Object>(context: context, builder: dialog)),
      child: const Text('apri'),
    ),
  ),
);

void main() {
  Object? answer;
  Future<void> open(
    WidgetTester t,
    String mode, [
    Map<String, dynamic> initial = const {},
    String? selected,
  ]) async {
    answer = null;
    await t.pumpWidget(
      host(
        (_) => AnalysisOptionsDialog(
          title: 'x',
          mode: mode,
          initial: initial,
          parts: parts,
          selected: selected,
        ),
        (v) => answer = v,
      ),
    );
    await t.tap(find.text('apri'));
    await t.pumpAndSettle();
  }

  Finder field(String key) => find.byKey(ValueKey('option-$key'));

  test('engineering numbers', () {
    expect(siNumber('10k'), 10000);
    expect(siNumber('2,5m'), .0025);
    expect(siNumber('2u'), 2e-6);
    expect(siNumber('1Meg'), 1000000);
    expect(siNumber('1meg'), 1000000);
    expect(siNumber('-1e-6'), -1e-6);
    for (final bad in ['', 'k', '1 2', '1x', '1M', '1e999', 'NaN']) {
      expect(siNumber(bad), isNull, reason: bad);
    }
  });

  testWidgets('applies typed values and keeps unknown options', (t) async {
    await open(t, 'ac', {'start': 10, 'custom': true});
    await t.enterText(field('stop'), '20k');
    await t.tap(find.text('Applica'));
    await t.pumpAndSettle();
    expect(answer, {
      'custom': true,
      'scale': 'log',
      'start': 10,
      'stop': 20000,
      'points_per_decade': 200,
    });
  });

  testWidgets('an invalid number keeps the dialog open', (t) async {
    await open(t, 'ac');
    await t.enterText(field('start'), 'abc');
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(find.text('Inserisci un valore valido'), findsOneWidget);
    expect(answer, isNull);
  });

  testWidgets('a waveform shows its own fields and drops the others', (
    t,
  ) async {
    await open(t, 'tran', {'waveform': 'sine', 'frequency': 440, 'width': 1});
    expect(field('frequency'), findsOneWidget);
    await t.tap(field('waveform'));
    await t.pumpAndSettle();
    await t.tap(find.text('Elenco di punti').last);
    await t.pumpAndSettle();
    expect(field('frequency'), findsNothing);
    await t.enterText(field('points'), '0 0; 1m 5; 2m 0');
    await t.ensureVisible(find.text('Applica'));
    await t.tap(find.text('Applica'));
    await t.pumpAndSettle();
    expect(answer, {
      'waveform': 'points',
      'points': [
        [0, 0],
        [.001, 5],
        [.002, 0],
      ],
      'stop': .01,
      'maxstep': 2e-6,
    });
  });

  testWidgets('a family accepts values or model names, not a mix', (t) async {
    await open(t, 'family', {}, 'R1');
    await t.enterText(field('values'), '1k, x');
    await t.tap(find.text('Applica'));
    await t.pumpAndSettle();
    expect(answer, isNull);
    await t.enterText(field('values'), '1k, 4.7k');
    await t.tap(find.text('Applica'));
    await t.pumpAndSettle();
    expect((answer as Map)['values'], [1000, 4700]);
    expect((answer as Map)['part'], 'R1');
  });

  testWidgets('device curves offer only suitable parts', (t) async {
    await open(t, 'curves', {}, 'R1');
    await t.tap(find.text('Applica'));
    await t.pumpAndSettle();
    expect(answer, {'part': 'Q1'});
  });

  testWidgets('every analysis has a usable form in a small window', (t) async {
    t.view.physicalSize = const Size(640, 480);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    for (final mode in [
      'ac', 'tran', 'dc', 'noise', 'parameter', 'temperature', 'monte', //
      'impedance', 'current', 'group_delay', 'sensitivity', 'zout', 'family',
      'curves', 'headroom', 'op',
    ]) {
      await open(t, mode, {}, 'R1');
      expect(t.takeException(), isNull, reason: mode);
      await t.tap(find.text('Annulla'));
      await t.pumpAndSettle();
    }
  });

  testWidgets('the electrical check lists findings and selects a part', (
    t,
  ) async {
    await t.pumpWidget(
      host(
        (_) => const ElectricalCheckDialog(
          findings: [
            {
              'severity': 'error',
              'code': 'no_dc_path',
              'parts': ['C1'],
              'nets': ['x'],
              'detail': '',
            },
            {
              'severity': 'info',
              'code': 'generic_model',
              'parts': ['Q1'],
              'nets': [],
              'detail': '',
            },
          ],
        ),
        (v) => answer = v,
      ),
    );
    await t.tap(find.text('apri'));
    await t.pumpAndSettle();
    expect(
      find.text('Nessun percorso in continua verso massa da: x (C1).'),
      findsOneWidget,
    );
    await t.tap(find.text('Mostra Q1'));
    await t.pumpAndSettle();
    expect(answer, 'Q1');
  });
}
