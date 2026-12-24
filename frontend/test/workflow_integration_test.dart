import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/workflow_guide.dart';
import 'package:tape_circuit_lab/main.dart';
import 'package:tape_circuit_lab/physical_editor/editor.dart';

void main() {
  testWidgets('the workflow guide is optional and only navigates', (t) async {
    t.view.physicalSize = const Size(1440, 920);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final writes = <String>[];
    final client = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8765/api/'));
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          if (![
            'health',
            'library',
            'state',
            'list_physical_packages',
          ].any(request.path.endsWith)) {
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
    expect(find.byType(WorkflowGuide), findsNothing, reason: 'off by default');
    final before = writes.length;

    Future<void> toggle() async {
      await t.tap(find.text('View ▾'));
      await t.pumpAndSettle();
      await t.tap(find.text('Workflow guide'));
      await t.pumpAndSettle();
    }

    await toggle();
    expect(find.byType(WorkflowGuide), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('workflow-prototype')));
    await t.pumpAndSettle();
    expect(find.byType(PhysicalEditor), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('workflow-design')));
    await t.pumpAndSettle();
    expect(find.byType(PhysicalEditor), findsNothing);
    await toggle();
    expect(find.byType(WorkflowGuide), findsNothing);
    expect(writes.length, before, reason: 'the guide must not edit anything');
  });
}
