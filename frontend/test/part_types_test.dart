import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/design_system/si.dart';
import 'package:tape_circuit_lab/design_system/ui_text.dart';
import 'package:tape_circuit_lab/l10n/app_localizations_en.dart';
import 'package:tape_circuit_lab/main.dart';
import 'package:tape_circuit_lab/part_types.dart';

void main() {
  test('a net follows the role of its contact between connector types', () {
    final jack = {'id': 'K1', 'model': 'trs', 'a': 'h', 'b': 'c', 'c': '0'};
    final xlr = retype(jack, 'xlr3', const []);
    expect([xlr['a'], xlr['b'], xlr['c']], ['0', 'h', 'c']);
    final mono = retype(jack, 'ts', const []);
    expect([mono['a'], mono['b'], mono['c']], ['h', '0', null]);
    final headset = retype(jack, 'trrs-3.5', const ['nk1d']);
    expect(
      [for (final k in 'abcd'.split('')) headset[k]],
      ['h', 'c', '0', 'nk1dx'],
    );
  });

  test('a microphone keeps signal and ground when it changes type', () {
    final xlr = {'id': 'G1', 'model': 'dynamic', 'a': '0', 'b': 'h', 'c': 'c'};
    final capsule = retype(xlr, 'electret', const []);
    expect([capsule['a'], capsule['b'], capsule['c']], ['h', '0', null]);
    final back = retype({'id': 'G1', ...capsule}, 'condenser', const []);
    expect([back['a'], back['b'], back['c']], ['0', 'h', 'ng1c']);
  });

  test('switches keep their contacts by position', () {
    final s = {'id': 'S1', 'model': 'spst', 'a': 'x', 'b': 'y'};
    final fields = retype(s, 'spdt', const []);
    expect([fields['a'], fields['b'], fields['c']], ['x', 'y', 'ns1c']);
  });

  test('type also sets meter resistance and loudspeaker power', () {
    expect(retype({'id': 'N1'}, 'ammeter', const []), {
      'model': 'ammeter',
      'value': .1,
    });
    expect(
      retype({'id': 'Y1'}, 'x', const [], entry: {'watts': 30})['watts'],
      30,
    );
  });

  test('the palette lists every part and variant exactly once', () {
    final listed = [
      for (final (_, _, items) in paletteGroups(AppLocalizationsEn())) ...items,
    ];
    // Single models are chosen in the inspector, not in the palette.
    final generic = {...components.keys, ...variants.keys}
      ..removeAll(const ['tl072', 'subwoofer']);
    expect(listed.toSet(), generic);
    expect(listed, hasLength(generic.length));
  });

  test('names and readings are short and readable', () {
    expect(
      partValue({'id': 'Y1', 'model': 'speaker(re=8 le=1m)', 'value': 1}),
      'SPEAKER',
    );
    expect(meterFigures({'mean_V': 1.5}).single.$2, '1.5 V');
    expect(meterFigures({'mean_V': 0.0, 'vu': -3.04}).first.$2, '-3.0 VU');
    expect(meterFigures({'mean_V': 0.0, 'vu': null}).first.$2, '−∞ VU');
  });
}
