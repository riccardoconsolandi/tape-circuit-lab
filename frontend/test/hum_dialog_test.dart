import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/hum_dialog.dart';
import 'package:tape_circuit_lab/design_system/dialog.dart';
import 'package:tape_circuit_lab/design_system/themes.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';

import 'visual_tool.dart';

HumMap circuit() =>
    jsonDecode(File('test/fixtures/hum_circuit.json').readAsStringSync());

HumSetup amplifier(String wiring) => HumSetup()
  ..quality = 'ideal'
  ..mains['V2'] = (rms: 200, opposite: false)
  ..mains['V3'] = (rms: 200, opposite: true)
  ..wiring = wiring
  ..enclosure = 'earth'
  ..source = 'V1'
  ..amplitude = .1
  ..otherDevice = true
  ..earthVolts = .02;

final humAnswer = <String, dynamic>{
  'mode': 'hum',
  'probe': 'out',
  'frequency': 50,
  'hum_V': 2.3e-3,
  'numerical_floor_V': 6e-6,
  'resolved': true,
  'signal_V': 11.2,
  'hum_dB': -73.8,
  'rows': [
    [50, 1e-4],
    [100, 2e-3],
  ],
  'causes': [
    {'cause': 'supply', 'rms_V': 2.2e-3, 'resolved': true},
    {'cause': 'earth_loop', 'rms_V': 1e-6, 'resolved': false},
  ],
  'wires': [
    {
      'a': 'a2',
      'b': 'b2',
      'rms_V': 1e-4,
      'without_V': 2.2e-3,
      'resolved': true,
    },
  ],
  'cables': [
    {
      'end': 'T1.b',
      'beside': 'heater',
      'rms_V': 2e-4,
      'without_V': 2.1e-3,
      'resolved': true,
    },
  ],
  'other_V': 3e-5,
  'fields': [
    {
      'end': 'T1.b',
      'microtesla': 4.2,
      'volts': 1.3e-6,
      'rms_V': 3e-4,
      'without_V': 2e-3,
      'resolved': true,
      'axes': {'x': 2e-8, 'y': 4e-7, 'z': 1.3e-6},
    },
  ],
  'warnings': ['other: voltage between earths not entered'],
};

HumMap boardAnswer() =>
    jsonDecode(File('test/fixtures/hum_board.json').readAsStringSync());

Map<String, HumSetup> windowCases() => {
  for (final wiring in ['turretboard', 'star', 'chain'])
    wiring: amplifier(wiring),
  // The input sits between the rectified winding and its filter capacitor.
  'bad_chain': amplifier('chain')
    ..otherDevice = false
    ..order = ['V2.b', 'V3.b', 'V1.b', 'R1.b', 'R3.b', 'R5.b', 'F1.d'],
  'cables': amplifier('star')
    ..otherDevice = false
    ..heaterAmps = .6
    ..cables.add(HumCable('T1.b', 'heater')..height = 5)
    ..cables.add(HumCable('T2.b', 'V2.a')),
  'fields': amplifier('star')
    ..otherDevice = false
    ..region = 'usa'
    ..quality = 'typical'
    ..toneHertz = 200
    ..off.add('level')
    ..transformers.add(HumTransformer()..field = 20)
    ..loops.add(HumLoop('T1.b')),
  'good_chain': amplifier('chain')..otherDevice = false,
};

HumMap adviceAnswer() =>
    jsonDecode(File('test/fixtures/hum_advice.json').readAsStringSync());

void main() {
  setUpAll(loadSystemFonts);

  test('the request matches the one the backend tests run', () {
    // Run with UPDATE_HUM=1 after changing the request on purpose.
    final file = File('test/fixtures/hum_options.json');
    final made = {
      for (final e in windowCases().entries)
        e.key: humOptions(circuit(), e.value),
    };
    if (Platform.environment['UPDATE_HUM'] == '1') {
      file.writeAsStringSync('${jsonEncode(made)}\n');
    }
    expect(jsonDecode(jsonEncode(made)), jsonDecode(file.readAsStringSync()));
  });

  test('a correction changes the window as the calculation did', () {
    // Written by backend/tests/test_hum_advice.py.
    final HumMap changes = jsonDecode(
      File('test/fixtures/hum_changes.json').readAsStringSync(),
    );
    HumMap plain(Object made) => jsonDecode(jsonEncode(made));
    // The order of the wires, and names of points that carry nothing, do not matter.
    HumMap sorted(HumMap d) => d
      ..['wires'] = ([
        for (final w in d['wires'] as List)
          jsonEncode(SplayTreeMap<String, dynamic>.of(w as HumMap)),
      ]..sort());
    var checked = 0;
    for (final MapEntry(key: name, value: steps) in changes.entries) {
      for (final step in steps as List) {
        final setup = windowCases()[name]!;
        expect(adoptIdea(setup, step['idea'] as Map), isTrue);
        final made = plain(humOptions(circuit(), setup));
        expect(
          sorted(made),
          sorted(plain(step['options'] as Object)),
          reason: '$name ${step['idea']}',
        );
        checked++;
      }
    }
    expect(checked, greaterThan(12));
    expect(adoptIdea(HumSetup(), {'kind': 'larger_capacitor'}), isFalse);
  });

  test('the chassis joins the input ground unless another point is chosen', () {
    final setup = amplifier('chain')
      ..otherDevice = false
      ..order = ['V2.b'];
    HumMap join() => (humOptions(circuit(), setup)['joins'] as List).single;
    expect(join()['point'], 'v1_b');
    setup.joinAt = 'C5.b';
    expect(join()['point'], 'c5_b');
  });

  test('stretches beside other wires are sent and stored', () {
    final setup = amplifier('star')
      ..otherDevice = false
      ..cables.add(HumCable('T1.b', 'heater')..height = 4)
      ..cables.add(HumCable('T2.b', 'V2.a')..shielded = true);
    final options = humOptions(circuit(), setup);
    final [first, second] = options['cables'] as List;
    expect(first['ground'], 'v1_b');
    expect(first['height_mm'], 4);
    expect(second['shield'], {'point': 'v1_b'});
    expect(options['heater']['amps'], .3);
    expect(
      HumSetup.from(jsonDecode(jsonEncode(setup.toJson()))).toJson(),
      setup.toJson(),
    );
    setup
      ..enclosure = 'none'
      ..cables.removeAt(0);
    final after = humOptions(circuit(), setup);
    expect(after.containsKey('heater'), isFalse);
    expect(after['cables'].single.containsKey('chassis'), isFalse);
  });

  test('settings survive a round trip', () {
    final setup = amplifier('chain')..order = ['V2.b', 'V1.b'];
    expect(
      HumSetup.from(jsonDecode(jsonEncode(setup.toJson()))).toJson(),
      setup.toJson(),
    );
  });

  test('an unknown earth voltage is left out, not sent as zero', () {
    final options = humOptions(circuit(), amplifier('star')..earthVolts = null);
    expect(options['chassis']['other'].containsKey('earth_volts'), isFalse);
  });

  testWidgets('a stretch can be added, shielded and removed', (tester) async {
    tester.view.physicalSize = const Size(1300, 3600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    HumMap? sent;
    await tester.pumpWidget(
      MaterialApp(
        theme: TapeTheme.dark,
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: HumDialog(
          post: (op, data) async {
            if (op == 'start') sent = data['options'];
            return switch (op) {
              'start' => {'job': 'x'},
              'job' => {'status': 'done', 'result': humAnswer},
              _ => {'revision': 3},
            };
          },
          revision: 3,
          probe: 'out',
          circuit: circuit(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> press(String key) async {
      await tester.ensureVisible(find.byKey(ValueKey(key)));
      await tester.tap(find.byKey(ValueKey(key)));
      await tester.pumpAndSettle();
    }

    Future<void> compute() async {
      await tester.tap(find.byType(TapePrimaryButton));
      await tester.pumpAndSettle();
    }

    await press('hum-add-cable');
    await press('hum-cable-shield-0');
    await compute();
    expect(sent!['cables'].single['end'], 'T1.b');
    expect(sent!['cables'].single.containsKey('shield'), isTrue);
    expect(sent!['heater']['amps'], .6, reason: 'two valves');
    await press('hum-remove-cable-0');
    await compute();
    expect(sent!.containsKey('cables'), isFalse);
  });

  test('switches decide what reaches the calculation', () {
    final setup = amplifier('star')..off.addAll(['harmonics', 'cables']);
    expect(humOptions(circuit(), setup)['without'], ['harmonics', 'cables']);
    expect(searchGrid(setup)['harmonics'], isEmpty);
    setup.realistic = false;
    expect(humOptions(circuit(), setup)['without'], humEffects);
    setup
      ..realistic = true
      ..battery = true;
    expect(humOptions(circuit(), setup)['mains'], isEmpty);
    final full = setup
      ..region = 'usa'
      ..toneHertz = 200
      ..transformers.add(HumTransformer()..field = 5)
      ..loops.add(HumLoop('T1.b')..turns = 300);
    expect(
      HumSetup.from(jsonDecode(jsonEncode(full.toJson()))).toJson(),
      full.toJson(),
    );
  });

  test('a project saved with 60 Hz opens with the American mains', () {
    expect(HumSetup.from({'frequency': 60}).region, 'usa');
    expect(HumSetup.from({'frequency': 50}).region, 'europe');
  });

  testWidgets('mains, switches and a transformer are sent', (tester) async {
    tester.view.physicalSize = const Size(1300, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    HumMap? sent;
    await tester.pumpWidget(
      MaterialApp(
        theme: TapeTheme.dark,
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: HumDialog(
          post: (op, data) async {
            if (op == 'start') sent = data['options'];
            return switch (op) {
              'start' => {'job': 'x'},
              'job' => {'status': 'done', 'result': humAnswer},
              _ => {'revision': 3},
            };
          },
          revision: 3,
          probe: 'out',
          circuit: circuit(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> press(Finder target) async {
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    Finder key(String k) => find.byKey(ValueKey(k));
    await press(key('hum-mains-V2'));
    await press(key('hum-region'));
    await press(find.text('USA and Canada: 120 V, 60 Hz').last);
    await press(find.text('Disturbed'));
    await press(key('hum-effect-fluctuation'));
    await press(key('hum-add-transformer'));
    await press(key('hum-add-loop'));
    await press(find.byType(TapePrimaryButton));
    expect(sent!['grid'], {'region': 'usa', 'quality': 'poor'});
    expect(sent!['frequency'], 60);
    expect(sent!['mains']['V2']['rms'], 120, reason: 'nominal value follows');
    expect(sent!['without'], ['fluctuation']);
    expect(sent!['transformers'].single.containsKey('microtesla'), isFalse);
    expect(sent!['pickups'].single['end'], 'T1.b');
    expect(find.textContaining('quietest along X'), findsWidgets);
    await press(key('hum-realistic'));
    expect(key('hum-effect-level'), findsNothing);
    await press(find.text('Battery'));
    await press(find.byType(TapePrimaryButton));
    expect(sent!['mains'], isEmpty);
    expect(sent!['without'], humEffects);
  });

  testWidgets('corrections are tried, used and compared', (tester) async {
    tester.view.physicalSize = const Size(1300, 7000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final sent = <HumMap>[], modes = <String>[];
    final advice = adviceAnswer();
    final setup = windowCases()['cables']!;
    await tester.pumpWidget(
      MaterialApp(
        theme: TapeTheme.dark,
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: HumDialog(
          post: (op, data) async {
            if (op == 'start') {
              modes.add(data['mode']);
              sent.add(data['options']);
            }
            return switch (op) {
              'start' => {'job': 'x'},
              'job' => {
                'status': 'done',
                'result': modes.last == 'hum_advice'
                    ? advice
                    : modes.length == 1
                    ? advice['now']
                    : advice['together']['result'],
              },
              _ => {'revision': 3},
            };
          },
          revision: 3,
          probe: 'out',
          circuit: circuit(),
          saved: setup.toJson(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> press(String key) async {
      await tester.ensureVisible(find.byKey(ValueKey(key)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey(key)));
      await tester.pumpAndSettle();
    }

    expect(find.byKey(const ValueKey('hum-advise')), findsNothing);
    await tester.tap(find.byType(TapePrimaryButton));
    await tester.pumpAndSettle();
    await press('hum-advise');
    expect(modes, ['hum', 'hum_advice']);
    expect(find.textContaining('Shielded cable: T2.b'), findsWidgets);
    expect(find.textContaining('change it in the schematic'), findsWidgets);
    expect(find.text('Before'), findsNothing);
    await press('hum-adopt');
    expect(modes.last, 'hum');
    expect((sent.last['cables'] as List)[1]['shield'], isNotNull);
    expect(sent.last['chassis'], sent.first['chassis']);
    // The numbers on screen are those of a new calculation, next to the old ones.
    expect(find.textContaining(' → '), findsWidgets);
    expect(find.byKey(const ValueKey('hum-adopt')), findsNothing);
    await press('hum-reference');
    expect(find.textContaining(' → '), findsNothing);
  });

  testWidgets('the chain order can be changed', (tester) async {
    tester.view.physicalSize = const Size(1300, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    HumMap? sent;
    await tester.pumpWidget(
      MaterialApp(
        theme: TapeTheme.dark,
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: HumDialog(
          post: (op, data) async {
            if (op == 'start') sent = data['options'];
            return switch (op) {
              'start' => {'job': 'x'},
              'job' => {'status': 'done', 'result': humAnswer},
              _ => {'revision': 3},
            };
          },
          revision: 3,
          probe: 'out',
          circuit: circuit(),
          saved: const {'wiring': 'chain'},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Order along the chain'));
    await tester.pumpAndSettle();
    final first = groundTerminals(circuit()).first;
    await tester.ensureVisible(find.byKey(ValueKey('hum-later-$first')));
    await tester.tap(find.byKey(ValueKey('hum-later-$first')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TapePrimaryButton));
    await tester.pumpAndSettle();
    final second = groundTerminals(circuit())[1];
    String point(String t) => t.replaceAll('.', '_').toLowerCase();
    expect((sent!['wires'] as List).first['a'], point(second));
    expect((sent!['wires'] as List).first['b'], point(first));
  });

  for (final locale in ['it', 'en']) {
    testWidgets('finds quieter positions and hands them over in $locale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1300, 4200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final it = locale == 'it', sent = <HumMap>[];
      ({HumMap? settings, String? board})? closed;
      var answer = boardAnswer();
      await tester.pumpWidget(
        MaterialApp(
          theme: TapeTheme.dark,
          locale: Locale(locale),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => closed = await showDialog<String>(
                context: context,
                builder: (_) => HumDialog(
                  post: (op, data) async {
                    if (op == 'start') sent.add(data);
                    return switch (op) {
                      'start' => {'job': 'found'},
                      'job' => {'status': 'done', 'result': answer},
                      _ => {'revision': 3},
                    };
                  },
                  revision: 3,
                  probe: 'out',
                  circuit: circuit(),
                ),
              ).then((board) => (settings: null, board: board)),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      Finder key(String k) => find.byKey(ValueKey(k));
      Future<void> press(String k) async {
        await tester.ensureVisible(key(k));
        await tester.tap(key(k));
        await tester.pumpAndSettle();
      }

      expect(key('hum-search'), findsNothing, reason: 'no mains yet');
      await press('hum-mains-V2');
      await press('hum-search');
      expect(sent.single['mode'], 'hum_board');
      expect(sent.single['options'], {
        'kind': 'turretboard',
        'grid': {'region': 'europe', 'quality': 'typical'},
        'mains': {
          'V2': {'rms': 230},
        },
        'search': true,
        'seconds': 20,
        'grow': true,
      });
      for (final text in [
        it ? 'Ronzio con queste posizioni' : 'Hum with these positions',
        it ? 'Ronzio con le nuove posizioni' : 'Hum with the new positions',
        it ? 'Componenti da spostare' : 'Parts to move',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      // Another choice drops a board found with the old one.
      await press('hum-mains-V3');
      expect(key('hum-apply'), findsNothing);
      // Nothing to apply when no part moves.
      answer = boardAnswer()..['moved'] = [];
      await press('hum-search');
      expect(key('hum-apply'), findsNothing);
      answer = boardAnswer();
      await press('hum-search');
      await press('hum-apply');
      expect(closed!.board, 'found');
      expect(find.byType(HumDialog), findsNothing);
    });
  }

  for (final locale in ['it', 'en']) {
    testWidgets('computes and shows the causes in $locale', (tester) async {
      tester.view.physicalSize = const Size(1300, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final sent = <String, HumMap>{};
      HumMap? saved;
      await tester.pumpWidget(
        MaterialApp(
          theme: TapeTheme.dark,
          locale: Locale(locale),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: HumDialog(
            post: (op, data) async {
              sent[op] = data;
              return switch (op) {
                'start' => {'job': 'x'},
                'job' => {'status': 'done', 'result': humAnswer},
                _ => {'revision': 3},
              };
            },
            revision: 3,
            probe: 'out',
            circuit: circuit(),
            onSaved: (v) => saved = v,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('hum-mains-V2')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(locale == 'it' ? 'Calcola il ronzio' : 'Compute hum'),
      );
      await tester.pumpAndSettle();
      expect(sent['start']!['options']['mains']['V2']['rms'], 230);
      expect(sent['start']!['options']['board']['kind'], 'turretboard');
      expect(saved!['hum'], sent['start']!['options']);
      final it = locale == 'it';
      for (final text in [
        it ? 'Ondulazione dell\'alimentazione' : 'Supply ripple',
        it ? 'Filo di massa A2 – B2' : 'Ground wire A2 – B2',
        '-73.8 dB',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      // A cause below the numerical limit is not shown as a figure:
      // only its switch has this name.
      expect(
        find.text(it ? 'Anello attraverso la terra' : 'Loop through earth'),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          it
              ? 'Altro apparecchio: tensione tra le terre'
              : 'Another device: voltage between earths not entered',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
