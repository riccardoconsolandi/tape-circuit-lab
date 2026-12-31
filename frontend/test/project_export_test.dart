import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/main.dart';

/// Export ZIP sends one image of the schematic, of each board and of each
/// analysis that was run.
void main() {
  testWidgets('export draws the schematic, boards and analyses', (t) async {
    final file = Platform.environment['TAPE_EXPORT_FIXTURE'];
    final folder = Platform.environment['TAPE_EXPORT_IMAGES'];
    final data = file == null
        ? null
        : jsonDecode(File(file).readAsStringSync()) as Map<String, dynamic>;
    final circuit =
        data?['state']['circuit'] ??
        {
          'parts': [
            {
              'id': 'R1',
              'value': 1000,
              'x': 200,
              'y': 200,
              'a': 'in',
              'b': '0',
              'vertical': false,
            },
          ],
          'layouts': {
            'perfboard': {
              'kind': 'perfboard',
              'rows': 3,
              'cols': 3,
              'holes': {
                'A1': [0, 0],
                'B2': [1, 1],
              },
              'placements': {},
              'jumpers': [],
            },
          },
        };
    final analyses =
        data?['analyses']['analyses'] ??
        {
          'ac': {
            'stale': true,
            'result': {
              'mode': 'ac',
              'revision': 1,
              'probe': 'in',
              'nodes': ['in'],
              'rows': [
                [10, 1.0, 0.0],
                [1000, .5, -60.0],
              ],
            },
          },
        };
    t.view.physicalSize = const Size(1440, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('tape/file'),
      (call) async => true,
    );
    Map? sent;
    final client = Dio();
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          if (request.path == 'export') sent = request.data as Map;
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: switch (request.path) {
                'health' => {'ngspice': 'ngspice-47'},
                'library' => {'examples': <String>[]},
                'list' => [],
                'history' => [1],
                'probe_layout' => {'panels': []},
                'list_physical_packages' =>
                  data?['packages'][(request.data as Map)['kind']] ??
                      {'packages': {}},
                'analyses' => {'revision': 1, 'analyses': analyses},
                'export' => {'revision': 1, 'archive': 'AAAA'},
                _ => {'revision': 1, 'circuit': circuit},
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
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('tut-menu-File')));
    await t.pumpAndSettle();
    await t.tap(find.text('Export ZIP').last);
    for (var i = 0; i < 100 && sent == null; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(t.takeException(), isNull);
    final images = sent!['images'] as Map;
    expect(images.keys, contains('schematic'));
    for (final kind in (circuit['layouts'] as Map).keys) {
      expect(images.keys, contains(kind));
    }
    for (final mode in (analyses as Map).keys) {
      expect(images.keys, contains('analysis-$mode'));
    }
    for (final MapEntry(:key, :value) in images.entries) {
      final bytes = base64Decode(value as String);
      expect(bytes.sublist(1, 4), 'PNG'.codeUnits);
      if (folder != null) File('$folder/$key.png').writeAsBytesSync(bytes);
    }
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 4));
  });
}
