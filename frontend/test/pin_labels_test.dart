import 'dart:convert';
import 'dart:io';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/pin_labels.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/preview.dart';

void main() {
  final board =
      jsonDecode(
            File('test/fixtures/board_perfboard_21.json').readAsStringSync(),
          )
          as Map;
  final catalog =
      jsonDecode(File('test/fixtures/packages.json').readAsStringSync()) as Map;

  test('every pin of every placed part gets one label at its hole', () {
    final labels = pinLabels(board, catalog);
    final expected = (board['placements'] as Map).values
        .map((p) => (p['pins'] as Map).length)
        .reduce((a, b) => a + b);
    expect(labels.length, expected);
    for (final l in labels) {
      expect(
        (board['placements'][l.part]['pins'] as Map).containsValue(l.hole),
        isTrue,
      );
    }
  });

  test('one part can be asked for alone, with its catalog pin numbers', () {
    final labels = pinLabels(board, catalog, only: 'R1');
    expect(labels.map((l) => l.part).toSet(), {'R1'});
    expect(labels.map((l) => l.text), ['1', '2']);
    expect(labels.map((l) => l.hole), ['B1', 'B5']);
  });

  test('a label that differs from the number is shown with it', () {
    final b = {
      'placements': {
        'Q1': {
          'package': 'p',
          'pins': {'a': 'A1', 'b': 'A2'},
        },
      },
    };
    final c = {
      'p': {
        'pins': [
          {'number': 1, 'label': 'C', 'terminal': 'a'},
          {'number': 2, 'label': '2', 'terminal': 'b'},
        ],
      },
    };
    expect(pinLabels(b, c).map((l) => l.text), ['1 C', '2']);
  });

  test('a pin the catalog does not describe falls back to its terminal', () {
    final b = {
      'placements': {
        'X1': {
          'package': 'unknown',
          'pins': {'a': 'A1'},
        },
      },
    };
    expect(pinLabels(b, const {}).single.text, 'a');
  });

  test('a board without placements has no labels', () {
    expect(pinLabels(const {}, const {}), isEmpty);
  });

  testWidgets('the pinout mode really draws something new', (tester) async {
    tester.view.physicalSize = const Size(900, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RepaintBoundary(
            key: key,
            child: PhysicalPreview3D(
              board: board,
              catalog: catalog,
              selected: null,
              select: (_) {},
            ),
          ),
        ),
      ),
    );
    Future<List<int>> pixels() async => (await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final data = await (await boundary.toImage()).toByteData();
      return data!.buffer.asUint8List().toList();
    }))!;
    final normal = await pixels();
    await tester.tap(find.text('Mode ▾'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pinout'));
    await tester.pumpAndSettle();
    expect(await pixels(), isNot(normal));
  });
}
