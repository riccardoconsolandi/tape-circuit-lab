import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/beginner_panel.dart';
import 'package:tape_circuit_lab/design_system/side_panel.dart';
import 'package:tape_circuit_lab/main.dart';

void main() {
  testWidgets('beginner mode swaps the controls and keeps the project', (
    t,
  ) async {
    t.view.physicalSize = const Size(1440, 920);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final writes = <String>[];
    final client = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8765/api/'));
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          if (!['health', 'library', 'state'].any(request.path.endsWith)) {
            writes.add(request.path);
          }
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: switch (request.path) {
                'health' => {'engine': 'ngspice'},
                'library' => {'examples': <String>[]},
                _ => {
                  'revision': 3,
                  'circuit': {
                    'parts': [
                      {
                        'id': 'R1',
                        'a': 'in',
                        'b': 'out',
                        'x': 200,
                        'y': 200,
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
    await t.pumpWidget(
      ProviderScope(
        overrides: [api.overrideWithValue(client)],
        child: const Lab(),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byType(BeginnerPanel), findsNothing);
    expect(find.byType(AnalysisGrid), findsOneWidget);
    final before = writes.length;

    Future<void> choose(String label) async {
      await t.tap(find.text('Mode ▾'));
      await t.pumpAndSettle();
      await t.tap(find.text(label).last);
      await t.pumpAndSettle();
    }

    await choose('Beginner');
    expect(find.byType(BeginnerPanel), findsOneWidget);
    expect(find.byType(AnalysisGrid), findsNothing);
    expect(find.text('REV 3'), findsNothing);
    expect(find.text('Revision 3'), findsOneWidget);
    await choose('Expert');
    expect(find.byType(BeginnerPanel), findsNothing);
    expect(find.byType(AnalysisGrid), findsOneWidget);
    expect(writes.length, before, reason: 'switching must not edit anything');
  });
}
