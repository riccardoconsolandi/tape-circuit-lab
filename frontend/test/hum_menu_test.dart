import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/dialog.dart';
import 'package:tape_circuit_lab/hum_dialog.dart';
import 'package:tape_circuit_lab/main.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/preview.dart';

import 'hum_dialog_test.dart' show boardAnswer, humAnswer;

void main() {
  testWidgets('the menu opens the hum window and stores its settings once', (
    t,
  ) async {
    t.view.physicalSize = const Size(1440, 920);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    var stored = jsonDecode(
      File('test/fixtures/hum_circuit.json').readAsStringSync(),
    );
    var revision = 3;
    final replaced = <Map>[], applied = <Map>[];
    var mode = '';
    Map? started;
    final client = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8765/api/'));
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          if (request.path == 'replace') {
            stored = jsonDecode(jsonEncode(request.data['circuit']));
            replaced.add(stored);
            revision++;
          }
          if (request.path == 'apply_layout') {
            applied.add(request.data);
            stored = <String, dynamic>{...stored as Map, 'note': 'applied'};
            revision++;
          }
          if (request.path == 'start') {
            mode = request.data['mode'];
            started = request.data;
          }
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: switch (request.path) {
                'health' => <String, dynamic>{'engine': 'ngspice'},
                'library' => <String, dynamic>{'examples': <String>[]},
                'start' => <String, dynamic>{'job': 'x'},
                'job' => <String, dynamic>{
                  'status': 'done',
                  'result': switch (mode) {
                    'hum' => humAnswer,
                    'real' => <String, dynamic>{
                      'mode': 'family',
                      'analysis': 'tran',
                      'part': 'real',
                      'probe': 'out',
                      'revision': revision,
                      'series': ['ideal', 'real'],
                      'rows': [
                        [0.0, 0.0, 0.0],
                        [.03, .1, .12],
                        [.06, 0.0, .01],
                      ],
                    },
                    _ => boardAnswer(),
                  },
                },
                _ => <String, dynamic>{'revision': revision, 'circuit': stored},
              },
            ),
          );
        },
      ),
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: [api.overrideWithValue(client)],
        child: const Lab(),
      ),
    );
    await t.pumpAndSettle();

    Future<void> computeOnce() async {
      await t.tap(find.byKey(const ValueKey('tut-menu-Simulation')));
      await t.pumpAndSettle();
      await t.tap(find.text('Hum and grounding…'));
      await t.pumpAndSettle();
      expect(find.byType(HumDialog), findsOneWidget);
      await t.tap(find.byType(TapePrimaryButton));
      await t.pumpAndSettle();
      await t.tap(find.text('Close').last);
      await t.pumpAndSettle();
      expect(find.byType(HumDialog), findsNothing);
    }

    await computeOnce();
    final settings = replaced.single['analysis_settings'] as Map;
    expect(settings.keys, containsAll(['hum', 'hum_window']));
    expect(replaced.single['parts'], isNotEmpty);
    // The same settings again do not add a revision.
    await computeOnce();
    expect(replaced, hasLength(1));

    // A board found by the search is applied first, then the settings.
    await t.tap(find.byKey(const ValueKey('tut-menu-Simulation')));
    await t.pumpAndSettle();
    await t.tap(find.text('Hum and grounding…'));
    await t.pumpAndSettle();
    for (final key in ['hum-mains-V2', 'hum-search', 'hum-apply']) {
      await t.ensureVisible(find.byKey(ValueKey(key)));
      await t.pumpAndSettle();
      await t.tap(find.byKey(ValueKey(key)));
      await t.pumpAndSettle();
    }
    expect(find.byType(HumDialog), findsNothing);
    expect(applied.single['job'], 'x');
    expect(applied.single['revision'], 4);
    expect(replaced, hasLength(2));
    expect(replaced.last['note'], 'applied');

    // The wire and the stretch to look at are shown on the board, until closed.
    await t.tap(find.byKey(const ValueKey('tut-menu-Simulation')));
    await t.pumpAndSettle();
    await t.tap(find.text('Hum and grounding…'));
    await t.pumpAndSettle();
    await t.tap(find.byType(TapePrimaryButton));
    await t.pumpAndSettle();
    final show = find.byKey(const ValueKey('hum-show-result'));
    await t.ensureVisible(show);
    await t.pumpAndSettle();
    await t.tap(show);
    await t.pumpAndSettle();
    final viewer = t.widget<PhysicalPreview3D>(find.byType(PhysicalPreview3D));
    expect(viewer.hum!.board, 'turretboard');
    expect(viewer.hum!.marks.first.near, {'A2'});
    expect(viewer.hum!.marks.first.far, {'B2'});
    expect(viewer.hum!.marks.last.label, contains('T1.b'));
    await t.tap(find.byKey(const ValueKey('hum-marks-close')));
    await t.pumpAndSettle();
    expect(
      t.widget<PhysicalPreview3D>(find.byType(PhysicalPreview3D)).hum,
      isNull,
    );

    // TRAN with real conditions uses these settings and shows both curves.
    final real = find.byKey(const ValueKey('real-conditions'));
    await t.ensureVisible(real);
    await t.tap(real);
    await t.pumpAndSettle();
    await t.tap(find.text('TRAN'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('analysis-run')));
    for (var i = 0; i < 12; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(started!['mode'], 'real');
    expect(started!['options']['grid']['region'], 'europe');
    expect(started!['options']['trace']['seconds'], .06);
    expect(started!['options'].containsKey('signal'), isFalse);
    await t.pumpAndSettle();
    await t.pumpWidget(const SizedBox());
  });
}
