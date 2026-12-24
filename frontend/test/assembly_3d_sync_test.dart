import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/physical_editor/editor.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/preview.dart';

void main() {
  testWidgets('assembly highlights change actual 3D pixels', (t) async {
    final boundaryKey = GlobalKey();
    final board = <String, dynamic>{
      'kind': 'perfboard',
      'pitch_mm': 2.54,
      'holes': {
        'A1': [0, 0],
        'A2': [0, 2],
      },
      'placements': {
        'R1': {
          'pins': {'a': 'A1', 'b': 'A2'},
        },
      },
      'jumpers': [],
    };
    Widget app({String? part, Set<String> holes = const {}}) => MaterialApp(
      home: Scaffold(
        body: RepaintBoundary(
          key: boundaryKey,
          child: PhysicalPreview3D(
            board: board,
            selected: null,
            select: (_) {},
            assemblyPart: part,
            assemblyHoles: holes,
          ),
        ),
      ),
    );
    Future<List<int>> pixels() async => (await t.runAsync(() async {
      final boundary =
          boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final image = await boundary.toImage();
      final bytes = await image.toByteData();
      image.dispose();
      return bytes!.buffer.asUint8List().toList();
    }))!;
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    final baseline = await pixels();
    await t.pumpWidget(app(part: 'R1'));
    await t.pumpAndSettle();
    final partHighlight = await pixels();
    await t.pumpWidget(app(holes: {'A1', 'A2'}));
    await t.pumpAndSettle();
    final holeHighlight = await pixels();
    expect(partHighlight, isNot(baseline));
    expect(holeHighlight, isNot(baseline));
    expect(holeHighlight, isNot(partHighlight));
  });

  testWidgets(
    'assembly steps drive 3D highlights without changing selection or layout',
    (t) async {
      t.view.physicalSize = const Size(1400, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final board = <String, dynamic>{
        'kind': 'perfboard',
        'pitch_mm': 2.54,
        'validation': {'valid': true},
        'holes': {
          'A1': [0, 0],
          'A2': [0, 2],
          'B1': [2, 0],
          'B2': [2, 2],
        },
        'placements': {
          'R1': {
            'pins': {'a': 'A1', 'b': 'A2'},
          },
          'R2': {
            'pins': {'a': 'B1', 'b': 'B2'},
          },
        },
        'jumpers': [
          ['A2', 'B1'],
        ],
        'cuts': [],
        'solders': [],
        'groups': [],
      };
      final before = jsonEncode(board);
      final steps = [
        {'text': 'Prepare'},
        {
          'kind': 'solder',
          'id': 'R1',
          'holes': ['A1', 'A2'],
        },
        {
          'kind': 'join',
          'via': 'jumper',
          'soldered': true,
          'holes': ['A2', 'B1'],
        },
      ];
      final requests = <String>[];
      var currentBoard = board;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, update) => PhysicalEditor(
                kind: 'perfboard',
                circuit: {
                  'parts': [],
                  'layouts': {'perfboard': currentBoard},
                },
                selected: 'R2',
                select: (_) {},
                presenting: false,
                result: null,
                command: (op, args) async {
                  requests.add(op);
                  if (op == 'list_physical_packages') return {'packages': {}};
                  if (op == 'generate_assembly_instructions') {
                    return {'steps': steps};
                  }
                  if (op == 'mark_step') {
                    final completed = List<int>.from(
                      currentBoard['completed'] ?? [],
                    );
                    if (args['done'] == true) {
                      completed.add(args['index'] as int);
                    } else {
                      completed.remove(args['index']);
                    }
                    update(
                      () => currentBoard = {
                        ...currentBoard,
                        'completed': completed,
                      },
                    );
                    return {};
                  }
                  return null;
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
      await t.pump(const Duration(milliseconds: 20));
      PhysicalPreview3D preview() => t.widget(find.byType(PhysicalPreview3D));
      expect(preview().assemblyPart, isNull);
      expect(preview().selected, 'R2');
      TextButton nextButton() => t.widget(
        find.ancestor(of: find.text('Next'), matching: find.byType(TextButton)),
      );
      expect(nextButton().onPressed, isNull);
      await t.tap(find.text('Done'));
      await t.pump();
      await t.pump();
      expect(nextButton().onPressed, isNotNull);
      await t.tap(find.text('Next'));
      await t.pump();
      expect(preview().assemblyPart, 'R1');
      expect(preview().assemblyHoles, {'A1', 'A2'});
      expect(preview().selected, 'R2');
      expect(nextButton().onPressed, isNull);
      await t.tap(find.text('Back'));
      await t.pump();
      expect(find.text('Reopen'), findsOneWidget);
      await t.tap(find.text('Reopen'));
      await t.pump();
      await t.pump();
      expect(nextButton().onPressed, isNull);
      await t.tap(find.text('Done'));
      await t.pump();
      await t.pump();
      await t.tap(find.text('Next'));
      await t.pump();
      await t.tap(find.text('Done'));
      await t.pump();
      await t.pump();
      await t.tap(find.text('Next'));
      await t.pump();
      expect(preview().assemblyPart, isNull);
      expect(preview().selectedJumperHoles, {'A2', 'B1'});
      expect(preview().assemblyHoles, {'A2', 'B1'});
      await t.ensureVisible(find.text('End guide'));
      await t.pump();
      await t.tap(find.text('End guide'));
      await t.pump();
      expect(preview().assemblyPart, isNull);
      expect(preview().assemblyHoles, isEmpty);
      expect(preview().selected, 'R2');
      expect(jsonEncode(board), before);
      expect(requests, [
        'list_physical_packages',
        'generate_assembly_instructions',
        'mark_step',
        'mark_step',
        'mark_step',
        'mark_step',
      ]);
    },
  );
}
