import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/scene.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/visibility.dart';
import 'package:tape_circuit_lab/physical_editor/viewer_3d/jumper_picking.dart';

void main() {
  group('pickVisibleJumper', () {
    // ── Helpers ──────────────────────────────────────────────────────

    ProjectedPoint pt(double x, double y, double depth) =>
        ProjectedPoint(Offset(x, y), depth);

    ProjectedFace3 opaqueSquare(
      double left,
      double top,
      double right,
      double bottom,
      double depth,
    ) {
      return ProjectedFace3(
        [
          pt(left, top, depth),
          pt(right, top, depth),
          pt(right, bottom, depth),
          pt(left, bottom, depth),
        ],
        const Color(0xff000000),
        null,
      );
    }

    ProjectedJumper jumper(
      String key,
      List<ProjectedPoint> points, {
      double width = 4,
    }) => ProjectedJumper(key: key, points: points, width: width);

    // ── Line endpoint picks ──────────────────────────────────────────

    test('picks wire at its start endpoint', () {
      final w = jumper('w1', [pt(10, 10, 1), pt(50, 10, 1)]);
      final result = pickVisibleJumper(const Offset(10, 10), [w], []);
      expect(result, 'w1');
    });

    test('picks wire at its end endpoint', () {
      final w = jumper('w1', [pt(10, 10, 1), pt(50, 10, 1)]);
      final result = pickVisibleJumper(const Offset(50, 10), [w], []);
      expect(result, 'w1');
    });

    // ── Line midpoint picks ──────────────────────────────────────────

    test('picks wire at its midpoint', () {
      final w = jumper('w1', [pt(10, 10, 1), pt(50, 10, 1)]);
      final result = pickVisibleJumper(const Offset(30, 10), [w], []);
      expect(result, 'w1');
    });

    // ── Misses outside radius ────────────────────────────────────────

    test('returns null when point is outside radius', () {
      final w = jumper('w1', [pt(10, 10, 1), pt(50, 10, 1)]);
      final result = pickVisibleJumper(const Offset(30, 30), [w], []);
      expect(result, isNull);
    });

    test('returns null when point is just beyond radius plus half width', () {
      final w = jumper('w1', [pt(10, 10, 1), pt(50, 10, 1)], width: 4);
      // radius=6, halfWidth=2 → threshold=8; offset 9 > 8
      final result = pickVisibleJumper(const Offset(30, 19), [w], []);
      expect(result, isNull);
    });

    test('picks wire when point is exactly at radius plus half width', () {
      final w = jumper('w1', [pt(10, 10, 1), pt(50, 10, 1)], width: 4);
      // radius=6, halfWidth=2 → threshold=8; offset 8 == 8
      final result = pickVisibleJumper(const Offset(30, 18), [w], []);
      expect(result, 'w1');
    });

    // ── Frontmost wire in overlapping case ───────────────────────────

    test('selects frontmost wire when two wires overlap at same point', () {
      final near = jumper('near', [pt(10, 10, 5), pt(50, 10, 5)]);
      final far = jumper('far', [pt(10, 10, 2), pt(50, 10, 2)]);
      final result = pickVisibleJumper(const Offset(30, 10), [near, far], []);
      expect(result, 'near');
    });

    test('selects frontmost wire regardless of list order', () {
      final near = jumper('near', [pt(10, 10, 5), pt(50, 10, 5)]);
      final far = jumper('far', [pt(10, 10, 2), pt(50, 10, 2)]);
      final result = pickVisibleJumper(const Offset(30, 10), [far, near], []);
      expect(result, 'near');
    });

    // ── Wire fully behind an opaque square ───────────────────────────

    test('wire fully behind opaque square is not pickable', () {
      final face = opaqueSquare(0, 0, 100, 100, 10);
      final w = jumper('hidden', [pt(20, 20, 1), pt(80, 80, 1)]);
      final result = pickVisibleJumper(const Offset(50, 50), [w], [face]);
      expect(result, isNull);
    });

    // ── Visible segment of partially occluded wire ───────────────────

    test('visible segment of partially occluded wire is pickable', () {
      // Face covers x∈[30,70], y∈[0,100], depth=10
      final face = opaqueSquare(30, 0, 70, 100, 10);
      // Wire from (10,50) to (90,50), depth=1 — behind face in the middle
      final w = jumper('partial', [pt(10, 50, 1), pt(90, 50, 1)]);
      // Pick at (15,50) — left of face, visible
      final result = pickVisibleJumper(const Offset(15, 50), [w], [face]);
      expect(result, 'partial');
    });

    // ── Hidden part of partially occluded wire not pickable ──────────

    test('hidden part of partially occluded wire is not pickable', () {
      final face = opaqueSquare(30, 0, 70, 100, 10);
      final w = jumper('partial', [pt(10, 50, 1), pt(90, 50, 1)]);
      // Pick at (50,50) — inside face, occluded
      final result = pickVisibleJumper(const Offset(50, 50), [w], [face]);
      expect(result, isNull);
    });

    test(
      'a point just inside an occluder cannot pick a nearby hidden wire',
      () {
        final face = opaqueSquare(30, 0, 70, 100, 10);
        final wire = jumper('partial', [pt(10, 50, 1), pt(90, 50, 1)]);
        expect(pickVisibleJumper(const Offset(31, 50), [wire], [face]), isNull);
      },
    );

    // ── Degenerate segments ──────────────────────────────────────────

    test('degenerate segment (zero-length) at a point is pickable', () {
      final w = jumper('dot', [pt(25, 25, 1), pt(25, 25, 1)]);
      final result = pickVisibleJumper(const Offset(25, 25), [w], []);
      expect(result, 'dot');
    });

    test('degenerate segment far from query returns null', () {
      final w = jumper('dot', [pt(25, 25, 1), pt(25, 25, 1)]);
      final result = pickVisibleJumper(const Offset(100, 100), [w], []);
      expect(result, isNull);
    });

    // ── Empty lists ──────────────────────────────────────────────────

    test('returns null for empty wire list', () {
      final result = pickVisibleJumper(const Offset(50, 50), [], []);
      expect(result, isNull);
    });

    test('returns null for empty wire list with faces', () {
      final face = opaqueSquare(0, 0, 100, 100, 10);
      final result = pickVisibleJumper(const Offset(50, 50), [], [face]);
      expect(result, isNull);
    });
  });
}
