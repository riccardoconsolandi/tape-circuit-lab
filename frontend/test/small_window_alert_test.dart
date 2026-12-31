import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/main.dart';

import 'visual_tool.dart';

/// The smallest window with the high-voltage alert and a plot open: nothing may leave the window.
void main() {
  setUpAll(loadSystemFonts);
  for (final language in ['en', 'it']) {
    testWidgets('alert, drawing and results share 860 by 620 ($language)', (
      t,
    ) async {
      // The window's content, without its title bar.
      t.view.physicalSize = const Size(860, 592);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('tape/window'),
        (call) async => call.method == 'language-get' ? language : null,
      );
      addTearDown(
        () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('tape/window'),
          null,
        ),
      );
      final client = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8765/api/'));
      client.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) => handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: switch (request.path) {
                'health' => {'ngspice': 'ngspice-47'},
                'library' => {'examples': <String>[]},
                'list' => [],
                'history' => [1],
                'probe_layout' => {'panels': []},
                'list_physical_packages' => {'packages': {}},
                'start' => {'job': 'j1'},
                'job' => {
                  'status': 'done',
                  'result': {
                    'mode': 'ac',
                    'probe': 'hv',
                    'revision': 1,
                    'nodes': ['hv'],
                    'columns': ['frequency', 'magnitude', 'phase'],
                    'rows': <dynamic>[
                      for (var i = 0; i < 20; i++)
                        <dynamic>[10.0 * (i + 1), 1.0, 0.0],
                    ],
                    'netlist': '',
                    'log': '',
                  },
                },
                _ => {
                  'revision': 1,
                  'circuit': {
                    'parts': [
                      {
                        'id': 'V2',
                        'a': 'hv',
                        'b': '0',
                        'value': 200,
                        'x': 100,
                        'y': 100,
                        'vertical': false,
                      },
                      {
                        'id': 'R1',
                        'a': 'hv',
                        'b': '0',
                        'value': 1000,
                        'x': 300,
                        'y': 100,
                        'vertical': false,
                      },
                    ],
                  },
                },
              },
            ),
          ),
        ),
      );
      await t.pumpWidget(
        ProviderScope(
          overrides: [api.overrideWithValue(client)],
          child: const Lab(nativePrompts: true),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byIcon(Icons.account_tree_outlined).first);
      await t.pumpAndSettle();
      final alert = find.byKey(const ValueKey('hazard-banner'));
      expect(alert, findsOneWidget);
      await t.tap(find.byKey(const ValueKey('tut-run-ac')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('analysis-run')));
      await t.pump(const Duration(milliseconds: 300));
      await t.pumpAndSettle();
      final plot = find.byKey(const ValueKey('tut-plot'));
      expect(plot, findsOneWidget);
      expect(t.takeException(), isNull);
      for (final item in [
        plot,
        find.byKey(const ValueKey('tut-pin')),
        find.text(language == 'it' ? 'Nascondi' : 'Hide'),
      ]) {
        expect(t.getRect(item).bottom, lessThanOrEqualTo(592));
      }
      expect(
        t.getSize(find.byKey(const ValueKey('tut-canvas'))).height,
        greaterThan(80),
      );
      // The title and the reason stay in view; the advice scrolls.
      final title = find.textContaining(
        language == 'it' ? 'PERICOLO' : 'DANGER',
      );
      expect(t.getRect(title).bottom, lessThan(t.getRect(alert).bottom));
    });
  }
}
