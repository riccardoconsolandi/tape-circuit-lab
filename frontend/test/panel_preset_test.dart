import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/main.dart';

void main() {
  testWidgets('layout presets change the panels and reset restores them', (
    t,
  ) async {
    t.view.physicalSize = const Size(1440, 920);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final writes = <String>[];
    final client = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8765/api/'));
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          if (!['health', 'library', 'state'].any(request.path.endsWith)) {
            writes.add(request.path);
          }
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: switch (request.path) {
                'health' => {'engine': 'ngspice'},
                'library' => {'examples': <String>[]},
                _ => {
                  'revision': 3,
                  'circuit': {'parts': []},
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
        child: const Lab(),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Resistor'), findsOneWidget);
    final before = writes.length;

    Future<void> choose(String label) async {
      await t.tap(find.text('View ▾'));
      await t.pumpAndSettle();
      await t.tap(find.text(label).last);
      await t.pumpAndSettle();
    }

    await choose('Layout: scientific analysis');
    expect(find.text('Resistor'), findsNothing, reason: 'library hidden');
    await choose('Reset layout');
    expect(find.text('Resistor'), findsOneWidget);
    expect(
      writes.length,
      before,
      reason: 'layout changes must not edit the circuit',
    );
  });
}
