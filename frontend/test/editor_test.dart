import 'dart:async';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:tape_circuit_lab/design_system/controls.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart'
    show Tooltip, CheckedPopupMenuItem;
import 'package:tape_circuit_lab/main.dart';
import 'package:tape_circuit_lab/l10n/app_localizations_en.dart';
import 'package:tape_circuit_lab/physical_editor/editor.dart';

void main() {
  testWidgets('AI results keep typed input and probe', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final client = Dio(BaseOptions(baseUrl: 'http://editor.test/api/'));
    addTearDown(client.close);
    var revision = 1;
    Map<String, dynamic>? external;
    final edits = <String>[];
    final parts = [
      {
        'id': 'V1',
        'a': 'aaa',
        'b': '0',
        'x': 100,
        'y': 240,
        'value': 1.0,
        'vertical': true,
      },
      {
        'id': 'R1',
        'a': 'aaa',
        'b': 'zzz',
        'x': 245,
        'y': 160,
        'value': 1000.0,
        'vertical': false,
      },
      {
        'id': 'C1',
        'a': 'zzz',
        'b': '0',
        'x': 370,
        'y': 240,
        'value': 1e-7,
        'vertical': true,
      },
    ];
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          if (const {'replace', 'transaction'}.contains(request.path)) {
            edits.add(request.path);
          }
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: switch (request.path) {
                'health' => {'engine': 'FastAPI'},
                'library' => {'examples': <String>[]},
                'search_library' => {
                  'available': 1,
                  'total': 0,
                  'components': <Map>[],
                  'manufacturers': <String>[],
                },
                'state' => {
                  'revision': revision,
                  'circuit': {'parts': parts},
                  'external_analysis_id': external?['id'],
                  if (request.data['analysis_since'] != external?['id'])
                    'external_analysis': external,
                },
                _ => <String, dynamic>{},
              },
            ),
          );
        },
      ),
    );
    await HttpOverrides.runZoned(
      () => tester.pumpWidget(
        ProviderScope(
          overrides: [api.overrideWithValue(client)],
          child: const Lab(),
        ),
      ),
      createHttpClient: (_) => _OfflinePaletteClient(),
    );
    await tester.pumpAndSettle();
    final probe = find.byKey(const ValueKey('tut-probe'));
    expect(tester.widget<TapeSelect<String>>(probe).value, 'zzz');
    // Keep an explicitly selected input on a later circuit revision.
    tester.widget<TapeSelect<String>>(probe).onChanged!('aaa');
    revision++;
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(tester.widget<TapeSelect<String>>(probe).value, 'aaa');

    final sheet = find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is Board,
    );
    final box = tester.renderObject<RenderBox>(sheet);
    await tester.tapAt(box.localToGlobal(const Offset(245, 145)));
    await tester.pumpAndSettle();
    final inspector = find.byKey(const ValueKey('inspector-library-query'));
    expect((tester.widget<CustomPaint>(sheet).painter as Board).selected, 'R1');
    expect(inspector, findsOneWidget);
    Future<void> editField(Finder field) async {
      await tester.ensureVisible(field);
      await tester.enterText(field, 'abcd');
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      final editable = find.descendant(
        of: field,
        matching: find.byType(EditableText),
      );
      final controller = tester.widget<EditableText>(editable).controller;
      expect(controller.text, 'abc');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      await tester.pumpAndSettle();
      expect(
        controller.selection,
        const TextSelection(baseOffset: 0, extentOffset: 3),
      );
      expect(edits, isEmpty);
    }

    await editField(inspector);
    expect(inspector, findsOneWidget);

    await tester.tap(find.text('View ▾'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Getting started'));
    await tester.pumpAndSettle();
    final search = find.byKey(const ValueKey('help-search'));
    await editField(search);
    external = {
      'id': 'measured',
      'revision': revision,
      'operation': 'run_ac_analysis',
      'result': {
        'mode': 'ac',
        'probe': 'zzz',
        'revision': revision,
        'rows': [
          [10, 0.9, -5],
          [100, 0.5, -45],
        ],
      },
    };
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<EditableText>(
            find.descendant(of: search, matching: find.byType(EditableText)),
          )
          .controller
          .text,
      'abc',
    );
    final dialog = ModalRoute.of(tester.element(search))!;
    expect(dialog.isCurrent, isTrue);
    Navigator.of(tester.element(search)).pop();
    await tester.pumpAndSettle();
    expect(find.textContaining('AI analysis'), findsOneWidget);
    expect(find.textContaining('V(zzz)'), findsOneWidget);
    expect(find.byType(PlotPanel), findsOneWidget);
    expect(tester.widget<TapeSelect<String>>(probe).value, 'aaa');
    expect(edits, isEmpty);

    external = {
      'id': 'failed',
      'revision': revision,
      'operation': 'simulate',
      'error': 'Unknown probe',
    };
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Unknown probe'), findsOneWidget);
    expect(find.byType(PlotPanel), findsNothing);
    external = null;
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.textContaining('AI analysis'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('all schematic palette families mount their insertion tiles', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 920);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final client = Dio();
    addTearDown(client.close);
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) => handler.resolve(
          Response(
            requestOptions: request,
            statusCode: 200,
            data: switch (request.path) {
              'health' => {'engine': 'FastAPI'},
              'library' => {'examples': <String>[]},
              _ => {
                'revision': 1,
                'circuit': {'parts': <Map>[]},
              },
            },
          ),
        ),
      ),
    );
    await HttpOverrides.runZoned(
      () => tester.pumpWidget(
        ProviderScope(
          overrides: [api.overrideWithValue(client)],
          child: const Lab(),
        ),
      ),
      createHttpClient: (_) => _OfflinePaletteClient(),
    );
    await tester.pumpAndSettle();
    for (final (family, _, items) in paletteGroups(AppLocalizationsEn())) {
      final folder = find.byKey(ValueKey('palette-$family'));
      final tiles = [
        for (final item in items) find.byKey(ValueKey('tut-tile-$item')),
      ];
      if (tiles.first.evaluate().isEmpty) {
        await tester.ensureVisible(folder);
        await tester.tap(folder);
        await tester.pumpAndSettle();
      }
      for (final tile in tiles) {
        expect(tile, findsOneWidget);
        expect(
          find.descendant(of: tile, matching: find.byType(Draggable<String>)),
          findsOneWidget,
        );
      }
      await tester.ensureVisible(folder);
      await tester.tap(folder);
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('language changes live and preserves the circuit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 920);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final client = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8765/api/'));
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: switch (request.path) {
                'health' => {'engine': 'FastAPI'},
                'library' => {'examples': <String>[]},
                _ => {
                  'revision': 7,
                  'circuit': {
                    'parts': [
                      {
                        'id': 'R1',
                        'a': 'in',
                        'b': 'out',
                        'x': 100,
                        'y': 100,
                        'value': 1000.0,
                        'vertical': false,
                      },
                    ],
                  },
                },
              },
            ),
          );
        },
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [api.overrideWithValue(client)],
        child: const Lab(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Schematic'), findsOneWidget);
    await tester.tap(find.byTooltip('Language'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byWidgetPredicate(
        (w) => w is CheckedPopupMenuItem<String> && w.value == 'it',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Schema'), findsOneWidget);
    expect(find.text('Resistore'), findsWidgets);
    expect(find.text('Revisione 7'), findsOneWidget);
    // The inspector starts at the top even when its content is short.
    expect(tester.getTopLeft(find.text('Analisi')).dy, lessThan(230));
    await tester.tap(find.text('Vista ▾'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guida iniziale'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('help-search')),
      'taglio millefori sovrametallo',
    );
    await tester.pumpAndSettle();
    // A single result opens by itself.
    expect(find.text('Misurare e tagliare la basetta'), findsOneWidget);
    expect(find.textContaining('È una stima'), findsOneWidget);
    await tester.tap(find.text('Chiudi'));
    await tester.pumpAndSettle();
    expect(find.text('Revisione 7'), findsOneWidget);
    final guide = find.byWidgetPredicate(
      (w) =>
          w is Tooltip &&
          w.message != null &&
          w.message!.contains('R1\nResistore'),
    );
    expect(guide, findsOneWidget);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: tester.getCenter(guide));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('V = R·I'), findsWidgets);
    await mouse.removePointer();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets(
    'a late physical catalog failure cannot overwrite schematic status',
    (tester) async {
      final catalog = Completer<void>();
      var requested = false;
      final client = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8765/api/'));
      client.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) async {
            if (request.path == 'list_physical_packages') {
              requested = true;
              await catalog.future;
              handler.reject(
                DioException(
                  requestOptions: request,
                  error: 'late physical failure',
                ),
              );
              return;
            }
            handler.resolve(
              Response(
                requestOptions: request,
                data: switch (request.path) {
                  'health' => {'engine': 'FastAPI'},
                  'library' => {'examples': <String>[]},
                  _ => {
                    'revision': 0,
                    'circuit': {'parts': <Object>[]},
                  },
                },
                statusCode: 200,
              ),
            );
          },
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [api.overrideWithValue(client)],
          child: const Lab(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('workspace-breadboard')));
      for (var i = 0; i < 10 && !requested; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(requested, isTrue);
      await tester.tap(find.byKey(const ValueKey('workspace-schematic')));
      await tester.pump();
      catalog.complete();
      await tester.pumpAndSettle();
      expect(find.textContaining('late physical failure'), findsNothing);
      expect(find.textContaining('Ready'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 4));
    },
  );

  testWidgets('editor submits snapped placement, wires, rotation and move', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 920);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    // Record edit payloads only. Simulation tests use ngspice separately.
    var rev = 0;
    List parts = [];
    final client = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8765/api/'));
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          if (request.path == 'health' || request.path == 'library') {
            handler.resolve(
              Response(
                requestOptions: request,
                data: request.path == 'health'
                    ? {'engine': 'FastAPI'}
                    : {
                        'examples': ['rc'],
                      },
              ),
            );
            return;
          }
          if (request.path == 'replace') {
            expect(request.data['revision'], rev++);
            parts = [
              for (final p in request.data['circuit']['parts'])
                <String, dynamic>{'vertical': false, ...p},
            ];
          } else {
            expect(request.path, 'state');
          }
          handler.resolve(
            Response(
              requestOptions: request,
              data: {
                'revision': rev,
                'circuit': {'parts': parts},
              },
              statusCode: 200,
            ),
          );
        },
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [api.overrideWithValue(client)],
        child: const Lab(),
      ),
    );
    await tester.pump();
    await tester.pump();
    Future<void> tap(String tool) async {
      await tester.ensureVisible(find.text(tool).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(tool).first);
      await tester.pump();
    }

    await tester.pumpAndSettle();
    expect(find.textContaining("Ready"), findsOneWidget);
    final start = tester.getTopLeft(find.byType(InteractiveViewer));
    for (final (kind, x) in [('R', 100.0), ('C', 300.0)]) {
      await tap(kind);
      expect(
        find.textContaining(kind == 'R' ? 'Resistor: each' : 'Capacitor: each'),
        findsOneWidget,
      );
      await tester.tapAt(start + Offset(x + 2, 100));
      await tester.pumpAndSettle();
    }
    expect(parts.length, 2);
    expect(parts.first['x'], 100);
    await tap('Wire');
    await tester.tapAt(start + const Offset(140, 100));
    await tester.pump();
    await tester.tapAt(start + const Offset(260, 100));
    await tester.pumpAndSettle();
    expect(parts.first['b'], parts.last['a']);
    await tap('Select');
    await tester.dragFrom(start + const Offset(100, 100), const Offset(20, 80));
    await tester.pumpAndSettle();
    expect(parts.first['y'], 180);
    await tester.ensureVisible(find.text('Rotate'));
    await tester.pumpAndSettle();
    await tap('Rotate');
    await tester.pumpAndSettle();
    expect(parts.first['vertical'], true);
    expect(parts.first['b'], parts.last['a']);
    final viewer = tester.widget<InteractiveViewer>(
      find.byType(InteractiveViewer),
    );
    final transform = viewer.transformationController!;
    final pivot = start + const Offset(185, 110);
    final original = transform.toScene(pivot - start);
    await tester.sendEventToBinding(
      PointerScrollEvent(position: pivot, scrollDelta: const Offset(0, -85)),
    );
    await tester.pumpAndSettle();
    expect(transform.value.getMaxScaleOnAxis(), greaterThan(1));
    expect(
      (transform.toScene(pivot - start) - original).distance,
      lessThan(.01),
    );
    final before = transform.toScene(pivot - start);
    await tester.dragFrom(
      pivot,
      const Offset(-72, -40),
      buttons: kSecondaryButton,
    );
    await tester.pumpAndSettle();
    expect(
      (transform.toScene(pivot - start) - before).distance,
      greaterThan(20),
    );
    final drop = start + const Offset(200, 145);
    final where = transform.toScene(drop - start);
    final libraryScroll = tester.state<ScrollableState>(
      find.descendant(
        of: find.byKey(const ValueKey('schematic-library')),
        matching: find.byType(Scrollable),
      ),
    );
    libraryScroll.position.jumpTo(0);
    await tester.pumpAndSettle();
    final palette = tester.getCenter(find.text('R').first);
    await tester.dragFrom(palette, drop - palette);
    await tester.pumpAndSettle();
    expect(parts, hasLength(3));
    expect(parts.last['x'], snap(where.dx));
    expect(parts.last['y'], snap(where.dy));
    expect(parts.first['b'], parts[1]['a']);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('a part that is gone is no longer selected on the board', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 920);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var parts = [
      for (final (id, x) in [('R1', 100), ('C1', 300)])
        <String, dynamic>{
          'id': id,
          'a': 'n1',
          'b': '0',
          'value': 1e-6,
          'x': x,
          'y': 100,
          'vertical': false,
        },
    ];
    var rev = 0;
    final client = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8765/api/'));
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          if (request.path == 'replace') {
            rev++;
            parts = [
              for (final p in request.data['circuit']['parts'])
                <String, dynamic>{'vertical': false, ...p},
            ];
          }
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: switch (request.path) {
                'health' => {'engine': 'FastAPI'},
                'library' => {'examples': <String>[]},
                _ => {
                  'revision': rev,
                  'circuit': {'parts': parts},
                },
              },
            ),
          );
        },
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [api.overrideWithValue(client)],
        child: const Lab(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tapAt(
      tester.getTopLeft(find.byType(InteractiveViewer)) +
          const Offset(100, 100),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Delete'));
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(parts.single['id'], 'C1');
    await tester.tap(find.text('Perfboard'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<PhysicalEditor>(find.byType(PhysicalEditor)).selected,
      isNull,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets(
    'shift click and rectangle select, then group move, flip, copy and delete',
    (tester) async {
      tester.view.physicalSize = const Size(800, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var rev = 0;
      List parts = [
        {
          'id': 'R1',
          'a': 'n1',
          'b': 'n2',
          'value': 1000.0,
          'x': 100,
          'y': 100,
          'vertical': false,
        },
        {
          'id': 'C1',
          'a': 'n2',
          'b': '0',
          'value': 1e-7,
          'x': 300,
          'y': 100,
          'vertical': false,
        },
        {
          'id': 'R2',
          'a': 'n3',
          'b': '0',
          'value': 2200.0,
          'x': 500,
          'y': 300,
          'vertical': true,
        },
      ];
      final client = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8765/api/'));
      client.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            if (request.path == 'health' || request.path == 'library') {
              handler.resolve(
                Response(
                  requestOptions: request,
                  data: request.path == 'health'
                      ? {'engine': 'FastAPI'}
                      : {
                          'examples': ['rc'],
                        },
                ),
              );
              return;
            }
            if (request.path == 'replace') {
              expect(request.data['revision'], rev++);
              parts = [
                for (final p in request.data['circuit']['parts'])
                  <String, dynamic>{'vertical': false, ...p},
              ];
            }
            handler.resolve(
              Response(
                requestOptions: request,
                data: {
                  'revision': rev,
                  'circuit': {'parts': parts},
                },
                statusCode: 200,
              ),
            );
          },
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [api.overrideWithValue(client)],
          child: const Lab(),
        ),
      );
      await tester.pumpAndSettle();
      // R2 starts below this small window, so the editor fitted the circuit.
      final view = tester
          .widget<InteractiveViewer>(find.byType(InteractiveViewer))
          .transformationController!;
      expect(view.value, isNot(Matrix4.identity()));
      // The gestures below use scene coordinates: back to the natural scale.
      view.value = Matrix4.identity();
      await tester.pumpAndSettle();
      final start = tester.getTopLeft(find.byType(InteractiveViewer));
      Future<void> shiftTap(Offset at) async {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.tapAt(start + at);
        await tester.pump(const Duration(milliseconds: 400));
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      }

      await shiftTap(const Offset(100, 100));
      await shiftTap(const Offset(300, 100));
      await tester.pumpAndSettle();
      expect(find.text('2 parts selected'), findsOneWidget);

      // Group move: drag R1, C1 follows by the same snapped offset.
      await tester.dragFrom(
        start + const Offset(100, 100),
        const Offset(40, 60),
      );
      await tester.pumpAndSettle();
      expect(parts[0]['x'], 140);
      expect(parts[0]['y'], 160);
      expect(parts[1]['x'], 340);
      expect(parts[1]['y'], 160);
      expect(parts[2]['x'], 500, reason: 'an unselected part does not move');

      // Flip horizontally about the group centre (x 240): horizontal parts turn 180 degrees.
      await tester.ensureVisible(find.text('Flip H'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Flip H'));
      await tester.pumpAndSettle();
      expect(parts[0]['x'], 340);
      expect(parts[1]['x'], 140);
      expect(parts[0]['reversed'], true);
      expect(parts[0]['a'], 'n1', reason: 'nets are untouched');

      // Copy: new ids, new nets except ground, offset by 80 / 100.
      await tester.ensureVisible(find.text('Duplicate'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Duplicate'));
      await tester.pumpAndSettle();
      expect(parts, hasLength(5));
      final copy = parts.firstWhere((p) => p['id'] == 'R3');
      expect(copy['a'], isNot('n1'));
      expect(parts.firstWhere((p) => p['id'] == 'C2')['b'], '0');
      expect(copy['x'], 420);
      // The wire between the copied R1 and C1 (net n2) survives under one new name.
      final copyC = parts.firstWhere((p) => p['id'] == 'C2');
      expect(copy['b'], copyC['a']);
      expect(copy['b'], isNot('n2'));

      // Delete removes the group (the two copies are selected now).
      await tester.ensureVisible(find.text('Delete').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').first);
      await tester.pumpAndSettle();
      expect(parts.map((p) => p['id']), ['R1', 'C1', 'R2']);

      // Copy and paste through the system clipboard, as for another window or circuit.
      String? clip;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            clip = call.arguments['text'] as String;
          }
          if (call.method == 'Clipboard.getData') return {'text': clip ?? ''};
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.tapAt(start + const Offset(340, 160));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tapAt(start + const Offset(140, 160));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(find.text('2 parts selected'), findsOneWidget);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
      await tester.pumpAndSettle();
      expect(clip, contains('tape_parts'), reason: 'copy ran');
      await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      await tester.pumpAndSettle();
      expect(
        parts,
        hasLength(5),
        reason: 'two parts pasted next to R1, C1, R2',
      );
      expect(parts.map((p) => p['id']), containsAll(['R3', 'C2']));
      await tester.ensureVisible(find.text('Delete').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').first);
      await tester.pumpAndSettle();
      expect(parts.map((p) => p['id']), ['R1', 'C1', 'R2']);

      // Rectangle selection with shift picks every part whose centre lies inside.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      final g = await tester.startGesture(start + const Offset(60, 40));
      await g.moveTo(start + const Offset(420, 240));
      await g.up();
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(find.text('2 parts selected'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 4));
    },
  );
}

class _OfflinePaletteClient implements HttpClient {
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    throw const SocketException('No event socket in the palette fixture');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
