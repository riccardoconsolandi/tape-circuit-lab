import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/workspace_navigation.dart';
import 'package:tape_circuit_lab/lab.dart';
import 'package:tape_circuit_lab/main.dart';
import 'package:tape_circuit_lab/netlist_dialog.dart';

class _LocalBinding extends AutomatedTestWidgetsFlutterBinding {
  @override
  bool get overrideHttpClient => false;
}

void main() {
  if (Platform.environment['TAPE_EDITOR_TEST'] != 'isolated') {
    test(
      'Live presentation integration',
      () {},
      skip: 'Use scripts/test-editor.sh to run on isolated data',
    );
    return;
  }
  _LocalBinding();
  final port = Platform.environment['TAPE_PORT'];
  final token = Platform.environment['TAPE_TOKEN'];

  testWidgets(
    'what an MCP client asks to show is drawn, and new marks are stored',
    (t) async {
      t.view.physicalSize = const Size(1440, 920);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final native = <String>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const channel = MethodChannel('tape/window');
      messenger.setMockMethodCallHandler(channel, (call) async {
        native.add(call.method);
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final client = HttpClient();
      addTearDown(client.close);

      Future<Map<String, dynamic>> post(
        String op, [
        Map<String, dynamic> body = const {},
      ]) async => (await t.runAsync(() async {
        final request = await client.postUrl(
          Uri.parse('http://127.0.0.1:$port/api/$op'),
        );
        request.headers.contentType = ContentType.json;
        request.headers.set('Authorization', 'Bearer $token');
        request.write(jsonEncode(body));
        final response = await request.close();
        final text = await response.transform(utf8.decoder).join();
        if (response.statusCode != 200) {
          throw StateError('$op: ${response.statusCode} $text');
        }
        return jsonDecode(text) as Map<String, dynamic>;
      }))!;

      Future<void> until(bool Function() done, String what) async {
        for (var i = 0; i < 400; i++) {
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 25)),
          );
          await t.pump(const Duration(milliseconds: 25));
          if (done()) return;
        }
        fail('Waiting for $what');
      }

      Board board() => t
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((p) => p.painter)
          .whereType<Board>()
          .firstWhere((b) => !b.bare);
      Future<int> revision() async => (await post('state'))['revision'];
      Future<Map<String, dynamic>> stored() async =>
          (await post('state'))['circuit'];
      Future<void> ask(
        String op, [
        Map<String, dynamic> body = const {},
      ]) async {
        await post(op, {'revision': await revision(), ...body});
      }

      await t.pumpWidget(const ProviderScope(child: Lab()));
      await until(
        () => find.byType(InteractiveViewer).evaluate().isNotEmpty,
        'the editor',
      );
      await until(() => board().parts.isNotEmpty, 'the stored circuit');
      final before = await revision();

      await ask('highlight_signal_path', {'probe': 'out'});
      await until(() => board().lit.isNotEmpty, 'the signal path');
      expect(board().lit, containsAll(['V1', 'R1']));
      await ask('highlight_net', {'net': 'out'});
      await until(() => board().wire == 'out', 'the highlighted net');
      expect(board().lit, isEmpty);
      await ask('highlight_component', {'id': 'C1'});
      await until(() => board().lit.contains('C1'), 'the highlighted part');
      expect(find.textContaining('Esc clears the highlight'), findsOneWidget);

      // Undo takes the highlight away with the drawing it belonged to.
      await ask('value', {'id': 'R1', 'value': 2200});
      await ask('highlight_component', {'id': 'R1'});
      await until(() => board().lit.contains('R1'), 'R1 highlighted');
      await ask('undo');
      await until(() => board().lit.isEmpty, 'the highlight gone after undo');
      expect(find.textContaining('Esc clears the highlight'), findsNothing);
      await ask('highlight_component', {'id': 'C1'});
      await until(() => board().lit.contains('C1'), 'C1 highlighted again');

      await ask('show_operating_point');
      await until(() => board().experiment?['mode'] == 'op', 'the OP values');

      // The numbers a client measured are drawn as they are, without a new run.
      Map? shownPlot() => t
          .widgetList<PlotPanel>(find.byType(PlotPanel))
          .map((p) => p.data)
          .firstOrNull;
      final measured = await post('simulate', {
        'revision': await revision(),
        'mode': 'ac',
        'probe': 'out',
        'options': {'source': 'V1', 'start': 10, 'stop': 20000},
      });
      await ask('show_plot', {'job': measured['job']});
      await until(() => shownPlot()?['mode'] == 'ac', 'the measured plot');
      expect(shownPlot()!['rows'], measured['rows']);

      await ask('open_view', {'view': 'simulation'});
      await until(
        () =>
            t
                .widget<WorkspaceNavigation>(find.byType(WorkspaceNavigation))
                .current ==
            'simulation',
        'the simulation view',
      );
      await ask('open_view', {'view': 'schematic'});
      await until(
        () =>
            t
                .widget<WorkspaceNavigation>(find.byType(WorkspaceNavigation))
                .current ==
            'schematic',
        'the schematic again',
      );

      // The step a client declares, once external access is on.
      await post('external_access', {'action': 'enable', 'mode': 'read'});
      await post('set_agent_activity', {
        'working': true,
        'step': 'Measuring the response',
        'index': 2,
        'total': 3,
      });
      await until(
        () => find.text('2/3 · Measuring the response').evaluate().isNotEmpty,
        'the step',
      );
      await post('set_agent_activity', {'working': false});
      await until(
        () => find.byKey(const ValueKey('assistant-step')).evaluate().isEmpty,
        'the step gone',
      );
      await post('external_access', {'action': 'disable'});

      await ask('show_equations');
      await until(
        () => find.byType(SignalLabDialog).evaluate().isNotEmpty,
        'the equations window',
      );
      Navigator.pop(t.element(find.byType(SignalLabDialog)));
      await t.pumpAndSettle();

      await ask('set_presentation_mode', {'active': true});
      await until(() => native.contains('toggle'), 'full screen');
      await ask('set_presentation_mode', {'active': false});
      await until(
        () => native.where((m) => m == 'toggle').length == 2,
        'the editor again',
      );

      // Leaving it from the window is reported to the client that asked.
      Future<bool> active() async =>
          (await post('get_presentation', {
                'revision': await revision(),
              }))['presentation']['active']
              as bool;
      await ask('set_presentation_mode', {'active': true});
      await until(
        () => native.where((m) => m == 'toggle').length == 3,
        'full screen again',
      );
      await t.tap(find.text('Exit').first);
      for (var i = 0; i < 40 && await active(); i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await t.pump(const Duration(milliseconds: 25));
      }
      expect(await active(), isFalse);
      expect(
        await revision(),
        before + 2,
        reason: 'only the value and its undo',
      );

      // Marks made in the editor are accepted by the real circuit model.
      await t.tap(find.byKey(const ValueKey('tut-tile-TP')));
      await t.pumpAndSettle();
      final r1 = board().parts.firstWhere((p) => p['id'] == 'R1');
      final canvas = t.renderObject<RenderBox>(
        find
            .byWidgetPredicate((w) => w is CustomPaint && w.painter is Board)
            .first,
      );
      await t.tapAt(canvas.localToGlobal(pin(r1, 'b')));
      await until(
        () => board().parts.any((p) => p['probes'] == 'b'),
        'the test point',
      );
      expect(
        (await stored())['parts'].firstWhere((p) => p['id'] == 'R1')['probes'],
        'b',
      );
      await t.tap(find.byKey(const ValueKey('tut-tile-Text')));
      await t.pumpAndSettle();
      await t.tapAt(canvas.localToGlobal(const Offset(200, 420)));
      await t.pumpAndSettle();
      await t.enterText(
        find.byKey(const Key('annotation-text')),
        'Low-pass stage',
      );
      await t.tap(find.text('Apply'));
      await until(() => board().annotations.isNotEmpty, 'the annotation');
      expect((await stored())['annotations'].single['text'], 'Low-pass stage');

      await t.tap(find.byKey(const ValueKey('tut-menu-View')));
      await t.pumpAndSettle();
      final drawn = await revision();
      await t.tap(find.text('Arrange schematic'));
      for (var i = 0; i < 400 && await revision() == drawn; i++) {
        await until(() => true, 'the next revision');
      }
      expect(await revision(), greaterThan(drawn));

      // The menus stay disabled while the editor is still storing.
      await until(
        () => t
            .widget<PopupMenuButton<String>>(
              find.byKey(const ValueKey('tut-menu-File')),
            )
            .enabled,
        'the File menu',
      );
      await t.tap(find.byKey(const ValueKey('tut-menu-File')));
      await t.pumpAndSettle();
      await t.tap(find.text('Import SPICE netlist…'));
      await t.pumpAndSettle();
      await t.enterText(
        find.byKey(const Key('netlist-text')),
        'Divider\nV1 in 0 AC 1 DC 5\nR1 in out 1k\nR2 out 0 1k\n.end\n',
      );
      await t.pump();
      await t.tap(find.text('Import'));
      await until(
        () =>
            find.textContaining('Components imported: 3').evaluate().isNotEmpty,
        'the import report',
      );
      Navigator.pop(t.element(find.byType(NetlistDialog)));
      await t.pumpAndSettle();
      expect((await stored())['parts'].first['value'], 5);

      await t.pumpWidget(const SizedBox());
      client.close(force: true);
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      // The socket close timer lasts 5 s, as in the other live tests.
      await t.pump(const Duration(seconds: 30));
    },
  );
}
