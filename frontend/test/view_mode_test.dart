import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/scene.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/view_mode.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/visibility.dart';

ProjectedFace3 face(String? part) => ProjectedFace3(
  [
    const ProjectedPoint(Offset(0, 0), 0),
    const ProjectedPoint(Offset(4, 0), 0),
    const ProjectedPoint(Offset(0, 4), 0),
  ],
  const Color(0xff000000),
  part,
);

void main() {
  final board = face(null), r1 = face('R1'), c1 = face('C1');

  test('normal draws and occludes with everything', () {
    final s = splitFaces([board, r1, c1], ViewMode.normal, null);
    expect(s.drawn.length, 3);
    expect(s.occluders.length, 3);
  });

  test('x-ray draws the bodies but they no longer hide anything', () {
    final s = splitFaces([board, r1, c1], ViewMode.xray, null);
    expect(s.drawn.length, 3);
    expect(s.occluders, [board]);
    expect(faceOpacity(ViewMode.xray, 'R1', null), lessThan(1));
  });

  test('wiring hides the bodies and keeps the board', () {
    final s = splitFaces([board, r1, c1], ViewMode.wiring, null);
    expect(s.drawn, [board]);
    expect(s.occluders, [board]);
  });

  test('focus keeps the selected part solid and fades the others', () {
    final s = splitFaces([board, r1, c1], ViewMode.focus, 'R1');
    expect(s.drawn.length, 3);
    expect(s.occluders, [board, r1]);
    expect(faceOpacity(ViewMode.focus, 'C1', 'R1'), lessThan(.5));
    expect(faceOpacity(ViewMode.focus, 'C1', 'R1'), greaterThan(0));
  });

  test('focus without a selection looks like normal', () {
    final s = splitFaces([board, r1, c1], ViewMode.focus, null);
    expect(s.occluders.length, 3);
  });

  test('the board is solid except when looking at its copper', () {
    expect(faceOpacity(ViewMode.copper, null, null), lessThan(.5));
    expect(faceOpacity(ViewMode.copper, 'R1', null), 0);
    for (final mode in ViewMode.values.where((m) => m != ViewMode.copper)) {
      expect(faceOpacity(mode, null, 'R1'), 1, reason: '$mode');
    }
  });
}
