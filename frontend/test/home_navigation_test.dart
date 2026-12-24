import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/home_page.dart';
import 'package:tape_circuit_lab/main.dart';
import 'package:tape_circuit_lab/physical_editor/editor.dart';

void main() {
  late List<(String, Map)> calls;

  Future<void> start(WidgetTester t, Size size) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    calls = [];
    var revision = 4;
    final circuit = {
      'parts': [
        {
          'id': 'R1',
          'a': 'vin',
          'b': '0',
          'value': 1000,
          'x': 200,
          'y': 200,
          'vertical': false,
          'reversed': false,
        },
        {
          'id': 'D1',
          'a': 'vin',
          'b': '0',
          'value': 1,
          'model': 'd',
          'provenance': '',
          'x': 400,
          'y': 200,
          'vertical': false,
          'reversed': false,
        },
      ],
    };
    final client = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8765/api/'));
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          calls.add((request.path, request.data as Map));
          if (['open', 'replace', 'recover'].contains(request.path)) revision++;
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: switch (request.path) {
                'health' => {'ngspice': 'ngspice-47'},
                'library' => {
                  'examples': ['rc', 'fuzz'],
                },
                'list' => ['alpha', 'beta'],
                'history' => [4, 3, 2],
                'compare_revisions' => {
                  'added': [
                    {'id': 'C1'},
                  ],
                  'removed': [],
                  'changed': [
                    {
                      'id': 'R1',
                      'fields': {
                        'value': [1000, 22000],
                        'b': ['0', 'out'],
                        'volts': [null, 50],
                      },
                    },
                  ],
                  'moved': ['R1'],
                  'sections': ['layouts'],
                },
                'probe_layout' => {'panels': []},
                'list_physical_packages' => {'packages': {}},
                'read_models' => {
                  'provenance': 'File parts.lib, SHA-256 ab',
                  'models': [
                    for (final (name, kind, problem) in const [
                      ('ONE', 'D', ''),
                      ('TWO', 'D', ''),
                      ('BAD', 'D', 'Unreadable .model line'),
                      ('NPN', 'Q', ''),
                    ])
                      {
                        'name': name,
                        'kind': kind,
                        'model': '.model $name d(is=1n)',
                        'problem': problem,
                      },
                  ],
                },
                _ => {'revision': revision, 'circuit': circuit},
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
  }

  Iterable<Map> sent(String op) => [
    for (final (path, data) in calls)
      if (path == op) data,
  ];

  testWidgets('Home lists projects and examples and opens one', (t) async {
    await start(t, const Size(1280, 800));
    await t.tap(find.byKey(const ValueKey('workspace-home')));
    await t.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text('alpha'), findsOneWidget);
    await t.tap(find.text('beta'));
    await t.pumpAndSettle();
    expect(sent('open').single['name'], 'beta');
    expect(find.byType(HomePage), findsNothing);
  });

  testWidgets('New asks before replacing a circuit', (t) async {
    await start(t, const Size(1280, 800));
    Future<void> choose() async {
      await t.tap(find.text('File ▾'));
      await t.pumpAndSettle();
      await t.tap(find.text('New').last);
      await t.pumpAndSettle();
    }

    await choose();
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(sent('replace'), isEmpty);
    await choose();
    await t.tap(find.widgetWithText(FilledButton, 'New'));
    await t.pumpAndSettle();
    expect(sent('replace').single['circuit'], {'parts': []});
  });

  testWidgets('Escape closes a menu and chooses nothing', (t) async {
    await start(t, const Size(1280, 800));
    for (var turn = 0; turn < 2; turn++) {
      await t.tap(find.text('File ▾'));
      await t.pumpAndSettle();
      expect(find.text('Save as…'), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(find.text('Save as…'), findsNothing);
      // The same after a dialog has been opened and dismissed.
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
    }
  });

  testWidgets('Recover offers the stored revisions but not the current', (
    t,
  ) async {
    await start(t, const Size(1280, 800));
    await t.tap(find.text('File ▾'));
    await t.pumpAndSettle();
    await t.tap(find.text('Recover'));
    await t.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.text('Revision 4'),
      ),
      findsNothing,
    );
    await t.tap(find.text('Revision 3'));
    await t.pumpAndSettle();
    // The differences come first; nothing is restored without the second click.
    expect(sent('compare_revisions').single, containsPair('a', 4));
    expect(sent('compare_revisions').single, containsPair('b', 3));
    for (final line in [
      'Comes back: C1',
      'R1: 1 kΩ → 22 kΩ',
      'R1: connections changed',
      'R1: other settings changed',
      'Moved on the sheet: R1',
      'Boards changed',
    ]) {
      expect(find.text(line), findsOneWidget, reason: line);
    }
    expect(sent('recover'), isEmpty);
    await t.tap(find.widgetWithText(FilledButton, 'Restore'));
    await t.pumpAndSettle();
    expect(sent('recover').single['target'], 3);
  });

  testWidgets('Save proposes the open project and asks before replacing it', (
    t,
  ) async {
    await start(t, const Size(1280, 800));
    await t.tap(find.byKey(const ValueKey('workspace-home')));
    await t.pumpAndSettle();
    await t.tap(find.text('beta'));
    await t.pumpAndSettle();
    Future<void> save() async {
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(
        t.widget<EditableText>(find.byType(EditableText).last).controller.text,
        'beta',
      );
      await t.tap(find.widgetWithText(FilledButton, 'Apply'));
      await t.pumpAndSettle();
      expect(find.text('Replace the saved project beta?'), findsOneWidget);
    }

    await save();
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(sent('save'), isEmpty);
    await save();
    await t.tap(find.widgetWithText(FilledButton, 'Replace'));
    await t.pumpAndSettle();
    expect(sent('save').single, containsPair('overwrite', true));
    // Another name is a new copy and needs no confirmation.
    await t.tap(find.text('File ▾'));
    await t.pumpAndSettle();
    await t.tap(find.text('Save as…'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(EditableText).last, 'gamma');
    await t.tap(find.widgetWithText(FilledButton, 'Apply'));
    await t.pumpAndSettle();
    expect(sent('save').last, containsPair('name', 'gamma'));
    expect(sent('save').last, isNot(contains('overwrite')));
  });

  testWidgets('a model file offers only the models that fit the part', (
    t,
  ) async {
    const channel = MethodChannel('tape/window');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      channel,
      (call) async => call.method == 'openNamed'
          ? {
              'name': 'parts.lib',
              'sha256': 'ab',
              'bytes': Uint8List.fromList('.model'.codeUnits),
            }
          : null,
    );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await start(t, const Size(1440, 900));
    final dynamic lab = t.state(find.byType(Desk));
    lab.importModel(Map<String, dynamic>.from((lab.parts as List).last as Map));
    await t.pumpAndSettle();
    expect(
      find.text('Choose a model (1 of this kind cannot be used)'),
      findsOneWidget,
    );
    expect(find.text('BAD'), findsNothing);
    expect(find.text('NPN'), findsNothing);
    await t.tap(find.text('TWO'));
    await t.pumpAndSettle();
    expect(find.text('File parts.lib, SHA-256 ab'), findsOneWidget);
    await t.tap(find.widgetWithText(FilledButton, 'Apply'));
    await t.pumpAndSettle();
    final edit = (sent('transaction').single['edits'] as List).single as Map;
    expect(edit['id'], 'D1');
    expect(edit['fields'], {
      'model': '.model TWO d(is=1n)',
      'provenance': 'File parts.lib, SHA-256 ab',
    });
  });

  testWidgets('every area opens without changing the project', (t) async {
    await start(t, const Size(1280, 800));
    for (final id in [
      'simulation',
      'assembly',
      'home',
      'stripboard',
      'schematic',
    ]) {
      await t.tap(find.byKey(ValueKey('workspace-$id')));
      await t.pumpAndSettle();
      expect(
        find.byType(PhysicalEditor),
        ['assembly', 'stripboard'].contains(id) ? findsOneWidget : findsNothing,
        reason: id,
      );
      expect(t.takeException(), isNull, reason: id);
    }
    for (final op in ['replace', 'transaction', 'open', 'recover']) {
      expect(sent(op), isEmpty);
    }
  });

  for (final size in const [Size(900, 640), Size(1280, 800), Size(1440, 900)]) {
    testWidgets('Home and navigation fit ${size.width}', (t) async {
      await start(t, size);
      await t.tap(find.byKey(const ValueKey('workspace-home')));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  }
}
