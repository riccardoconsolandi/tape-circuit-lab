import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'tokens.dart';

/// Spacing of the grid, chosen in the sheet settings.
int gridStep = 20;

/// Grid dots of the sheet, which is dark in both themes.
const sheetDot = Color(0xff324353);

/// Low enough to see a schematic of 500 parts at once.
const minSheetZoom = .08, maxSheetZoom = 5.0;

/// Not the largest axis: depth always stays at 1.
double sheetZoom(Matrix4 view) => view.entry(0, 0);

/// Zooms around [focal], a point of the window, which stays where it is.
Matrix4 zoomedSheet(Matrix4 view, Offset focal, double factor) {
  final now = sheetZoom(view);
  final next = (now * factor).clamp(minSheetZoom, maxSheetZoom);
  final k = next / now;
  return Matrix4.identity()
    ..translateByDouble(focal.dx * (1 - k), focal.dy * (1 - k), 0, 1)
    ..scaleByDouble(k, k, 1, 1)
    ..multiply(view);
}

/// Moves the view, always leaving a strip of the sheet in sight.
Matrix4 movedSheet(Matrix4 view, Offset delta, Size window, Size sheet) {
  final k = sheetZoom(view), at = view.getTranslation();
  double keep(double now, double step, double room, double size) {
    const strip = 80.0;
    final low = math.min(now, strip - size * k);
    final high = math.max(now, room - strip);
    return (now + step).clamp(low, high);
  }

  return view.clone()..setTranslationRaw(
    keep(at.x, delta.dx, window.width, sheet.width),
    keep(at.y, delta.dy, window.height, sheet.height),
    0,
  );
}

/// The window on the schematic. The wheel and a pinch zoom at the pointer, two
/// fingers scroll, and the right or middle button drags the sheet. The left
/// button is left to the drawing. A right click without a drag calls [onDone].
class SheetView extends StatefulWidget {
  const SheetView({
    super.key,
    required this.view,
    required this.sheet,
    required this.sheetKey,
    required this.onFit,
    required this.onSelectAll,
    required this.onDone,
    required this.child,
    required this.onDown,
    required this.onMove,
    required this.onUp,
    required this.onCancel,
    required this.pointer,
    this.cursor = MouseCursor.defer,
    this.tools = true,
  });
  final TransformationController view;
  final Size sheet;

  /// The key of the sheet inside [child].
  final GlobalKey sheetKey;
  final VoidCallback onFit, onSelectAll, onDone;

  /// The left button, with the point of the sheet under the pointer. The whole
  /// window answers, also beyond the edges of the sheet.
  final void Function(PointerDownEvent e, Offset at) onDown;
  final void Function(PointerMoveEvent e, Offset at) onMove;
  final VoidCallback onUp, onCancel;

  /// Point of the sheet under the pointer, null when it is elsewhere.
  final ValueNotifier<Offset?> pointer;
  final MouseCursor cursor;
  final bool tools;
  final Widget child;
  @override
  State<SheetView> createState() => _SheetViewState();
}

class _SheetViewState extends State<SheetView> {
  Offset? pressed;
  bool moved = false;
  double pinch = 1;

  Size get window => context.size ?? Size.zero;
  void zoom(Offset focal, double factor) =>
      widget.view.value = zoomedSheet(widget.view.value, focal, factor);

  /// Where a point of the screen is on the sheet as drawn now. The view may
  /// already hold the transform of the next frame.
  Offset point(Offset global) =>
      (widget.sheetKey.currentContext!.findRenderObject()! as RenderBox)
          .globalToLocal(global);
  void move(Offset delta) => widget.view.value = movedSheet(
    widget.view.value,
    delta,
    window,
    widget.sheet,
  );

  static double wheel(double dy) =>
      math.exp(-dy / 400).clamp(.8, 1.25).toDouble();

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: Listener(
          onPointerSignal: (e) {
            if (e is PointerScrollEvent) {
              GestureBinding.instance.pointerSignalResolver.register(e, (_) {
                if (e.kind == PointerDeviceKind.trackpad) {
                  move(-e.scrollDelta);
                } else {
                  zoom(e.localPosition, wheel(e.scrollDelta.dy));
                }
              });
            } else if (e is PointerScaleEvent) {
              GestureBinding.instance.pointerSignalResolver.register(
                e,
                (_) => zoom(e.localPosition, e.scale),
              );
            }
          },
          onPointerPanZoomStart: (_) => pinch = 1,
          onPointerPanZoomUpdate: (e) {
            if (HardwareKeyboard.instance.isMetaPressed) {
              zoom(e.localPosition, wheel(-e.localPanDelta.dy));
              return;
            }
            if (e.scale != pinch) zoom(e.localPosition, e.scale / pinch);
            pinch = e.scale;
            move(e.localPanDelta);
          },
          onPointerDown: (e) {
            if (e.buttons & (kSecondaryButton | kMiddleMouseButton) == 0) {
              widget.onDown(e, point(e.position));
              return;
            }
            pressed = e.localPosition;
            moved = false;
          },
          onPointerMove: (e) {
            if (pressed == null) {
              widget.onMove(e, point(e.position));
              return;
            }
            if (!moved && (e.localPosition - pressed!).distance < 5) return;
            moved = true;
            move(e.localDelta);
          },
          onPointerUp: (_) {
            if (pressed == null) {
              widget.onUp();
            } else if (!moved) {
              widget.onDone();
            }
            pressed = null;
          },
          onPointerCancel: (_) {
            if (pressed == null) widget.onCancel();
            pressed = null;
          },
          child: MouseRegion(
            cursor: widget.cursor,
            onHover: (e) => widget.pointer.value = point(e.position),
            onExit: (_) => widget.pointer.value = null,
            child: CustomPaint(
              painter: _Dots(widget.view),
              // Clips and places the sheet; gestures are handled above.
              child: InteractiveViewer(
                transformationController: widget.view,
                constrained: false,
                panEnabled: false,
                scaleEnabled: false,
                minScale: minSheetZoom,
                maxScale: maxSheetZoom,
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
      if (widget.tools)
        Positioned(right: TapeSpace.sm, bottom: TapeSpace.sm, child: bar()),
    ],
  );

  Widget bar() {
    final l = AppLocalizations.of(context), t = TapeTokens.of(context);
    Widget tool(IconData icon, String tip, VoidCallback action) => IconButton(
      icon: Icon(icon, size: 18),
      tooltip: tip,
      visualDensity: VisualDensity.compact,
      onPressed: action,
    );
    void step(double factor) => zoom(window.center(Offset.zero), factor);
    return DecoratedBox(
      key: const ValueKey('sheet-tools'),
      decoration: BoxDecoration(
        color: t.surface,
        border: Border.all(color: t.border),
        borderRadius: BorderRadius.circular(TapeRadius.control),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          tool(Icons.select_all, l.sheetSelectAll, widget.onSelectAll),
          tool(Icons.remove, l.sheetZoomOut, () => step(1 / 1.25)),
          SizedBox(
            width: 44,
            child: ValueListenableBuilder(
              valueListenable: widget.view,
              builder: (_, view, _) => Text(
                '${(sheetZoom(view) * 100).round()}%',
                textAlign: TextAlign.center,
                style: t.description,
              ),
            ),
          ),
          tool(Icons.add, l.sheetZoomIn, () => step(1.25)),
          tool(Icons.fit_screen_outlined, l.sheetFit, widget.onFit),
        ],
      ),
    );
  }
}

/// The grid beyond the edges of the sheet, so that the drawing has no border.
class _Dots extends CustomPainter {
  _Dots(this.view) : super(repaint: view);
  final int step = gridStep;
  final TransformationController view;

  @override
  void paint(Canvas c, Size size) {
    final k = sheetZoom(view.value);
    if (k * step < 6) return;
    final from = view.toScene(Offset.zero);
    final to = view.toScene(size.bottomRight(Offset.zero));
    c.clipRect(Offset.zero & size);
    final pen = Paint()..color = sheetDot;
    for (var x = (from.dx / step).floor() * 1.0 * step; x <= to.dx; x += step) {
      for (
        var y = (from.dy / step).floor() * 1.0 * step;
        y <= to.dy;
        y += step
      ) {
        c.drawCircle(
          MatrixUtils.transformPoint(view.value, Offset(x, y)),
          k,
          pen,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Dots old) => old.view != view || old.step != step;
}
