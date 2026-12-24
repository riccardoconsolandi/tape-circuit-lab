import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/themes.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (x > y ? x + .05 : y + .05) / (x > y ? y + .05 : x + .05);
}

void main() {
  testWidgets('accent and warning text stay readable in both themes', (
    t,
  ) async {
    for (final theme in [TapeTheme.light, TapeTheme.dark]) {
      late List<Color> text, surfaces;
      await t.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Builder(
            builder: (context) {
              text = [
                TapeTheme.accentOf(context),
                TapeTheme.warningOf(context),
              ];
              surfaces = [
                TapeTheme.surfaceOf(context),
                Theme.of(context).scaffoldBackgroundColor,
              ];
              return const SizedBox();
            },
          ),
        ),
      );
      await t.pumpAndSettle();
      for (final a in text) {
        for (final b in surfaces) {
          // WCAG AA for normal text.
          expect(
            contrast(a, b),
            greaterThan(4.5),
            reason: '${theme.brightness} $a on $b',
          );
        }
      }
    }
  });

  testWidgets('drawing surfaces stay dark under the light theme', (t) async {
    late Brightness inside;
    await t.pumpWidget(
      MaterialApp(
        theme: TapeTheme.light,
        home: TapeTheme.instrument(
          Builder(
            builder: (context) {
              inside = Theme.of(context).brightness;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );
    expect(inside, Brightness.dark);
  });
}
