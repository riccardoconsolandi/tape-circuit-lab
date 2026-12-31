import 'package:material_ui/material_ui.dart';
import 'tokens.dart';

/// Chrome follows the chosen theme; drawing surfaces stay dark in both.
abstract final class TapeTheme {
  static const accent = Color(0xff78deba);
  static const canvas = Color(0xff11151b);
  static const surface = Color(0xff191f27);
  static const warning = Color(0xffe5b86a);

  /// Accent, warning and panel colours that stay legible in either theme.
  static Color accentOf(BuildContext context) => TapeTokens.of(context).accent;
  static Color warningOf(BuildContext context) =>
      TapeTokens.of(context).warning;
  static Color surfaceOf(BuildContext context) =>
      TapeTokens.of(context).surface;

  /// Schematic, boards and plots are drawn light on dark, like an instrument.
  static Widget instrument(Widget child) => Theme(
    data: dark,
    child: Material(color: canvas, child: child),
  );

  static final ThemeData dark = _build(Brightness.dark, TapeTokens.dark);
  static final ThemeData light = _build(Brightness.light, TapeTokens.light);

  static ThemeData _build(Brightness brightness, TapeTokens t) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: accent,
          brightness: brightness,
        ).copyWith(
          primary: t.accent,
          onPrimary: t.onAccent,
          secondary: t.accent,
          onSecondary: t.onAccent,
          secondaryContainer: t.selected,
          onSecondaryContainer: t.accent,
          surface: t.background,
          onSurface: t.text,
          onSurfaceVariant: t.secondary,
          surfaceContainerLowest: t.field,
          surfaceContainerLow: t.surface,
          surfaceContainer: t.surface,
          surfaceContainerHigh: t.surface,
          surfaceContainerHighest: t.hover,
          surfaceTint: Colors.transparent,
          outline: t.border,
          outlineVariant: t.border,
          error: t.error,
        );
    RoundedRectangleBorder shape(double radius, [bool line = false]) =>
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: line ? BorderSide(color: t.border) : BorderSide.none,
        );
    OutlineInputBorder field(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(TapeRadius.control),
      borderSide: BorderSide(color: color),
    );
    WidgetStateProperty<Color?> over(Color color) =>
        WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.pressed)
              ? color.withValues(alpha: .18)
              : s.contains(WidgetState.hovered)
              ? color.withValues(alpha: .08)
              : null,
        );
    WidgetStateProperty<BorderSide?> ring(Color focus, [Color? idle]) =>
        WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.focused)
              ? BorderSide(color: focus, width: 1.5)
              : idle == null
              ? null
              : BorderSide(color: idle),
        );
    final corner = WidgetStatePropertyAll<OutlinedBorder>(
      shape(TapeRadius.control),
    );
    const text = WidgetStatePropertyAll(
      TextStyle(
        fontFamily: TapeTokens.family,
        letterSpacing: 0,
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      extensions: [t],
      scaffoldBackgroundColor: t.background,
      splashFactory: NoSplash.splashFactory,
      dividerTheme: DividerThemeData(color: t.border, space: 24, thickness: 1),
      dialogTheme: DialogThemeData(
        backgroundColor: t.window,
        elevation: 8,
        shape: shape(TapeRadius.dialog, true),
        titleTextStyle: t.dialogTitle,
        contentTextStyle: t.control,
      ),
      popupMenuTheme: PopupMenuThemeData(
        menuPadding: const EdgeInsets.symmetric(vertical: TapeSpace.xs),
        labelTextStyle: WidgetStatePropertyAll(t.control),
        color: t.surface,
        elevation: 4,
        shape: shape(TapeRadius.section, true),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          shape: corner,
          textStyle: text,
          overlayColor: over(t.onAccent),
          side: ring(t.text),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          shape: corner,
          textStyle: text,
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? null : t.text,
          ),
          overlayColor: over(t.text),
          side: ring(t.accent, t.border),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          shape: corner,
          textStyle: text,
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? null : t.text,
          ),
          overlayColor: over(t.text),
          side: ring(t.accent),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          shape: corner,
          overlayColor: over(t.text),
          side: ring(t.accent),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: t.field,
        hoverColor: t.hover,
        isDense: true,
        // The same control height on every platform.
        visualDensity: VisualDensity.standard,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: TapeSpace.md,
          vertical: 8.5,
        ),
        hintStyle: t.control.copyWith(color: t.faint),
        errorStyle: t.description.copyWith(color: t.error),
        errorMaxLines: 3,
        helperMaxLines: 4,
        border: field(t.border),
        enabledBorder: field(t.border),
        disabledBorder: field(t.border.withValues(alpha: .5)),
        focusedBorder: field(t.accent),
        errorBorder: field(t.error),
        focusedErrorBorder: field(t.error),
      ),
      chipTheme: ChipThemeData(
        shape: shape(TapeRadius.control),
        side: BorderSide(color: t.border),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: shape(TapeSpace.xs),
        side: BorderSide(color: t.faint),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 3,
        activeTrackColor: t.accent,
        inactiveTrackColor: t.border,
        thumbColor: t.accent,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: t.hover,
          borderRadius: BorderRadius.circular(TapeRadius.control),
          border: Border.all(color: t.border),
        ),
        constraints: const BoxConstraints(maxWidth: 360),
        textStyle: t.description.copyWith(color: t.text),
        padding: const EdgeInsets.symmetric(
          horizontal: TapeSpace.md,
          vertical: TapeSpace.sm,
        ),
        waitDuration: const Duration(milliseconds: 600),
        showDuration: const Duration(seconds: 8),
      ),
    );
  }
}
