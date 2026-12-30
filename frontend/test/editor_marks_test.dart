import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/sheet_view.dart';
import 'package:tape_circuit_lab/main.dart';
import 'package:tape_circuit_lab/netlist_dialog.dart';
import 'package:tape_circuit_lab/sheet_dialogs.dart';

/// Supply rails, test points, annotations, sheet settings and the netlist entry.
void main() {
  late Map<String, dynamic> circuit;
  late int revision;
  final calls = <String>[];

  Map<String, dynamic> r(String id, int x, int y, String a, String b) => {
    'id': id,
    'value': 1000,
    'x': x,
    'y': y,
    'vertical': false,
    'a': a,
    'b': b,
  };

  Future<void> start(WidgetTester t, [List first = const []]) async {
    circuit = {'parts': first};
    revision = 1;
    calls.clear();
    gridStep = 20;
    addTearDown(() => gridStep = 20);
    t.view.physicalSize = const Size(1440, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final client = Dio();
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          calls.add(request.path);
          if (request.path == 'replace') {
            circuit = jsonDecode(jsonEncode((request.data as Map)['circuit']));
            revision++;
          }
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: switch (request.path) {
                'health' => {'ngspice': 'ngspice-47'},
                'library' => {'examples': <String>[]},
                'list' => [],
                'history' => [revision],
                'probe_layout' => {'panels': []},
                'list_physical_packages' => {'packages': {}},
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
        child: const Lab(nativePrompts: false),
      ),
    );
    await t.pumpAndSettle();
    t
            .widget<InteractiveViewer>(find.byType(InteractiveViewer))
            .transformationController!
            .value =
        Matrix4.identity();
    await t.pumpAndSettle();
  }

  Future<void> click(WidgetTester t, double x, double y) async {
    await t.tapAt(t.getTopLeft(find.byType(InteractiveViewer)) + Offset(x, y));
    await t.pumpAndSettle();
  }

  Future<void> take(WidgetTester t, String tool) async {
    await t.tap(find.byKey(ValueKey('tut-tile-$tool')));
    await t.pumpAndSettle();
  }

  Future<void> stop(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 4));
  }

  testWidgets('the supply tool names the whole net vcc', (t) async {
    await start(t, [
      r('R1', 200, 200, 'n1', 'n2'),
      r('R2', 400, 300, 'n1', '0'),
    ]);
    await take(t, 'VCC');
    await click(t, 160, 200);
    expect(circuit['parts'][0]['a'], 'vcc');
    expect(circuit['parts'][1]['a'], 'vcc');
    await click(t, 460, 300);
    expect(circuit['parts'][1]['b'], '0', reason: 'ground is not a supply');
    await stop(t);
  });

  testWidgets('a test point is added and removed on the same terminal', (
    t,
  ) async {
    await start(t, [r('R1', 200, 200, 'n1', 'n2')]);
    await take(t, 'TP');
    await click(t, 160, 200);
    expect(circuit['parts'][0]['probes'], 'a');
    await click(t, 240, 200);
    expect(circuit['parts'][0]['probes'], 'ab');
    await click(t, 160, 200);
    expect(circuit['parts'][0]['probes'], 'b');
    await stop(t);
  });

  testWidgets('an annotation is written, changed and removed', (t) async {
    await start(t);
    await take(t, 'Text');
    Future<void> write(String text) async {
      await click(t, 305, 205);
      expect(
        t
            .widget<EditableText>(
              find.descendant(
                of: find.byKey(const Key('annotation-text')),
                matching: find.byType(EditableText),
                matchRoot: true,
              ),
            )
            .focusNode
            .hasFocus,
        isTrue,
      );
      await t.enterText(find.byKey(const Key('annotation-text')), text);
      await t.tap(find.text('Apply'));
      await t.pumpAndSettle();
    }

    await write('  ');
    expect(circuit['annotations'], isNull, reason: 'nothing written');
    await write('Input stage');
    expect(circuit['annotations'], [
      {'x': 300, 'y': 200, 'text': 'Input stage'},
    ]);
    await write('Output stage');
    expect(circuit['annotations'].single['text'], 'Output stage');
    await write('');
    expect(circuit['annotations'], isEmpty);
    await stop(t);
  });

  testWidgets('the sheet settings change the grid used to place parts', (
    t,
  ) async {
    await start(t);
    await t.tap(find.byKey(const ValueKey('tut-menu-View')));
    await t.pumpAndSettle();
    await t.tap(find.text('Sheet settings…'));
    await t.pumpAndSettle();
    expect(find.byType(SheetSettingsDialog), findsOneWidget);
    await t.tap(find.text('40'));
    await t.pumpAndSettle();
    await t.tap(find.text('Close'));
    await t.pumpAndSettle();
    expect(gridStep, 40);
    await take(t, 'R');
    await click(t, 210, 190);
    expect((circuit['parts'][0]['x'], circuit['parts'][0]['y']), (200, 200));
    await stop(t);
  });

  testWidgets('the File menu opens the netlist window', (t) async {
    await start(t);
    await t.tap(find.byKey(const ValueKey('tut-menu-File')));
    await t.pumpAndSettle();
    await t.tap(find.text('Import SPICE netlist…'));
    await t.pumpAndSettle();
    expect(find.byType(NetlistDialog), findsOneWidget);
    await stop(t);
  });

  testWidgets('the View menu asks the backend to arrange the schematic', (
    t,
  ) async {
    await start(t, [r('R1', 200, 200, 'n1', 'n2')]);
    await t.tap(find.byKey(const ValueKey('tut-menu-View')));
    await t.pumpAndSettle();
    await t.tap(find.text('Arrange schematic'));
    await t.pumpAndSettle();
    expect(calls, contains('auto_layout'));
    await stop(t);
  });

  testWidgets('highlighted parts, marks and heavy wires paint', (t) async {
    final parts = [
      {...r('R1', 200, 200, 'vcc', 'mid'), 'probes': 'b'},
      r('R2', 400, 300, 'mid', '0'),
    ];
    await t.pumpWidget(
      CustomPaint(
        size: const Size(800, 600),
        painter: Board(parts, null, null)
          ..lit = {'R1', 'R2'}
          ..wireWidth = 5
          ..textScale = 2
          ..annotations = [
            {'x': 100, 'y': 100, 'text': 'Divider'},
          ],
      ),
    );
    expect(t.takeException(), isNull);
  });

  test('the exported drawing carries the marks', () {
    final parts = [
      {...r('R1', 200, 200, 'vcc', 'out'), 'probes': 'b'},
    ];
    expect(supplySymbols(parts), [const Offset(160, 200)]);
    expect(testPoints(parts), [('TP1', const Offset(240, 200))]);
    final svg = schematicSvg(parts, '', [
      {'x': 100, 'y': 300, 'text': 'Bias <point>'},
    ]);
    expect(svg, contains('TP1'));
    expect(svg, contains('Bias &lt;point&gt;'));
    expect(svg, contains('M160.0 200.0 v-22'));
  });

  test('the exported drawing is cut to the circuit and keeps sheet sizes', () {
    final parts = [r('R1', 900, 700, 'in', 'out')];
    final note = {'x': 1200, 'y': 640, 'text': 'Bias'};
    final box = drawingBounds(parts, '', [note], 2)!;
    expect(box.width, lessThan(700));
    expect(box.contains(const Offset(840, 700)), isTrue);
    expect(box.contains(const Offset(1210, 660)), isTrue);
    final svg = schematicSvg(parts, '', [note], 3, 2);
    expect(svg, contains('viewBox="${box.left} ${box.top} '));
    expect(svg, contains('<g stroke-width="3.0">'));
    expect(svg, contains('font-size="24.0" stroke="none" fill="#ffb567">Bias'));
    expect(drawingBounds([], '', []), isNull);
  });
}
