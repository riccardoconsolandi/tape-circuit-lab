import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/schematic_wires.dart';
import 'package:tape_circuit_lab/design_system/sheet_view.dart';
import 'package:tape_circuit_lab/main.dart';

/// Drawing a circuit as a user does: several parts and wires in a row.
void main() {
  late List parts;
  late int revision;
  Completer<void>? hold;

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
    parts = [...first];
    revision = 1;
    hold = null;
    t.view.physicalSize = const Size(1440, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final client = Dio();
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) async {
          if (request.path == 'replace') {
            await hold?.future;
            final sent = jsonDecode(
              jsonEncode((request.data as Map)['circuit']),
            );
            parts = sent['parts'];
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
                'start' => {'job': 'j1'},
                'job' => {
                  'status': 'done',
                  'result': {
                    'mode': 'op',
                    'probe': 'a',
                    'revision': revision,
                    'nodes': ['a', 'b'],
                    'rows': [
                      [0.0, 1.0, 0.5],
                    ],
                    'columns': ['V(a)', 'V(b)'],
                    'netlist': '',
                    'log': '',
                  },
                },
                _ => {
                  'revision': revision,
                  'circuit': {'parts': parts},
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
        child: const Lab(nativePrompts: false),
      ),
    );
    await t.pumpAndSettle();
    view(t).value = Matrix4.identity();
    await t.pumpAndSettle();
  }

  Offset at(WidgetTester t, double x, double y) =>
      t.getTopLeft(find.byType(InteractiveViewer)) + Offset(x, y);
  Future<void> click(WidgetTester t, double x, double y) async {
    await t.tapAt(at(t, x, y));
    await t.pumpAndSettle();
  }

  Future<void> key(
    WidgetTester t,
    LogicalKeyboardKey k, {
    bool meta = false,
  }) async {
    if (meta) await t.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await t.sendKeyEvent(k);
    if (meta) await t.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await t.pumpAndSettle();
  }

  Future<void> stop(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 4));
  }

  final ghost = find.byKey(const ValueKey('tool-ghost'));
  List<String> ids() => [for (final p in parts) p['id']];

  testWidgets('a part stays in hand and every click places another', (t) async {
    await start(t);
    await t.tap(find.byKey(const ValueKey('tut-tile-R')));
    await t.pumpAndSettle();
    expect(ghost, findsOneWidget);
    await click(t, 200, 100);
    await click(t, 200, 200);
    await click(t, 200, 300);
    expect(ids(), ['R1', 'R2', 'R3']);
    // The same spot again adds nothing.
    await click(t, 200, 300);
    expect(ids(), hasLength(3));
    await key(t, LogicalKeyboardKey.escape);
    expect(ghost, findsNothing);
    await click(t, 200, 400);
    expect(ids(), hasLength(3));
    await stop(t);
  });

  testWidgets('quick clicks wait for the one being stored', (t) async {
    await start(t);
    await key(t, LogicalKeyboardKey.keyR);
    hold = Completer();
    for (final y in [100.0, 200.0, 300.0]) {
      await t.tapAt(at(t, 200, y));
      await t.pump(const Duration(milliseconds: 5));
    }
    expect(parts, isEmpty);
    hold!.complete();
    await t.pumpAndSettle();
    expect(ids(), ['R1', 'R2', 'R3']);
    expect([for (final p in parts) p['y']], [100, 200, 300]);
    await stop(t);
  });

  testWidgets('letters take a tool, and space turns the part in hand', (
    t,
  ) async {
    await start(t);
    await key(t, LogicalKeyboardKey.keyC);
    await key(t, LogicalKeyboardKey.space);
    await click(t, 200, 200);
    await key(t, LogicalKeyboardKey.keyL);
    await click(t, 400, 200);
    expect(ids(), ['C1', 'L1']);
    expect(parts[0]['vertical'], true);
    expect(parts[1]['vertical'], false);
    // With nothing in hand it turns the selected part.
    await key(t, LogicalKeyboardKey.escape);
    await key(t, LogicalKeyboardKey.keyR, meta: true);
    expect(parts[1]['vertical'], true);
    await key(t, LogicalKeyboardKey.keyW);
    expect(find.textContaining('Wire: click two terminals'), findsOneWidget);
    await key(t, LogicalKeyboardKey.digit0);
    expect(find.textContaining('GND: click each'), findsOneWidget);
    await stop(t);
  });

  testWidgets('letters typed in a field do not take a tool', (t) async {
    await start(t, [r('R1', 200, 200, 'n1', 'n2')]);
    await t.tapAt(at(t, 200, 200));
    await t.pump(const Duration(milliseconds: 50));
    await t.tapAt(at(t, 200, 200));
    await t.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.keyC);
    await t.pumpAndSettle();
    expect(ghost, findsNothing);
    await stop(t);
  });

  testWidgets('a double click is timed by the clicks, not by the frames', (
    t,
  ) async {
    Future<void> twice(Duration apart) async {
      for (final time in [
        const Duration(seconds: 1),
        const Duration(seconds: 1) + apart,
      ]) {
        final g = await t.createGesture(kind: PointerDeviceKind.mouse);
        await g.down(at(t, 200, 200), timeStamp: time);
        await g.up(timeStamp: time);
        await t.pump();
        // The computer is busy between the two clicks.
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)),
        );
      }
      await t.pumpAndSettle();
    }

    await start(t, [r('R1', 200, 200, 'n1', 'n2')]);
    await twice(const Duration(milliseconds: 900));
    expect(find.byType(TextField), findsNothing);
    await stop(t);
    await start(t, [r('R1', 200, 200, 'n1', 'n2')]);
    await twice(const Duration(milliseconds: 200));
    expect(find.byType(TextField), findsOneWidget);
    await stop(t);
  });

  testWidgets('folders open on a click and hold every variant', (t) async {
    await start(t);
    final zener = find.byKey(const ValueKey('tut-tile-zener'));
    expect(zener, findsNothing);
    await t.tap(find.byKey(const ValueKey('palette-diodes')));
    await t.pumpAndSettle();
    await t.tap(zener);
    await t.pumpAndSettle();
    await click(t, 200, 200);
    await click(t, 200, 300);
    expect(ids(), ['D1', 'D2']);
    expect(parts[1]['model'], 'zener-5v1');
    await t.tap(find.byKey(const ValueKey('palette-diodes')));
    await t.pumpAndSettle();
    expect(zener, findsNothing);
    await stop(t);
  });

  testWidgets('parts go also above and to the left of the sheet', (t) async {
    await start(t, [r('R1', 200, 200, 'a', 'b')]);
    view(t).value = Matrix4.identity()..translateByDouble(300, 300, 0, 1);
    await key(t, LogicalKeyboardKey.keyC);
    await click(t, 200, 200); // scene (-100, -100)
    expect([parts[1]['x'], parts[1]['y']], [40, 40]);
    expect([parts[0]['x'], parts[0]['y']], [340, 340]);
    // On the screen both stay where they were.
    expect(
      MatrixUtils.transformPoint(view(t).value, const Offset(40, 40)),
      const Offset(200, 200),
    );
    await stop(t);
  });

  testWidgets('a result stays until another node is measured', (t) async {
    await start(t, [r('R1', 200, 200, 'a', 'b')]);
    final p = parts.single;
    final (a, b) = (pin(p, 'a'), pin(p, 'b'));
    await t.tap(find.text('OP').first);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('analysis-run')));
    await t.pump(const Duration(milliseconds: 200));
    await t.pumpAndSettle();
    final samples = find.textContaining('1 sample', findRichText: true);
    expect(samples, findsWidgets);
    await click(t, a.dx, a.dy); // the node measured already
    expect(samples, findsWidgets);
    await click(t, b.dx, b.dy);
    expect(samples, findsNothing);
    await stop(t);
  });

  testWidgets('a terminal dropped on another one is connected', (t) async {
    await start(t, [r('R1', 200, 200, 'in', 'out')]);
    await key(t, LogicalKeyboardKey.keyC);
    await click(t, 280, 200);
    expect(parts[1]['a'], 'out');
    await stop(t);
  });

  testWidgets('wires are drawn one after another, by click or by drag', (
    t,
  ) async {
    await start(t, [
      r('R1', 200, 100, 'nr1a', 'nr1b'),
      r('R2', 500, 100, 'nr2a', 'nr2b'),
      r('R3', 200, 300, 'nr3a', 'nr3b'),
      r('R4', 500, 300, 'nr4a', 'out'),
    ]);
    await key(t, LogicalKeyboardKey.keyW);
    await click(t, 240, 100);
    await click(t, 460, 100);
    await click(t, 240, 300);
    await click(t, 460, 300);
    expect(parts[0]['b'], parts[1]['a']);
    expect(parts[2]['b'], parts[3]['a']);
    await t.dragFrom(
      at(t, 540, 100),
      const Offset(0, 200),
      kind: PointerDeviceKind.mouse,
    );
    await t.pumpAndSettle();
    // The name given by the user survives.
    expect(parts[1]['b'], 'out');
    expect(parts[3]['b'], 'out');
    // A wire can start from the middle of another one.
    await click(t, 350, 100);
    await click(t, 160, 300);
    expect(parts[2]['a'], parts[0]['b']);
    await stop(t);
  });

  testWidgets('one wire is selected and deleted, the rest stays', (t) async {
    await start(t, [
      r('R1', 200, 100, 'a', 'm'),
      r('R2', 500, 100, 'm', 'b'),
      r('R3', 800, 100, 'b', 'c'),
    ]);
    await click(t, 350, 100);
    expect(find.text('Wire on net m'), findsOneWidget);
    await key(t, LogicalKeyboardKey.delete);
    expect(ids(), ['R1', 'R2', 'R3']);
    expect(parts[0]['b'], isNot(parts[1]['a']));
    expect(parts[1]['b'], parts[2]['a']);
    await stop(t);
  });

  testWidgets('a ground connection can be removed on its own', (t) async {
    await start(t, [r('R1', 200, 100, 'a', '0'), r('R2', 500, 100, 'b', '0')]);
    await click(t, 240, 118);
    expect(find.text('Ground connection'), findsOneWidget);
    await key(t, LogicalKeyboardKey.backspace);
    expect(parts[0]['b'], isNot('0'));
    expect(parts[1]['b'], '0');
    await stop(t);
  });

  testWidgets('an area is selected by dragging, then moved and turned', (
    t,
  ) async {
    await start(t, [
      r('R1', 200, 200, 'a', 'b'),
      r('R2', 400, 200, 'b', 'c'),
      r('R3', 800, 400, 'c', '0'),
    ]);
    await t.dragFrom(
      at(t, 100, 100),
      const Offset(420, 200),
      kind: PointerDeviceKind.mouse,
    );
    await t.pumpAndSettle();
    expect(find.text('2 parts selected'), findsOneWidget);
    // While dragging, the whole group is seen moving.
    final hand = await t.startGesture(
      at(t, 200, 200),
      kind: PointerDeviceKind.mouse,
    );
    await hand.moveBy(const Offset(0, 10));
    await hand.moveBy(const Offset(0, 90));
    await t.pump();
    final drawn = t
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((w) => w.painter)
        .whereType<Board>()
        .first;
    expect([for (final p in drawn.parts) p['y']], [300, 300, 400]);
    await hand.up();
    await t.pumpAndSettle();
    expect([for (final p in parts) p['y']], [300, 300, 400]);
    await key(t, LogicalKeyboardKey.space);
    expect([parts[0]['x'], parts[0]['y']], [300, 200]);
    expect([parts[1]['x'], parts[1]['y']], [300, 400]);
    expect(parts[0]['vertical'], true);
    // Everything together.
    await key(t, LogicalKeyboardKey.keyA, meta: true);
    expect(find.text('3 parts selected'), findsOneWidget);
    await t.dragFrom(
      at(t, 300, 200),
      const Offset(-290, 0),
      kind: PointerDeviceKind.mouse,
    );
    await t.pumpAndSettle();
    // Beyond the left edge the sheet makes room and the view follows.
    expect([for (final p in parts) p['x']], [40, 40, 540]);
    expect(view(t).value.getTranslation().x, -20);
    await stop(t);
  });

  testWidgets('the right button ends a tool with a click and pans by drag', (
    t,
  ) async {
    await start(t, [r('R1', 200, 200, 'a', 'b')]);
    await key(t, LogicalKeyboardKey.keyR);
    await t.dragFrom(
      at(t, 500, 300),
      const Offset(-60, -40),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryButton,
    );
    await t.pumpAndSettle();
    expect(view(t).value.getTranslation().x, lessThan(-40));
    expect(ghost, findsOneWidget);
    await t.tapAt(at(t, 500, 300), buttons: kSecondaryButton);
    await t.pumpAndSettle();
    expect(ghost, findsNothing);
    expect(ids(), ['R1']);
    await stop(t);
  });

  testWidgets('zoom from buttons, keys and trackpad', (t) async {
    await start(t, [r('R1', 200, 200, 'a', 'b')]);
    await t.tap(find.byTooltip('Zoom in (⌘+)'));
    await t.pumpAndSettle();
    expect(find.text('125%'), findsOneWidget);
    await key(t, LogicalKeyboardKey.minus, meta: true);
    expect(find.text('100%'), findsOneWidget);
    final pad = await t.createGesture(kind: PointerDeviceKind.trackpad);
    await pad.panZoomStart(at(t, 400, 300));
    await pad.panZoomUpdate(at(t, 400, 300), pan: const Offset(-50, -30));
    await t.pump();
    expect(view(t).value.getTranslation().x, closeTo(-50, .01));
    await pad.panZoomUpdate(
      at(t, 400, 300),
      pan: const Offset(-50, -30),
      scale: 2,
    );
    await pad.panZoomEnd();
    await t.pumpAndSettle();
    expect(find.text('200%'), findsOneWidget);
    await key(t, LogicalKeyboardKey.digit0, meta: true);
    expect(find.text('200%'), findsNothing);
    await stop(t);
  });

  test('zoom keeps the focal point and stays within its limits', () {
    final once = zoomedSheet(Matrix4.identity(), const Offset(300, 200), 2);
    expect(
      MatrixUtils.transformPoint(once, const Offset(300, 200)),
      const Offset(300, 200),
    );
    expect(sheetZoom(zoomedSheet(once, Offset.zero, 99)), maxSheetZoom);
    expect(
      sheetZoom(zoomedSheet(once, Offset.zero, .001)),
      closeTo(minSheetZoom, 1e-9),
    );
  });

  test('cutting a branch frees only the terminals behind it', () {
    // A T: three terminals joined at (100, 0).
    const pins = {
      'n': [Offset(0, 0), Offset(200, 0), Offset(100, 100)],
    };
    const routes = WireRoutes(
      [
        ('n', [Offset(0, 0), Offset(200, 0)]),
        ('n', [Offset(100, 100), Offset(100, 0)]),
      ],
      [('n', Offset(100, 0))],
    );
    final pieces = wirePieces(routes, pins);
    expect(pieces, hasLength(3));
    final branch = pieces.firstWhere(
      (p) => p.points.contains(const Offset(100, 100)),
    );
    expect(detachedBy(branch, pieces, pins), {const Offset(100, 100)});
  });
}

TransformationController view(WidgetTester t) => t
    .widget<InteractiveViewer>(find.byType(InteractiveViewer))
    .transformationController!;
