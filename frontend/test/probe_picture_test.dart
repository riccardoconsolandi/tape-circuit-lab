import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/interactive_lab/axis_ticks.dart';
import 'package:tape_circuit_lab/interactive_lab/probe_panel.dart';

void main() {
  test('ticks are round and cover the range', () {
    expect(decadeTicks(0, 6), [0, 1, 2, 3, 4, 5, 6]);
    expect(niceTicks(-48.7, 13.1, 4), [-40, -20, 0]);
    expect(degreeTicks(-179.9, -90, 3), [-150, -120, -90]);
    expect(enclosingTicks(-48.7, 13.1, 4), [-60, -40, -20, 0, 20]);
    expect(enclosingTicks(-179.9, -90, 3, degrees: true), [
      -180,
      -150,
      -120,
      -90,
    ]);
  });

  // With TAPE_PICTURES set to a folder, the panel is also saved as a picture.
  testWidgets('the probe panel draws at both sizes', (tester) async {
    final folder = Platform.environment['TAPE_PICTURES'];
    if (folder != null) {
      final font = File('/System/Library/Fonts/Supplemental/Arial.ttf');
      // The painters name no family, so the real font also replaces the test one.
      for (final family in ['Arial', 'FlutterTest']) {
        await (FontLoader(family)..addFont(
              Future.value(ByteData.sublistView(font.readAsBytesSync())),
            ))
            .load();
      }
    }
    final rows = [
      for (var i = 0; i <= 120; i++)
        () {
          final f = math.pow(10, i / 20).toDouble();
          final x = f / 300;
          final gain = 4.5 * x / math.sqrt(1 + x * x);
          return [
            f,
            1,
            0,
            1,
            0,
            gain,
            20 * math.log(gain) / math.ln10,
            -180 + math.atan(1 / x) * 180 / math.pi,
          ];
        }(),
    ];
    for (final size in const [Size(280, 200), Size(170, 130)]) {
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(
            textTheme: ThemeData.dark().textTheme.apply(fontFamily: 'Arial'),
          ),
          home: Center(
            child: RepaintBoundary(
              key: key,
              child: ProbePanel(
                title: 'Q1 · C',
                status: ProbeStatus.ready,
                size: size,
                nodes: const ['base', 'out', 'vin2'],
                source: 'vin2',
                onReference: (_) {},
                onClose: () {},
                onMove: (_) {},
                onResize: (_) {},
                result: {
                  'mode': 'ac_transfer',
                  'input_node': 'vin2',
                  'output_node': 'out',
                  'revision': 74,
                  'rows': rows,
                },
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      if (folder != null) {
        await tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 3);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          File(
            '$folder/probe-${size.width.toInt()}.png',
          ).writeAsBytesSync(bytes!.buffer.asUint8List());
        });
      }
    }
  });
}
