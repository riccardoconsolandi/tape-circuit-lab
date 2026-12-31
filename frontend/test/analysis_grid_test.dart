import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/analysis_options.dart';
import 'package:tape_circuit_lab/design_system/side_panel.dart';
import 'package:tape_circuit_lab/design_system/ui_text.dart';
import 'package:tape_circuit_lab/dynamic_transfer.dart';
import 'package:tape_circuit_lab/main.dart';

import 'visual_tool.dart';

/// One square per analysis: its window, and Run for that analysis only.
void main() {
  setUpAll(loadSystemFonts);
  final sent = <(String, Map)>[];
  final window = GlobalKey();

  var revision = 4;

  Future<void> start(
    WidgetTester t, {
    num level = 1,
    String language = 'en',
  }) async {
    sent.clear();
    revision = 4;
    Map? circuit;
    t.view.physicalSize = const Size(1440, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final client = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8765/api/'));
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          final data = request.data as Map? ?? {};
          sent.add((request.path, data));
          // A saved setting comes back as the next revision.
          if (request.path == 'replace') {
            circuit = data['circuit'] as Map;
            revision++;
          }
          final o = data['options'] as Map? ?? {};
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: jsonDecode(
                jsonEncode(switch (request.path) {
                  'health' => {'ngspice': 'ngspice-47'},
                  'library' => {
                    'examples': ['rc'],
                  },
                  'list' => [],
                  'history' => [4],
                  'probe_layout' => {'panels': []},
                  'list_physical_packages' => {'packages': {}},
                  'start' => {'job': 'j1'},
                  'job' => {'status': 'cancelled'},
                  'simulate' => {
                    'unit': 'V',
                    'frequency': o['frequency'],
                    'period_s': 1 / (o['frequency'] as num? ?? 1),
                    'settled': true,
                    'input': [0, 1, 0, -1],
                    'output': [0, .5, 0, -.5],
                    'lines': [
                      [o['frequency'], .7, .35],
                    ],
                  },
                  _ => {
                    'revision': revision,
                    'circuit':
                        circuit ??
                        {
                          'analysis_settings': {},
                          'parts': [
                            {
                              'id': 'V1',
                              'a': 'in',
                              'b': '0',
                              'value': level,
                              'x': 100,
                              'y': 200,
                              'vertical': false,
                              'reversed': false,
                            },
                            {
                              'id': 'R1',
                              'a': 'in',
                              'b': 'out',
                              'value': 1000,
                              'x': 300,
                              'y': 200,
                              'vertical': false,
                              'reversed': false,
                            },
                          ],
                        },
                  },
                }),
              ),
            ),
          );
        },
      ),
    );
    await t.pumpWidget(
      RepaintBoundary(
        key: window,
        child: ProviderScope(
          overrides: [api.overrideWithValue(client)],
          child: const Lab(nativePrompts: false),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> press(WidgetTester t, String key) async {
    final f = find.byKey(ValueKey(key));
    await t.ensureVisible(f);
    await t.pump();
    await t.tap(f);
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  // With TAPE_PICTURES set to a folder, the window is also saved as a picture.
  Future<void> picture(WidgetTester t, String name) async {
    final folder = Platform.environment['TAPE_PICTURES'];
    if (folder == null) return;
    await t.runAsync(() async {
      final boundary =
          window.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$folder/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  Iterable<Map> runs() => [
    for (final (path, data) in sent)
      if (path == 'start') data,
  ];

  testWidgets('every square opens its own window, and Run runs that one', (
    t,
  ) async {
    await start(t);
    expect(find.byType(AnalysisTile), findsNWidgets(18));
    expect(analysisTiles.length, 18);
    for (final (id, _) in analysisTiles) {
      sent.clear();
      await press(t, 'tut-run-$id');
      expect(runs(), isEmpty, reason: '$id: the square must not run by itself');
      if (id == 'dynamic_transfer') {
        expect(find.byType(DynamicTransferDialog), findsOneWidget);
        await t.tap(find.text('Close').last);
        await t.pumpAndSettle();
        continue;
      }
      expect(find.byType(AnalysisOptionsDialog), findsOneWidget, reason: id);
      await press(t, 'analysis-run');
      if (find.byType(AnalysisOptionsDialog).evaluate().isNotEmpty) {
        // A part or its values are still to be chosen: nothing may start.
        expect(const ['family', 'curves'], contains(id));
        expect(runs(), isEmpty);
        await t.tap(find.text('Cancel').last);
        await t.pumpAndSettle();
        continue;
      }
      expect(runs().single['mode'], id == 'op_details' ? 'op' : id);
    }
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('a silent source gets a proposed amplitude, never an empty run', (
    t,
  ) async {
    await start(t, level: 0, language: 'en');
    await picture(t, 'column');
    final mouse = await t.createGesture(kind: ui.PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(
      t.getCenter(find.byKey(const ValueKey('tut-run-monte'))),
    );
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.textContaining('tolerances of the parts'), findsOneWidget);
    await picture(t, 'tooltip');
    await mouse.removePointer();
    await t.pumpAndSettle();
    await press(t, 'tut-run-spectrum');
    await picture(t, 'spectrum');
    final field = find.byKey(const ValueKey('option-amplitude'));
    expect(find.textContaining('1 V test signal is proposed'), findsOneWidget);
    await t.enterText(field, '');
    await press(t, 'analysis-run');
    expect(find.byType(AnalysisOptionsDialog), findsOneWidget);
    expect(find.textContaining('enter the signal amplitude'), findsOneWidget);
    await picture(t, 'spectrum-missing');
    expect(runs(), isEmpty);
    await t.enterText(field, '2');
    await press(t, 'analysis-run');
    expect(runs().single['mode'], 'spectrum');
    expect(runs().single['options']['amplitude'], 2);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
