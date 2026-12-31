import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import 'controls.dart';
import 'tokens.dart';

export 'controls.dart';
export 'tokens.dart';

class TapeTab {
  final String id, label;
  final IconData? icon;
  final Key? key;
  const TapeTab(this.id, this.label, {this.icon, this.key});
}

/// Several lines need Enter for themselves.
bool _inSingleLineField() =>
    FocusManager.instance.primaryFocus?.context
        ?.findAncestorWidgetOfExactType<EditableText>()
        ?.maxLines ==
    1;

/// Header, navigation, scrolling content and a footer that never scrolls away.
class TapeDialog extends StatelessWidget {
  final String title;
  final String? description;
  final TapeDialogSize size;

  /// Fixed height where the space allows it, so tabs do not move the window.
  final double? height;
  final List<TapeTab> tabs;
  final String? tab;
  final ValueChanged<String>? onTab;
  final List<Widget> children;

  /// Column on the right of a wide window; the last section of a narrow one.
  final Widget? side;

  /// Replaces [children] when the content scrolls by itself.
  final Widget? body;

  /// Enter, unless a control inside the window uses it.
  final VoidCallback? onSubmit;

  /// Result kept in view between the content and the footer.
  final Widget? result;
  final Widget? status;
  final List<Widget> actions;

  /// Null while the window must stay open.
  final VoidCallback? onClose;
  final Key? scrollKey;
  final bool autofocus;
  const TapeDialog({
    required this.title,
    required this.onClose,
    this.children = const [],
    this.body,
    this.onSubmit,
    this.description,
    this.size = TapeDialogSize.standard,
    this.side,
    this.height,
    this.tabs = const [],
    this.tab,
    this.onTab,
    this.result,
    this.status,
    this.actions = const [],
    this.scrollKey,
    this.autofocus = true,
    super.key,
  });

  /// Whether a workspace window shows its side column.
  static bool twoColumns(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 860;

  @override
  Widget build(BuildContext context) {
    final t = TapeTokens.of(context);
    final screen = MediaQuery.sizeOf(context);
    final inset = screen.width < 720 || screen.height < 560
        ? TapeSpace.md
        : TapeSpace.xl;
    final room = (screen.height - 2 * inset).clamp(0.0, double.infinity);
    final wide = side != null && twoColumns(context);
    Widget main =
        body ??
        _Scrolling(
          key: scrollKey,
          children: [...children, if (side != null && !wide) side!],
        );
    if (wide) {
      main = _SideBySide(
        side: ColoredBox(
          color: t.panel,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: t.border)),
            ),
            child: _Scrolling(children: [side!]),
          ),
        ),
        child: main,
      );
    }
    final content = Flexible(
      fit: height == null ? FlexFit.loose : FlexFit.tight,
      child: main,
    );
    return _LostFocusEscape(
      onClose: onClose,
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): () =>
              onClose?.call(),
        },
        child: Focus(
          autofocus: autofocus,
          skipTraversal: true,
          onKeyEvent: (node, event) {
            if (onSubmit == null ||
                !(node.hasPrimaryFocus || _inSingleLineField()) ||
                event is! KeyDownEvent ||
                event.logicalKey != LogicalKeyboardKey.enter) {
              return KeyEventResult.ignored;
            }
            onSubmit!();
            return KeyEventResult.handled;
          },
          child: Dialog(
            insetPadding: EdgeInsets.all(inset),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: size.width,
                minWidth: size.width,
                maxHeight: height == null || height! > room ? room : height!,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TapeDialogHeader(
                    title: title,
                    description: description,
                    onClose: onClose,
                  ),
                  if (tabs.isNotEmpty)
                    TapeTabs(tabs: tabs, selected: tab, onSelected: onTab),
                  Divider(height: 1, color: t.border),
                  content,
                  if (result != null) ...[
                    Divider(height: 1, color: t.border),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: room * .32),
                      child: result,
                    ),
                  ],
                  if (actions.isNotEmpty || status != null) ...[
                    Divider(height: 1, color: t.border),
                    TapeDialogFooter(status: status, actions: actions),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SideBySide extends StatelessWidget {
  final Widget child, side;
  const _SideBySide({required this.child, required this.side});

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(child: child),
      SizedBox(width: TapeSize.side, child: side),
    ],
  );
}

class _Scrolling extends StatefulWidget {
  final List<Widget> children;
  const _Scrolling({required this.children, super.key});

  @override
  State<_Scrolling> createState() => _ScrollingState();
}

class _ScrollingState extends State<_Scrolling> {
  final controller = ScrollController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scrollbar(
    controller: controller,
    child: SingleChildScrollView(
      controller: controller,
      padding: const EdgeInsets.symmetric(
        horizontal: TapeSpace.xl,
        vertical: TapeSpace.lg + TapeSpace.xs,
      ),
      child: TapeStack(children: widget.children),
    ),
  );
}

/// Sections one below the other, set apart by space and a thin line.
class TapeStack extends StatelessWidget {
  final List<Widget> children;
  const TapeStack({required this.children, super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final (i, child) in children.indexed) ...[
        if (i > 0) const Divider(height: 2 * TapeSpace.lg + TapeSpace.xs),
        child,
      ],
    ],
  );
}

class TapeDialogHeader extends StatelessWidget {
  final String title;
  final String? description;
  final VoidCallback? onClose;
  const TapeDialogHeader({
    required this.title,
    required this.onClose,
    this.description,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final t = TapeTokens.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        TapeSpace.xl,
        TapeSpace.lg + TapeSpace.xs,
        TapeSpace.lg,
        TapeSpace.lg,
      ),
      child: Row(
        crossAxisAlignment: description == null
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(title, style: t.dialogTitle),
                ),
                if (description != null) ...[
                  const SizedBox(height: TapeSpace.xs),
                  Text(description!, style: t.description),
                ],
              ],
            ),
          ),
          const SizedBox(width: TapeSpace.sm),
          IconButton(
            onPressed: onClose,
            iconSize: 18,
            visualDensity: VisualDensity.compact,
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            icon: Icon(Icons.close, color: t.secondary),
          ),
        ],
      ),
    );
  }
}

/// Status on the left; secondary buttons and one primary action on the right.
class TapeDialogFooter extends StatelessWidget {
  final Widget? status;
  final List<Widget> actions;
  const TapeDialogFooter({required this.actions, this.status, super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: TapeSpace.xl,
      vertical: TapeSpace.lg,
    ),
    child: LayoutBuilder(
      builder: (_, box) {
        final buttons = Wrap(
          alignment: WrapAlignment.end,
          spacing: TapeSpace.sm,
          runSpacing: TapeSpace.sm,
          children: actions,
        );
        if (status == null) {
          return Align(alignment: Alignment.centerRight, child: buttons);
        }
        if (box.maxWidth < 440) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              status!,
              const SizedBox(height: TapeSpace.md),
              buttons,
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: status!),
            const SizedBox(width: TapeSpace.lg),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: box.maxWidth * .62),
              child: buttons,
            ),
          ],
        );
      },
    ),
  );
}

/// Desktop tabs: a bar marks the open one.
class TapeTabs extends StatelessWidget {
  final List<TapeTab> tabs;
  final String? selected;
  final ValueChanged<String>? onSelected;
  const TapeTabs({
    required this.tabs,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final t = TapeTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: TapeSpace.md),
      child: Row(
        children: [
          for (final tab in tabs)
            Flexible(
              child: IntrinsicWidth(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TapePressable(
                      key: tab.key,
                      exclusive: true,
                      outlined: false,
                      padding: const EdgeInsets.symmetric(
                        horizontal: TapeSpace.md,
                        vertical: TapeSpace.sm,
                      ),
                      onPressed: onSelected == null
                          ? null
                          : () => onSelected!(tab.id),
                      builder: (_, color) {
                        final active = tab.id == selected;
                        final tint = active
                            ? t.accent
                            : onSelected == null
                            ? color
                            : t.secondary;
                        return Semantics(
                          selected: active,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (tab.icon != null) ...[
                                Icon(
                                  tab.icon,
                                  size: TapeSize.icon,
                                  color: tint,
                                ),
                                const SizedBox(width: TapeSpace.sm),
                              ],
                              Flexible(
                                child: Text(
                                  tab.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.control.copyWith(
                                    color: active ? t.text : tint,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 6),
                    AnimatedContainer(
                      duration: tapeMotion(context),
                      height: 2,
                      margin: const EdgeInsets.symmetric(
                        horizontal: TapeSpace.md,
                      ),
                      color: tab.id == selected ? t.accent : Colors.transparent,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Related parameters under one title. The surface stays that of the window.
class TapeSection extends StatelessWidget {
  final String? title, description;
  final Widget child;
  const TapeSection({
    required this.child,
    this.title,
    this.description,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final t = TapeTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (title != null)
          Semantics(header: true, child: Text(title!, style: t.sectionTitle)),
        if (description != null) ...[
          const SizedBox(height: 2),
          Text(description!, style: t.description),
        ],
        if (title != null || description != null)
          const SizedBox(height: TapeSpace.md),
        child,
      ],
    );
  }
}

/// Settings most people leave alone, one click away.
class TapeDisclosure extends StatelessWidget {
  final String title, description;
  final bool open;
  final ValueChanged<bool> onToggle;
  final Widget child;
  const TapeDisclosure({
    required this.title,
    required this.description,
    required this.open,
    required this.onToggle,
    required this.child,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final t = TapeTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          expanded: open,
          child: TapePressable(
            outlined: false,
            padding: const EdgeInsets.symmetric(vertical: TapeSpace.xs),
            onPressed: () => onToggle(!open),
            builder: (_, _) => Row(
              children: [
                AnimatedRotation(
                  turns: open ? .25 : 0,
                  duration: tapeMotion(context),
                  child: Icon(Icons.chevron_right, size: 18, color: t.faint),
                ),
                const SizedBox(width: TapeSpace.xs),
                Text(title, style: t.sectionTitle),
                const SizedBox(width: TapeSpace.md),
                Expanded(
                  child: Text(
                    description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.description,
                  ),
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: tapeMotion(context),
          alignment: Alignment.topCenter,
          child: open
              ? Padding(
                  padding: const EdgeInsets.only(top: TapeSpace.md),
                  child: child,
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

/// As many columns as fit, up to [columns].
class TapeGrid extends StatelessWidget {
  final List<Widget> children;
  final double column;
  final int columns;
  const TapeGrid({
    required this.children,
    this.column = TapeSize.column,
    this.columns = 3,
    super.key,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, box) {
      final n = ((box.maxWidth + TapeSpace.lg) / (column + TapeSpace.lg))
          .floor()
          .clamp(1, columns);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i += n) ...[
            if (i > 0) const SizedBox(height: TapeSpace.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var j = i; j < i + n; j++) ...[
                  if (j > i) const SizedBox(width: TapeSpace.lg),
                  Expanded(
                    child: j < children.length
                        ? children[j]
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ],
        ],
      );
    },
  );
}

/// Asks before an action that replaces work. True only when confirmed.
Future<bool> tapeConfirm(
  BuildContext context, {
  required String title,
  required String text,
  required String confirm,
  bool danger = false,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => TapeDialog(
        title: title,
        size: TapeDialogSize.compact,
        onClose: () => Navigator.pop(ctx, false),
        actions: [
          TapeSecondaryButton(
            label: AppLocalizations.of(ctx).uiCancel,
            onPressed: () => Navigator.pop(ctx, false),
          ),
          TapePrimaryButton(
            label: confirm,
            danger: danger,
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
        children: [Text(text, style: TapeTokens.of(ctx).control)],
      ),
    ) ??
    false;

/// Edits one value. Null when the person cancels.
Future<String?> tapePrompt(
  BuildContext context, {
  required String title,
  required String initial,
  int maxLines = 1,
  String? Function(String)? problem,
}) => showDialog<String>(
  context: context,
  builder: (_) => _Prompt(
    title: title,
    initial: initial,
    maxLines: maxLines,
    problem: problem,
  ),
);

class _Prompt extends StatefulWidget {
  final String title, initial;
  final int maxLines;

  /// What is wrong with a value, or null when it can be applied.
  final String? Function(String)? problem;
  const _Prompt({
    required this.title,
    required this.initial,
    required this.maxLines,
    this.problem,
  });

  @override
  State<_Prompt> createState() => _PromptState();
}

class _PromptState extends State<_Prompt> {
  late final text = TextEditingController(text: widget.initial)
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.initial.length,
    );

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  String? get wrong => widget.problem?.call(text.text);

  // A value that cannot be used keeps the window, and what was typed, open.
  void apply() {
    if (wrong == null) Navigator.pop(context, text.text);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return TapeDialog(
      title: widget.title,
      size: TapeDialogSize.compact,
      autofocus: false,
      onClose: () => Navigator.pop(context),
      actions: [
        TapeSecondaryButton(
          label: l.uiCancel,
          onPressed: () => Navigator.pop(context),
        ),
        TapePrimaryButton(label: l.uiApply, onPressed: apply),
      ],
      children: [
        Semantics(
          label: widget.title,
          child: TextField(
            controller: text,
            autofocus: true,
            maxLines: widget.maxLines,
            style: TapeTokens.of(context).value,
            onSubmitted: (_) => apply(),
            onChanged: (_) => setState(() {}),
            decoration: widget.problem == null
                ? null
                : InputDecoration(errorText: wrong, errorMaxLines: 3),
          ),
        ),
      ],
    );
  }
}

/// Escape while no control of the window holds the keyboard: a button that is
/// switched off during its own work, for example while a save panel is open,
/// drops the focus outside the window and the shortcut above is not reached.
class _LostFocusEscape extends StatefulWidget {
  final VoidCallback? onClose;
  final Widget child;
  const _LostFocusEscape({required this.onClose, required this.child});

  @override
  State<_LostFocusEscape> createState() => _LostFocusEscapeState();
}

class _LostFocusEscapeState extends State<_LostFocusEscape> {
  final inside = FocusNode(canRequestFocus: false, skipTraversal: true);

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_key);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_key);
    inside.dispose();
    super.dispose();
  }

  bool _key(KeyEvent event) {
    // An open menu or a window above this one answers for itself.
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape ||
        inside.hasFocus ||
        widget.onClose == null ||
        ModalRoute.of(context)?.isCurrent != true) {
      return false;
    }
    widget.onClose!();
    return true;
  }

  @override
  Widget build(BuildContext context) =>
      Focus(focusNode: inside, child: widget.child);
}
