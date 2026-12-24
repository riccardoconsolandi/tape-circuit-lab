import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/design_system/ui_text.dart';
import 'package:tape_circuit_lab/l10n/app_localizations_en.dart';
import 'package:tape_circuit_lab/l10n/app_localizations_it.dart';

void main() {
  final it = AppLocalizationsIt(), en = AppLocalizationsEn();

  test('part power is readable whatever the fields hold', () {
    // Shape returned by analysis.measure for a transistor and a capacitor.
    final q = powerFigures(
      it,
      {
        'mean_W': .0035,
        'peak_A': .0009,
        'terminal_peak_A': {'a': .0009, 'b': 2e-6, 'c': .000902},
        'later_field': {'nested': true},
      },
      ['C', 'B', 'E'],
    );
    expect(q.first, ('Potenza media', '3.5 mW'));
    expect(q, contains(('Corrente di picco, B', '2 µA')));
    expect(q, hasLength(5));
    final c = powerFigures(en, {
      'final_stored_J': 5e-8,
      'terminal_peak_A': {'a': 1, 'b': 1},
    });
    expect(c, [('Stored energy at the end', '50 nJ')]);
  });

  test('buttons, menus and status words are translated', () {
    for (final key in [
      'Cancel',
      'Close',
      'Hide',
      'Clear',
      'Freeze A',
      'Copy netlist',
      'Pin trace',
      'Ready',
      'Working…',
    ]) {
      expect(uiLabel(it, key), isNot(key), reason: key);
      expect(uiLabel(en, key), key, reason: key);
    }
  });

  test('identifiers and unknown words pass through unchanged', () {
    for (final key in ['E12', 'ngspice', 'R1']) {
      expect(uiLabel(it, key), key);
    }
  });
}
