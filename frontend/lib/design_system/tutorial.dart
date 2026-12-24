import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// What the tutorial may look at to tell whether an action was done.
class TutorialFacts {
  final List parts;
  final int rev, labOpened, humOpened;
  final String tool, probe, workspace;
  final String? area, resultMode, selected, wire;

  /// Only compared by identity: a new analysis is a new object.
  final Object? result;
  final bool pinned;
  final Set<String> boards;

  /// Short names of what is on or done, for steps that need nothing else.
  final Set<String> flags;

  const TutorialFacts({
    this.parts = const [],
    this.rev = 0,
    this.labOpened = 0,
    this.humOpened = 0,
    this.tool = 'Select',
    this.probe = '',
    this.workspace = 'schematic',
    this.area,
    this.resultMode,
    this.selected,
    this.wire,
    this.result,
    this.pinned = false,
    this.boards = const {},
    this.flags = const {},
  });
}

/// One instruction: where to look, what to do and how to know it was done.
class TutorialStep {
  final String id;
  final int chapter;

  /// What to light, the first one on screen wins: the value key of a widget,
  /// or a name the app resolves itself (a pin, a part, a spot on the sheet).
  final List<String> targets;

  /// Replaces [targets] when the right place depends on what was done.
  final List<String> Function(TutorialFacts now)? aim;
  final String Function(AppLocalizations) title, text;

  /// Null for a step that only explains: the user presses Next.
  final bool Function(TutorialFacts now, TutorialFacts start)? done;

  const TutorialStep(
    this.id,
    this.chapter,
    this.title,
    this.text, {
    this.targets = const [],
    this.aim,
    this.done,
  });
}

/// Dims the window around the control in use and says what to do with it.
///
/// Nothing is blocked: the highlight ignores the pointer, so every control
/// keeps working and the user can never get stuck.
class TutorialOverlay extends StatefulWidget {
  final List<TutorialStep> steps;
  final TutorialFacts facts;

  /// Subtree where the targets are looked for.
  final GlobalKey root;
  final VoidCallback onClose;

  /// A chapter picked on the first card, before its first step is shown.
  final ValueChanged<int>? onChapter;

  /// Screen rectangle of a target that is not a widget.
  final Rect? Function(String name)? point;

  /// Left edge of a column the caller leaves free for the card, if any.
  final double? docked;

  /// Width a caller leaves free beside its content for a docked card.
  static const dock = _Beside.width + 2 * _Beside.edge;

  const TutorialOverlay({
    super.key,
    required this.steps,
    required this.facts,
    required this.root,
    required this.onClose,
    this.onChapter,
    this.point,
    this.docked,
  });

  @override
  State<TutorialOverlay> createState() => _TutorialOverlayState();
}

class _TutorialOverlayState extends State<TutorialOverlay> {
  int index = 0;
  late TutorialFacts start = widget.facts;

  /// False when the action was already done on arriving: then nothing moves
  /// by itself, so going back does not bounce forward again.
  bool armed = false;
  bool succeeded = false;
  Rect? hole;
  Offset drag = Offset.zero;
  String? shown;
  Timer? follow, advance;

  TutorialStep get step => widget.steps[index];

  @override
  void initState() {
    super.initState();
    enter(0);
    // Menus, panels and window sizes move the targets without telling us.
    follow = Timer.periodic(const Duration(milliseconds: 200), (_) => locate());
  }

  @override
  void didUpdateWidget(TutorialOverlay old) {
    super.didUpdateWidget(old);
    check();
    WidgetsBinding.instance.addPostFrameCallback((_) => locate());
  }

  @override
  void dispose() {
    follow?.cancel();
    advance?.cancel();
    super.dispose();
  }

  void enter(int next) {
    advance?.cancel();
    advance = null;
    index = next;
    start = widget.facts;
    armed = step.done != null && !step.done!(widget.facts, start);
    succeeded = false;
    drag = Offset.zero;
    shown = null;
    WidgetsBinding.instance.addPostFrameCallback((_) => locate());
  }

  void check() {
    if (!armed || succeeded || !step.done!(widget.facts, start)) return;
    succeeded = true;
    // Long enough to see what the action did before the next instruction.
    advance = Timer(const Duration(milliseconds: 900), () {
      if (mounted && index + 1 < widget.steps.length) {
        setState(() => enter(index + 1));
      }
    });
  }

  Element? find(Element element, Key key) {
    if (element.widget.key == key) return element;
    Element? found;
    element.visitChildren((child) => found ??= find(child, key));
    return found;
  }

  void locate() {
    if (!mounted) return;
    final root = widget.root.currentContext as Element?;
    final own = context.findRenderObject() as RenderBox?;
    if (root == null || own == null || !own.hasSize) return;
    Rect? next;
    for (final name in step.aim?.call(widget.facts) ?? step.targets) {
      var area = widget.point?.call(name);
      if (area == null) {
        final element = find(root, ValueKey(name));
        // Once per target: afterwards the user may scroll away freely.
        if (element != null && shown != name) {
          shown = name;
          unawaited(Scrollable.ensureVisible(element, alignment: .5));
        }
        final box = element?.findRenderObject();
        if (box is! RenderBox || !box.attached || !box.hasSize) continue;
        area = box.localToGlobal(Offset.zero) & box.size;
      }
      final rect = (own.globalToLocal(area.topLeft) & area.size).inflate(5);
      if (rect.isEmpty || !(Offset.zero & own.size).contains(rect.center)) {
        continue;
      }
      next = rect.intersect(Offset.zero & own.size);
      break;
    }
    if (next != hole) setState(() => hole = next);
  }

  void chapter(int number) {
    widget.onChapter?.call(number);
    final first = widget.steps.indexWhere((s) => s.chapter == number);
    if (first >= 0) setState(() => enter(first));
  }

  Widget card() {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final last = index == widget.steps.length - 1;
    final chapters = [
      l.tutChapterBuild,
      l.tutChapterAnalyze,
      l.tutChapterBoard,
      l.tutChapterMore,
      l.tutChapterHum,
    ];
    return Material(
      key: const ValueKey('tutorial-card'),
      elevation: 12,
      color: theme.colorScheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.colorScheme.primary, width: 2),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Dragging the heading moves the card out of the way.
            MouseRegion(
              cursor: SystemMouseCursors.move,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanUpdate: (d) => setState(() => drag += d.delta),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        step.title(l),
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('tutorial-close'),
                      tooltip: l.tutExit,
                      iconSize: 18,
                      onPressed: widget.onClose,
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(step.text(l), style: const TextStyle(height: 1.45)),
            if (index == 0 && widget.onChapter != null) ...[
              const SizedBox(height: 10),
              for (var i = 0; i < chapters.length; i++)
                TextButton(
                  key: ValueKey('tutorial-chapter-${i + 1}'),
                  onPressed: () => chapter(i + 1),
                  child: Text(chapters[i]),
                ),
            ],
            if (step.done != null) ...[
              const SizedBox(height: 10),
              Text(
                succeeded
                    ? l.tutDone
                    : armed
                    ? l.tutWaiting
                    : l.tutAlready,
                key: const ValueKey('tutorial-state'),
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              children: [
                if (index > 0) ...[
                  Text(
                    l.tutProgress(index, widget.steps.length - 1),
                    style: theme.textTheme.labelSmall,
                  ),
                  TextButton(
                    key: const ValueKey('tutorial-back'),
                    onPressed: () => setState(() => enter(index - 1)),
                    child: Text(l.tutBack),
                  ),
                ],
                FilledButton(
                  key: const ValueKey('tutorial-next'),
                  onPressed: last
                      ? widget.onClose
                      : () => setState(() => enter(index + 1)),
                  child: Text(
                    last
                        ? l.tutFinish
                        : armed && !succeeded
                        ? l.tutSkip
                        : l.tutNext,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ring = Theme.of(context).colorScheme.primary;
    return LayoutBuilder(
      builder: (_, box) {
        final size = box.biggest;
        return Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                // Each step starts from the whole window and closes in on
                // the control, so the eye is led there.
                child: TweenAnimationBuilder<Rect?>(
                  key: ValueKey('tutorial-light-${step.id}-${hole == null}'),
                  tween: RectTween(
                    begin: (Offset.zero & size).inflate(40),
                    end: hole ?? (Offset.zero & size).inflate(40),
                  ),
                  duration: const Duration(milliseconds: 750),
                  curve: Curves.easeInOutCubic,
                  builder: (_, rect, _) => CustomPaint(
                    painter: _Spotlight(hole == null ? null : rect, ring),
                  ),
                ),
              ),
            ),
            // Marks the lit control, without taking its clicks.
            if (hole case final at?)
              Positioned.fromRect(
                rect: at,
                child: const IgnorePointer(
                  child: SizedBox(key: ValueKey('tutorial-hole')),
                ),
              ),
            CustomSingleChildLayout(
              delegate: _Beside(hole, drag, docked: widget.docked),
              child: card(),
            ),
          ],
        );
      },
    );
  }
}

/// Puts the card beside the lit control, never on top of it when there is
/// room, and always wholly inside the window.
class _Beside extends SingleChildLayoutDelegate {
  static const width = 370.0, gap = 12.0, edge = 8.0;
  final Rect? hole;
  final Offset drag;
  final double? docked;

  const _Beside(this.hole, this.drag, {this.docked});

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints box) =>
      BoxConstraints.tightFor(
        width: width.clamp(0, box.maxWidth - 2 * edge),
      ).copyWith(maxHeight: box.maxHeight - 2 * edge);

  @override
  Offset getPositionForChild(Size size, Size card) {
    double fit(double x, double room) =>
        x.clamp(edge, room < edge ? edge : room);
    final right = size.width - card.width - edge;
    final bottom = size.height - card.height - edge;
    final at = hole;
    Offset place;
    if (docked case final left?) {
      place = Offset(left + edge, at?.top ?? bottom / 2);
    } else if (at == null) {
      place = Offset(right / 2, bottom / 2);
    } else if (at.bottom + gap <= bottom) {
      place = Offset(at.left, at.bottom + gap);
    } else if (at.top - gap - card.height >= edge) {
      place = Offset(at.left, at.top - gap - card.height);
    } else if (at.right + gap <= right) {
      place = Offset(at.right + gap, at.top);
    } else if (at.left - gap - card.width >= edge) {
      place = Offset(at.left - gap - card.width, at.top);
    } else {
      // A large area such as the sheet: keep to its lower right corner.
      place = Offset(right - edge, bottom - 32);
    }
    place += drag;
    return Offset(fit(place.dx, right), fit(place.dy, bottom));
  }

  @override
  bool shouldRelayout(_Beside old) =>
      old.hole != hole || old.drag != drag || old.docked != docked;
}

class _Spotlight extends CustomPainter {
  final Rect? hole;
  final Color ring;

  const _Spotlight(this.hole, this.ring);

  @override
  void paint(Canvas canvas, Size size) {
    final shade = Paint()..color = const Color(0x5C000000);
    final all = Path()..addRect(Offset.zero & size);
    final at = hole;
    if (at == null) {
      canvas.drawPath(all, shade);
      return;
    }
    final lit = RRect.fromRectAndRadius(at, const Radius.circular(9));
    canvas.drawPath(
      Path.combine(PathOperation.difference, all, Path()..addRRect(lit)),
      shade,
    );
    canvas.drawRRect(
      lit,
      Paint()
        ..color = ring
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_Spotlight old) => old.hole != hole || old.ring != ring;
}
