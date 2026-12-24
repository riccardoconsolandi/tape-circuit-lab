import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/brand.dart';
import 'package:tape_circuit_lab/design_system/tokens.dart';

void main() {
  testWidgets('the name reads as one word at every size used', (t) async {
    final semantics = t.ensureSemantics();
    for (final size in const [17.0, 34.0]) {
      await t.pumpWidget(
        MaterialApp(
          home: Center(child: TapeBrand(size: size)),
        ),
      );
      expect(find.text(brandName, findRichText: true), findsOneWidget);
      expect(find.bySemanticsLabel(brandName), findsOneWidget);
      expect(t.takeException(), isNull);
    }
    semantics.dispose();
  });

  // Set BRAND_PREVIEW to a PNG path to look at the mark in both themes.
  testWidgets('preview', (t) async {
    final path = Platform.environment['BRAND_PREVIEW'];
    if (path == null) return;
    final key = GlobalKey();
    Widget on(TapeTokens tokens) => Container(
      color: tokens.surface,
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final size in const [Size(30.6, 20.4), Size(216, 144)])
            Padding(
              padding: const EdgeInsets.all(12),
              child: CustomPaint(
                size: size,
                painter: BrandMark(line: tokens.text, accent: tokens.accent),
              ),
            ),
        ],
      ),
    );
    await t.pumpWidget(
      MaterialApp(
        home: Center(
          child: RepaintBoundary(
            key: key,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [on(TapeTokens.dark), on(TapeTokens.light)],
            ),
          ),
        ),
      ),
    );
    await t.runAsync(() async {
      final image =
          await (key.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary)
              .toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File(path).writeAsBytesSync(data!.buffer.asUint8List());
    });
  });

  // Set ICON_FOLDER to the AppIcon.appiconset folder to draw the app icon again.
  testWidgets('app icon', (t) async {
    final folder = Platform.environment['ICON_FOLDER'];
    if (folder == null) return;
    await t.runAsync(() async {
      for (final size in const [16, 32, 64, 128, 256, 512, 1024]) {
        final recorder = ui.PictureRecorder();
        paintAppIcon(Canvas(recorder), size.toDouble());
        final image = await recorder.endRecording().toImage(size, size);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        File(
          '$folder/app_icon_$size.png',
        ).writeAsBytesSync(data!.buffer.asUint8List());
      }
    });
  });
}
