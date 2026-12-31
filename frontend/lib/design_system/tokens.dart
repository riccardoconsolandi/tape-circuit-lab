import 'package:material_ui/material_ui.dart';

/// Distances, in multiples of four logical pixels.
abstract final class TapeSpace {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
}

abstract final class TapeRadius {
  static const control = 6.0;
  static const section = 8.0;
  static const dialog = 12.0;
}

abstract final class TapeSize {
  static const control = 36.0;

  /// Buttons of the side column and of the status bar.
  static const compact = 28.0;
  static const icon = 16.0;

  /// Each field column needs at least this width.
  static const column = 176.0;

  /// A column of rows, each with a name beside its control.
  static const row = 272.0;

  /// The side panel of a workspace window.
  static const side = 304.0;
}

/// The three widths of a window. Its height follows the content.
enum TapeDialogSize {
  /// One value or one question.
  compact(440),

  /// One group of settings.
  standard(640),

  /// Several groups next to a preview, a result or a list.
  workspace(1000);

  final double width;
  const TapeDialogSize(this.width);
}

/// Colours and text roles of the interface, one set for each theme.
@immutable
class TapeTokens extends ThemeExtension<TapeTokens> {
  /// [window] holds dialogs and [panel] sets a side column apart from it.
  final Color background,
      window,
      panel,
      surface,
      field,
      hover,
      border,
      text,
      secondary,
      faint,
      accent,
      onAccent,
      warning,
      error;

  const TapeTokens({
    required this.background,
    required this.window,
    required this.panel,
    required this.surface,
    required this.field,
    required this.hover,
    required this.border,
    required this.text,
    required this.secondary,
    required this.faint,
    required this.accent,
    required this.onAccent,
    required this.warning,
    required this.error,
  });

  /// The interface font of macOS.
  static const family = '.AppleSystemUIFont';

  static const dark = TapeTokens(
    background: Color(0xff11151b),
    window: Color(0xff191f27),
    panel: Color(0xff14191f),
    surface: Color(0xff191f27),
    field: Color(0xff101419),
    hover: Color(0xff252d37),
    border: Color(0xff303842),
    text: Color(0xffedf0f4),
    secondary: Color(0xffaab3c0),
    faint: Color(0xff9ba5b3),
    accent: Color(0xff78deba),
    onAccent: Color(0xff0c1a15),
    warning: Color(0xffe5b86a),
    error: Color(0xffef7777),
  );

  static const light = TapeTokens(
    background: Color(0xffeceff2),
    window: Color(0xfff4f6f8),
    panel: Color(0xffffffff),
    surface: Color(0xffffffff),
    field: Color(0xffffffff),
    hover: Color(0xffe8ecf0),
    border: Color(0xffd5dae0),
    text: Color(0xff161b22),
    secondary: Color(0xff434d59),
    faint: Color(0xff515c69),
    accent: Color(0xff0b664e),
    onAccent: Color(0xffffffff),
    warning: Color(0xff855000),
    error: Color(0xffb3261e),
  );

  static TapeTokens of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<TapeTokens>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  /// Tint behind a selected element.
  Color get selected =>
      Color.alphaBlend(accent.withValues(alpha: .10), surface);

  TextStyle get dialogTitle => TextStyle(
    fontFamily: family,
    letterSpacing: 0,
    fontSize: 18,
    height: 1.3,
    fontWeight: FontWeight.w600,
    color: text,
  );
  TextStyle get sectionTitle => TextStyle(
    fontFamily: family,
    letterSpacing: 0,
    fontSize: 12,
    height: 1.4,
    fontWeight: FontWeight.w500,
    color: text,
  );

  /// Titles of the side column.
  TextStyle get panelTitle =>
      sectionTitle.copyWith(fontSize: 14, fontWeight: FontWeight.w600);

  /// Name of the selected part.
  TextStyle get partTitle =>
      sectionTitle.copyWith(fontSize: 17, fontWeight: FontWeight.w600);

  /// Small captions above a group of controls.
  TextStyle get caption => TextStyle(
    fontFamily: family,
    letterSpacing: 0,
    fontSize: 10.5,
    height: 1.35,
    fontWeight: FontWeight.w600,
    color: faint,
  );
  TextStyle get label => TextStyle(
    fontFamily: family,
    letterSpacing: 0,
    fontSize: 12,
    height: 1.35,
    color: secondary,
  );
  TextStyle get control => TextStyle(
    fontFamily: family,
    letterSpacing: 0,
    fontSize: 12,
    height: 1.35,
    color: text,
  );
  TextStyle get description => TextStyle(
    fontFamily: family,
    letterSpacing: 0,
    fontSize: 11,
    height: 1.45,
    color: faint,
  );

  /// Digits keep the same width, so values do not shift while they change.
  TextStyle get value => TextStyle(
    fontFamily: family,
    letterSpacing: 0,
    fontSize: 13,
    height: 1.35,
    color: text,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  @override
  TapeTokens copyWith() => this;

  @override
  TapeTokens lerp(TapeTokens? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return TapeTokens(
      background: mix(background, other.background),
      window: mix(window, other.window),
      panel: mix(panel, other.panel),
      surface: mix(surface, other.surface),
      field: mix(field, other.field),
      hover: mix(hover, other.hover),
      border: mix(border, other.border),
      text: mix(text, other.text),
      secondary: mix(secondary, other.secondary),
      faint: mix(faint, other.faint),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      warning: mix(warning, other.warning),
      error: mix(error, other.error),
    );
  }
}

/// Short, functional transitions; none when the system asks for less motion.
Duration tapeMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) == true
    ? Duration.zero
    : const Duration(milliseconds: 140);
