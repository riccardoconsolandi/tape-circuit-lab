import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/interactive_lab/scope_panel.dart';
import 'package:tape_circuit_lab/main.dart';

/// The oscilloscope and the disturbed analyses, from their buttons to the
/// request that leaves for the backend.
void main() {
  final sent = <(String, Map)>[];
  const mains = {
    'mains': {
      'V2': {'rms': 9},
    },
  };

  Future<void> start(WidgetTester t, {bool hum = true}) async {
    sent.clear();
    t.view.physicalSize = const Size(1440, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final client = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8765/api/'));
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          final data = request.data as Map? ?? {};
          sent.add((request.path, data));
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
                    'revision': 4,
                    'circuit': {
                      'analysis_settings': {
                        if (hum) 'hum': {...mains, 'signal': 1},
                      },
                      'parts': [
                        {
                          'id': 'V1',
                          'a': 'in',
                          'b': '0',
                          'value': 1,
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
      ProviderScope(
        overrides: [api.overrideWithValue(client)],
        child: const Lab(nativePrompts: false),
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

  testWidgets('the button opens the live oscilloscope on the node', (t) async {
    await start(t);
    await press(t, 'open-scope');
    expect(find.byType(ScopePanel), findsOneWidget);
    final (_, data) = sent.lastWhere((e) => e.$1 == 'simulate');
    expect(data['mode'], 'scope');
    expect(data['probe'], 'out');
    expect(data['revision'], 4);
    expect((data['options'] as Map).containsKey('hum'), isFalse);
    await press(t, 'scope-close');
    expect(find.byType(ScopePanel), findsNothing);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('their settings stand on the line of the switch', (t) async {
    await start(t);
    double line(String key) => t.getCenter(find.byKey(ValueKey(key))).dy;
    expect(line('real-settings'), closeTo(line('real-conditions'), 8));
    await press(t, 'open-scope');
    expect(line('scope-real-settings'), closeTo(line('scope-real'), 8));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('real conditions add the hum to the spectrum', (t) async {
    await start(t);
    await press(t, 'tut-run-spectrum');
    await press(t, 'analysis-run');
    final plain = sent.lastWhere((e) => e.$1 == 'start').$2;
    expect(plain['mode'], 'spectrum');
    expect((plain['options'] as Map).containsKey('hum'), isFalse);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));

    await start(t);
    await press(t, 'real-conditions');
    await press(t, 'tut-run-spectrum');
    await press(t, 'analysis-run');
    final real = sent.lastWhere((e) => e.$1 == 'start').$2;
    // The settings of the hum window, without its own signal.
    expect((real['options'] as Map)['hum'], mains);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
