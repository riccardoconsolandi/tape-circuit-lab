import 'tutorial.dart';

bool has(TutorialFacts f, String kind) => _of(f, kind).isNotEmpty;

Iterable<Map> _of(TutorialFacts f, String kind) =>
    f.parts.cast<Map>().where((p) => '${p['id']}'.startsWith(kind));

Set<String> _nets(TutorialFacts f, String kind) => {
  for (final p in _of(f, kind))
    for (final k in const ['a', 'b'])
      if (p[k] != null) '${p[k]}',
};

/// The node two kinds of part share, ground excluded; empty if none.
String shared(TutorialFacts f, String one, String other) =>
    _nets(f, one).intersection(_nets(f, other)).difference({'0'}).firstOrNull ??
    '';

bool linked(TutorialFacts f, String one, String other) =>
    shared(f, one, other).isNotEmpty;

bool grounded(TutorialFacts f, String kind) => _nets(f, kind).contains('0');

bool upright(TutorialFacts f, String kind) =>
    _of(f, kind).firstOrNull?['vertical'] == true;

// Where to light, following what the user has already done.
List<String> wiring(
  TutorialFacts f,
  String a,
  String pa,
  String b,
  String pb,
) => f.tool != 'Wire'
    ? const ['tut-tile-Wire']
    : [f.wire == null ? 'pin:$a:$pa' : 'pin:$b:$pb', 'tut-canvas'];

List<String> grounding(TutorialFacts f, String kind, String pin) =>
    f.tool != 'GND' ? const ['tut-tile-GND'] : ['pin:$kind:$pin', 'tut-canvas'];

List<String> editing(TutorialFacts f, String kind) => [
  if (f.workspace != 'schematic') 'workspace-schematic',
  if (f.tool != 'Select') 'tut-tile-Select',
  if (f.selected?.startsWith(kind) != true) 'part:$kind',
  'tut-slider',
  'tut-inspector',
];

List<String> probing(TutorialFacts f, String kind, String pin) =>
    f.tool != 'Select'
    ? const ['tut-tile-Select']
    : ['pin:$kind:$pin', 'tut-probe'];

List<String> turning(TutorialFacts f, String kind) => [
  if (f.tool != 'Select') 'tut-tile-Select',
  if (f.selected?.startsWith(kind) != true) 'part:$kind',
  'tut-rotate',
  'tut-inspector',
];

List<String> onSchematic(TutorialFacts f) => [
  if (f.workspace != 'schematic') 'workspace-schematic',
  if (f.selected == null) 'part:R',
  'tut-sonda-b',
  'tut-sonda-a',
  'tut-inspector',
];

/// A supply with a rectifier and something to feed.
bool mainsFed(List parts) {
  bool has(String kinds) =>
      parts.any((p) => RegExp('^[$kinds]').hasMatch('${p['id']}'));
  return has('V') && has('D') && has('C') && has('QTJMU');
}

Object? value(TutorialFacts f, String kind) =>
    _of(f, kind).firstOrNull?['value'];

/// From an empty sheet to a mounted board, then everything else.
final tutorialSteps = <TutorialStep>[
  TutorialStep('welcome', 0, (l) => l.tutWelcomeTitle, (l) => l.tutWelcomeText),
  TutorialStep(
    'new',
    1,
    (l) => l.tutNewTitle,
    (l) => l.tutNewText,
    targets: const ['tut-menu-File'],
    done: (now, start) => now.parts.isEmpty,
  ),
  TutorialStep(
    'pick-source',
    1,
    (l) => l.tutPickSourceTitle,
    (l) => l.tutPickSourceText,
    targets: const ['tut-tile-V'],
    done: (now, start) => now.tool == 'V' || has(now, 'V'),
  ),
  TutorialStep(
    'place-source',
    1,
    (l) => l.tutPlaceSourceTitle,
    (l) => l.tutPlaceSourceText,
    targets: const ['spot:200:300', 'tut-canvas'],
    done: (now, start) => has(now, 'V'),
  ),
  TutorialStep(
    'turn-source',
    1,
    (l) => l.tutTurnSourceTitle,
    (l) => l.tutTurnSourceText,
    targets: const ['tut-rotate', 'tut-inspector'],
    aim: (now) => turning(now, 'V'),
    done: (now, start) => upright(now, 'V'),
  ),
  TutorialStep(
    'pick-resistor',
    1,
    (l) => l.tutPickResistorTitle,
    (l) => l.tutPickResistorText,
    targets: const ['tut-tile-R'],
    done: (now, start) => now.tool == 'R' || has(now, 'R'),
  ),
  TutorialStep(
    'place-resistor',
    1,
    (l) => l.tutPlaceResistorTitle,
    (l) => l.tutPlaceResistorText,
    targets: const ['spot:400:200', 'tut-canvas'],
    done: (now, start) => has(now, 'R'),
  ),
  TutorialStep(
    'pick-capacitor',
    1,
    (l) => l.tutPickCapacitorTitle,
    (l) => l.tutPickCapacitorText,
    targets: const ['tut-tile-C'],
    done: (now, start) => now.tool == 'C' || has(now, 'C'),
  ),
  TutorialStep(
    'place-capacitor',
    1,
    (l) => l.tutPlaceCapacitorTitle,
    (l) => l.tutPlaceCapacitorText,
    targets: const ['spot:560:300', 'tut-canvas'],
    done: (now, start) => has(now, 'C'),
  ),
  TutorialStep(
    'turn-capacitor',
    1,
    (l) => l.tutTurnCapacitorTitle,
    (l) => l.tutTurnCapacitorText,
    targets: const ['tut-rotate', 'tut-inspector'],
    aim: (now) => turning(now, 'C'),
    done: (now, start) => upright(now, 'C'),
  ),
  TutorialStep(
    'wire-input',
    1,
    (l) => l.tutWireInputTitle,
    (l) => l.tutWireInputText,
    targets: const ['tut-tile-Wire'],
    aim: (now) => wiring(now, 'V', 'a', 'R', 'a'),
    done: (now, start) => linked(now, 'V', 'R'),
  ),
  TutorialStep(
    'wire-output',
    1,
    (l) => l.tutWireOutputTitle,
    (l) => l.tutWireOutputText,
    targets: const ['tut-canvas'],
    aim: (now) => wiring(now, 'R', 'b', 'C', 'a'),
    done: (now, start) => linked(now, 'R', 'C'),
  ),
  TutorialStep(
    'ground-source',
    1,
    (l) => l.tutGroundSourceTitle,
    (l) => l.tutGroundSourceText,
    targets: const ['tut-tile-GND'],
    aim: (now) => grounding(now, 'V', 'b'),
    done: (now, start) => grounded(now, 'V'),
  ),
  TutorialStep(
    'ground-capacitor',
    1,
    (l) => l.tutGroundCapacitorTitle,
    (l) => l.tutGroundCapacitorText,
    targets: const ['tut-canvas'],
    aim: (now) => grounding(now, 'C', 'b'),
    done: (now, start) => grounded(now, 'C'),
  ),
  TutorialStep(
    'value',
    1,
    (l) => l.tutValueTitle,
    (l) => l.tutValueText,
    targets: const ['tut-inspector'],
    aim: (now) => editing(now, 'R'),
    done: (now, start) => value(now, 'R') != value(start, 'R'),
  ),
  TutorialStep(
    'output',
    2,
    (l) => l.tutOutputTitle,
    (l) => l.tutOutputText,
    targets: const ['tut-probe', 'tut-inspector'],
    aim: (now) => probing(now, 'R', 'b'),
    done: (now, start) =>
        now.probe.isNotEmpty && now.probe == shared(now, 'R', 'C'),
  ),
  TutorialStep(
    'op',
    2,
    (l) => l.tutOpTitle,
    (l) => l.tutOpText,
    targets: const ['tut-run-op', 'tut-inspector'],
    done: (now, start) => now.resultMode == 'op',
  ),
  TutorialStep(
    'ac',
    2,
    (l) => l.tutAcTitle,
    (l) => l.tutAcText,
    targets: const ['tut-run-ac', 'tut-inspector'],
    done: (now, start) => now.resultMode == 'ac',
  ),
  TutorialStep(
    'read-plot',
    2,
    (l) => l.tutReadPlotTitle,
    (l) => l.tutReadPlotText,
    targets: const ['tut-plot'],
  ),
  TutorialStep(
    'pin',
    2,
    (l) => l.tutPinTitle,
    (l) => l.tutPinText,
    targets: const ['tut-pin'],
    done: (now, start) => now.pinned,
  ),
  TutorialStep(
    'compare-value',
    2,
    (l) => l.tutCompareValueTitle,
    (l) => l.tutCompareValueText,
    targets: const ['tut-inspector'],
    aim: (now) => editing(now, 'R'),
    done: (now, start) => value(now, 'R') != value(start, 'R'),
  ),
  TutorialStep(
    'compare-ac',
    2,
    (l) => l.tutCompareAcTitle,
    (l) => l.tutCompareAcText,
    targets: const ['tut-run-ac', 'tut-inspector'],
    done: (now, start) =>
        now.resultMode == 'ac' && !identical(now.result, start.result),
  ),
  TutorialStep(
    'tran',
    2,
    (l) => l.tutTranTitle,
    (l) => l.tutTranText,
    targets: const ['tut-run-tran', 'tut-inspector'],
    done: (now, start) => now.resultMode == 'tran',
  ),
  TutorialStep(
    'undo',
    2,
    (l) => l.tutUndoTitle,
    (l) => l.tutUndoText,
    targets: const ['tut-undo'],
    done: (now, start) => now.rev != start.rev,
  ),
  TutorialStep(
    'scope',
    2,
    (l) => l.tutScopeTitle,
    (l) => l.tutScopeText,
    targets: const ['tut-scope', 'tut-inspector'],
    done: (now, start) => now.flags.contains('scope'),
  ),
  TutorialStep(
    'breadboard',
    3,
    (l) => l.tutBreadboardTitle,
    (l) => l.tutBreadboardText,
    targets: const ['workspace-breadboard'],
    done: (now, start) => now.workspace == 'breadboard',
  ),
  TutorialStep(
    'generate',
    3,
    (l) => l.tutGenerateTitle,
    (l) => l.tutGenerateText,
    targets: const ['tut-generate'],
    done: (now, start) => now.boards.contains('breadboard'),
  ),
  TutorialStep(
    'show-3d',
    3,
    (l) => l.tutShow3dTitle,
    (l) => l.tutShow3dText,
    targets: const ['tut-3d', 'tut-show3d', 'tut-canvas'],
  ),
  TutorialStep(
    'assembly',
    3,
    (l) => l.tutAssemblyTitle,
    (l) => l.tutAssemblyText,
    targets: const ['workspace-assembly'],
    done: (now, start) => now.area == 'assembly',
  ),
  TutorialStep(
    'examples',
    4,
    (l) => l.tutExamplesTitle,
    (l) => l.tutExamplesText,
    targets: const ['tut-examples'],
  ),
  TutorialStep(
    'lab',
    4,
    (l) => l.tutLabTitle,
    (l) => l.tutLabText,
    targets: const ['workspace-lab'],
    done: (now, start) => now.labOpened != start.labOpened,
  ),
  TutorialStep(
    'probes',
    4,
    (l) => l.tutProbesTitle,
    (l) => l.tutProbesText,
    targets: const ['tut-inspector'],
    aim: (now) => onSchematic(now),
  ),
  TutorialStep(
    'save',
    4,
    (l) => l.tutSaveTitle,
    (l) => l.tutSaveText,
    targets: const ['tut-save', 'tut-menu-File'],
  ),
  TutorialStep(
    'settings',
    4,
    (l) => l.tutSettingsTitle,
    (l) => l.tutSettingsText,
    targets: const ['tut-settings'],
  ),
  TutorialStep(
    'mains-example',
    5,
    (l) => l.tutMainsExampleTitle,
    (l) => l.tutMainsExampleText,
    targets: const ['tut-examples'],
    done: (now, start) => mainsFed(now.parts),
  ),
  TutorialStep(
    'open-hum',
    5,
    (l) => l.tutOpenHumTitle,
    (l) => l.tutOpenHumText,
    targets: const ['tut-menu-Simulation'],
    done: (now, start) => now.humOpened != start.humOpened,
  ),
  TutorialStep(
    'real-conditions',
    5,
    (l) => l.tutRealTitle,
    (l) => l.tutRealText,
    targets: const ['real-conditions'],
    done: (now, start) => now.flags.contains('real'),
  ),
  TutorialStep(
    'real-tran',
    5,
    (l) => l.tutRealTranTitle,
    (l) => l.tutRealTranText,
    targets: const ['tut-run-tran', 'tut-inspector'],
    done: (now, start) =>
        now.flags.contains('real-result') &&
        !identical(now.result, start.result),
  ),
  TutorialStep(
    'real-plot',
    5,
    (l) => l.tutRealPlotTitle,
    (l) => l.tutRealPlotText,
    targets: const ['tut-plot'],
  ),
  TutorialStep(
    'noise-spectrum',
    5,
    (l) => l.tutNoiseTitle,
    (l) => l.tutNoiseText,
    targets: const ['tut-run-spectrum', 'tut-inspector'],
    done: (now, start) =>
        now.resultMode == 'spectrum' && !identical(now.result, start.result),
  ),
  TutorialStep(
    'noise-read',
    5,
    (l) => l.tutNoiseReadTitle,
    (l) => l.tutNoiseReadText,
    targets: const ['noise-sources', 'tut-inspector'],
  ),
  TutorialStep(
    'noise-ac',
    5,
    (l) => l.tutNoiseAcTitle,
    (l) => l.tutNoiseAcText,
    targets: const ['tut-run-ac', 'tut-inspector'],
    done: (now, start) =>
        now.resultMode == 'ac' && !identical(now.result, start.result),
  ),
  TutorialStep('end', 5, (l) => l.tutEndTitle, (l) => l.tutEndText),
];
