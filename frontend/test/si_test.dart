import 'package:tape_circuit_lab/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/design_system/si.dart';
import 'package:tape_circuit_lab/design_system/ui_text.dart';
import 'package:tape_circuit_lab/l10n/app_localizations_en.dart';
import 'package:tape_circuit_lab/l10n/app_localizations_it.dart';

void main() {
  test('pure ratios are written as plain numbers', () {
    expect(fieldText({'id': 'P1', 'position': .5}, 'position'), '0.5');
    expect(fieldText({'id': 'F1', 'coupling': .98}, 'coupling'), '0.98');
    expect(fieldText({'id': 'P1', 'value': 1e4}, 'value'), '10 kΩ');
  });

  test('a device shows its model and how many, not a bare 1', () {
    expect(partValue({'id': 'R1', 'value': 10000}), '10 kΩ');
    expect(partValue({'id': 'Q1', 'value': 1}), '');
    expect(partValue({'id': 'Q1', 'value': 1, 'model': '2n3904'}), '2N3904');
    expect(partValue({'id': 'Q1', 'value': 2, 'model': '2n3904'}), '2N3904 ×2');
    expect(partValue({'id': 'T1', 'value': 1, 'model': ''}), '');
    expect(partValue({'id': 'D1', 'value': 3, 'model': '.model x d'}), '×3');
    expect(partValue(null), '');
  });

  test('values read in engineering notation', () {
    expect(siValue(10000, 'Ω'), '10 kΩ');
    expect(siValue(1e-7, 'F'), '100 nF');
    expect(siValue(0.0, 'V'), '0 V');
    expect(siValue(1e-6, 'F'), '1 µF');
    expect(siValue(1000, 'Ω'), '1 kΩ');
    expect(siValue(999.0, 'Ω'), '999 Ω');
    expect(siValue(4700.0, 'Ω'), '4.7 kΩ');
    expect(siValue(1e6, 'Ω'), '1 MΩ');
    expect(siValue(-.05, 'V'), '-50 mV');
    expect(siValue(0, 'V'), '0 V');
    expect(siValue(1, 'V'), '1 V');
    expect(siValue(1e-18, 'F'), '0.001 fF');
    expect(siValue(null, 'V'), '');
  });

  test('status messages follow the language', () {
    final it = AppLocalizationsIt(), en = AppLocalizationsEn();
    expect(uiStatus(it, 'ngspice  •  1201 samples'), contains('1201 campioni'));
    expect(uiStatus(en, 'ngspice  •  1201 samples'), contains('1201 samples'));
    expect(
      uiStatus(it, 'Live • ac • 12 samples • cached'),
      'Live • Risposta in frequenza • 12 campioni • dalla cache',
    );
    expect(
      uiStatus(it, 'Live • ac • 12 samples • 40 ms'),
      'Live • Risposta in frequenza • 12 campioni • 40 ms',
    );
    expect(
      uiStatus(it, 'Extracted perfboard • 3 samples'),
      contains('Millefori'),
    );
    expect(uiStatus(it, 'Exported plot.svg'), 'Esportato plot.svg');
    expect(uiStatus(it, 'Ready'), 'Pronto');
    expect(uiStatus(it, 'Unknown failure'), 'Unknown failure');
    expect(
      uiStatus(it, 'Routing failed. No free contact for out / Empty schematic'),
      'Collegamento automatico non riuscito. '
      'Nessun contatto libero per out / Schema vuoto',
    );
    expect(uiStatus(it, 'Nothing to undo'), 'Nulla da annullare');
    expect(uiStatus(en, 'Nothing to undo'), 'Nothing to undo');
  });
}
