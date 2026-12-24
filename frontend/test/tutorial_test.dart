import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/tutorial.dart';
import 'package:tape_circuit_lab/design_system/tutorial_steps.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';
import 'package:tape_circuit_lab/main.dart';

void main() {
  Map<String, dynamic> circuit = {'parts': []};
  var revision = 4;

  Future<void> start(WidgetTester t) async {
    t.view.physicalSize = const Size(1440, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    circuit = {'parts': []};
    revision = 4;
    final client = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8765/api/'));
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          if (request.path == 'replace') {
            circuit = Map<String, dynamic>.from(
              jsonDecode(jsonEncode((request.data as Map)['circuit'])),
            );
            for (final p in circuit['parts'] as List) {
              p['vertical'] ??= false;
              p['reversed'] ??= false;
            }
            revision++;
          }
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: switch (request.path) {
                'health' => {'ngspice': 'ngspice-47'},
                'library' => {
                  'examples': ['rc'],
                },
                'list' => [],
                'history' => [revision],
                'probe_layout' => {'panels': []},
                'list_physical_packages' => {'packages': {}},
                'start' => {'job': 'j1'},
                _ => {'revision': revision, 'circuit': circuit},
              },
            ),
          );
        },
      ),
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: [api.overrideWithValue(client)],
        child: const Lab(nativePrompts: false),
      ),
    );
    await settle(t);
  }

  final card = find.byKey(const ValueKey('tutorial-card'));
  final hole = find.byKey(const ValueKey('tutorial-hole'));

  Future<void> next(WidgetTester t) async {
    await t.tap(find.byKey(const ValueKey('tutorial-next')));
    await settle(t);
  }

  /// Clicks the middle of the light, the only thing a learner is asked to do.
  Future<void> clickLight(WidgetTester t) async {
    expect(hole, findsOneWidget);
    // The card never hides what has to be clicked.
    expect(t.getRect(card).overlaps(t.getRect(hole).deflate(6)), isFalse);
    await t.tapAt(t.getCenter(hole));
    await settle(t);
  }

  testWidgets('building the circuit works by clicking where the light is', (
    t,
  ) async {
    await start(t);
    await t.tap(find.byKey(const ValueKey('tutorial-start')));
    await settle(t);
    expect(card, findsOneWidget);
    await next(t); // welcome
    await next(t); // the sheet is already blank

    Future<void> title(String text) async =>
        expect(find.descendant(of: card, matching: find.text(text)), findsOne);

    await title('1. The source');
    await clickLight(t); // the Voltage tile
    await title('Put it on the sheet');
    await clickLight(t);
    await title('Turn it');
    await clickLight(t); // Select puts the tool down
    await t.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.keyR);
    await t.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await settle(t);
    await title('2. The resistor');
    await clickLight(t);
    await clickLight(t);
    await title('3. The capacitor');
    await clickLight(t);
    await clickLight(t);
    await title('Turn this one too');
    await clickLight(t); // Select
    await clickLight(t); // the Rotate button
    await title('4. First wire');
    await clickLight(t); // Wire
    await clickLight(t); // source +
    await clickLight(t); // resistor, left
    await title('Second wire');
    await clickLight(t);
    await clickLight(t);
    await title('5. Ground');
    await clickLight(t); // GND
    await clickLight(t);
    await title('Ground here too');
    await clickLight(t);
    await title('6. Change a value');

    final parts = {
      for (final p in circuit['parts'] as List) p['id'] as String: p as Map,
    };
    expect(parts.keys, unorderedEquals(['V1', 'R1', 'C1']));
    expect(parts['V1']!['a'], parts['R1']!['a']);
    expect(parts['R1']!['b'], parts['C1']!['a']);
    expect(parts['V1']!['b'], '0');
    expect(parts['C1']!['b'], '0');

    await clickLight(t); // Select
    await clickLight(t); // the resistor
    // The slider itself is lit, not the whole side panel.
    final slider = t.getRect(find.byKey(const ValueKey('tut-slider')));
    expect(t.getRect(hole).overlaps(slider), isTrue);
    expect(t.getRect(hole).height, lessThan(slider.height + 16));
    await t.tap(find.byKey(const ValueKey('tutorial-close')));
    await settle(t);
    expect(card, findsNothing);
    expect(hole, findsNothing);
  });

  testWidgets('every step can be skipped through to the end', (t) async {
    await start(t);
    await t.tap(find.byKey(const ValueKey('tutorial-start')));
    await settle(t);
    // Chapter 2 on an empty sheet loads the RC example.
    await t.tap(find.byKey(const ValueKey('tutorial-chapter-2')));
    await settle(t);
    expect(find.byKey(const ValueKey('tutorial-state')), findsOneWidget);
    for (var i = 0; i < tutorialSteps.length; i++) {
      final next_ = find.byKey(const ValueKey('tutorial-next'));
      if (next_.evaluate().isEmpty) break;
      await next(t);
      expect(t.takeException(), isNull);
    }
    expect(card, findsNothing);
  });

  testWidgets('a step done before arriving does not run ahead', (t) async {
    var facts = const TutorialFacts(tool: 'R');
    late StateSetter update;
    final root = GlobalKey();
    await t.pumpWidget(
      MaterialApp(
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: StatefulBuilder(
          builder: (_, set) {
            update = set;
            return TutorialOverlay(
              steps: [
                TutorialStep(
                  'one',
                  1,
                  (_) => 'one',
                  (_) => '',
                  done: (now, _) => now.tool == 'R',
                ),
                TutorialStep(
                  'two',
                  1,
                  (_) => 'two',
                  (_) => '',
                  done: (now, _) => now.probe == 'out',
                ),
                TutorialStep('three', 1, (_) => 'three', (_) => ''),
              ],
              facts: facts,
              root: root,
              onClose: () {},
            );
          },
        ),
      ),
    );
    await t.pump(const Duration(seconds: 2));
    expect(find.text('one'), findsOneWidget);
    await next(t);
    expect(find.text('two'), findsOneWidget);
    update(() => facts = const TutorialFacts(probe: 'out'));
    await settle(t);
    expect(find.text('three'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('tutorial-back')));
    await settle(t);
    await t.pump(const Duration(seconds: 2));
    expect(find.text('two'), findsOneWidget);
  });
}

/// The overlay follows its targets on a timer, so time has to pass.
Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 16; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}
