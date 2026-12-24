import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/physical_editor/editor.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/preview.dart';

class _LocalBinding extends AutomatedTestWidgetsFlutterBinding {
  @override
  bool get overrideHttpClient => false;
}

void main() {
  if (Platform.environment['TAPE_EDITOR_TEST'] != 'isolated') {
    test('Live 3D assembly', () {}, skip: 'Use scripts/test-editor.sh');
    return;
  }
  _LocalBinding();
  testWidgets('real assembly steps select physical 3D targets', (t) async {
    t.view.physicalSize = const Size(1600, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final client = HttpClient();
    addTearDown(() => client.close(force: true));
    final port = Platform.environment['TAPE_PORT'];
    final token = Platform.environment['TAPE_TOKEN'];
    Future<Map<String, dynamic>> post(
      String op,
      Map<String, dynamic> body,
    ) async {
      final req = await client.postUrl(
        Uri.parse('http://127.0.0.1:$port/api/$op'),
      );
      req.headers.contentType = ContentType.json;
      req.headers.set('Authorization', 'Bearer $token');
      req.write(jsonEncode(body));
      final response = await req.close();
      final text = await response.transform(utf8.decoder).join();
      if (response.statusCode != 200) {
        throw StateError('$op: ${response.statusCode} $text');
      }
      return jsonDecode(text) as Map<String, dynamic>;
    }

    final initial = await t.runAsync(() => post('state', {}));
    final created = await t.runAsync(
      () => post('generate_perfboard_layout', {
        'revision': initial!['revision'],
        'kind': 'perfboard',
      }),
    );
    var rev = created!['revision'] as int;
    var circuit = Map<String, dynamic>.from(created['circuit']);
    final board = Map<String, dynamic>.from(circuit['layouts']['perfboard']);
    expect(board['validation']['valid'], isTrue);
    final before = jsonEncode({...board}..remove('completed'));
    final packages = await t.runAsync(
      () => post('list_physical_packages', {
        'revision': rev,
        'kind': 'perfboard',
      }),
    );
    Future<Map<String, dynamic>?>? pending;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, update) => PhysicalEditor(
              kind: 'perfboard',
              circuit: circuit,
              selected: null,
              select: (_) {},
              presenting: false,
              result: null,
              command: (op, args) async {
                if (op == 'list_physical_packages') return packages;
                if (op == 'generate_assembly_instructions' ||
                    op == 'mark_step') {
                  pending = t.runAsync(
                    () => post(op, {'revision': rev, ...args}),
                  );
                  final result = await pending;
                  if (op == 'mark_step' && result != null) {
                    update(() {
                      rev = result['revision'] as int;
                      circuit = Map<String, dynamic>.from(result['circuit']);
                    });
                  }
                  return result;
                }
                throw StateError('Unexpected operation $op');
              },
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Show 3D'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Assembly'));
    await t.pumpAndSettle();
    await t.tap(find.text('Assembly'));
    await t.pump();
    expect(pending, isNotNull);
    final response = await pending!;
    await t.pump();
    final steps = List<Map<String, dynamic>>.from(response!['steps']);
    final insertIndex = steps.indexWhere((step) => step['kind'] == 'insert');
    expect(insertIndex, greaterThan(0));
    for (var i = 0; i < insertIndex; i++) {
      final next = find.ancestor(
        of: find.text('Next'),
        matching: find.byType(TextButton),
      );
      expect(t.widget<TextButton>(next).onPressed, isNull);
      await t.tap(find.text('Done'));
      await t.pump();
      await pending!;
      await t.pump();
      await t.pump();
      expect(t.widget<TextButton>(next).onPressed, isNotNull);
      await t.tap(find.text('Next'));
      await t.pump();
    }
    final insert = steps[insertIndex];
    final preview = t.widget<PhysicalPreview3D>(find.byType(PhysicalPreview3D));
    expect(preview.assemblyPart, insert['id']);
    expect(preview.assemblyHoles, Set<String>.from(insert['holes']));
    expect(preview.selected, isNull);
    final after = await t.runAsync(() => post('state', {}));
    expect(after!['revision'], rev);
    final afterBoard = Map<String, dynamic>.from(
      after['circuit']['layouts']['perfboard'],
    );
    expect(afterBoard['completed'], List.generate(insertIndex, (i) => i));
    expect(jsonEncode(afterBoard..remove('completed')), before);
    await t.pumpWidget(const SizedBox());
  });
}
