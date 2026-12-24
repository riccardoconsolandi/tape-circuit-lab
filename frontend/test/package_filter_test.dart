import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/l10n/app_localizations_en.dart';
import 'package:tape_circuit_lab/l10n/app_localizations_it.dart';
import 'package:tape_circuit_lab/physical_editor/package_text.dart';

void main() {
  test('a catalog card states the temperature range', () {
    const card = {
      'verification_status': 'documented',
      'temperature_C': [-55, 155],
    };
    expect(
      packageCard(AppLocalizationsEn(), card),
      contains('Temperature: -55 to 155 °C'),
    );
    expect(
      packageCard(AppLocalizationsIt(), card),
      contains('Temperatura: da -55 a 155 °C'),
    );
  });
  test('the hidden-package note counts and states what is needed', () {
    expect(
      AppLocalizationsIt().packagesHidden(3, '≥ 450 V'),
      '3 contenitori nascosti: non adatti a questo circuito. Servono ≥ 450 V',
    );
    expect(
      AppLocalizationsEn().packagesHidden(1, '≥ 2 W'),
      '1 package hidden: not rated for this circuit. Needed ≥ 2 W',
    );
  });
}
