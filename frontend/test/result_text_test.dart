import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/design_system/backend_messages.dart';
import 'package:tape_circuit_lab/design_system/ui_text.dart';
import 'package:tape_circuit_lab/l10n/app_localizations_en.dart';
import 'package:tape_circuit_lab/l10n/app_localizations_it.dart';
import 'package:tape_circuit_lab/main.dart';

void main() {
  final it = AppLocalizationsIt(), en = AppLocalizationsEn();

  test('power results have names and units in both languages', () {
    // Keys returned by analysis.measure.
    final all = metricsOf({
      'mode': 'power',
      'metrics': {
        for (final key in [
          'supplied_W',
          'absorbed_W',
          'peak_W',
          'energy_J',
          'balance_W',
          'rms_V',
          'peak_V',
          'crest',
          'efficiency',
          'ideal_hours',
          'minimum_margin_V',
        ])
          key: .5,
      },
      'source_A': {'V1': 1e-5},
    });
    expect(all, hasLength(12));
    for (final name in all.keys) {
      expect(name, isNot(contains('_')));
      expect(backendText('it', name), isNot(name), reason: name);
    }
    expect(measuredFigure('Potenza media fornita, W', 1e-5), (
      'Potenza media fornita',
      '10 µW',
    ));
    expect(
      backendText('it', 'Average current from V1 A'),
      'Corrente media da V1, A',
    );
  });

  test('the unit moves from the label to the number', () {
    expect(measuredFigure('H1 V', .157245), ('H1', '157.25 mV'));
    expect(measuredFigure('THD %', 136.0238), ('THD', '136.0 %'));
    expect(measuredFigure('Metà potenza, Hz', 159.155), (
      'Metà potenza',
      '159.16 Hz',
    ));
    expect(measuredFigure('Rumore V rms', 1.2e-6), ('Rumore', '1.2 µV rms'));
  });

  test('a rate keeps its own wording', () {
    expect(
      measuredFigure('Maximum rise rate per s', 2000).$1,
      'Maximum rise rate per s',
    );
    expect(measuredFigure('RMS', .5), ('RMS', '0.50000'));
  });

  test('settings of a run read as text in both languages', () {
    expect(optionLines(it, {'source': 'V1', 'amplitude': .5}), [
      'Generatore V1',
      'Ampiezza 500 mV',
    ]);
    expect(optionLines(en, {'frequency': 1000.0, 'wav': <int>[]}), [
      'Frequency 1 kHz',
    ]);
  });
}
