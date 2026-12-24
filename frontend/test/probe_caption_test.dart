import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/interactive_lab/probe_panel.dart';
import 'package:tape_circuit_lab/l10n/app_localizations_it.dart';

void main() {
  final l = AppLocalizationsIt();
  Map<String, dynamic> found(String kind) => {
    'status': 'candidate',
    'kind': kind,
    'witnesses': ['R1', 'R2'],
  };

  test('every recognized block has a caption naming its parts', () {
    for (final kind in [
      'rc_lowpass',
      'rc_highpass',
      'voltage_divider',
      'diode_clipper',
      'inverting_amplifier',
      'noninverting_amplifier',
      'buffer',
      'common_emitter',
      'emitter_follower',
      'feedback_pair',
    ]) {
      expect(topologyCaption(l, found(kind)), contains('R1, R2'), reason: kind);
    }
  });

  test('clipping blocks are sent to the time view', () {
    expect(topologyAdvice(l, found('diode_clipper')), l.probeSuggestTime);
    expect(topologyAdvice(l, found('feedback_pair')), l.probeSuggestTime);
    expect(topologyAdvice(l, found('rc_lowpass')), l.probeSuggestFrequency);
  });

  test('nothing is claimed for unknown, ambiguous or missing results', () {
    expect(topologyCaption(l, found('something_else')), isNull);
    expect(
      topologyCaption(l, {
        'status': 'ambiguous',
        'kind': null,
        'witnesses': <String>[],
      }),
      isNull,
    );
    expect(topologyCaption(l, null), isNull);
  });
}
