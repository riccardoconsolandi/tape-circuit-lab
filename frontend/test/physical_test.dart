import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/pin_names.dart';
import 'package:tape_circuit_lab/physical_editor/editor.dart';
import 'package:tape_circuit_lab/physical_editor/render.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';

/// TAPE_PYTHON, the untracked local choice, or the one on the path.
String localPython() {
  final saved = File('../.python-path');
  return Platform.environment['TAPE_PYTHON'] ??
      (saved.existsSync() ? saved.readAsStringSync().trim() : 'python3.13');
}

void main() {
  test(
    'Resistor bands distinguish tolerance, scale and unsupported values',
    () {
      final a = bands(10000, 5), b = bands(20000, 1);
      expect(a, hasLength(5));
      expect(a[0], isNot(b[0]));
      expect(a[4], isNot(b[4]));
      expect(a[3], isNot(bands(1000, 5)[3]));
      expect(bands(12345, 1), isEmpty);
      expect(bands(20000, 7), isEmpty);
    },
  );
  test('occupied outline follows grid coordinates on both board sides', () {
    final board = {
      'holes': {
        'A1': [0, 0],
        'T20': [19, 19],
      },
    };
    const bounds = Rect.fromLTRB(2.5, 3.5, 11.5, 14.5);
    final top = BoardGeometry(board, false).gridRect(bounds);
    final bottom = BoardGeometry(board, true).gridRect(bounds);
    expect(
      top,
      Rect.fromLTRB(4.5 * pitch, 5.5 * pitch, 13.5 * pitch, 16.5 * pitch),
    );
    expect(
      bottom,
      Rect.fromLTRB(9.5 * pitch, 5.5 * pitch, 18.5 * pitch, 16.5 * pitch),
    );
    expect(bottom.width, top.width);
    expect(bottom.height, top.height);
  });
  testWidgets('occupied outline changes the rendered board pixels', (
    tester,
  ) async {
    final geometry = BoardGeometry({
      'kind': 'perfboard',
      'holes': {
        'A1': [0, 0],
        'D4': [3, 3],
      },
    }, false);
    Future<List<int>> pixels(Rect? area) async {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      PhysicalPainter(
        geometry,
        {},
        {},
        null,
        {},
        false,
        null,
        areaGrid: area,
        areaLabel: 'Indicative',
      ).paint(canvas, geometry.size);
      final picture = recorder.endRecording();
      final image = await picture.toImage(
        geometry.size.width.toInt(),
        geometry.size.height.toInt(),
      );
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      final result = data!.buffer.asUint8List().toList();
      image.dispose();
      picture.dispose();
      return result;
    }

    await tester.runAsync(() async {
      final normal = await pixels(null);
      final outlined = await pixels(const Rect.fromLTRB(.5, .5, 2.5, 2.5));
      expect(outlined, isNot(equals(normal)));
    });
  });
  testWidgets('board drawing tools keep using taps on holes', (tester) async {
    tester.view.physicalSize = const Size(2300, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final requests = <(String, Map)>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PhysicalEditor(
            kind: 'stripboard',
            circuit: const {
              'parts': [
                {'id': 'R1'},
              ],
              'layouts': {
                'stripboard': {
                  'kind': 'stripboard',
                  'holes': {
                    'A1': [0, 0],
                    'B1': [1, 0],
                    'A2': [0, 1],
                  },
                },
              },
            },
            selected: 'R1',
            select: (_) {},
            command: (op, args) async {
              if (op == 'list_physical_packages') return {'packages': {}};
              requests.add((op, args));
              return {};
            },
            presenting: false,
            result: null,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final finder = find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is PhysicalPainter,
    );
    final box = tester.renderObject<RenderBox>(finder);
    final viewer = tester.widget<InteractiveViewer>(
      find.byType(InteractiveViewer),
    );
    final origin = viewer.transformationController!.value.clone();
    var tool = 'Inspect';
    for (final (next, operation) in [
      ('Add jumper', 'add_jumper'),
      ('Add cut', 'add_track_cut'),
      ('Add solder', 'add_solder'),
      ('Place', 'place_component'),
    ]) {
      await tester.tap(find.text('$tool ▾'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(next).last);
      await tester.pumpAndSettle();
      tool = next;
      await tester.tapAt(box.localToGlobal(const Offset(48, 48)));
      await tester.pumpAndSettle();
      if (next != 'Place') {
        await tester.tapAt(box.localToGlobal(const Offset(72, 48)));
        await tester.pumpAndSettle();
      }
      expect(requests.last.$1, operation);
      expect(
        requests.last.$2,
        next == 'Place'
            ? {'kind': 'stripboard', 'id': 'R1', 'hole': 'A1'}
            : {'kind': 'stripboard', 'from': 'A1', 'to': 'B1'},
      );
      expect(viewer.transformationController!.value, origin);
    }
    expect(requests, hasLength(4));
  });

  test('board terminals carry the names printed on the symbols', () {
    final transistor = {
      'id': 'Q1',
      'model': '2n3904',
      'a': 'c',
      'b': 'b',
      'c': '0',
    };
    expect(
      [for (final k in 'abc'.split('')) terminalName(transistor, k)],
      ['C', 'B', 'E'],
    );
    expect(terminalName({'id': 'D1'}, 'b'), 'K');
    expect(terminalName({'id': 'A1'}, 'd'), 'V−');
    expect(terminalName(const {}, 'a'), 'a');
  });
  testWidgets(
    'late occupied-area result is discarded after the circuit changes',
    (tester) async {
      final pending = Completer<Map<String, dynamic>>();
      final board = <String, dynamic>{
        'kind': 'perfboard',
        'holes': {
          'A1': [0, 0],
          'B1': [1, 0],
        },
        'placements': <String, dynamic>{},
        'jumpers': <List<String>>[],
        'cuts': <List<String>>[],
        'solders': <List<String>>[],
      };
      Widget app(Map<String, dynamic> current) => MaterialApp(
        home: Scaffold(
          body: PhysicalEditor(
            kind: 'perfboard',
            circuit: {
              'parts': <Object>[],
              'layouts': {'perfboard': current},
            },
            selected: null,
            select: (_) {},
            command: (op, _) async => op == 'list_physical_packages'
                ? {'packages': <String, dynamic>{}}
                : await pending.future,
            presenting: false,
            result: null,
          ),
        ),
      );
      await tester.pumpWidget(app(board));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Occupied area'));
      await tester.tap(find.text('Occupied area'));
      await tester.pump();
      await tester.pumpWidget(
        app({
          ...board,
          'jumpers': [
            ['A1', 'B1'],
          ],
        }),
      );
      pending.complete({
        'empty': false,
        'bounds_grid': [0, 0, 1, 1],
        'centre_span_mm': [2.54, 2.54],
        'envelope_mm': [5.08, 5.08],
        'incomplete_parts': <String>[],
        'hole_columns': 2,
        'hole_rows': 2,
        'edge_margin_mm': 1.27,
      });
      await tester.pumpAndSettle();
      final painter =
          tester
                  .widget<CustomPaint>(
                    find.byWidgetPredicate(
                      (w) => w is CustomPaint && w.painter is PhysicalPainter,
                    ),
                  )
                  .painter
              as PhysicalPainter;
      expect(painter.areaGrid, isNull);
      expect(
        find.textContaining('Distance between outer hole centres'),
        findsNothing,
      );
    },
  );
  testWidgets('as-wired voltages do not need a net called out', (tester) async {
    tester.view.physicalSize = const Size(3200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Map? sent;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PhysicalEditor(
            kind: 'perfboard',
            circuit: const {
              'parts': <Object>[],
              'layouts': {
                'perfboard': {
                  'kind': 'perfboard',
                  'holes': {
                    'A1': [0, 0],
                    'B1': [1, 0],
                  },
                  'placements': <String, dynamic>{},
                  'jumpers': <List<String>>[],
                  'cuts': <List<String>>[],
                  'solders': <List<String>>[],
                },
              },
            },
            selected: null,
            select: (_) {},
            command: (op, args) async {
              if (op != 'simulate_physical') {
                return {'packages': <String, dynamic>{}};
              }
              sent = args;
              return {
                'nodes': ['base', 'rail'],
                'rows': [
                  [0, .0025, 9],
                ],
              };
            },
            presenting: false,
            result: null,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('As wired OP'));
    await tester.tap(find.text('As wired OP'));
    await tester.pumpAndSettle();
    expect(sent!.containsKey('probe'), isFalse);
    expect(find.text('V(base)'), findsOneWidget);
    expect(find.text('2.5 mV'), findsOneWidget);
    expect(find.text('9 V'), findsOneWidget);
  });
  testWidgets(
    'Real generated RC layouts preserve physical IDs when flipped, inspect and drag',
    (tester) async {
      // Use the local interpreter to exercise real physical connectivity and package mappings.
      final response = await tester.runAsync(
        () => Process.run(
          localPython(),
          [
            '-c',
            r'''
import json
from app.core import lowpass
from app.physical import execute
from app.physical.packages import CATALOG
c=lowpass()
boards={k:execute(c,{},'generate_'+k+'_layout',{'kind':k}) for k in ('breadboard','perfboard','stripboard')}
connections={k:execute(c,b,'get_board_connectivity',{'hole':b['placements']['R1']['hole']}) for k,b in boards.items()}
areas={k:execute(c,boards[k],'get_occupied_board_area',{}) for k in ('perfboard','stripboard')}
print(json.dumps(dict(parts=c.model_dump()['parts'],layouts=boards,catalog=CATALOG,connections=connections,areas=areas)))
''',
          ],
          workingDirectory: '../backend',
          environment: {
            'PYTHONDONTWRITEBYTECODE': '1',
            if (!Platform.environment.containsKey('PYTHONPATH'))
              'PYTHONPATH':
                  '.local-packages:.venv/lib/python3.13/site-packages',
          },
        ),
      );
      expect(response!.exitCode, 0, reason: response.stderr);
      final data = jsonDecode(response.stdout) as Map;
      String? selected;
      final calls = <String>[];
      for (final kind in ['breadboard', 'perfboard', 'stripboard']) {
        final board = data['layouts'][kind];
        expect(board['validation']['valid'], true);
        final top = BoardGeometry(board, false),
            bottom = BoardGeometry(board, true);
        for (final h in top.holes.keys) {
          expect(top.holes[h]!.dx + bottom.holes[h]!.dx, top.size.width);
          expect(bottom.nearest(bottom.holes[h]!), h);
        }
        final r = board['placements']['R1'];
        Future<dynamic> command(String op, Map args) async {
          calls.add(op);
          if (op == 'list_physical_packages') {
            return {'packages': data['catalog']};
          }
          if (op == 'get_board_connectivity') {
            expect(args['hole'], r['hole']);
            return data['connections'][kind];
          }
          if (op == 'get_occupied_board_area') {
            return data['areas'][kind];
          }
          if (op == 'move_component') {
            expect(args['id'], 'R1');
            expect(args['hole'], 'A5');
            return null; // Only the request is under test. Never claim placement success.
          }
          fail('Unexpected command $op');
        }

        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(kind == 'stripboard' ? 'it' : 'en'),
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: PhysicalEditor(
                kind: kind,
                circuit: data,
                selected: 'R1',
                select: (id) => selected = id,
                command: command,
                presenting: false,
                result: null,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final finder = find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is PhysicalPainter,
        );
        final canvasBox = tester.renderObject<RenderBox>(finder);
        final viewer = find.ancestor(
          of: finder,
          matching: find.byType(InteractiveViewer),
        );
        final viewport = tester.getRect(viewer);
        final occupied = top.occupiedBounds(data['catalog']);
        expect(
          (canvasBox.localToGlobal(occupied.center) - viewport.center).distance,
          lessThan(1),
        );
        final transform = tester
            .widget<InteractiveViewer>(viewer)
            .transformationController!;
        final fitted = transform.value.clone();
        await tester.sendEventToBinding(
          PointerScrollEvent(
            position: viewport.center,
            scrollDelta: const Offset(0, -40),
          ),
        );
        await tester.pumpAndSettle();
        final manual = transform.value.clone();
        expect(
          manual.getMaxScaleOnAxis(),
          greaterThan(fitted.getMaxScaleOnAxis()),
        );
        final callsBeforePan = calls.length;
        const panBy = Offset(34, 26);
        final background = viewport.topLeft + const Offset(20, 20);
        await tester.dragFrom(background, panBy, touchSlopX: 0, touchSlopY: 0);
        await tester.pumpAndSettle();
        expect(
          transform.value.entry(0, 3) - manual.entry(0, 3),
          closeTo(34, .01),
        );
        expect(
          transform.value.entry(1, 3) - manual.entry(1, 3),
          closeTo(26, .01),
        );
        expect(transform.value.getMaxScaleOnAxis(), manual.getMaxScaleOnAxis());
        expect(calls, hasLength(callsBeforePan));
        final panned = transform.value.clone();
        final anchor = canvasBox.localToGlobal(top.holes[r['hole']]!);
        await tester.tapAt(anchor);
        await tester.pumpAndSettle();
        expect(selected, 'R1');
        expect(calls.last, 'get_board_connectivity');
        expect(transform.value, panned);
        final p = tester.widget<CustomPaint>(finder).painter as PhysicalPainter;
        expect(p.lit, containsAll(data['connections'][kind]['holes'] as List));
        await tester.dragFrom(
          anchor,
          canvasBox.localToGlobal(top.holes['A5']!) - anchor,
        );
        await tester.pumpAndSettle();
        expect(calls.last, 'move_component');
        expect(transform.value, panned);
        expect(tester.takeException(), isNull);
        if (kind != 'breadboard') {
          final before = jsonEncode(board);
          final italian = kind == 'stripboard';
          final label = italian ? 'Area occupata' : 'Occupied area';
          await tester.ensureVisible(find.text(label));
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
          expect(calls.last, 'get_occupied_board_area');
          expect(
            find.textContaining(
              italian
                  ? 'Distanza tra i centri dei fori estremi'
                  : 'Distance between outer hole centres',
            ),
            findsOneWidget,
          );
          expect(
            find.textContaining(italian ? 'Solo una stima:' : 'Estimate only:'),
            findsOneWidget,
          );
          if (italian) {
            expect(find.textContaining(RegExp(r'\d+,\d{2}')), findsOneWidget);
          }
          expect(jsonEncode(board), before);
          await tester.tap(find.text(italian ? 'Chiudi' : 'Close').last);
          await tester.pumpAndSettle();
          final painter =
              tester.widget<CustomPaint>(finder).painter as PhysicalPainter;
          final bounds = List<num>.from(data['areas'][kind]['bounds_grid']);
          expect(
            painter.areaGrid,
            Rect.fromLTRB(
              bounds[0].toDouble(),
              bounds[1].toDouble(),
              bounds[2].toDouble(),
              bounds[3].toDouble(),
            ),
          );
          final hide = find.text(
            italian ? 'Nascondi contorno' : 'Hide outline',
          );
          await tester.ensureVisible(hide);
          await tester.tap(hide);
          await tester.pumpAndSettle();
          expect(
            (tester.widget<CustomPaint>(finder).painter as PhysicalPainter)
                .areaGrid,
            isNull,
          );
        }
      }
      tester.view.physicalSize = const Size(226, 230);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
