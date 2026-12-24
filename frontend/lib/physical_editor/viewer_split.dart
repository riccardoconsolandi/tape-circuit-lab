import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import '../design_system/panel_layout.dart';
import '../design_system/tokens.dart';

/// The board with its 3D view beside it, or below it in a narrow area, and a
/// border between the two that can be dragged. A double click restores the
/// default size.
class ViewerSplit extends StatefulWidget {
  const ViewerSplit({
    super.key,
    required this.board,
    required this.viewer,
    required this.share,
    required this.onShare,
  });

  final Widget board, viewer;

  /// Part of the area given to the 3D view, 0 to 1.
  final double share;

  /// Called once, when a drag ends or the default is restored.
  final ValueChanged<double> onShare;

  static const handle = 10.0;

  @override
  State<ViewerSplit> createState() => _ViewerSplitState();
}

class _ViewerSplitState extends State<ViewerSplit> {
  late double share = widget.share;

  /// Size asked by the pointer, which may be past the limits.
  double? asked;
  bool over = false;

  @override
  void didUpdateWidget(ViewerSplit old) {
    super.didUpdateWidget(old);
    if (old.share != widget.share) share = widget.share;
  }

  void restore() {
    setState(() => share = defaultLayout.viewerShare);
    widget.onShare(share);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final beside = box.maxWidth >= 700;
      final room = math.max(
        1.0,
        (beside ? box.maxWidth : box.maxHeight) - ViewerSplit.handle,
      );
      // Neither view may disappear; a very low area is simply halved.
      final least = math.min(beside ? 240.0 : 100.0, room / 2);
      double fit(double size) => size.clamp(least, room - least);
      final size = fit(room * share);

      void start(DragStartDetails _) => setState(() => asked = size);
      void move(DragUpdateDetails event) => setState(() {
        asked = (asked ?? size) - (event.primaryDelta ?? 0);
        share = (fit(asked!) / room).clamp(
          PanelLayout.minViewerShare,
          PanelLayout.maxViewerShare,
        );
      });
      void stop() {
        if (asked == null) return;
        setState(() => asked = null);
        widget.onShare(share);
      }

      final tokens = TapeTokens.of(context);
      final active = over || asked != null;
      return Flex(
        direction: beside ? Axis.horizontal : Axis.vertical,
        // The border has no content: without this it would have no length.
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: widget.board),
          MouseRegion(
            cursor: beside
                ? SystemMouseCursors.resizeColumn
                : SystemMouseCursors.resizeRow,
            onEnter: (_) => setState(() => over = true),
            onExit: (_) => setState(() => over = false),
            child: GestureDetector(
              key: const ValueKey('viewer-border'),
              behavior: HitTestBehavior.opaque,
              dragStartBehavior: DragStartBehavior.down,
              onDoubleTap: restore,
              onHorizontalDragStart: beside ? start : null,
              onHorizontalDragUpdate: beside ? move : null,
              onHorizontalDragEnd: beside ? (_) => stop() : null,
              onHorizontalDragCancel: beside ? stop : null,
              onVerticalDragStart: beside ? null : start,
              onVerticalDragUpdate: beside ? null : move,
              onVerticalDragEnd: beside ? null : (_) => stop(),
              onVerticalDragCancel: beside ? null : stop,
              child: Container(
                width: beside ? ViewerSplit.handle : null,
                height: beside ? null : ViewerSplit.handle,
                color: active ? tokens.accent : tokens.border,
                alignment: Alignment.center,
                child: Container(
                  width: beside ? 3 : 36,
                  height: beside ? 36 : 3,
                  decoration: BoxDecoration(
                    color: active ? tokens.surface : tokens.secondary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: beside ? size : null,
            height: beside ? null : size,
            child: widget.viewer,
          ),
        ],
      );
    },
  );
}
