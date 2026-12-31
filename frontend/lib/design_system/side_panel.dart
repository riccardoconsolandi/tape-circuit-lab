import 'package:material_ui/material_ui.dart';
import 'controls.dart';
import 'tokens.dart';

/// One subject of the side column. Its title is the largest text after the
/// name of the selected part, and a line separates it from the next one.
class SideSection extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final bool first;
  const SideSection({
    required this.title,
    required this.children,
    this.first = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final t = TapeTokens.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(
        TapeSpace.lg,
        TapeSpace.md,
        TapeSpace.lg,
        TapeSpace.lg,
      ),
      decoration: first
          ? null
          : BoxDecoration(
              border: Border(top: BorderSide(color: t.border)),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text(title, style: t.panelTitle)),
          const SizedBox(height: TapeSpace.md),
          ...children,
        ],
      ),
    );
  }
}

/// Controls of one kind under a small caption.
class SideGroup extends StatelessWidget {
  final String caption;
  final Widget child;
  final bool prominent;
  const SideGroup({
    required this.caption,
    required this.child,
    this.prominent = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: TapeSpace.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: prominent,
          child: Text(
            caption,
            style: prominent
                ? TapeTokens.of(context).panelTitle
                : TapeTokens.of(context).caption,
          ),
        ),
        const SizedBox(height: TapeSpace.sm),
        child,
      ],
    ),
  );
}

/// A surface for related content in the side column.
class SideCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const SideCard({
    required this.child,
    this.padding = const EdgeInsets.all(TapeSpace.sm),
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final t = TapeTokens.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: t.surface,
        border: Border.all(color: t.border),
        borderRadius: BorderRadius.circular(TapeRadius.section),
      ),
      child: child,
    );
  }
}

/// Buttons side by side, wrapping where the column is narrow.
class SideActions extends StatelessWidget {
  final List<Widget> children;
  const SideActions({required this.children, super.key});

  @override
  Widget build(BuildContext context) =>
      Wrap(spacing: TapeSpace.sm, runSpacing: TapeSpace.sm, children: children);
}

/// The compact button of the side column and of the status bar.
class SideButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  /// [strong] starts something, [danger] removes something.
  final bool strong, danger;
  const SideButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.strong = false,
    this.danger = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final t = TapeTokens.of(context);
    final on = onPressed != null;
    final color = !on
        ? t.faint.withValues(alpha: .6)
        : strong
        ? t.accent
        : danger
        ? t.error
        : t.text;
    return OutlinedButton(
      onPressed: onPressed,
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(0, TapeSize.compact)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 8),
        ),
        visualDensity: VisualDensity.standard,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        backgroundColor: WidgetStatePropertyAll(
          !on
              ? Colors.transparent
              : strong
              ? t.selected
              : t.hover,
        ),
        foregroundColor: WidgetStatePropertyAll(color),
        side: WidgetStateProperty.resolveWith(
          (s) => BorderSide(
            color: s.contains(WidgetState.focused)
                ? t.accent
                : on && strong
                ? t.accent.withValues(alpha: .7)
                : t.border,
          ),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 14), const SizedBox(width: 6)],
          Flexible(child: Text(label)),
        ],
      ),
    );
  }
}

/// One analysis, as a square with its short name.
class AnalysisTile extends StatelessWidget {
  final String name;
  final VoidCallback? onPressed;
  const AnalysisTile({required this.name, required this.onPressed, super.key});

  @override
  Widget build(BuildContext context) {
    final t = TapeTokens.of(context);
    return TapePressable(
      onPressed: onPressed,
      selected: onPressed != null,
      padding: const EdgeInsets.all(TapeSpace.xs),
      builder: (_, color) => Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(name, style: t.panelTitle.copyWith(color: color)),
        ),
      ),
    );
  }
}

/// Equal squares, four to a row.
class AnalysisGrid extends StatelessWidget {
  final List<Widget> tiles;
  const AnalysisGrid({required this.tiles, super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, box) {
      const columns = 4, gap = 6.0;
      final side = (box.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final tile in tiles)
            SizedBox(width: side.floorToDouble(), height: side, child: tile),
        ],
      );
    },
  );
}

/// A property that can be changed: the name on the left and its value in a
/// box on the right, with a pencil.
class SideValue extends StatelessWidget {
  final String label, value;
  final VoidCallback? onPressed;
  const SideValue({
    required this.label,
    required this.value,
    required this.onPressed,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final t = TapeTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(flex: 4, child: Text(label, style: t.label)),
          const SizedBox(width: TapeSpace.sm),
          Expanded(
            flex: 6,
            child: ColoredBox(
              color: t.field,
              child: TapePressable(
                onPressed: onPressed,
                semanticLabel: '$label $value',
                padding: const EdgeInsets.symmetric(
                  horizontal: TapeSpace.sm,
                  vertical: 4,
                ),
                builder: (_, color) => Row(
                  children: [
                    Expanded(
                      child: Text(
                        value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.value.copyWith(fontSize: 12, color: color),
                      ),
                    ),
                    Icon(Icons.edit_outlined, size: 13, color: t.faint),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A labelled figure of the status bar.
class StatusItem extends StatelessWidget {
  final String? label;
  final String value, tooltip;
  final IconData? icon;
  final Color? color, iconColor;
  const StatusItem({
    required this.value,
    required this.tooltip,
    this.label,
    this.icon,
    this.color,
    this.iconColor,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final t = TapeTokens.of(context);
    return Tooltip(
      message: tooltip,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: iconColor ?? color ?? t.faint),
            const SizedBox(width: 6),
          ],
          if (label != null) ...[
            Text(label!, style: t.caption),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: t.control.copyWith(fontSize: 11.5, color: color),
            ),
          ),
        ],
      ),
    );
  }
}
