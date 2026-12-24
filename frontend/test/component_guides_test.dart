import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/design_system/component_guides.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';

void main() {
  test('both languages cover the same schematic components', () {
    final it = lookupAppLocalizations(const Locale('it'));
    final en = lookupAppLocalizations(const Locale('en'));
    for (final kind in 'RCLVIDQJMPUASKFTHXYGN'.split('')) {
      expect(componentGuide(it, kind), isNotEmpty);
      expect(componentGuide(en, kind), isNotEmpty);
    }
    expect(componentGuide(it, 'R'), contains('V = R·I'));
    expect(componentGuide(en, 'C'), contains('dv/dt'));
  });
  testWidgets('guide exposes its supplied text through Tooltip', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ComponentGuide(
          message: componentGuide(
            lookupAppLocalizations(const Locale('it')),
            'R',
          )!,
          child: const Text('R'),
        ),
      ),
    );
    expect(
      tester.widget<Tooltip>(find.byType(Tooltip)).message,
      contains('V = R·I'),
    );
  });
}
