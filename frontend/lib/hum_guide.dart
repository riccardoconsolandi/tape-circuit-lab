import 'design_system/tutorial.dart';
import 'hum_text.dart';

/// A lesson inside the hum window, one step for every group of settings.
TutorialStep _step(
  String id, {
  List<String> targets = const [],
  List<String> Function(TutorialFacts now)? aim,
  bool Function(TutorialFacts now, TutorialFacts start)? done,
}) => TutorialStep(
  id,
  1,
  (l) => humText(l.localeName, 'guide-$id'),
  (l) => humText(l.localeName, 'guide-$id-text'),
  targets: targets,
  aim: aim,
  done: done,
);

bool _again(TutorialFacts now, TutorialFacts start) =>
    now.result != null && !identical(now.result, start.result);

final humGuideSteps = <TutorialStep>[
  _step('start'),
  _step('power', targets: const ['hum-supply']),
  _step('quality', targets: const ['hum-quality']),
  _step(
    'source',
    targets: const ['hum-sources'],
    done: (now, start) => now.flags.contains('mains'),
  ),
  _step('compute', targets: const ['hum-compute'], done: _again),
  _step('total', targets: const ['hum-total']),
  _step('causes', targets: const ['hum-causes']),
  _step('spectrum', targets: const ['hum-spectrum']),
  _step(
    'battery',
    aim: (now) => [
      now.flags.contains('battery') ? 'hum-compute' : 'hum-supply',
    ],
    done: (now, start) => now.flags.contains('battery') && _again(now, start),
  ),
  _step(
    'mains',
    aim: (now) => [
      now.flags.contains('battery') ? 'hum-supply' : 'hum-compute',
    ],
    done: (now, start) => !now.flags.contains('battery') && _again(now, start),
  ),
  _step('effects', targets: const ['hum-effects']),
  _step('wires', targets: const ['hum-wires']),
  _step('chassis', targets: const ['hum-chassis']),
  _step('other', targets: const ['hum-other']),
  _step('cables', targets: const ['hum-add-cable']),
  _step('transformers', targets: const ['hum-add-transformer']),
  _step(
    'advice',
    targets: const ['hum-advise'],
    done: (now, start) => now.flags.contains('advice'),
  ),
  _step('positions', targets: const ['hum-positions']),
  _step('limits', targets: const ['hum-close']),
];
