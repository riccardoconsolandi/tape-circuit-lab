import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/sheet_areas.dart';
import 'package:tape_circuit_lab/main.dart';

const _area = {
  'name': 'Input',
  'x': 100,
  'y': 100,
  'width': 300,
  'height': 200,
  'color': 'blue',
  'border': 'thick',
};

void main() {
  test('an area is held by its border, title or corner, not by its inside', () {
    expect(areaAt([_area], const Offset(100, 200)), (0, false));
    expect(areaAt([_area], const Offset(150, 110)), (0, false));
    expect(areaAt([_area], const Offset(400, 300)), (0, true));
    expect(areaAt([_area], const Offset(250, 200)), isNull);
    expect(freshAreaColour([_area]), 'green');
  });

  testWidgets('dragging areas moves their parts, resizes and draws', (t) async {
    var circuit = <String, dynamic>{
      'parts': [
        {
          'id': 'R1',
          'value': 1000,
          'x': 200,
          'y': 200,
          'a': 'in',
          'b': '0',
          'vertical': false,
        },
      ],
      'layouts': {},
      'areas': [_area],
    };
    var revision = 1;
    t.view.physicalSize = const Size(1440, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('tape/file'),
      (call) async => true,
    );
    final client = Dio();
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          if (request.path == 'replace') {
            circuit = Map<String, dynamic>.from(
              (request.data as Map)['circuit'] as Map,
            );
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
                'history' => [1],
                'probe_layout' => {'panels': []},
                _ => {'revision': revision, 'circuit': circuit},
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
    await t.tap(find.text('Schematic').first);
    await t.pumpAndSettle();
    final viewer = t.widget<InteractiveViewer>(find.byType(InteractiveViewer));
    final view = viewer.transformationController!;
    final origin = t.getTopLeft(find.byType(InteractiveViewer));
    Offset screen(double x, double y) =>
        origin + MatrixUtils.transformPoint(view.value, Offset(x, y));
    Future<void> drag(Offset from, Offset to) async {
      final hand = await t.startGesture(from, kind: PointerDeviceKind.mouse);
      await hand.moveTo(Offset.lerp(from, to, .5)!);
      await hand.moveTo(to);
      await hand.up();
      await t.pumpAndSettle();
    }

    // By the left border: the frame and the part inside go together.
    await drag(screen(100, 220), screen(160, 260));
    var area = (circuit['areas'] as List).single;
    expect((area['x'], area['y']), (160, 140));
    expect((circuit['parts'][0]['x'], circuit['parts'][0]['y']), (260, 240));
    // By the corner: only the size changes.
    await drag(screen(460, 340), screen(500, 380));
    area = (circuit['areas'] as List).single;
    expect((area['width'], area['height']), (340, 240));
    expect(circuit['parts'][0]['x'], 260);
    // The Delete key removes the selected area and nothing else.
    await t.sendKeyEvent(LogicalKeyboardKey.delete);
    await t.pumpAndSettle();
    expect(circuit['areas'], isEmpty);
    expect(circuit['parts'], hasLength(1));
    // Drawing a new one asks for its name.
    await t.ensureVisible(find.byKey(const ValueKey('area-draw')));
    await t.tap(find.byKey(const ValueKey('area-draw')));
    await t.pumpAndSettle();
    await drag(screen(100, 100), screen(300, 240));
    await t.enterText(find.byKey(const ValueKey('area-name')), 'Output');
    await t.pump();
    await t.tap(find.byKey(const ValueKey('area-save')));
    await t.pumpAndSettle();
    area = (circuit['areas'] as List).single;
    expect(area['name'], 'Output');
    expect((area['width'], area['height']), (200, 140));
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
