import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/physical_editor/editor.dart';

void main() {
  testWidgets('an unplaced part gets a package that generation then uses', (
    t,
  ) async {
    t.view.physicalSize = const Size(1600, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final sent = <(String, Map<String, dynamic>)>[];

    Future<Map<String, dynamic>?> command(
      String op,
      Map<String, dynamic> args,
    ) async {
      sent.add((op, Map<String, dynamic>.from(args)));
      if (op == 'list_physical_packages') {
        return {
          'packages': {
            'onsemi-2n3906': {
              'kind': 'Q',
              'compatible': ['perfboard'],
            },
            'axial': {
              'kind': 'R',
              'compatible': ['perfboard'],
            },
          },
        };
      }
      return {};
    }

    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PhysicalEditor(
            kind: 'perfboard',
            circuit: const {
              'parts': [
                {'id': 'Q1', 'value': 0},
              ],
              'layouts': {},
            },
            command: command,
            select: (_) {},
            selected: 'Q1',
            presenting: false,
            result: null,
          ),
        ),
      ),
    );
    await t.pumpAndSettle();

    await t.tap(find.text('Package'));
    await t.pumpAndSettle();
    expect(find.text('axial'), findsNothing);
    expect(find.text('onsemi-2n3906'), findsOneWidget);
    await t.tap(find.text('Use'));
    await t.pumpAndSettle();
    await t.tap(find.text('Generate Perfboard Layout'));
    await t.pumpAndSettle();

    final generated = sent.lastWhere(
      (c) => c.$1 == 'generate_perfboard_layout',
    );
    expect(generated.$2['packages'], {'Q1': 'onsemi-2n3906'});
  });

  testWidgets('a package chosen on another board is reused', (t) async {
    t.view.physicalSize = const Size(1600, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    Map<String, dynamic>? generated;

    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PhysicalEditor(
            kind: 'stripboard',
            circuit: const {
              'parts': [
                {'id': 'Q1', 'value': 0},
              ],
              'layouts': {
                'perfboard': {
                  'placements': {
                    'Q1': {'package': 'onsemi-2n3906'},
                  },
                },
              },
            },
            command: (op, args) async {
              if (op == 'list_physical_packages') {
                return {
                  'packages': {
                    'onsemi-2n3906': {
                      'kind': 'Q',
                      'compatible': ['perfboard', 'stripboard'],
                    },
                  },
                };
              }
              if (op == 'generate_stripboard_layout') generated = args;
              return {};
            },
            select: (_) {},
            selected: 'Q1',
            presenting: false,
            result: null,
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Generate Stripboard Layout'));
    await t.pumpAndSettle();

    expect(generated?['packages'], {'Q1': 'onsemi-2n3906'});
  });
}
