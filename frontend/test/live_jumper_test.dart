import 'dart:io';
import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/physical_editor/editor.dart';
import 'package:tape_circuit_lab/physical_editor/render.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/scene.dart';

class _LocalBinding extends AutomatedTestWidgetsFlutterBinding {
  @override
  bool get overrideHttpClient => false;
}

void main() {
  if (Platform.environment['TAPE_EDITOR_TEST'] != 'isolated') {
    test(
      'Live jumper integration',
      () {},
      skip: 'Use scripts/test-editor.sh to run on isolated data',
    );
    return;
  }
  _LocalBinding();

  final port = int.parse(Platform.environment['TAPE_PORT'] ?? '8080');
  final token = Platform.environment['TAPE_TOKEN'] ?? '';
  final baseUri = Uri.base.resolve('http://localhost:$port/api/');

  testWidgets(
    'Create jumper via real backend, select in 3D, verify 2D highlight and label',
    (t) async {
      t.view.physicalSize = const Size(1400, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      final client = HttpClient();
      addTearDown(() => client.close());

      Future<Map<String, dynamic>> post(
        String path,
        Map<String, dynamic> body,
      ) async {
        final uri = baseUri.resolve(path);
        final request = await client.postUrl(uri);
        request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
        if (token.isNotEmpty) {
          request.headers.set('Authorization', 'Bearer $token');
        }
        request.write(jsonEncode(body));
        final response = await request.close();
        final text = await response.transform(utf8.decoder).join();
        if (response.statusCode != 200) {
          throw Exception('POST $path failed: ${response.statusCode} $text');
        }
        return jsonDecode(text) as Map<String, dynamic>;
      }

      // 1. Get current state and revision.
      final state = await t.runAsync(() => post('state', {}));
      final revision = state!['revision'] as int;
      debugPrint('Initial revision: $revision');

      // 2. Create a physical layout on the perfboard.
      final layoutResult = await t.runAsync(
        () => post('create_physical_layout', {
          'revision': revision,
          'kind': 'perfboard',
          'rows': 4,
          'cols': 4,
        }),
      );
      final newRevision = layoutResult!['revision'] as int;
      debugPrint('After create_physical_layout: $newRevision');

      final board =
          layoutResult['circuit']['layouts']['perfboard']
              as Map<String, dynamic>;
      final holes = Map<String, dynamic>.from(board['holes'] as Map);
      final holeKeys = holes.keys.toList();
      expect(
        holeKeys.length,
        greaterThanOrEqualTo(2),
        reason: 'Perfboard must have at least 2 holes',
      );

      // 3. Choose two distinct holes.
      final holeA = holeKeys[0];
      final holeB = holeKeys[1];
      expect(holeA, isNot(equals(holeB)));
      debugPrint('Selected holes: $holeA, $holeB');

      // 4. Add a jumper between the two holes.
      final jumperResult = await t.runAsync(
        () => post('add_jumper', {
          'revision': newRevision,
          'kind': 'perfboard',
          'from': holeA,
          'to': holeB,
        }),
      );
      final finalRevision = jumperResult!['revision'] as int;
      debugPrint('After add_jumper: $finalRevision');

      // Verify both mutations succeeded by checking the returned board.
      final finalBoard =
          jumperResult['circuit']['layouts']['perfboard']
              as Map<String, dynamic>;
      final jumpers = List<List<String>>.from(
        (finalBoard['jumpers'] as List).map((j) => List<String>.from(j)),
      );
      expect(
        jumpers.any((j) => j.contains(holeA) && j.contains(holeB)),
        isTrue,
        reason: 'Jumper between $holeA and $holeB must exist',
      );

      // 5. Build the circuit for PhysicalEditor.
      final boardSnapshot = jsonEncode(finalBoard);
      final packages = await t.runAsync(
        () => post('list_physical_packages', {
          'revision': finalRevision,
          'kind': 'perfboard',
        }),
      );
      final connectivity = <Future<Map<String, dynamic>?>>[];
      final areas = <Future<Map<String, dynamic>?>>[];

      Widget app(Map<String, dynamic> b) => MaterialApp(
        home: Scaffold(
          body: PhysicalEditor(
            kind: 'perfboard',
            circuit: {
              ...Map<String, dynamic>.from(jumperResult['circuit'] as Map),
              'layouts': {'perfboard': b},
            },
            selected: null,
            select: (_) {},
            presenting: false,
            result: null,
            command: (op, args) async {
              if (op == 'list_physical_packages') {
                return packages;
              }
              if (op == 'get_board_connectivity') {
                final request = t.runAsync(
                  () => post(op, {'revision': finalRevision, ...args}),
                );
                connectivity.add(request);
                return request;
              }
              if (op == 'get_occupied_board_area') {
                final request = t.runAsync(
                  () => post(op, {'revision': finalRevision, ...args}),
                );
                areas.add(request);
                return request;
              }
              return null;
            },
          ),
        ),
      );

      await t.pumpWidget(app(finalBoard));
      await t.pumpAndSettle();

      // 6. Open 'Show 3D'.
      await t.tap(find.text('Show 3D'));
      await t.pumpAndSettle();

      // 7. Find the scene painter and camera, project the jumper midpoint.
      final viewport = find.byWidgetPredicate(
        (w) =>
            w is CustomPaint &&
            w.painter.runtimeType.toString() == '_ScenePainter',
      );
      expect(viewport, findsOneWidget, reason: 'Scene painter must be present');

      final painter = t.widget<CustomPaint>(viewport).painter as dynamic;
      final scene = painter.scene as PreviewScene;
      final camera = painter.camera as PreviewCamera;

      final wire = scene.wires.firstWhere((w) => w.jumperKey != null);
      final point = camera
          .project(wire.points[8], scene, t.getSize(viewport))
          .position;

      // 8. Tap the projected middle of the real jumper.
      await t.tapAt(t.getTopLeft(viewport) + point);
      await t.pumpAndSettle();
      expect(connectivity, hasLength(1));
      final net3d = await connectivity.last;
      await t.pumpAndSettle();
      expect(net3d!['holes'], containsAll([holeA, holeB]));
      expect(
        find.textContaining('${net3d['holes'].length} contacts'),
        findsOneWidget,
      );

      // 9. Assert both actual hole IDs are in the 2D PhysicalPainter.lit set.
      final boardPaint = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is PhysicalPainter,
      );
      expect(
        boardPaint,
        findsOneWidget,
        reason: 'PhysicalPainter must be present',
      );

      final physicalPainter =
          t.widget<CustomPaint>(boardPaint).painter as PhysicalPainter;
      expect(
        physicalPainter.lit,
        containsAll([holeA, holeB]),
        reason: 'Both holes $holeA and $holeB must be lit after 3D selection',
      );

      // 10. Verify backend state revision and board content unchanged by selection.
      final verifyState = await t.runAsync(() => post('state', {}));
      expect(
        verifyState!['revision'],
        finalRevision,
        reason: 'Revision must not change after selection',
      );
      final verifyBoard =
          verifyState['circuit']['layouts']['perfboard']
              as Map<String, dynamic>;
      expect(
        jsonEncode(verifyBoard),
        boardSnapshot,
        reason: 'Board content must be unchanged by selection',
      );

      // 11. Tap the 2D segment midpoint and assert the 3D jumper label is displayed.
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(app(finalBoard));
      await t.pumpAndSettle();
      await t.tap(find.text('Show 3D'));
      await t.pumpAndSettle();
      expect(find.text('Jumper: $holeA → $holeB'), findsNothing);
      final geometry = BoardGeometry(finalBoard, false);
      final midpoint = (geometry.holes[holeA]! + geometry.holes[holeB]!) / 2;
      await t.tapAt(
        t.renderObject<RenderBox>(boardPaint).localToGlobal(midpoint),
      );
      await t.pumpAndSettle();
      expect(connectivity, hasLength(2));
      final net2d = await connectivity.last;
      await t.pumpAndSettle();
      expect(net2d!['holes'], containsAll([holeA, holeB]));
      expect(
        find.textContaining('${net2d['holes'].length} contacts'),
        findsOneWidget,
      );

      expect(
        find.text('Jumper: $holeA → $holeB'),
        findsWidgets,
        reason: '3D jumper label must be displayed after 2D midpoint tap',
      );

      // 12. Request the non-mutating occupied-area report through the editor.
      await t.ensureVisible(find.text('Occupied area'));
      await t.tap(find.text('Occupied area'));
      await t.pumpAndSettle();
      expect(areas, hasLength(1));
      final area = await areas.single;
      await t.pumpAndSettle();
      expect(area!['empty'], false);
      expect(
        find.textContaining('Distance between outer hole centres'),
        findsOneWidget,
      );
      await t.tap(find.text('Close').last);
      await t.pumpAndSettle();
      expect(
        (t.widget<CustomPaint>(boardPaint).painter as PhysicalPainter).areaGrid,
        isNotNull,
      );

      // 13. Verify backend state revision and board content still unchanged.
      final finalVerify = await t.runAsync(() => post('state', {}));
      expect(
        finalVerify!['revision'],
        finalRevision,
        reason: 'Revision must remain unchanged after all interactions',
      );
      final finalVerifyBoard =
          finalVerify['circuit']['layouts']['perfboard']
              as Map<String, dynamic>;
      expect(
        jsonEncode(finalVerifyBoard),
        boardSnapshot,
        reason: 'Board content must remain unchanged after all interactions',
      );

      // 14. A real later board revision invalidates the displayed estimate.
      final changed = await t.runAsync(
        () => post('add_jumper', {
          'revision': finalRevision,
          'kind': 'perfboard',
          'from': 'A1',
          'to': 'A3',
        }),
      );
      expect(changed!['revision'], finalRevision + 1);
      final changedBoard = Map<String, dynamic>.from(
        changed['circuit']['layouts']['perfboard'] as Map,
      );
      await t.pumpWidget(app(changedBoard));
      await t.pumpAndSettle();
      expect(
        (t.widget<CustomPaint>(boardPaint).painter as PhysicalPainter).areaGrid,
        isNull,
      );

      // Cleanup: dispose widget tree.
      await t.pumpWidget(const SizedBox());
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
    },
  );
}
