import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import 'tokens.dart';

/// Explains a technical term where it is used.
class TapeTooltip extends StatelessWidget {
  final String message;
  const TapeTooltip(this.message, {super.key});

  @override
  Widget build(BuildContext context) => Tooltip(
    message: message,
    waitDuration: Duration.zero,
    child: Icon(
      Icons.info_outline,
      size: 14,
      color: TapeTokens.of(context).faint,
    ),
  );
}

/// The name sits to the left of its control, one row for each value. A narrow
/// column, or a control that needs the whole width, puts the name above.
class TapeLabeled extends StatelessWidget {
  final String label;
  final String? tooltip;
  final Widget child;
  final bool stacked;

  /// The narrowest width that holds the name and this control side by side.
  final double inlineAt;
  const TapeLabeled({
    required this.label,
    required this.child,
    this.tooltip,
    this.stacked = false,
    this.inlineAt = inline,
    super.key,
  });

  /// The narrowest width that holds a name and a control side by side.
  static const inline = 260.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final name = Row(
        children: [
          Flexible(child: Text(label, style: TapeTokens.of(context).label)),
          if (tooltip != null) ...[
            const SizedBox(width: TapeSpace.xs),
            TapeTooltip(tooltip!),
          ],
        ],
      );
      if (stacked || box.maxWidth < inlineAt || !box.hasBoundedWidth) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            name,
            const SizedBox(height: TapeSpace.xs),
            child,
          ],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: (box.maxWidth * .42).clamp(104.0, 200.0),
            // Level with the text of the control, also under a tall one.
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: TapeSize.control),
              child: Align(
                alignment: Alignment.centerLeft,
                heightFactor: 1,
                child: name,
              ),
            ),
          ),
          const SizedBox(width: TapeSpace.sm),
          Expanded(child: child),
        ],
      );
    },
  );
}

/// One row of an editable value. It keeps its text while other fields change.
class TapeNumericField extends StatefulWidget {
  final String label, value;
  final String? unit, tooltip, error, hint, helper;
  final bool enabled, autofocus, numeric;
  final int maxLines;
  final Key? fieldKey;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSubmitted;
  const TapeNumericField({
    required this.label,
    this.value = '',
    this.unit,
    this.tooltip,
    this.error,
    this.hint,
    this.helper,
    this.enabled = true,
    this.autofocus = false,
    this.numeric = true,
    this.maxLines = 1,
    this.fieldKey,
    this.controller,
    this.onChanged,
    this.onSubmitted,
    super.key,
  });

  @override
  State<TapeNumericField> createState() => _TapeNumericFieldState();
}

class _TapeNumericFieldState extends State<TapeNumericField> {
  late final own = widget.controller == null
      ? TextEditingController(text: widget.value)
      : null;

  @override
  void didUpdateWidget(TapeNumericField old) {
    super.didUpdateWidget(old);
    if (own != null && widget.value != old.value && widget.value != own!.text) {
      own!.text = widget.value;
    }
  }

  @override
  void dispose() {
    own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = TapeTokens.of(context);
    return TapeLabeled(
      label: widget.label,
      tooltip: widget.tooltip,
      stacked: widget.maxLines > 1,
      child: Semantics(
        label: [
          widget.label,
          if (widget.unit?.isNotEmpty ?? false) widget.unit!,
        ].join(', '),
        child: TextField(
          key: widget.fieldKey,
          controller: widget.controller ?? own,
          enabled: widget.enabled,
          autofocus: widget.autofocus,
          minLines: 1,
          maxLines: widget.maxLines,
          onChanged: widget.onChanged,
          onSubmitted: (_) => widget.onSubmitted?.call(),
          textAlign: widget.numeric ? TextAlign.end : TextAlign.start,
          style: widget.numeric ? t.value : t.control,
          decoration: InputDecoration(
            hintText: widget.hint,
            errorText: widget.error,
            helperText: widget.helper,
            helperStyle: t.description,
            constraints:
                widget.error == null &&
                    widget.helper == null &&
                    widget.maxLines == 1
                ? const BoxConstraints(minHeight: TapeSize.control)
                : null,
            suffixIconConstraints: const BoxConstraints(
              minHeight: TapeSize.control - 2,
              maxHeight: TapeSize.control - 2,
            ),
            contentPadding: widget.unit?.isNotEmpty ?? false
                ? const EdgeInsets.fromLTRB(TapeSpace.md, 8.5, 0, 8.5)
                : null,
            suffixIcon: widget.unit?.isNotEmpty ?? false
                ? ExcludeSemantics(child: TapeUnit(widget.unit!))
                : null,
          ),
        ),
      ),
    );
  }
}

/// The unit belongs to the control. Its slot has a fixed minimum width, so
/// numbers in a column end at the same place.
class TapeUnit extends StatelessWidget {
  final String unit;
  const TapeUnit(this.unit, {super.key});

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minWidth: 40),
    child: Padding(
      padding: const EdgeInsets.only(left: 6, right: TapeSpace.md),
      child: Center(
        widthFactor: 1,
        child: Align(
          alignment: Alignment.centerLeft,
          widthFactor: 1,
          child: Text(
            unit,
            style: TapeTokens.of(
              context,
            ).label.copyWith(color: TapeTokens.of(context).faint),
          ),
        ),
      ),
    ),
  );
}

class TapeSelect<T> extends StatefulWidget {
  final String label;
  final String? tooltip, error;
  final T? value;
  final List<(T, String)> items;
  final ValueChanged<T?>? onChanged;
  final Key? fieldKey;
  const TapeSelect({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.tooltip,
    this.error,
    this.fieldKey,
    super.key,
  });

  @override
  State<TapeSelect<T>> createState() => _TapeSelectState<T>();
}

class _TapeSelectState<T> extends State<TapeSelect<T>> {
  bool focused = false;

  @override
  Widget build(BuildContext context) {
    final t = TapeTokens.of(context);
    return TapeLabeled(
      label: widget.label,
      tooltip: widget.tooltip,
      // A long choice needs the width to be read whole.
      inlineAt: widget.items.any((i) => i.$2.length > 20)
          ? 400
          : TapeLabeled.inline,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (v) => setState(() => focused = v),
        child: InputDecorator(
          isFocused: focused,
          isEmpty: false,
          decoration: InputDecoration(
            enabled: widget.onChanged != null,
            errorText: widget.error,
            constraints: widget.error == null
                ? const BoxConstraints(minHeight: TapeSize.control)
                : null,
            contentPadding: const EdgeInsets.fromLTRB(
              TapeSpace.md,
              6,
              TapeSpace.sm,
              6,
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              key: widget.fieldKey,
              value: widget.value,
              isDense: true,
              isExpanded: true,
              focusColor: Colors.transparent,
              dropdownColor: t.surface,
              borderRadius: BorderRadius.circular(TapeRadius.control),
              icon: Icon(Icons.unfold_more, size: 16, color: t.faint),
              style: t.control,
              items: [
                for (final (value, name) in widget.items)
                  DropdownMenuItem(
                    value: value,
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: widget.onChanged,
            ),
          ),
        ),
      ),
    );
  }
}

/// A rectangular surface that shows hover, press, focus and selection.
class TapePressable extends StatefulWidget {
  final VoidCallback? onPressed;
  final bool selected, exclusive;
  final String? semanticLabel;
  final EdgeInsetsGeometry padding;
  final double radius;

  /// Off when idle: only the state colours are drawn.
  final bool outlined;
  final Widget Function(BuildContext context, Color foreground) builder;
  const TapePressable({
    required this.onPressed,
    required this.builder,
    this.selected = false,
    this.exclusive = false,
    this.semanticLabel,
    this.padding = const EdgeInsets.all(TapeSpace.md),
    this.radius = TapeRadius.control,
    this.outlined = true,
    super.key,
  });

  @override
  State<TapePressable> createState() => _TapePressableState();
}

class _TapePressableState extends State<TapePressable> {
  bool hovered = false, focused = false, pressed = false;

  @override
  Widget build(BuildContext context) {
    final t = TapeTokens.of(context);
    final on = widget.onPressed != null;
    final idle = widget.selected ? t.selected : Colors.transparent;
    final content = !on
        ? t.faint.withValues(alpha: .6)
        : widget.selected
        ? t.accent
        : t.text;
    return Semantics(
      button: !widget.exclusive,
      selected: widget.selected,
      inMutuallyExclusiveGroup: widget.exclusive ? true : null,
      enabled: on,
      label: widget.semanticLabel,
      child: FocusableActionDetector(
        enabled: on,
        mouseCursor: on ? SystemMouseCursors.click : MouseCursor.defer,
        onShowHoverHighlight: (v) => setState(() => hovered = v),
        onShowFocusHighlight: (v) => setState(() => focused = v),
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) => widget.onPressed?.call(),
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onPressed,
          onTapDown: on ? (_) => setState(() => pressed = true) : null,
          onTapUp: on ? (_) => setState(() => pressed = false) : null,
          onTapCancel: on ? () => setState(() => pressed = false) : null,
          child: AnimatedContainer(
            duration: tapeMotion(context),
            padding: widget.padding,
            decoration: BoxDecoration(
              color: pressed && on
                  ? t.accent.withValues(alpha: .16)
                  : hovered && on && !widget.selected
                  ? t.hover
                  : idle,
              borderRadius: BorderRadius.circular(widget.radius),
              border: Border.all(
                color: focused || widget.selected
                    ? t.accent.withValues(alpha: focused ? 1 : .7)
                    : widget.outlined
                    ? t.border
                    : Colors.transparent,
              ),
              boxShadow: focused
                  ? [
                      BoxShadow(
                        color: t.accent.withValues(alpha: .35),
                        spreadRadius: 2,
                      ),
                    ]
                  : null,
            ),
            child: widget.builder(context, content),
          ),
        ),
      ),
    );
  }
}

/// A few alternatives side by side, inside one control.
class TapeSegmentedControl<T> extends StatelessWidget {
  final String label;
  final String? tooltip;
  final T value;
  final List<(T, String)> items;
  final ValueChanged<T>? onChanged;
  const TapeSegmentedControl({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.tooltip,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final t = TapeTokens.of(context);
    return TapeLabeled(
      label: label,
      tooltip: tooltip,
      // Segments share the width: each word must stay whole.
      inlineAt: 160.0 + 90 * items.length,
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: t.field,
          borderRadius: BorderRadius.circular(TapeRadius.control),
          border: Border.all(color: t.border),
        ),
        child: Row(
          children: [
            for (final (id, name) in items)
              Expanded(
                child: TapePressable(
                  exclusive: true,
                  outlined: false,
                  selected: id == value,
                  radius: TapeSpace.xs,
                  padding: const EdgeInsets.symmetric(
                    horizontal: TapeSpace.sm,
                    vertical: 6,
                  ),
                  onPressed: onChanged == null ? null : () => onChanged!(id),
                  builder: (_, color) => Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: t.control.copyWith(color: color),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One selectable analysis: icon, name and what it measures.
class TapeAnalysisCard extends StatelessWidget {
  final IconData icon;
  final String name, description;
  final bool selected;
  final VoidCallback? onPressed;
  const TapeAnalysisCard({
    required this.icon,
    required this.name,
    required this.description,
    required this.selected,
    required this.onPressed,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final t = TapeTokens.of(context);
    return TapePressable(
      exclusive: true,
      selected: selected,
      onPressed: onPressed,
      builder: (_, color) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: TapeSpace.sm + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: t.control.copyWith(
                    color: color,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(description, style: t.description),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A button that performs an action, with room for what it produces.
class TapeActionRow extends StatelessWidget {
  final IconData icon;
  final String name;
  final String? description, tag;
  final VoidCallback? onPressed;
  const TapeActionRow({
    required this.icon,
    required this.name,
    required this.onPressed,
    this.description,
    this.tag,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final t = TapeTokens.of(context);
    return TapePressable(
      onPressed: onPressed,
      builder: (_, color) => Row(
        children: [
          Icon(icon, size: 18, color: onPressed == null ? color : t.secondary),
          const SizedBox(width: TapeSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: t.control.copyWith(
                    color: color,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (description != null)
                  Text(description!, style: t.description),
              ],
            ),
          ),
          if (tag != null) ...[
            const SizedBox(width: TapeSpace.sm),
            Text(tag!, style: t.label),
          ],
        ],
      ),
    );
  }
}

/// A yes/no setting. The whole row can be clicked.
class TapeToggle extends StatelessWidget {
  final String label;
  final String? description, tooltip;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final Key? switchKey;
  const TapeToggle({
    required this.label,
    required this.value,
    required this.onChanged,
    this.description,
    this.tooltip,
    this.switchKey,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final t = TapeTokens.of(context);
    final on = onChanged != null;
    return MergeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: on ? () => onChanged!(!value) : null,
        child: Row(
          children: [
            SizedBox.square(
              dimension: TapeSpace.xl,
              child: Checkbox(
                key: switchKey,
                value: value,
                onChanged: on ? (v) => onChanged!(v!) : null,
              ),
            ),
            const SizedBox(width: TapeSpace.sm),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: t.control.copyWith(color: on ? t.text : t.faint),
                  ),
                  if (description != null)
                    Text(description!, style: t.description),
                ],
              ),
            ),
            if (tooltip != null) ...[
              const SizedBox(width: TapeSpace.xs),
              TapeTooltip(tooltip!),
            ],
          ],
        ),
      ),
    );
  }
}

/// Opens the settings of real conditions, on the line of their switch.
class RealSettingsButton extends StatelessWidget {
  final VoidCallback? onPressed;
  const RealSettingsButton({required this.onPressed, super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: AppLocalizations.of(context).realSettings,
    visualDensity: VisualDensity.compact,
    icon: const Icon(Icons.tune, size: 18),
    onPressed: onPressed,
  );
}

const _buttonSize = WidgetStatePropertyAll(Size(72, TapeSize.control));
const _buttonPadding = WidgetStatePropertyAll<EdgeInsetsGeometry>(
  EdgeInsets.symmetric(horizontal: 14),
);
const _buttonStyle = ButtonStyle(
  minimumSize: _buttonSize,
  padding: _buttonPadding,
  visualDensity: VisualDensity.standard,
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
);

Widget _buttonChild(String label, IconData? icon) => icon == null
    ? Text(label)
    : Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: TapeSize.icon),
          const SizedBox(width: TapeSpace.sm),
          Flexible(child: Text(label)),
        ],
      );

/// The single main action of a window.
class TapePrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool danger, autofocus;
  const TapePrimaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.danger = false,
    this.autofocus = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) => FilledButton(
    autofocus: autofocus,
    onPressed: onPressed,
    style: danger
        ? _buttonStyle.copyWith(
            backgroundColor: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.disabled)
                  ? null
                  : TapeTokens.of(context).error,
            ),
            foregroundColor: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.disabled)
                  ? null
                  : TapeTokens.of(context).onAccent,
            ),
          )
        : _buttonStyle,
    child: _buttonChild(label, icon),
  );
}

class TapeSecondaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  const TapeSecondaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    super.key,
  });

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: _buttonStyle,
    child: _buttonChild(label, icon),
  );
}

/// A secondary button that opens a short list.
class TapeMenuButton<T> extends StatelessWidget {
  final String label;
  final List<(T, String)> items;
  final ValueChanged<T>? onSelected;
  const TapeMenuButton({
    required this.label,
    required this.items,
    required this.onSelected,
    super.key,
  });

  Future<void> open(BuildContext context) async {
    final box = context.findRenderObject()! as RenderBox;
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final at = box.localToGlobal(Offset.zero, ancestor: overlay) & box.size;
    final chosen = await showMenu<T>(
      context: context,
      position: RelativeRect.fromRect(at, Offset.zero & overlay.size),
      items: [
        for (final (value, name) in items)
          PopupMenuItem(height: 30, value: value, child: Text(name)),
      ],
    );
    if (chosen != null) onSelected?.call(chosen);
  }

  @override
  Widget build(BuildContext context) => Builder(
    builder: (context) => OutlinedButton(
      onPressed: onSelected == null ? null : () => open(context),
      style: _buttonStyle,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          const SizedBox(width: TapeSpace.xs),
          const Icon(Icons.expand_more, size: TapeSize.icon),
        ],
      ),
    ),
  );
}

/// A message that belongs to the content rather than to the last operation.
class TapeNote extends StatelessWidget {
  final String text;
  final TapeTone tone;
  final String? toneLabel;
  final Widget? child;
  final TextStyle? style;
  const TapeNote(
    this.text, {
    this.tone = TapeTone.neutral,
    this.toneLabel,
    this.child,
    this.style,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final t = TapeTokens.of(context);
    final (icon, color) = switch (tone) {
      TapeTone.success => (Icons.check_circle_outline, t.accent),
      TapeTone.warning => (Icons.warning_amber_rounded, t.warning),
      TapeTone.error => (Icons.error_outline, t.error),
      _ => (Icons.info_outline, t.faint),
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(
            icon,
            size: TapeSize.icon,
            color: color,
            semanticLabel: toneLabel,
          ),
        ),
        const SizedBox(width: TapeSpace.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(text, style: style ?? t.control),
              ?child,
            ],
          ),
        ),
      ],
    );
  }
}

/// A label and its value, aligned in a column of figures.
class TapeFigure extends StatelessWidget {
  final String label, value;
  final bool strong;
  const TapeFigure(this.label, this.value, {this.strong = false, super.key});

  @override
  Widget build(BuildContext context) {
    final t = TapeTokens.of(context);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(child: Text(label, style: t.description)),
            const SizedBox(width: TapeSpace.md),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 170),
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: t.value.copyWith(
                  fontSize: strong ? 13 : 12,
                  fontWeight: strong ? FontWeight.w600 : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Rows of one section, close together. Lines are left to whole sections.
class TapeRows extends StatelessWidget {
  final List<Widget> children;
  const TapeRows({required this.children, super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final (i, child) in children.indexed) ...[
        // Figures bring their own space and read as one table.
        if (i > 0 && !(child is TapeFigure && children[i - 1] is TapeFigure))
          const SizedBox(height: TapeSpace.md),
        child,
      ],
    ],
  );
}

/// Replaces a part of the window that failed to draw, so the rest stays usable.
class DrawFailure extends StatelessWidget {
  final FlutterErrorDetails details;
  const DrawFailure(this.details, {super.key});

  @override
  Widget build(BuildContext context) {
    final l = Localizations.of<AppLocalizations>(context, AppLocalizations);
    return ColoredBox(
      color: const Color(0xFF191F27),
      child: Padding(
        padding: const EdgeInsets.all(TapeSpace.md),
        child: Text(
          l?.drawFailed ?? 'This part of the window could not be drawn.',
          textDirection: TextDirection.ltr,
          style: const TextStyle(color: Color(0xFFE5B86A), fontSize: 12),
        ),
      ),
    );
  }
}

enum TapeTone { neutral, busy, success, warning, error }

/// State of the operation: never a made-up percentage.
class TapeStatusIndicator extends StatelessWidget {
  final TapeTone tone;
  final String text;
  const TapeStatusIndicator(
    this.text, {
    this.tone = TapeTone.neutral,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final t = TapeTokens.of(context);
    final (icon, color) = switch (tone) {
      TapeTone.success => (Icons.check_circle_outline, t.accent),
      TapeTone.warning => (Icons.warning_amber_rounded, t.warning),
      TapeTone.error => (Icons.error_outline, t.error),
      _ => (null, t.faint),
    };
    return Semantics(
      liveRegion: true,
      container: true,
      child: Row(
        children: [
          if (tone == TapeTone.busy) ...[
            const SizedBox.square(
              dimension: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: TapeSpace.sm),
          ] else if (icon != null) ...[
            Icon(icon, size: TapeSize.icon, color: color),
            const SizedBox(width: TapeSpace.sm),
          ],
          Expanded(
            child: Text(
              text,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: t.description.copyWith(
                color: tone == TapeTone.neutral ? t.faint : t.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
