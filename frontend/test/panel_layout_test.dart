import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/design_system/panel_layout.dart';

void main() {
  test('there are exactly four named presets', () {
    expect(layoutPresets.keys.toSet(), {
      'design',
      'analysis',
      'audio',
      'assembly',
    });
  });

  test('the default layout matches the first-run window', () {
    expect(defaultLayout.workspace, 'schematic');
    expect(defaultLayout.library, isTrue);
    expect(defaultLayout.inspector, isTrue);
    expect(defaultLayout.split, isFalse);
    expect(defaultLayout.inspectorWidth, 296);
    expect(defaultLayout.plotHeight, 224);
  });

  test('circuit design equals the default layout', () {
    expect(layoutPresets['design'], defaultLayout);
  });

  test('analysis hides the library and gives the plot more room', () {
    final l = layoutPresets['analysis']!;
    expect(l.library, isFalse);
    expect(l.workspace, 'schematic');
    expect(l.plotHeight, greaterThan(defaultLayout.plotHeight));
  });

  test('audio keeps the schematic and the inspector, without the library', () {
    final l = layoutPresets['audio']!;
    expect(l.workspace, 'schematic');
    expect(l.library, isFalse);
    expect(l.inspector, isTrue);
  });

  test('assembly shows the schematic beside a perfboard', () {
    final l = layoutPresets['assembly']!;
    expect(l.workspace, 'perfboard');
    expect(l.split, isTrue);
  });

  test('every preset survives a JSON round trip', () {
    for (final entry in layoutPresets.entries) {
      expect(
        PanelLayout.fromJson(entry.value.toJson()),
        entry.value,
        reason: entry.key,
      );
    }
  });

  test('stored sizes are clamped to the sizes the dividers allow', () {
    final l = PanelLayout.fromJson({
      ...defaultLayout.toJson(),
      'inspectorWidth': 9000,
      'plotHeight': 1,
    })!;
    expect(l.inspectorWidth, 400);
    expect(l.plotHeight, 180);
    final small = PanelLayout.fromJson({
      ...defaultLayout.toJson(),
      'inspectorWidth': 5,
      'plotHeight': 99999,
    })!;
    expect(small.inspectorWidth, 210);
    expect(small.plotHeight, 580);
  });

  test('the 3D view share is stored, clamped and optional', () {
    PanelLayout read(Object? share) => PanelLayout.fromJson({
      ...defaultLayout.toJson(),
      'viewerShare': share,
    })!;
    expect(read(0.55).viewerShare, 0.55);
    expect(read(7).viewerShare, PanelLayout.maxViewerShare);
    expect(read(-1).viewerShare, PanelLayout.minViewerShare);
    // Layouts saved before the share existed keep working.
    expect(read(null), defaultLayout);
  });

  test('an unknown workspace falls back to the schematic', () {
    final l = PanelLayout.fromJson({
      ...defaultLayout.toJson(),
      'workspace': 'hologram',
    })!;
    expect(l.workspace, 'schematic');
  });

  test('wrongly typed fields fall back to the default values', () {
    final l = PanelLayout.fromJson({
      'workspace': 7,
      'library': 'yes',
      'inspector': null,
      'split': 1,
      'inspectorWidth': 'wide',
      'plotHeight': [],
    })!;
    expect(l, defaultLayout);
  });

  test('anything that is not a map is rejected', () {
    for (final bad in [null, 3, 'x', <dynamic>[]]) {
      expect(PanelLayout.fromJson(bad), isNull, reason: '$bad');
    }
  });

  test('layouts compare by value', () {
    final a = PanelLayout.fromJson(defaultLayout.toJson())!;
    expect(a, defaultLayout);
    expect(a.hashCode, defaultLayout.hashCode);
    expect(layoutPresets['assembly'], isNot(defaultLayout));
  });
}
