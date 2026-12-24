import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/design_system/panel_layout.dart';
import 'package:tape_circuit_lab/main.dart';

void main() {
  testWidgets('a stored board layout waits for the first revision', (t) async {
    t.view.physicalSize = const Size(1440, 920);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final stored = jsonEncode(layoutPresets['assembly']!.toJson());
    final saved = <Object?>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('tape/window'),
      (call) async {
        if (call.method == 'layout-set') saved.add(call.arguments);
        return call.method == 'layout-get' ? stored : null;
      },
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('tape/window'),
        null,
      ),
    );
    final revisions = <Object?>[];
    final client = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8765/api/'));
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          if (request.path == 'list_physical_packages') {
            revisions.add((request.data as Map)['revision']);
          }
          final data = switch (request.path) {
            'health' => {'engine': 'ngspice'},
            'library' => {'examples': <String>[]},
            'list_physical_packages' => {'packages': <String, dynamic>{}},
            _ => {
              'revision': 3,
              'circuit': {'parts': []},
            },
          };
          // The first state arrives late, as on a real start.
          Future<void>.delayed(
            request.path == 'state'
                ? const Duration(milliseconds: 600)
                : Duration.zero,
            () => handler.resolve(
              Response(requestOptions: request, statusCode: 200, data: data),
            ),
          );
        },
      ),
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: [api.overrideWithValue(client)],
        child: const Lab(nativePrompts: true),
      ),
    );
    await t.pump(const Duration(milliseconds: 300));
    expect(revisions, isEmpty, reason: 'the board editor must not mount yet');
    await t.pump(const Duration(seconds: 2));
    await t.pumpAndSettle();
    expect(revisions, isNotEmpty);
    expect(revisions.every((r) => r is int && r >= 0), isTrue);
    await t.pump(const Duration(seconds: 2));
    expect(
      saved.every((s) => s == stored),
      isTrue,
      reason: 'the default layout must not overwrite the stored one: $saved',
    );

    // Simulation hides the library only while it is open: closing the app
    // there must not bring it back without the library.
    await t.tap(find.text('Simulation'));
    await t.pump();
    await t.pump(const Duration(seconds: 2));
    final last = PanelLayout.fromJson(jsonDecode(saved.last as String))!;
    expect(last.workspace, 'schematic');
    expect(last.library, isTrue);
  });

  testWidgets('a dedicated board window waits for the project', (t) async {
    final revisions = <Object?>[];
    final client = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8765/api/'));
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          if (request.path == 'list_physical_packages') {
            revisions.add((request.data as Map)['revision']);
          }
          final data = switch (request.path) {
            'health' => {'engine': 'ngspice'},
            'library' => {'examples': <String>[]},
            'list_physical_packages' => {'packages': <String, dynamic>{}},
            _ => {
              'revision': 3,
              'circuit': {'parts': []},
            },
          };
          Future<void>.delayed(
            Duration(milliseconds: request.path == 'state' ? 600 : 0),
            () => handler.resolve(
              Response(requestOptions: request, statusCode: 200, data: data),
            ),
          );
        },
      ),
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: [api.overrideWithValue(client)],
        child: const Lab(initialWorkspace: 'turretboard'),
      ),
    );
    await t.pump(const Duration(milliseconds: 300));
    expect(revisions, isEmpty);
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(revisions, isNotEmpty);
    expect(revisions.every((r) => r == 3), isTrue);
  });

  testWidgets('a board asks again when the circuit moved on meanwhile', (
    t,
  ) async {
    var asked = 0;
    final client = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8765/api/'));
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          if (request.path == 'list_physical_packages' && ++asked == 1) {
            handler.reject(
              DioException.badResponse(
                statusCode: 409,
                requestOptions: request,
                response: Response(
                  requestOptions: request,
                  statusCode: 409,
                  data: {'error': 'Revision conflict. Refresh and retry.'},
                ),
              ),
            );
            return;
          }
          final data = switch (request.path) {
            'health' => {'engine': 'ngspice'},
            'library' => {'examples': <String>[]},
            'list_physical_packages' => {'packages': <String, dynamic>{}},
            _ => {
              'revision': 3,
              'circuit': {'parts': []},
            },
          };
          handler.resolve(
            Response(requestOptions: request, statusCode: 200, data: data),
          );
        },
      ),
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: [api.overrideWithValue(client)],
        child: const Lab(initialWorkspace: 'perfboard'),
      ),
    );
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(asked, 2);
    expect(find.textContaining('Revision conflict'), findsNothing);
  });
}
