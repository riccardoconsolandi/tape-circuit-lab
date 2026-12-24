import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/interactive_lab/probe_board.dart';
import 'package:tape_circuit_lab/interactive_lab/probe_layer.dart';
import 'package:tape_circuit_lab/interactive_lab/probe_panel.dart';

void main() {
  testWidgets('panels float over the canvas without blocking it', (
    tester,
  ) async {
    final calls = <String>[];
    var canvasTaps = 0;
    final board = ProbeBoard(
      send: (op, data) async {
        calls.add(op);
        return {
          'job': 'j1',
          'status': 'done',
          'result': {
            'mode': 'ac_transfer',
            'revision': data['revision'] ?? 1,
            'input_node': 'vin',
            'output_node': 'out',
            'rows': [
              [10, 1, 0, 1, 0, 1, 0, 0],
              [1000, 1, 0, 0, -1, 0.16, -16, -81],
            ],
          },
        };
      },
    );
    board.update(1, {
      'parts': [
        {'id': 'V1', 'a': 'vin', 'b': '0', 'value': 1.0},
        {'id': 'R1', 'a': 'vin', 'b': 'out', 'value': 1000.0},
      ],
    });
    final view = TransformationController();
    addTearDown(view.dispose);
    addTearDown(board.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ProbeLayer(
          board: board,
          view: view,
          anchor: (component, terminal) => const Offset(500, 400),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => canvasTaps++,
          ),
        ),
      ),
    );
    expect(find.byType(ProbePanel), findsNothing);
    await tester.tapAt(const Offset(30, 30));
    expect(canvasTaps, 1);

    board.add('R1', 'b');
    await tester.pumpAndSettle();
    expect(find.text('vin → out · rev 1'), findsOneWidget);

    // A tap on the panel stays there; a tap beside it reaches the canvas.
    await tester.tapAt(const Offset(100, 100));
    expect(canvasTaps, 1);
    await tester.tapAt(const Offset(600, 500));
    expect(canvasTaps, 2);

    // Dragging and zooming are visual: no new simulation request.
    await tester.drag(find.text('R1 · b'), const Offset(80, 0));
    view.value = Matrix4.diagonal3Values(2, 2, 1);
    await tester.pumpAndSettle();
    expect(calls, ['start']);
    expect(board.entries.single.position.dx, greaterThan(16));

    // A smaller canvas (results open below) keeps the panel in reach, and the
    // chosen place comes back with the room.
    board.move(1, const Offset(0, 350));
    await tester.pumpAndSettle();
    final chosen = tester.getTopLeft(find.byType(ProbePanel));
    tester.view.physicalSize = const Size(800, 300);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(ProbePanel)).bottom, 300);
    tester.view.physicalSize = const Size(800, 600);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byType(ProbePanel)), chosen);

    await tester.tap(find.byKey(const ValueKey('probe-close')));
    await tester.pumpAndSettle();
    expect(find.byType(ProbePanel), findsNothing);
  });
}
