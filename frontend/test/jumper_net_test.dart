import 'dart:ui' show PointerDeviceKind;
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/physical_editor/editor.dart';
import 'package:tape_circuit_lab/physical_editor/render.dart';

void main() {
  final board = <String, dynamic>{
    'kind': 'perfboard',
    'pitch_mm': 2.54,
    'holes': {
      'A1': [0, 0],
      'A2': [0, 3],
      'B1': [3, 0],
      'B2': [3, 3],
    },
    'placements': <String, dynamic>{},
    'jumpers': [
      ['A1', 'A2'],
      ['B1', 'B2'],
    ],
    'cuts': [],
    'solders': [],
    'groups': [],
  };

  final geometry = BoardGeometry(board, false);
  final boardPaint = find.byWidgetPredicate(
    (w) => w is CustomPaint && w.painter is PhysicalPainter,
  );

  PhysicalPainter painterOf(WidgetTester t) =>
      t.widget<CustomPaint>(boardPaint).painter as PhysicalPainter;

  Offset global(WidgetTester t, Offset point) =>
      t.renderObject<RenderBox>(boardPaint).localToGlobal(point);

  Offset midpoint(String a, String b) =>
      (geometry.holes[a]! + geometry.holes[b]!) / 2;

  Future<void> tapJumper(WidgetTester t, String a, String b) async {
    await t.tapAt(global(t, midpoint(a, b)));
    await t.pumpAndSettle();
  }

  testWidgets(
    'selecting a 2D jumper issues get_board_connectivity for an endpoint hole',
    (t) async {
      t.view.physicalSize = const Size(1400, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      final requests = <Map<String, dynamic>>[];
      final completers = <Completer<Map<String, dynamic>>>[];

      Future<Map<String, dynamic>?> command(
        String op,
        Map<String, dynamic> args,
      ) async {
        if (op == 'list_physical_packages') {
          return {'packages': {}};
        }
        if (op == 'get_board_connectivity') {
          requests.add(Map<String, dynamic>.from(args));
          final completer = Completer<Map<String, dynamic>>();
          completers.add(completer);
          return completer.future;
        }
        return null;
      }

      Widget app(Map b) => MaterialApp(
        home: Scaffold(
          body: PhysicalEditor(
            kind: 'perfboard',
            circuit: {
              'parts': [],
              'layouts': {'perfboard': b},
            },
            selected: null,
            select: (_) {},
            presenting: false,
            result: null,
            command: command,
          ),
        ),
      );

      await t.pumpWidget(app(board));
      await t.pumpAndSettle();

      await tapJumper(t, 'A1', 'A2');

      expect(find.textContaining('Jumper: A1 → A2'), findsWidgets);
      expect(requests, hasLength(1));
      expect(requests.single['hole'], anyOf('A1', 'A2'));
      expect(requests.single['kind'], 'perfboard');

      final hole = requests.single['hole'] as String;
      completers.single.complete({
        'holes': ['A1', 'A2'],
        'nodes': ['net_a'],
        'terminals': ['R1.a'],
      });
      await t.pumpAndSettle();

      expect(find.textContaining('net_a'), findsWidgets);
      expect(find.textContaining('R1.a'), findsWidgets);
      expect(painterOf(t).lit, contains(hole));
    },
  );

  testWidgets('a two-hole tool keeps its instruction under the pointer', (
    t,
  ) async {
    t.view.physicalSize = const Size(1400, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final sent = <(String, Map)>[];
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PhysicalEditor(
            kind: 'perfboard',
            circuit: {
              'parts': const [],
              'layouts': {'perfboard': board},
            },
            selected: null,
            select: (_) {},
            presenting: false,
            result: null,
            command: (op, args) async {
              if (op == 'list_physical_packages') return {'packages': {}};
              sent.add((op, args));
              return null;
            },
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.ensureVisible(find.textContaining('Inspect ▾'));
    await t.tap(find.textContaining('Inspect ▾'));
    await t.pumpAndSettle();
    await t.tap(find.text('Remove jumper').last);
    await t.pumpAndSettle();

    Offset hole(String h) => global(t, geometry.holes[h]!);
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: hole('A1'));
    await mouse.down(hole('A1'));
    await mouse.up();
    await mouse.moveTo(hole('A2'));
    await t.pumpAndSettle();
    expect(find.textContaining('second hole'), findsOneWidget);

    await mouse.down(hole('A2'));
    await mouse.up();
    await t.pumpAndSettle();
    expect(sent.last.$1, 'remove_jumper');
    expect(sent.last.$2['from'], 'A1');
    expect(sent.last.$2['to'], 'A2');
  });

  testWidgets('completing B after A shows only B net and terminal', (t) async {
    t.view.physicalSize = const Size(1400, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    final requests = <Map<String, dynamic>>[];
    final completers = <Completer<Map<String, dynamic>>>[];

    Future<Map<String, dynamic>?> command(
      String op,
      Map<String, dynamic> args,
    ) async {
      if (op == 'list_physical_packages') {
        return {'packages': {}};
      }
      if (op == 'get_board_connectivity') {
        requests.add(Map<String, dynamic>.from(args));
        final completer = Completer<Map<String, dynamic>>();
        completers.add(completer);
        return completer.future;
      }
      return null;
    }

    Widget app(Map b) => MaterialApp(
      home: Scaffold(
        body: PhysicalEditor(
          kind: 'perfboard',
          circuit: {
            'parts': [],
            'layouts': {'perfboard': b},
          },
          selected: null,
          select: (_) {},
          presenting: false,
          result: null,
          command: command,
        ),
      ),
    );

    await t.pumpWidget(app(board));
    await t.pumpAndSettle();

    // Start request for jumper A
    await tapJumper(t, 'A1', 'A2');
    expect(requests, hasLength(1));
    final holeA = requests[0]['hole'] as String;

    // Before completing A, select jumper B
    await tapJumper(t, 'B1', 'B2');
    expect(requests, hasLength(2));
    final holeB = requests[1]['hole'] as String;

    // Complete B first
    completers[1].complete({
      'holes': ['B1', 'B2'],
      'nodes': ['net_b'],
      'terminals': ['R2.b'],
    });
    await t.pumpAndSettle();

    // Complete A (obsolete)
    completers[0].complete({
      'holes': ['A1', 'A2'],
      'nodes': ['net_a'],
      'terminals': ['R1.a'],
    });
    await t.pumpAndSettle();

    // Only B's data should be visible
    expect(find.textContaining('net_b'), findsWidgets);
    expect(find.textContaining('R2.b'), findsWidgets);
    expect(find.textContaining('net_a'), findsNothing);
    expect(find.textContaining('R1.a'), findsNothing);
    expect(painterOf(t).lit, contains(holeB));
    expect(painterOf(t).lit, isNot(contains(holeA)));
  });

  testWidgets('pending response after layout change is not displayed', (
    t,
  ) async {
    t.view.physicalSize = const Size(1400, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    final requests = <Map<String, dynamic>>[];
    final completers = <Completer<Map<String, dynamic>>>[];

    Future<Map<String, dynamic>?> command(
      String op,
      Map<String, dynamic> args,
    ) async {
      if (op == 'list_physical_packages') {
        return {'packages': {}};
      }
      if (op == 'get_board_connectivity') {
        requests.add(Map<String, dynamic>.from(args));
        final completer = Completer<Map<String, dynamic>>();
        completers.add(completer);
        return completer.future;
      }
      return null;
    }

    Widget app(Map b) => MaterialApp(
      home: Scaffold(
        body: PhysicalEditor(
          kind: 'perfboard',
          circuit: {
            'parts': [],
            'layouts': {'perfboard': b},
          },
          selected: null,
          select: (_) {},
          presenting: false,
          result: null,
          command: command,
        ),
      ),
    );

    await t.pumpWidget(app(board));
    await t.pumpAndSettle();

    // Start request for jumper A
    await tapJumper(t, 'A1', 'A2');
    expect(requests, hasLength(1));

    // Change the circuit/layout while request is pending
    final changedBoard = <String, dynamic>{
      ...board,
      'jumpers': <List<String>>[],
    };
    await t.pumpWidget(app(changedBoard));
    await t.pumpAndSettle();

    // Complete the old request
    completers.single.complete({
      'holes': ['A1', 'A2'],
      'nodes': ['net_a'],
      'terminals': ['R1.a'],
    });
    await t.pumpAndSettle();

    // Old response must not be displayed
    expect(find.textContaining('net_a'), findsNothing);
    expect(find.textContaining('R1.a'), findsNothing);
  });

  testWidgets(
    'failure for current request is visible; late errors from obsolete requests are ignored',
    (t) async {
      t.view.physicalSize = const Size(1400, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      final requests = <Map<String, dynamic>>[];
      final completers = <Completer<Map<String, dynamic>>>[];

      Future<Map<String, dynamic>?> command(
        String op,
        Map<String, dynamic> args,
      ) async {
        if (op == 'list_physical_packages') {
          return {'packages': {}};
        }
        if (op == 'get_board_connectivity') {
          requests.add(Map<String, dynamic>.from(args));
          final completer = Completer<Map<String, dynamic>>();
          completers.add(completer);
          return completer.future;
        }
        return null;
      }

      Widget app(Map b) => MaterialApp(
        home: Scaffold(
          body: PhysicalEditor(
            kind: 'perfboard',
            circuit: {
              'parts': [],
              'layouts': {'perfboard': b},
            },
            selected: null,
            select: (_) {},
            presenting: false,
            result: null,
            command: command,
          ),
        ),
      );

      await t.pumpWidget(app(board));
      await t.pumpAndSettle();

      // Start request for jumper A
      await tapJumper(t, 'A1', 'A2');
      expect(requests, hasLength(1));

      // Select jumper B while A is pending
      await tapJumper(t, 'B1', 'B2');
      expect(requests, hasLength(2));

      // Fail A (obsolete)
      completers[0].completeError(StateError('obsolete failure'));
      await t.pumpAndSettle();

      // Fail B (current)
      completers[1].completeError(StateError('current failure'));
      await t.pumpAndSettle();

      // Current failure is visible
      expect(find.textContaining('current failure'), findsWidgets);
      // Obsolete error is not shown
      expect(find.textContaining('obsolete failure'), findsNothing);
    },
  );

  testWidgets(
    'obsolete error arriving after current success cannot replace that success',
    (t) async {
      t.view.physicalSize = const Size(1400, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      final requests = <Map<String, dynamic>>[];
      final completers = <Completer<Map<String, dynamic>>>[];

      Future<Map<String, dynamic>?> command(
        String op,
        Map<String, dynamic> args,
      ) async {
        if (op == 'list_physical_packages') {
          return {'packages': {}};
        }
        if (op == 'get_board_connectivity') {
          requests.add(Map<String, dynamic>.from(args));
          final completer = Completer<Map<String, dynamic>>();
          completers.add(completer);
          return completer.future;
        }
        return null;
      }

      Widget app(Map b) => MaterialApp(
        home: Scaffold(
          body: PhysicalEditor(
            kind: 'perfboard',
            circuit: {
              'parts': [],
              'layouts': {'perfboard': b},
            },
            selected: null,
            select: (_) {},
            presenting: false,
            result: null,
            command: command,
          ),
        ),
      );

      await t.pumpWidget(app(board));
      await t.pumpAndSettle();

      // Start request for jumper A
      await tapJumper(t, 'A1', 'A2');
      expect(requests, hasLength(1));
      final holeA = requests[0]['hole'] as String;

      // Select jumper B while A is pending
      await tapJumper(t, 'B1', 'B2');
      expect(requests, hasLength(2));
      final holeB = requests[1]['hole'] as String;

      // Complete B successfully (current)
      completers[1].complete({
        'holes': ['B1', 'B2'],
        'nodes': ['net_b'],
        'terminals': ['R2.b'],
      });
      await t.pumpAndSettle();

      // Now fail A (obsolete) — must not replace B's success
      completers[0].completeError(StateError('obsolete failure'));
      await t.pumpAndSettle();

      // B's success is still visible
      expect(find.textContaining('net_b'), findsWidgets);
      expect(find.textContaining('R2.b'), findsWidgets);
      // Obsolete error is not shown
      expect(find.textContaining('obsolete failure'), findsNothing);
      expect(painterOf(t).lit, contains(holeB));
      expect(painterOf(t).lit, isNot(contains(holeA)));
    },
  );
}
