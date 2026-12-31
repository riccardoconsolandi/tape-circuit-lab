import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/themes.dart';
import 'package:tape_circuit_lab/design_system/tutorial_steps.dart';
import 'package:tape_circuit_lab/hum_dialog.dart';
import 'package:tape_circuit_lab/hum_guide.dart';
import 'package:tape_circuit_lab/hum_text.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';
import 'package:tape_circuit_lab/main.dart';

import 'hum_dialog_test.dart' show humAnswer;
import 'tutorial_test.dart' show settle;
import 'visual_tool.dart';

dynamic read(String path) => jsonDecode(File(path).readAsStringSync());
Map<String, dynamic> preamp([String name = 'mains_preamp']) =>
    read('../examples/teaching/$name.json') as Map<String, dynamic>;

void main() {
  // TAPE_GALLERY names a folder that receives a picture of every step.
  final folder = Platform.environment['TAPE_GALLERY'];
  setUpAll(loadSystemFonts);
  final screen = GlobalKey();
  Future<void> picture(WidgetTester t, String name) async {
    if (folder == null) return;
    final view =
        screen.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await t.runAsync(() async {
      final image = await view.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$folder/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  final card = find.byKey(const ValueKey('tutorial-card'));
  final hole = find.byKey(const ValueKey('tutorial-hole'));
  final next = find.byKey(const ValueKey('tutorial-next'));
  Finder key(String name) => find.byKey(ValueKey(name));

  /// The answers of a calculation are new objects, as over the network.
  dynamic answer(String? mode) => jsonDecode(
    jsonEncode(
      mode == 'hum_advice' ? read('test/fixtures/hum_advice.json') : humAnswer,
    ),
  );

  Future<void> open(
    WidgetTester t,
    String locale,
    Size size,
    String name,
  ) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    String? mode;
    await t.pumpWidget(
      RepaintBoundary(
        key: screen,
        child: MaterialApp(
          theme: TapeTheme.dark,
          locale: Locale(locale),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: HumDialog(
            post: (op, data) async {
              if (op == 'start') mode = data['mode'];
              return switch (op) {
                'start' => <String, dynamic>{'job': 'x'},
                'job' => <String, dynamic>{
                  'status': 'done',
                  'result': answer(mode),
                },
                _ => <String, dynamic>{'revision': 1},
              };
            },
            revision: 1,
            probe: 'out',
            circuit: preamp(name),
          ),
        ),
      ),
    );
    await settle(t);
  }

  for (final (locale, size, name) in [
    ('it', const Size(1440, 900), 'mains_preamp'),
    ('en', const Size(1280, 800), 'tube_amp'),
    ('it', const Size(900, 700), 'tube_amp'),
  ]) {
    testWidgets('the hum guide lights every setting, $locale $size', (t) async {
      await open(t, locale, size, name);
      expect(card, findsNothing);
      await t.tap(key('hum-guide'));
      await settle(t);
      Future<void> press(String name) async {
        await t.ensureVisible(key(name));
        await t.pump();
        await t.tap(key(name));
        await settle(t);
      }

      Future<void> choose(String text) async {
        final item = find.text(humText(locale, text)).first;
        await t.ensureVisible(item);
        await t.pump();
        await t.tap(item);
        await settle(t);
      }

      for (final step in humGuideSteps) {
        final reason = '${step.id} $locale $size';
        expect(
          find.descendant(
            of: card,
            matching: find.text(humText(locale, 'guide-${step.id}')),
          ),
          findsOneWidget,
          reason: reason,
        );
        await picture(
          t,
          'guide-$locale-${size.width.toInt()}-'
          '${'${humGuideSteps.indexOf(step)}'.padLeft(2, '0')}-${step.id}',
        );
        final box = t.getRect(card);
        expect((Offset.zero & size).contains(box.topLeft), isTrue);
        expect((Offset.zero & size).contains(box.bottomRight), isTrue);
        expect(hole, step.id == 'start' ? findsNothing : findsOneWidget);
        if (size.width > 1100) {
          // The card has its own place: no setting is ever under it.
          expect(
            box.overlaps(t.getRect(key('hum-compute'))),
            isFalse,
            reason: reason,
          );
          if (step.id != 'start') {
            expect(box.overlaps(t.getRect(hole)), isFalse, reason: reason);
          }
        }
        switch (step.id) {
          case 'source':
            await press('hum-mains-V2');
          case 'compute':
            await t.tapAt(t.getCenter(hole));
            await settle(t);
          case 'battery':
            await choose('fromBattery');
            await t.tapAt(t.getCenter(hole)); // the light is now on Compute
            await settle(t);
          case 'mains':
            await choose('fromMains');
            await t.tapAt(t.getCenter(hole));
            await settle(t);
          case 'advice':
            await t.tapAt(t.getCenter(hole));
            await settle(t);
          default:
            await t.tap(next);
            await settle(t);
        }
        expect(t.takeException(), isNull, reason: reason);
      }
      expect(card, findsNothing);
      expect(key('hum-compute'), findsOneWidget);
    });
  }

  testWidgets('the result stays beside the settings', (t) async {
    const size = Size(1280, 800);
    await open(t, 'it', size, 'tube_amp');
    await t.tap(key('hum-mains-V2'));
    await t.pump();
    await t.tap(key('hum-compute'));
    await settle(t);
    // Nothing to scroll: supply, total, causes and spectrum are all in sight.
    final window = Offset.zero & size;
    for (final name in ['supply', 'sources', 'total', 'causes', 'spectrum']) {
      final box = t.getRect(key('hum-$name'));
      expect(window.contains(box.topLeft), isTrue, reason: name);
      expect(
        box.bottom,
        lessThan(t.getRect(key('hum-compute')).top),
        reason: name,
      );
    }
    expect(
      t.getRect(key('hum-total')).left,
      greaterThan(t.getRect(key('hum-supply')).right),
    );
  });

  test('the example is recognised as fed by the mains, the filter is not', () {
    expect(mainsFed(preamp()['parts']), isTrue);
    expect(mainsFed(preamp('tube_amp')['parts']), isTrue);
    expect(mainsFed(read('../examples/teaching/rc.json')['parts']), isFalse);
  });

  testWidgets('chapter 5 goes from the example to the real transient', (
    t,
  ) async {
    t.view.physicalSize = const Size(1440, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    var circuit = read('../examples/teaching/rc.json') as Map<String, dynamic>;
    var revision = 4;
    String? mode;
    final client = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8765/api/'));
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          if (request.path == 'example') {
            expect(request.data['name'], 'mains_preamp');
            circuit = preamp();
            revision++;
          }
          if (request.path == 'replace') {
            circuit = Map<String, dynamic>.from(
              jsonDecode(jsonEncode(request.data['circuit'])),
            );
            revision++;
          }
          if (request.path == 'start') mode = request.data['mode'];
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: switch (request.path) {
                'health' => <String, dynamic>{'engine': 'ngspice'},
                'library' => <String, dynamic>{
                  'examples': ['rc', 'mains_preamp'],
                },
                'list' => [],
                'history' => [revision],
                'probe_layout' => {'panels': []},
                'start' => <String, dynamic>{'job': 'x'},
                'job' => <String, dynamic>{
                  'status': 'done',
                  'result': mode == 'real'
                      ? <String, dynamic>{
                          'mode': 'family',
                          'analysis': 'tran',
                          'revision': revision,
                          'part': 'real',
                          'probe': 'out',
                          'series': ['ideal', 'real'],
                          'rows': [
                            [0.0, 0.0, 0.0],
                            [0.03, 0.001, 0.002],
                            [0.06, 0.0, 0.001],
                          ],
                          'netlist': '',
                          'log': '',
                        }
                      : answer(mode),
                },
                _ => <String, dynamic>{
                  'revision': revision,
                  'circuit': circuit,
                },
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
    await t.tap(key('tutorial-start'));
    await settle(t);
    await t.tap(key('tutorial-chapter-5'));
    await settle(t);
    await settle(t);
    expect(mainsFed(circuit['parts']), isTrue);
    Finder title(String text) =>
        find.descendant(of: card, matching: find.text(text));
    if (title('A circuit fed by the mains').evaluate().isNotEmpty) {
      await t.tap(next);
      await settle(t);
    }
    expect(title('Open the hum window'), findsOneWidget);
    await t.tapAt(t.getCenter(hole));
    await settle(t);
    await t.tap(find.text('Hum and grounding…').last);
    await settle(t);
    expect(find.byType(HumDialog), findsOneWidget);
    expect(title('Where hum comes from'), findsOneWidget);
    await t.ensureVisible(key('hum-mains-V2'));
    await t.pump();
    await t.tap(key('hum-mains-V2'));
    await t.pump();
    await t.tap(key('hum-compute'));
    await settle(t);
    await t.tap(key('hum-close'));
    await settle(t);
    expect(find.byType(HumDialog), findsNothing);
    expect(title('Real conditions'), findsOneWidget);
    await t.tapAt(t.getCenter(hole));
    await settle(t);
    expect(title('Ideal and real together'), findsOneWidget);
    await t.tapAt(t.getCenter(hole));
    await settle(t);
    await t.tap(key('analysis-run'));
    await settle(t);
    await settle(t);
    expect(mode, 'real');
    expect(title('Read the difference'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
