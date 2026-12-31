import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../design_system/themes.dart';
import 'probe_board.dart';
import 'probe_panel.dart';

/// Floating probe panels over the schematic, each tied to its terminal by a
/// dashed leader. Moving, resizing, zooming and panning are purely visual.
class ProbeLayer extends StatelessWidget {
  const ProbeLayer({
    super.key,
    required this.board,
    required this.view,
    required this.anchor,
    this.title,
    this.onPick,
    this.picking,
    required this.child,
  });

  /// Asks for the reference of a probe to be clicked on the schematic.
  final void Function(int id)? onPick;
  final int? picking;

  final ProbeBoard board;
  final TransformationController view;

  /// Scene position of a probed terminal, or null when it no longer exists.
  final Offset? Function(String component, String terminal) anchor;

  /// Name shown for a probe; its raw terminal key when absent.
  final String Function(ProbeEntry entry)? title;
  final Widget child;

  /// Panels stay inside the canvas when it shrinks; the chosen place is kept.
  static Offset _inside(ProbeEntry e, Size area) => Offset(
    e.position.dx.clamp(0, math.max(0, area.width - e.size.width)).toDouble(),
    e.position.dy.clamp(0, math.max(0, area.height - e.size.height)).toDouble(),
  );

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (_, box) => _layers(box.biggest));

  Widget _layers(Size area) => Stack(
    children: [
      Positioned.fill(child: child),
      Positioned.fill(
        child: IgnorePointer(
          child: ListenableBuilder(
            listenable: Listenable.merge([board, view]),
            builder: (_, _) => CustomPaint(
              painter: _Leaders([
                for (final entry in board.entries)
                  if (anchor(entry.component, entry.terminal) case final point?)
                    (
                      MatrixUtils.transformPoint(view.value, point),
                      _inside(entry, area) + const Offset(0, 14),
                    ),
              ]),
            ),
          ),
        ),
      ),
      Positioned.fill(
        child: ListenableBuilder(
          listenable: board,
          builder: (_, _) => Stack(
            children: [
              for (final entry in board.entries)
                Positioned(
                  key: ValueKey(entry.id),
                  left: _inside(entry, area).dx,
                  top: _inside(entry, area).dy,
                  child: ProbePanel(
                    title: title?.call(entry) ?? entry.title,
                    status: entry.status,
                    result: entry.result,
                    error: entry.error,
                    size: entry.size,
                    timeView: entry.timeView,
                    onToggleView: () => board.toggleView(entry.id),
                    nodes: board.nodes,
                    reference: entry.reference,
                    source: board.sourceFor(entry)?['a'] as String?,
                    onReference: (node) => board.setReference(entry.id, node),
                    onPick: onPick == null ? null : () => onPick!(entry.id),
                    picking: picking == entry.id,
                    onClose: () => board.close(entry.id),
                    onMove: (delta) => board.move(
                      entry.id,
                      _inside(entry, area) - entry.position + delta,
                    ),
                    onResize: (delta) => board.resize(entry.id, delta),
                  ),
                ),
            ],
          ),
        ),
      ),
    ],
  );
}

class _Leaders extends CustomPainter {
  _Leaders(this.lines);
  final List<(Offset, Offset)> lines;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final paint = Paint()
      ..color = TapeTheme.accent
      ..strokeWidth = 1;
    for (final (from, to) in lines) {
      final length = (to - from).distance;
      canvas.drawCircle(from, 3, paint);
      if (length == 0) continue;
      final unit = (to - from) / length;
      for (var at = 0.0; at < length; at += 9) {
        final end = at + 5 < length ? at + 5 : length;
        canvas.drawLine(from + unit * at, from + unit * end, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Leaders old) => true;
}
