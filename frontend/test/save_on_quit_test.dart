import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/main.dart';

void main() {
  late List<(String, Map)> calls;
  late Map<String, dynamic> draft;
  late bool saveFails, fileThere, engineGone;

  Future<void> start(WidgetTester t) async {
    t.view.physicalSize = const Size(1280, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    const window = MethodChannel('tape/window');
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      window,
      (call) async => call.method == 'pickFolder' ? '/scelta' : null,
    );
    addTearDown(() => messenger.setMockMethodCallHandler(window, null));
    calls = [];
    saveFails = fileThere = engineGone = false;
    final client = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8765/api/'));
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          final data = request.data as Map;
          calls.add((request.path, data));
          final refused = engineGone && request.path == 'draft_status'
              ? 'gone'
              : request.path != 'save'
              ? null
              : saveFails
              ? 'Cannot write'
              : fileThere && data['overwrite'] != true
              ? 'File already exists in that folder. Confirm to replace it'
              : null;
          if (refused != null) {
            handler.reject(
              DioException(
                requestOptions: request,
                response: Response(
                  requestOptions: request,
                  statusCode: 422,
                  data: {'error': refused},
                ),
              ),
            );
            return;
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
                'list' => <String>[],
                'draft_status' => draft,
                'probe_layout' => {'panels': []},
                _ => {
                  'revision': 4,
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
        child: const Lab(nativePrompts: true),
      ),
    );
    await t.pumpAndSettle();
  }

  Iterable<Map> sent(String op) => [
    for (final (path, data) in calls)
      if (path == op) data,
  ];

  /// What the system does for Cmd+Q, the menu and the close button.
  Future<AppExitResponse> quit(WidgetTester t) =>
      t.binding.handleRequestAppExit();

  Map<String, dynamic> unsaved(String? name) => {
    'revision': 4,
    'changed': true,
    'name': name,
    'folder': null,
    'default_folder': '/Documenti/TAPE Circuit Lab',
  };

  testWidgets('Without changes it closes without asking', (t) async {
    await start(t);
    draft = {'changed': false};
    final answer = quit(t);
    await t.pumpAndSettle();
    expect(await answer, AppExitResponse.exit);
    expect(sent('save'), isEmpty);
  });

  testWidgets('Cancel stays, Don\'t save leaves without writing', (t) async {
    await start(t);
    draft = unsaved('filtro');
    var answer = quit(t);
    await t.pumpAndSettle();
    expect(find.text('Save the changes to filtro?'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(await answer, AppExitResponse.cancel);

    answer = quit(t);
    await t.pumpAndSettle();
    await t.tap(find.text("Don't save"));
    await t.pumpAndSettle();
    expect(await answer, AppExitResponse.exit);
    expect(sent('save'), isEmpty);
  });

  testWidgets('A saved project is written again before leaving', (t) async {
    await start(t);
    draft = unsaved('filtro');
    final answer = quit(t);
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Save'));
    await t.pumpAndSettle();
    expect(await answer, AppExitResponse.exit);
    expect(sent('save').single['name'], 'filtro');
    expect(sent('save').single['overwrite'], true);
  });

  testWidgets('A new project takes a name and a folder', (t) async {
    await start(t);
    draft = unsaved(null);
    var answer = quit(t);
    await t.pumpAndSettle();
    await t.tap(find.text('Create project…'));
    await t.pumpAndSettle();
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(await answer, AppExitResponse.cancel);
    expect(sent('save'), isEmpty);

    answer = quit(t);
    await t.pumpAndSettle();
    await t.tap(find.text('Create project…'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('project-name')), 'fuzz');
    await t.pump();
    expect(find.text('/Documenti/TAPE Circuit Lab/fuzz.zip'), findsOneWidget);
    await t.tap(find.text('Change folder…'));
    await t.pumpAndSettle();
    expect(find.text('/scelta/fuzz.zip'), findsOneWidget);
    await t.tap(find.widgetWithText(FilledButton, 'Save'));
    await t.pumpAndSettle();
    expect(await answer, AppExitResponse.exit);
    expect(sent('save').single['name'], 'fuzz');
    expect(sent('save').single['folder'], '/scelta');
  });

  testWidgets('A failed save keeps the application open', (t) async {
    await start(t);
    draft = unsaved('filtro');
    saveFails = true;
    final answer = quit(t);
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Save'));
    await t.pumpAndSettle();
    expect(find.text('Saving failed'), findsOneWidget);
    await t.tap(find.text('Close'));
    await t.pumpAndSettle();
    expect(await answer, AppExitResponse.cancel);
  });

  testWidgets('An existing file is replaced only after a yes', (t) async {
    await start(t);
    draft = unsaved(null);
    fileThere = true;
    final answer = quit(t);
    await t.pumpAndSettle();
    await t.tap(find.text('Create project…'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('project-name')), 'fuzz');
    await t.pump();
    await t.tap(find.widgetWithText(FilledButton, 'Save'));
    await t.pumpAndSettle();
    expect(find.text('Replace the file fuzz.zip?'), findsOneWidget);
    await t.tap(find.text('Replace'));
    await t.pumpAndSettle();
    expect(await answer, AppExitResponse.exit);
    expect(sent('save').last['overwrite'], true);
  });

  testWidgets('A silent engine does not lock the window', (t) async {
    await start(t);
    draft = unsaved(null);
    engineGone = true;
    final answer = quit(t);
    await t.pumpAndSettle();
    await t.tap(find.text('Close anyway'));
    await t.pumpAndSettle();
    expect(await answer, AppExitResponse.exit);
  });
}
