import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/hazard_banner.dart';
import 'package:tape_circuit_lab/design_system/themes.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';

Map circuit(List<(String, num)> parts, {bool mains = false}) => {
  'mains': mains,
  'parts': [
    for (final (id, value) in parts) {'id': id, 'value': value},
  ],
};

void main() {
  test('a 9 V circuit raises no warning', () {
    expect(hazardsOf(circuit([('V1', 9), ('R1', 100000)])), isEmpty);
  });

  test('tubes, mains and more than 24 V are each reported', () {
    expect(hazardsOf(circuit([('V1', 12), ('T1', 1)])), {Hazard.tube});
    expect(hazardsOf(circuit([('V1', 9), ('H1', 1)])), {Hazard.tube});
    expect(hazardsOf(circuit([('V1', 9)], mains: true)), {Hazard.mains});
    expect(hazardsOf(circuit([('V1', -250)])), {Hazard.highVoltage});
    expect(hazardsOf(circuit([('V1', 24)])), isEmpty);
  });

  test('a voltage measured on a board also raises it', () {
    final measured = circuit([('V1', 9), ('I1', 1)]);
    measured['layouts'] = {
      'perfboard': {
        'validation': {
          'hazards': ['Hazard: nominal node voltage span 60 V exceeds 24 V'],
        },
      },
    };
    expect(hazardsOf(measured), {Hazard.highVoltage});
  });

  test('a linked vacuum rectifier raises the tube warning at low voltage', () {
    final rectifier = circuit([('V1', 10), ('D1', 1)]);
    (rectifier['parts'] as List).last['model'] = 'tubediode(k=.005 n=1.4)';
    expect(hazardsOf(rectifier), {Hazard.tube});
  });

  for (final width in [1280.0, 700.0]) {
    testWidgets('banner is visible and cannot be closed at $width', (t) async {
      t.view.physicalSize = Size(width, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        MaterialApp(
          theme: TapeTheme.dark,
          locale: const Locale('it'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: HazardBanner(hazards: {Hazard.tube, Hazard.highVoltage}),
          ),
        ),
      );
      expect(find.byKey(const ValueKey('hazard-banner')), findsOneWidget);
      expect(find.textContaining('PERICOLO'), findsOneWidget);
      expect(find.byType(IconButton), findsNothing);
      expect(t.takeException(), isNull);
    });
  }
}
