import 'dart:io';
import 'package:flutter/services.dart';

/// Loads readable fonts so a widget test can draw what the app draws.
Future<void> loadSystemFonts() async {
  Future<void> load(String family, String path) async {
    final file = File(path);
    if (!file.existsSync()) return;
    final bytes = await file.readAsBytes();
    await (FontLoader(
      family,
    )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  }

  for (final family in ['.AppleSystemUIFont', '.SF UI Text', 'Roboto']) {
    await load(family, '/System/Library/Fonts/SFNS.ttf');
  }
  await load('Menlo', '/System/Library/Fonts/Menlo.ttc');
  final root = Platform.environment['FLUTTER_ROOT'];
  await load(
    'MaterialIcons',
    '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
}
