import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/l10n/app_localizations_en.dart';
import 'package:tape_circuit_lab/l10n/app_localizations_it.dart';
import 'package:tape_circuit_lab/physical_editor/package_text.dart';

void main() {
  // The catalog exactly as the API serves it to the editor.
  final Map catalog = jsonDecode(
    File('test/fixtures/packages.json').readAsStringSync(),
  );
  test('every catalog text has an Italian version', () {
    for (final package in catalog.values) {
      for (final key in ['name', 'orientation', 'notes', 'polarity']) {
        if (package[key] is String && package[key] != '') {
          expect(packageItalian, contains(package[key]));
        }
      }
    }
  });
  test('cards are readable and state what is unknown', () {
    final known = packageCard(AppLocalizationsIt(), catalog['2n3904']);
    expect(known, contains('Documentato da un datasheet'));
    expect(known, contains('VCEO: 40 V'));
    expect(known, contains('PD (TA = 25 °C): 0.625 W'));
    expect(known, contains('onsemi.com'));
    final template = packageCard(AppLocalizationsEn(), catalog['axial']);
    expect(template, contains('Nominal limits: unknown'));
    for (final package in catalog.values) {
      expect(packageCard(AppLocalizationsIt(), package), isNot(contains('{')));
    }
  });
  test('pin names follow the language and keep numbers and unknown words', () {
    final it = AppLocalizationsIt(), en = AppLocalizationsEn();
    expect(pinText(it, 'Emitter'), 'Emettitore');
    expect(pinText(it, 'Cathode2'), 'Catodo2');
    expect(pinText(it, 'Pole1_2_Common'), 'Polo1 2 Comune');
    expect(pinText(en, 'Pole1_2_Common'), 'Pole1 2 Common');
    expect(pinText(it, '1IN+'), '1IN+');
    expect(pinText(it, 'VCC-'), 'VCC-');
    expect(pinText(it, 'Drain'), 'Drain');
    expect(packageCard(it, catalog['2n3904']), contains('Collettore'));
  });
}
