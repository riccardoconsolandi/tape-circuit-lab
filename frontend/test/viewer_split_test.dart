import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/physical_editor/editor.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/preview.dart';

void main() {
  final border = find.byKey(const ValueKey('viewer-border'));
  final viewer = find.byType(PhysicalPreview3D);

  Future<List<double>> open(WidgetTester t, Size size) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final saved = <double>[];
    var share = 0.4;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, update) => PhysicalEditor(
              kind: 'perfboard',
              circuit: const {
                'parts': [],
                'layouts': {
                  'perfboard': {
                    'kind': 'perfboard',
                    'pitch_mm': 2.54,
                    'holes': {
                      'A1': [0, 0],
                      'A2': [0, 2],
                    },
                    'placements': {},
                    'jumpers': [],
                  },
                },
              },
              selected: null,
              select: (_) {},
              presenting: false,
              result: null,
              command: (op, args) async => {'packages': {}},
              viewerShare: share,
              onViewerShare: (value) => update(() {
                share = value;
                saved.add(value);
              }),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Show 3D'));
    await t.pumpAndSettle();
    await t.tap(find.text('Show 3D'));
    await t.pumpAndSettle();
    return saved;
  }

  Future<void> drag(WidgetTester t, Offset by) async {
    await t.drag(border, by, kind: PointerDeviceKind.mouse);
    await t.pumpAndSettle();
  }

  testWidgets('the border is as tall as the 3D view and resizes it', (t) async {
    final saved = await open(t, const Size(1200, 800));
    expect(t.getSize(border).height, t.getSize(viewer).height);
    expect(t.getSize(border).height, greaterThan(400));
    final before = t.getSize(viewer).width;
    await drag(t, const Offset(-150, 0));
    expect(t.getSize(viewer).width, closeTo(before + 150, 3));
    await drag(t, const Offset(250, 0));
    expect(t.getSize(viewer).width, closeTo(before - 100, 3));
    expect(saved, hasLength(2), reason: 'stored once per drag');
  });

  testWidgets('neither view can be dragged away', (t) async {
    await open(t, const Size(1200, 800));
    await drag(t, const Offset(-2000, 0));
    expect(t.getRect(border).left, closeTo(240, 1));
    await drag(t, const Offset(2000, 0));
    expect(t.getSize(viewer).width, closeTo(240, 1));
    expect(t.takeException(), isNull);
  });

  testWidgets('a double click restores the default size', (t) async {
    final saved = await open(t, const Size(1200, 800));
    final before = t.getSize(viewer).width;
    await drag(t, const Offset(-150, 0));
    await t.tap(border);
    await t.pump(const Duration(milliseconds: 80));
    await t.tap(border);
    await t.pumpAndSettle();
    expect(t.getSize(viewer).width, before);
    expect(saved.last, 0.4);
  });

  testWidgets('in a narrow area the border moves up and down', (t) async {
    await open(t, const Size(600, 800));
    expect(t.getSize(border).width, 600);
    final before = t.getSize(viewer).height;
    await drag(t, const Offset(0, -80));
    expect(t.getSize(viewer).height, closeTo(before + 80, 3));
  });
}
