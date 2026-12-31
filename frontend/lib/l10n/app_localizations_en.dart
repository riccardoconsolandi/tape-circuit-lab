// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get externalAnalysisTitle => 'AI analysis';

  @override
  String get externalAnalysisFailed => 'Analysis failed';

  @override
  String get externalAnalysisDetails => 'Result details';

  @override
  String get schematic => 'Schematic';

  @override
  String get breadboard => 'Breadboard';

  @override
  String get perfboard => 'Perfboard';

  @override
  String get stripboard => 'Stripboard';

  @override
  String get signalLab => 'Signal Lab';

  @override
  String get language => 'Language';

  @override
  String get systemDefault => 'System default';

  @override
  String get italian => 'Italiano';

  @override
  String get english => 'English';

  @override
  String get select => 'Select';

  @override
  String get wire => 'Wire';

  @override
  String get ground => 'Ground';

  @override
  String get resistor => 'Resistor';

  @override
  String get capacitor => 'Capacitor';

  @override
  String get inductor => 'Inductor';

  @override
  String get voltageSource => 'Voltage source';

  @override
  String get currentSource => 'Current source';

  @override
  String get diode => 'Diode';

  @override
  String get transistor => 'Transistor';

  @override
  String get potentiometer => 'Potentiometer';

  @override
  String get operationalAmplifier => 'Operational amplifier';

  @override
  String get switchComponent => 'Switch';

  @override
  String get connector => 'Connector';

  @override
  String get transformer => 'Transformer';

  @override
  String get guideR =>
      'Resistor\nLimits current and converts electrical energy into heat.\nFor an ideal linear resistor: V = R·I; absorbed power P = V·I.';

  @override
  String get guideC =>
      'Capacitor\nStores energy in an electric field and can couple or filter signals.\nFor constant capacitance: i = C·dv/dt; stored energy E = ½C·V².';

  @override
  String get guideL =>
      'Inductor\nStores energy in a magnetic field and opposes changes in current.\nFor constant inductance: v = L·di/dt; stored energy E = ½L·I².';

  @override
  String get guideV =>
      'Voltage source\nSets a specified voltage between its terminals. An ideal source has no current limit; real supplies do.';

  @override
  String get guideI =>
      'Current source\nSets a specified current through its terminals. An ideal source has unlimited voltage compliance; real sources do not.';

  @override
  String get guideD =>
      'Diode\nA semiconductor junction that conducts asymmetrically and can rectify or clip signals. Its current depends nonlinearly on voltage, temperature and model.';

  @override
  String get guideQ =>
      'BJT\nA bipolar transistor can amplify or switch. Collector current depends on base-emitter voltage and operating region; gain is not a universal constant.';

  @override
  String get guideJ =>
      'JFET\nA junction field-effect transistor controls channel current with gate-source voltage. Its behavior depends on bias and the selected model.';

  @override
  String get guideM =>
      'MOSFET\nA field-effect transistor controls channel current via gate voltage. Threshold is not the voltage for full conduction; device models and ratings matter.';

  @override
  String get guideP =>
      'Potentiometer\nAn adjustable resistive divider. Under load, the output depends on both resistance and the connected circuit.';

  @override
  String get guideW =>
      'LM3914 LED bar driver\nTen LEDs light in equal voltage steps, as a bar or a single dot. TI no longer makes it: check where you can get one.';

  @override
  String get guideU =>
      'Operational amplifier\nAmplifies differential input voltage, often with feedback. Ideal models omit limitations such as supply rails, bandwidth and output current.';

  @override
  String get guideA =>
      'Dual powered op amp\nAn amplifier with explicit power connections. Its behavior and limits depend on the chosen model and supply.';

  @override
  String get guideS =>
      'Switch\nChanges connectivity between terminals. Idealized models may omit contact resistance, bounce and voltage/current ratings.';

  @override
  String get guideK =>
      'Connector\nDefines external electrical terminals. Check the physical pinout and ratings before assembly.';

  @override
  String get guideF =>
      'Transformer\nCoupled windings transfer energy through magnetic flux. Induced voltage follows Faraday’s law; models can omit saturation and losses.';

  @override
  String get guideT =>
      'Triode\nA vacuum tube uses grid voltage to control plate current. Model behavior depends on bias; real tube circuits can contain dangerous voltages.';

  @override
  String get guideH =>
      'Multisection tube\nA virtual multi-terminal tube model. Check its model assumptions and pin mapping; real circuits can contain dangerous voltages.';

  @override
  String get guideX =>
      'Subcircuit\nA reusable circuit block. Its behavior, terminals and limitations depend on the selected model.';

  @override
  String get paletteHint =>
      'Hover over an element to learn its purpose and principles.';

  @override
  String get newAction => 'New';

  @override
  String get saveAction => 'Save';

  @override
  String get openAction => 'Open';

  @override
  String get modelsAction => 'Models';

  @override
  String get undoAction => 'Undo';

  @override
  String get redoAction => 'Redo';

  @override
  String get presentAction => 'Present';

  @override
  String get exitAction => 'Exit';

  @override
  String get annotateAction => 'Annotate';

  @override
  String get examplesMenu => 'Examples';

  @override
  String get helpTitle => 'Getting started';

  @override
  String get helpSearch => 'Search the guide';

  @override
  String get helpNoResults => 'No matching topics';

  @override
  String get helpStartTitle => 'Create, open and save a project';

  @override
  String get helpStartBody =>
      'File → New clears the drawing and Examples loads a ready circuit: both replace the current draft, and Undo brings it back. Home lists saved projects and first examples.\nSave stores a named snapshot (letters, digits, - and _). File → Open lists them. Saving under a used name asks before replacing the copy; Save as… starts from an empty name.\nThe current draft is kept automatically, also after quitting.';

  @override
  String get helpEditTitle => 'Place, select, move and rotate parts';

  @override
  String get helpEditBody =>
      'In Schematic open a folder on the left and choose a part, or press its letter: R resistor, C capacitor, L inductor, V and I sources, D diode, Q transistor, and so on; each letter is shown in the list. The symbol follows the pointer and every click places one. Space or ⌘R rotates it. Esc or the right button puts it down.\nWith Select, click a part to inspect it and drag it to move it. Drag on empty space to select an area, ⌘A selects everything: then drag one part to move them all. Space or ⌘R rotates the selection, Delete removes it. Shift+click adds or removes a part.\nThe wheel or a pinch zooms at the pointer, two fingers or a right-button drag move the sheet. ⌘0 fits the circuit; the same commands are at the bottom right.\nMoving the drawing never changes the electrical connections.';

  @override
  String get helpSimulationTitle => 'Operating point';

  @override
  String get helpSimulationBody =>
      'OP computes the steady DC voltages and currents, with capacitors open and inductors shorted. Start here with transistors: if the bias is wrong, every other analysis will be too.\nOhm’s law V = R·I and power P = V·I link the numbers.\nResults appear on the schematic next to the nets, with the region of each transistor: active, saturation or cutoff. In the analysis panel, Device curves draws the output characteristics of one part, with the load line set by the rest of the circuit. The load line neglects the base current.';

  @override
  String get helpAudioTitle => 'Import, simulate and compare audio';

  @override
  String get helpAudioBody =>
      'Open Signal lab → Audio. Choose the driving source and the peak voltage that full scale represents, then Load and simulate a WAV. Up to 48,000 samples are processed offline, not in real time.\nYou can set the source resistance, the oversampling (more points, less aliasing, longer wait) and the rate of the resulting WAV.\nPlay original and processed to compare them: A/B uses one common gain, so the level difference is real. After changing the circuit use Resimulate WAV: the old result is no longer current. Playback volume is not the simulated voltage; start low.';

  @override
  String get helpPhysicalTitle =>
      'Build a breadboard, perfboard, stripboard or turret board';

  @override
  String get helpPhysicalBody =>
      'Choose the board, then Generate, or New and place parts by hand with Place. Drag to move; Rotate, Lock and Package are in the bar. On a stripboard, Add cut interrupts a track between two holes.\nFor tube and high-voltage circuits use the turret board: parts go between turrets, tubes and transformers on the chassis. Options holds the minimum distance between nets, which you take from the applicable standard.\nValidate compares the copper with the schematic and finds shorts and missing links. As wired OP simulates what the board really connects.\nAlways check pinout, polarity and ratings on the real part. The program does not certify the safety of mains or high-voltage circuits.';

  @override
  String get helpAiTitle => 'Connect an AI or MCP client';

  @override
  String get helpAiBody =>
      'External access is off until you turn it on with External access in the area row. Choose Read and simulate, or allow changes too, then copy the entry for Codex or Claude into the client configuration.\nThe client works on the project open here: its changes appear in this window and Undo reverts them. If you both edit, the older request is refused. Turning access off revokes it at once. Save before letting a client edit, and check its results.';

  @override
  String get exampleMore => 'More examples…';

  @override
  String get exampleRc => 'RC low-pass filter';

  @override
  String get exampleDivider => 'Voltage divider';

  @override
  String get exampleHighpass => 'RC high-pass filter';

  @override
  String get exampleBjt => 'Transistor amplifier';

  @override
  String get exampleClip => 'Diode clipper';

  @override
  String get exampleFuzz => 'Fuzz stage';

  @override
  String get exampleOpamp => 'Non-inverting op-amp';

  @override
  String get examplePot => 'Potentiometer';

  @override
  String get boardMenu => 'Board';

  @override
  String get viewMenu => 'View';

  @override
  String get setupMenu => 'Setup';

  @override
  String get analysisHeading => 'Analysis';

  @override
  String get optionsAction => 'Options';

  @override
  String get runAction => 'Run';

  @override
  String get inspectorHint =>
      'Select a component to edit it. Drag it to move it, or drag on empty space to select an area. Click a pin to probe, a wire to select it.';

  @override
  String get guideSelect =>
      'Select and inspect a component. Drag it to change its position without changing its electrical connections.';

  @override
  String get guideWire =>
      'Connect two terminals to the same electrical node. Kirchhoff’s current law states that the algebraic sum of currents at a node is zero.';

  @override
  String get guideGround =>
      'Reference node for circuit voltages. Choosing a reference does not by itself provide protective earth or make a circuit safe.';

  @override
  String get guideOp =>
      'Operating point: solves the DC voltages and currents for the selected models and bias conditions.';

  @override
  String get guideAc =>
      'AC analysis: computes the small-signal frequency response about the DC operating point. It is not a large-signal distortion analysis.';

  @override
  String get guideTran =>
      'Transient analysis: follows voltages and currents over time using the circuit models and the specified stimulus.';

  @override
  String get labTitle => 'Signal lab & export';

  @override
  String get labAnalysis => 'Analysis';

  @override
  String get labAudio => 'Audio';

  @override
  String get labExport => 'Export';

  @override
  String get labFrequency => 'Sine frequency';

  @override
  String get labAmplitude => 'Peak / full scale';

  @override
  String get labTone2 => 'Second tone';

  @override
  String get labOffset => 'DC offset';

  @override
  String get labSettling => 'Settling cycles';

  @override
  String get labWav =>
      'Offline processing, up to 48,000 samples. A and B are played with the same gain.';

  @override
  String get labStartFrame => 'Start frame';

  @override
  String get labLength => 'Length';

  @override
  String get labRemoveDc => 'Remove wet DC';

  @override
  String get labLoad => 'Load & simulate';

  @override
  String get labResimulate => 'Resimulate WAV';

  @override
  String get labClose => 'Close';

  @override
  String get labCancelJob => 'Cancel job';

  @override
  String get labDrive => 'Drive source';

  @override
  String get labLoop => 'Loop';

  @override
  String get labVolume => 'Volume';

  @override
  String get labStop => 'Stop';

  @override
  String get labPause => 'Pause';

  @override
  String get labResume => 'Resume';

  @override
  String get validateAction => 'Validate';

  @override
  String get importZip => 'Import ZIP';

  @override
  String get exportZip => 'Export ZIP';

  @override
  String get exportZipResults => 'Export ZIP + results';

  @override
  String get exportFolder => 'Export folder…';

  @override
  String get askSave => 'Ask where to save';

  @override
  String get importJson => 'Import JSON';

  @override
  String get copyJson => 'Copy JSON';

  @override
  String get recoverAction => 'Recover';

  @override
  String get clearWav => 'Clear stored WAV';

  @override
  String get splitToggle => 'Split view on or off';

  @override
  String get dedicatedWindow => 'Open dedicated window';

  @override
  String get liveSettings => 'Live settings';

  @override
  String get resetZoom => 'Reset zoom';

  @override
  String get fitWindow => 'Fit to window';

  @override
  String get toggleLibrary => 'Toggle library';

  @override
  String get toggleInspector => 'Toggle inspector';

  @override
  String get acRange => 'AC range';

  @override
  String get transientSource => 'Transient source';

  @override
  String get rotateAction => 'Rotate';

  @override
  String get duplicateAction => 'Duplicate';

  @override
  String get deleteAction => 'Delete';

  @override
  String get importModel => 'Import model';

  @override
  String get packagePinout => 'Package & pinout';

  @override
  String get toleranceRatings => 'Tolerance & ratings';

  @override
  String get modelCatalog => 'Model catalog';

  @override
  String get reducedDcTeachingSets => 'Reduced DC teaching sets · NPN';

  @override
  String get modelCatalogDisclaimer =>
      'No verified vendor decks or experimental validation. Other built-in devices use ideal or generic models.';

  @override
  String get unavailableModels => 'Unavailable models';

  @override
  String get changeTubeTerminalMap => 'Change tube terminal map';

  @override
  String get tubeTerminalMapWarning =>
      'The new tube has a different terminal map. It will be disconnected for rewiring. Undo restores the previous type and wiring.';

  @override
  String get changeType => 'Change type';

  @override
  String probeAction(String terminal) {
    return 'Probe $terminal';
  }

  @override
  String get probeMeasuring => 'Measuring…';

  @override
  String get probeFailed => 'Measurement failed';

  @override
  String get probeNoData => 'No measurement';

  @override
  String get probeNoInput => 'Gain unavailable: input not observed';

  @override
  String get probeNoSignal => 'No signal at this node: the gain is zero';

  @override
  String get probeTimeView => 'Time view';

  @override
  String get probeFrequencyView => 'Frequency view';

  @override
  String probeReference(String node) {
    return 'Compared with: $node ▾';
  }

  @override
  String probeReferenceSource(String node) {
    return 'source ($node)';
  }

  @override
  String get probeReferenceHelp =>
      'Node the output is compared with. The source still drives the circuit.';

  @override
  String get probeReferencePick => 'Click on the schematic…';

  @override
  String get probeReferencePicking => 'Click a node on the schematic';

  @override
  String probeReferenceFlat(String node) {
    return 'Node $node carries almost no signal: choose another one.';
  }

  @override
  String get probeReferenceGone =>
      'That node no longer exists: choose another one.';

  @override
  String get probeGround => 'Ground cannot be measured';

  @override
  String get probeNoSource => 'No stimulus source to use as input';

  @override
  String get probeSourceUnavailable =>
      'The configured stimulus source is unavailable';

  @override
  String get probeDifferentialUnsupported =>
      'Differential source input is not supported yet';

  @override
  String get probeSourceGround => 'Source positive node is ground';

  @override
  String probeRcLowPass(String parts) {
    return 'Candidate RC low-pass ($parts)';
  }

  @override
  String get boardSelectHint => 'Select a part or inspect a hole.';

  @override
  String get boardChanged =>
      'Circuit changed • select a part or inspect a hole.';

  @override
  String get boardWorking => 'Working…';

  @override
  String get boardUpdated => 'Updated • run Validate to check this revision';

  @override
  String get boardUnpowered =>
      'Unpowered continuity checks only • no safety certification';

  @override
  String get boardChooseFirst => 'Choose a part first';

  @override
  String get boardSaveCancelled => 'Save cancelled';

  @override
  String get boardNoIssues =>
      'No reported issues. Check actual package and ratings before use.';

  @override
  String get boardCancel => 'Cancel';

  @override
  String get boardClose => 'Close';

  @override
  String get boardApply => 'Apply';

  @override
  String get boardOptionsPrompt => 'Board options • applied on New or Generate';

  @override
  String get boardExport => 'Export';

  @override
  String get boardNew => 'New';

  @override
  String get boardUseOptions => 'Use options';

  @override
  String get boardReplaceTitle => 'Replace layout?';

  @override
  String get boardReplaceBody =>
      'Current placements and wiring will be cleared.';

  @override
  String get boardOptions => 'Options';

  @override
  String get boardPackages => 'Packages';

  @override
  String get boardShow3d => 'Show 3D';

  @override
  String get boardHide3d => 'Hide 3D';

  @override
  String get boardValidate => 'Validate';

  @override
  String get boardInspect => 'Inspect';

  @override
  String get boardPan => 'Pan';

  @override
  String get boardPlace => 'Place';

  @override
  String get boardAddJumper => 'Add jumper';

  @override
  String get boardRemoveJumper => 'Remove jumper';

  @override
  String get boardAddSolder => 'Add solder';

  @override
  String get boardRemoveSolder => 'Remove solder';

  @override
  String get boardAddCut => 'Add cut';

  @override
  String get boardAreaTitle => 'Occupied area';

  @override
  String get boardAreaOverlay => 'Indicative outline · not a cut plan';

  @override
  String get boardAreaHide => 'Hide outline';

  @override
  String get boardAreaEmpty =>
      'There are no placed terminals, wires, solder links or cuts to measure.';

  @override
  String get boardAreaHoles => 'Occupied extent (columns × rows)';

  @override
  String get boardAreaCentres => 'Distance between outer hole centres';

  @override
  String get boardAreaEnvelope =>
      'Indicative envelope including component bodies';

  @override
  String get boardAreaMargin => 'Illustrative edge margin';

  @override
  String get boardAreaUnknown => 'External or unknown dimensions';

  @override
  String get boardAreaExceeds =>
      'The estimated envelope extends beyond the current board.';

  @override
  String get boardAreaDisclaimer =>
      'Estimate only: verify actual component dimensions, wire routes, copper continuity, edge margins and material tolerances before cutting. The layout has not been changed or certified.';

  @override
  String get boardRemoveCut => 'Remove cut';

  @override
  String get boardTop => 'Top';

  @override
  String get boardBottom => 'Bottom';

  @override
  String get boardCopper => 'Copper';

  @override
  String get boardPart => 'Part';

  @override
  String get boardPackage => 'Package';

  @override
  String get boardRotate => 'Rotate';

  @override
  String get boardLock => 'Lock';

  @override
  String get boardUnlock => 'Unlock';

  @override
  String get boardSpan => 'Span';

  @override
  String get boardUnplace => 'Unplace';

  @override
  String get boardPinout => 'Pinout';

  @override
  String get boardOptimize => 'Optimize';

  @override
  String get boardAssembly => 'Assembly';

  @override
  String get boardEndGuide => 'End guide';

  @override
  String get boardAsWired => 'As wired OP';

  @override
  String get boardCircuitEdit => 'Circuit edit';

  @override
  String get boardAdoptTitle => 'Adopt physical connections?';

  @override
  String get boardAdoptBody =>
      'Replace schematic connectivity with this layout. Layout edits alone never change the schematic.';

  @override
  String get boardResetView => 'Reset view';

  @override
  String get boardBack => 'Back';

  @override
  String get boardDone => 'Done';

  @override
  String get boardReopen => 'Reopen';

  @override
  String get boardNext => 'Next';

  @override
  String get boardExpand => 'Expand board';

  @override
  String get boardEmpty =>
      'Create a board or generate a layout.\nCheck package, polarity and ratings before assembly.';

  @override
  String get boardInfo => 'Info';

  @override
  String get boardPhysicalValidation => 'Physical validation';

  @override
  String get boardAsWiredTitle => 'As wired • operating point';

  @override
  String get boardUnchecked => 'Unchecked';

  @override
  String get boardNeedsAttention => 'Layout needs attention';

  @override
  String get boardConnectivityValid => 'Connectivity valid';

  @override
  String get boardConnectivityUnchecked => 'Connectivity unchecked';

  @override
  String get boardRatings => 'Ratings';

  @override
  String get boardAssemblyVerified => 'Assembly verified';

  @override
  String get boardAssemblyUnverified => 'Assembly unverified';

  @override
  String get boardRunValidate => 'Run Validate to check the layout.';

  @override
  String get boardComponents => 'components';

  @override
  String get boardSolderLayer => 'solder';

  @override
  String get boardCopperLayer => 'copper';

  @override
  String get boardCutsLayer => 'cuts';

  @override
  String get boardJumpersLayer => 'jumpers';

  @override
  String get boardBomLayer => 'BOM';

  @override
  String get boardProjectLayer => 'project';

  @override
  String get boardAssemblyLayer => 'assembly';

  @override
  String get boardWiringLayer => 'wiring';

  @override
  String boardGenerate(String board) {
    return 'Generate $board Layout';
  }

  @override
  String boardTool(String tool) {
    return 'Tool • $tool';
  }

  @override
  String boardFromHole(String hole) {
    return 'From $hole • select the second hole';
  }

  @override
  String boardClickHole(String part) {
    return 'Click a hole for $part';
  }

  @override
  String boardPackageChosen(String part, String package) {
    return '$part: $package. Click a hole or generate the layout.';
  }

  @override
  String boardSaved(String name) {
    return 'Saved $name';
  }

  @override
  String boardPending(String settings) {
    return 'Pending board • $settings';
  }

  @override
  String boardProgress(String done, String total, String step, String text) {
    return '$done/$total done • Step $step/$total  $text';
  }

  @override
  String get boardRatingScreened => 'screened';

  @override
  String get boardRatingNotRated => 'not-rated';

  @override
  String get boardRatingNotRun => 'not-run';

  @override
  String probeRcHighPass(String parts) {
    return 'Possible RC high-pass ($parts)';
  }

  @override
  String probeDivider(String parts) {
    return 'Possible voltage divider ($parts)';
  }

  @override
  String probeClipper(String parts) {
    return 'Possible diode clipping network ($parts)';
  }

  @override
  String probeInverting(String parts) {
    return 'Possible inverting amplifier ($parts)';
  }

  @override
  String probeNonInverting(String parts) {
    return 'Possible non-inverting amplifier ($parts)';
  }

  @override
  String probeBuffer(String parts) {
    return 'Possible buffer ($parts)';
  }

  @override
  String probeCommonEmitter(String parts) {
    return 'Possible common-emitter stage ($parts)';
  }

  @override
  String probeFollower(String parts) {
    return 'Possible emitter follower ($parts)';
  }

  @override
  String get theme => 'Theme';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get uiMode => 'Mode';

  @override
  String get uiBeginner => 'Beginner';

  @override
  String get uiExpert => 'Expert';

  @override
  String get beginnerPick =>
      'Select a component to learn what it does and what it is connected to.';

  @override
  String beginnerValue(String value) {
    return 'Value: $value';
  }

  @override
  String beginnerConnection(String terminal, String node, String others) {
    return 'Terminal $terminal → node $node, with $others';
  }

  @override
  String beginnerAlone(String terminal, String node) {
    return 'Terminal $terminal → node $node, nothing else connected';
  }

  @override
  String get beginnerVoltages => 'Voltages';

  @override
  String get beginnerVoltagesHint =>
      'Resting voltage of each node (DC operating point).';

  @override
  String get beginnerCurrents => 'Currents and consumption';

  @override
  String get beginnerCurrentsHint =>
      'Currents and power at the DC operating point.';

  @override
  String get beginnerResponse => 'Frequency response';

  @override
  String get beginnerResponseHint =>
      'How much of each frequency passes, and its phase (AC).';

  @override
  String get beginnerTime => 'Signal over time';

  @override
  String get beginnerTimeHint => 'The waveform at the chosen node (transient).';

  @override
  String get beginnerSound => 'Sound and distortion';

  @override
  String get beginnerSoundHint =>
      'Spectrum, THD and listening in the signal lab.';

  @override
  String get beginnerAssembly =>
      'To build it, open Breadboard, Perfboard or Stripboard and follow the assembly steps. Check ratings first.';

  @override
  String get uiCancel => 'Cancel';

  @override
  String get uiApply => 'Apply';

  @override
  String get uiClose => 'Close';

  @override
  String get uiStop => 'Stop';

  @override
  String get uiHide => 'Hide';

  @override
  String get uiClear => 'Clear';

  @override
  String get uiFlipH => 'Flip H';

  @override
  String get uiFlipV => 'Flip V';

  @override
  String get uiGang => 'Gang';

  @override
  String get uiPreferred => 'Standard values';

  @override
  String get uiType => 'Type';

  @override
  String get uiTubeType => 'Tube type (virtual)';

  @override
  String get uiLabExport => 'Lab / Export';

  @override
  String get realConditions => 'Real conditions';

  @override
  String get realConditionsHelp =>
      'Hum, mains, wiring and the noise of the parts, set in Hum and grounding. TRAN, AC, spectrum and noise show the disturbances; the other analyses use the real supply. Each result says what was applied.';

  @override
  String get conditionSupply => 'real mains supply';

  @override
  String conditionsApplied(String list) {
    return 'Real conditions applied: $list.';
  }

  @override
  String conditionsIgnored(String list) {
    return 'Not applied to this analysis: $list.';
  }

  @override
  String get conditionsNone =>
      'Real conditions: nothing acts on this analysis.';

  @override
  String get realSettings => 'Real condition settings…';

  @override
  String get conditionsNoHum =>
      'With these settings the hum is zero: there is no mains supply, nearby cable or transformer.';

  @override
  String get realIdeal => 'ideal';

  @override
  String get realReal => 'real';

  @override
  String get humMarksClose => 'Hide hum marks';

  @override
  String get uiHum => 'Hum and grounding…';

  @override
  String get uiCopyNetlist => 'Copy netlist';

  @override
  String get uiCopyRows => 'Copy rows';

  @override
  String get uiCopyLog => 'Copy log';

  @override
  String get uiFreezeA => 'Freeze A';

  @override
  String get uiClearRef => 'Clear ref';

  @override
  String get uiPinTrace => 'Pin trace';

  @override
  String get uiEnlargeResults => 'Enlarge';

  @override
  String get uiRestoreResults => 'Restore';

  @override
  String get uiReady => 'Ready';

  @override
  String get uiWorking => 'Working…';

  @override
  String get uiSaved => 'Saved';

  @override
  String get uiConnecting => 'Connecting…';

  @override
  String uiApplyTo(String id) {
    return 'Apply to $id';
  }

  @override
  String uiPartsSelected(String count) {
    return '$count parts selected';
  }

  @override
  String uiSwitch(String state) {
    return 'Switch $state';
  }

  @override
  String get uiLiveTitle => 'Live Simulation';

  @override
  String get uiLiveHint =>
      'Fast analyses first. Sliders commit on release. Audio reuses the source attached to the circuit.';

  @override
  String uiDebounce(String ms) {
    return 'Debounce  $ms ms';
  }

  @override
  String get uiOpTitle => 'Operating point • current enters terminal';

  @override
  String get uiAbsorbed => 'Absorbed power';

  @override
  String get ui3dNotice =>
      '3D view • positions beside the board and wire routes are indicative';

  @override
  String get ui3dReset => 'Reset camera';

  @override
  String get ui3dFocus => 'Focus selection';

  @override
  String get ui3dChoose => 'Choose a board view';

  @override
  String get ui3dView => 'View';

  @override
  String get ui3dProjection => 'Projection';

  @override
  String get ui3dOrthographic => 'Orthographic';

  @override
  String get ui3dPerspective => 'Perspective';

  @override
  String get ui3dIsometric => 'Isometric';

  @override
  String get ui3dTop => 'Top';

  @override
  String get ui3dBottom => 'Bottom';

  @override
  String get ui3dFront => 'Front';

  @override
  String get ui3dBack => 'Back';

  @override
  String get ui3dLeft => 'Left';

  @override
  String get ui3dRight => 'Right';

  @override
  String ui3dJumper(String from, String to) {
    return 'Jumper: $from → $to';
  }

  @override
  String get layoutDesign => 'Layout: circuit design';

  @override
  String get layoutAnalysis => 'Layout: scientific analysis';

  @override
  String get layoutAudio => 'Layout: audio processing';

  @override
  String get layoutAssembly => 'Layout: physical assembly';

  @override
  String get layoutPresentation => 'Layout: presentation';

  @override
  String get layoutReset => 'Reset layout';

  @override
  String get ui3dMode => 'Mode';

  @override
  String get ui3dModeTip => 'Choose how component bodies are drawn';

  @override
  String get ui3dModeNormal => 'Normal';

  @override
  String get ui3dModeXray => 'X-ray';

  @override
  String get ui3dModeWiring => 'Wiring';

  @override
  String get ui3dModeFocus => 'Component focus';

  @override
  String stepPrepare(String board, String pitch) {
    return 'Prepare the $board with power disconnected. Check pitch $pitch mm, contact groups, lead fit, polarity and ratings. Connectivity is not safety certification.';
  }

  @override
  String stepWarning(String detail) {
    return 'Check before installation. $detail';
  }

  @override
  String stepCut(String a, String z) {
    return 'Break copper between $a and $z. Verify isolation before linking.';
  }

  @override
  String get stepActionInsert => 'Insert';

  @override
  String get stepActionWire => 'Wire external';

  @override
  String stepTerminal(
    String number,
    String label,
    String terminal,
    String hole,
  ) {
    return '$number $label ($terminal) to $hole';
  }

  @override
  String stepInsert(
    String action,
    String id,
    String value,
    String units,
    String name,
    String rotation,
    String orientation,
    String terminals,
    String polarity,
  ) {
    return '$action $id $value $units · $name · $rotation°. $orientation. $terminals. $polarity Check each terminal.';
  }

  @override
  String stepSolder(String id, String holes) {
    return 'Solder $id at $holes. Inspect for bridges.';
  }

  @override
  String get stepJoinSolder => 'Join by solder';

  @override
  String get stepJoinJumper => 'Run insulated jumper';

  @override
  String get stepSolderEndpoints => 'Solder endpoints. ';

  @override
  String stepJoin(String action, String a, String z, String endpoints) {
    return '$action from $a to $z. ${endpoints}Check continuity.';
  }

  @override
  String stepContinuity(String holes) {
    return 'With power disconnected check continuity across $holes.';
  }

  @override
  String stepBridges(String holes) {
    return 'Check for unintended bridges between distinct nets represented by $holes. Allow for paths through components. Verify independently before power.';
  }

  @override
  String get ui3dModePinout => 'Pinout';

  @override
  String get workflowGuide => 'Workflow guide';

  @override
  String get workflowDesign => 'Design';

  @override
  String get workflowSimulate => 'Simulate';

  @override
  String get workflowListen => 'Listen';

  @override
  String get workflowPrototype => 'Prototype';

  @override
  String get workflowValidate => 'Validate';

  @override
  String get workflowBuild => 'Build';

  @override
  String get workflowShow => 'Show workflow guide';

  @override
  String get workflowHide => 'Hide workflow guide';

  @override
  String get cutTitle => 'Board size and cut';

  @override
  String get cutMargin => 'Margin around holes and bodies';

  @override
  String get cutTolerance => 'Extra material per cut side';

  @override
  String get cutInvalidNumber =>
      'Enter a margin from 0 to 50 mm and an allowance from 0 to 10 mm.';

  @override
  String get cutFinished => 'Finished board';

  @override
  String get cutHoles => 'holes';

  @override
  String get cutRough => 'Rough cut, before filing';

  @override
  String get cutEdgeDistance => 'Outermost hole centre to edge';

  @override
  String get cutSides => 'Sides to cut';

  @override
  String get cutNone => 'None, the board already has this size';

  @override
  String get cutLeft => 'left';

  @override
  String get cutRight => 'right';

  @override
  String get cutTop => 'top';

  @override
  String get cutBottom => 'bottom';

  @override
  String get cutMissingDimensions => 'Unknown body dimensions, not included';

  @override
  String get cutExternalParts => 'Parts mounted off the board, not included';

  @override
  String get cutWirePaths => 'Path of external wires not defined';

  @override
  String get cutIndicative => 'Indicative dimensions, measure the real part';

  @override
  String get cutOverlap => 'Overlapping bodies';

  @override
  String get cutJumperCrosses => 'Jumper passes over a body';

  @override
  String get cutMarginLimited => 'The requested margin does not fit on';

  @override
  String get cutBeyondEdge => 'A body extends beyond the edge on';

  @override
  String get cutNotValid =>
      'The layout does not pass validation: fix it before cutting';

  @override
  String get cutDisclaimer =>
      'Cuts fall midway between two rows of holes. This is an estimate from the stored geometry, not a certification: measure the board, the parts and the kerf of your tool first.';

  @override
  String get cutShow => 'Show outline';

  @override
  String get cutOutline => 'Proposed cut';

  @override
  String get cutApply => 'Resize the board…';

  @override
  String get cutConfirmAction => 'Confirm resize';

  @override
  String get cutConfirm =>
      'Only empty rows and columns are removed. Parts, links, track cuts and nets are kept, but holes are renamed from A1 and assembly progress restarts. Undo restores the board.';

  @override
  String get cutApplied => 'Board resized • Undo restores it';

  @override
  String get cutOccupiedRows => 'Occupied rows';

  @override
  String get cutCompatible => 'Compatible sizes (points)';

  @override
  String get cutNoPreset => 'None of the presets';

  @override
  String get cutBreadboardNote =>
      'A breadboard is never cut: choose a compatible size. The layout has not been changed.';

  @override
  String get cutLayer => 'cut plan';

  @override
  String get areaSection => 'Areas';

  @override
  String get areaTitle => 'Area of the schematic';

  @override
  String get areaNew => 'New area';

  @override
  String get areaEdit => 'Edit';

  @override
  String get areaDelete => 'Delete';

  @override
  String get areaFit => 'Fit to selection';

  @override
  String get areaName => 'Name';

  @override
  String get areaColour => 'Colour';

  @override
  String get areaBorder => 'Border';

  @override
  String get areaSave => 'Save';

  @override
  String get areaBlue => 'Blue';

  @override
  String get areaGreen => 'Green';

  @override
  String get areaViolet => 'Violet';

  @override
  String get areaPink => 'Pink';

  @override
  String get areaAmber => 'Amber';

  @override
  String get areaRed => 'Red';

  @override
  String get areaGrey => 'Grey';

  @override
  String get areaThin => 'Thin';

  @override
  String get areaThick => 'Thick';

  @override
  String get areaDashed => 'Dashed';

  @override
  String get accessMenu => 'External access';

  @override
  String get accessWorking => 'The AI is still working';

  @override
  String get accessTitle => 'External access for AI and MCP clients';

  @override
  String get accessOn => 'External access is on';

  @override
  String get accessOff => 'External access is off';

  @override
  String get accessOffDetail => 'Only this window can use the project';

  @override
  String get accessPermission => 'What the client may do';

  @override
  String get accessRead => 'Read and simulate';

  @override
  String get accessEdit => 'Also modify the project';

  @override
  String get accessReadDetail =>
      'The client can read the circuit, run analyses and request validation, parts lists and exports. It cannot change anything.';

  @override
  String get accessEditDetail =>
      'The client can also change, replace or open projects. Every change is a revision that you can undo.';

  @override
  String get accessSetup => 'Connect a client';

  @override
  String get accessSetupDetail =>
      'Add one of these entries to the client configuration, then restart the client. No password is needed or shown here.';

  @override
  String get accessCopy => 'Copy';

  @override
  String get accessCopied => 'Copied';

  @override
  String accessActivity(String count) {
    return 'External requests: $count';
  }

  @override
  String get accessLimits =>
      'Access works only on this Mac, gets a new credential each time you turn it on, and ends when you turn it off or quit. Turning it off also stops the analyses started by the client. It is not a barrier against other programs running under your own user account, which can read your files.';

  @override
  String get helpRecoverTitle => 'Undo, recover, import and export';

  @override
  String get helpRecoverBody =>
      'Undo and Redo move through the changes, including those made by an external client. File → Recover lists earlier revisions, shows how each differs from the current circuit and restores one as a new one, so nothing is lost.\nFile → Export ZIP writes a portable project; Export ZIP + results adds netlists and tables with checksums. File → Import ZIP or Import JSON replaces the draft.\nFile → Export folder… sets where files are saved.';

  @override
  String get helpFindTitle => 'Where to find commands';

  @override
  String get helpFindBody =>
      'The top bar holds project commands. The row below switches between Home, Schematic, Simulation, the three boards, Assembly, External access and Signal lab. The left list holds the parts; the right panel shows the selected part and the analyses.\nView shows or hides panels and changes the arrangement. Mode → Beginner shows fewer controls on the same project; Expert shows all of them. Rest the pointer on a part or a button for an explanation.';

  @override
  String get helpNodesTitle => 'Connect nodes and ground';

  @override
  String get helpNodesBody =>
      'Choose Wire (W) and click two terminals, or drag from one to the other: they become the same node, that is the same voltage. Wire stays active for the next connection, and it can also start or end on an existing wire. With Select, click one stretch of wire and press Delete to remove only that one. By Kirchhoff’s current law, the currents entering a node add up to zero.\nEvery circuit needs GND, node 0: it is the reference from which voltages are measured, not a protective earth.\nTopology is which terminals share a node; the position on the sheet does not matter. File → Validate finds missing ground and floating nodes.\nThe check lists errors, warnings and information together, and Show selects the part.';

  @override
  String get helpValuesTitle => 'Values, units and model parameters';

  @override
  String get helpValuesBody =>
      'Select a part and edit its value. 10k, 4.7k, 100n and 1u are accepted; m is milli and Meg is mega.\nDiodes, transistors and other devices also have a model, which decides how they behave. Simulation → Models lists the built-in ones: they are reduced or generic teaching models, not verified manufacturer data. Import model reads .lib, .mod, .cir, .spice and .sub files, lists the models that fit the part and ignores every other SPICE directive. Add datasheet notes the name and hash of the PDF next to the source; the file stays where it is.\nThe Zener, LED, Schottky, germanium, PNP and comparator entries use illustrative generic parameters. In Curve family you can compare several values, or several models, of one part.';

  @override
  String get helpFrequencyTitle => 'Frequency response';

  @override
  String get helpFrequencyBody =>
      'Choose the output node, then AC. Gain is output divided by input: in dB it is 20·log10(gain), and −3 dB is about 0.707. Phase is the angle between them.\nFor an ideal RC filter the cutoff is 1/(2πRC). AC treats the circuit as linear around the operating point, so it never shows distortion. Simulation → AC range changes the limits.';

  @override
  String get helpWavesTitle => 'Waveforms, FFT and distortion';

  @override
  String get helpWavesBody =>
      'TRAN follows the voltages in time. Simulation → Transient source chooses step, sine, square or triangle.\nIn Signal lab, FFT splits the periodic signal into harmonics. THD is the root sum of squares of harmonics 2 to 10 divided by the fundamental: it can exceed 100 % when the harmonics together are larger than the fundamental, as in a fuzz. Raise Settling cycles until the result stops changing. IMD uses two tones.\nPulse, ramp and point list are also available. The measurements include 10–90 % transition time, overshoot and maximum slope. In Signal lab you can choose window, number of harmonics, THD+N band and power spectrum. Symbolic H(s) also gives poles, zeros, input impedance and nodal equations for circuits of R, L, C and one voltage source.';

  @override
  String get helpPowerTitle => 'Power and energy';

  @override
  String get helpPowerBody =>
      'Power gives the average and peak for each part: positive is absorbed, negative is delivered. In a complete circuit the total is zero within numerical error.\nEnergy is the integral of power over time. A capacitor stores ½·C·V² and an inductor ½·L·I²; resistors turn it into heat. Real parts also need margin for temperature.';

  @override
  String get helpLiveTitle => 'Live analysis and A/B comparison';

  @override
  String get helpLiveBody =>
      'Simulation → Live settings selects analyses that rerun after each change. A new change cancels the run in progress, and results of an older revision are never shown as current.\nFreeze A keeps the present curve while you change the circuit. Pin trace overlays a reference on the plot.';

  @override
  String get helpProbeTitle => 'Smart Probe';

  @override
  String get helpProbeBody =>
      'Select a component in Schematic and press Probe in the inspector, one button per terminal. The panel shows voltage, gain or waveform computed by ngspice for the current revision, and it can be moved, resized or switched between frequency and time. Open several to compare nodes.\n“Possible low-pass” and similar labels come from the connections only: they are hints. No label means the block was not recognised.';

  @override
  String get helpCutTitle => 'Measure and cut the board';

  @override
  String get helpCutBody =>
      'On a perfboard or stripboard, Size and cut shows occupied holes, the distance between the outermost hole centres, the finished size with margin and the rough size with allowance. Changing the numbers only updates the preview.\nResize the board asks for confirmation, removes only empty rows and columns and can be undone. Export the plan as PDF and check the 10 mm bar on paper. It is an estimate. A breadboard is never cut.';

  @override
  String get helpAssemblyTitle => 'Assembly mode and 3D view';

  @override
  String get helpAssemblyBody =>
      'When the layout is valid, Assembly lists one step at a time: mark it Done to continue. Work with power disconnected and check continuity where asked.\nShow 3D opens the board next to the plan: drag to turn, right-drag to pan, scroll to zoom. Selecting a part in one view selects it in the other, and the current step is highlighted. Bodies are drawn from catalogue sizes when known, otherwise with indicative shapes outlined in amber. Mode shows copper, wiring, one net or an exploded view; possible interference is listed above the scene and is only as reliable as the sizes.';

  @override
  String get helpTruthTitle => 'Simulation, approximation and real measurement';

  @override
  String get helpTruthBody =>
      'Simulated values are computed by ngspice from the models: they are only as good as the models. Approximate values, such as ideal amplifiers or indicative dimensions, are marked as such. Real values come only from an instrument on the finished circuit.\nTolerances, temperature, noise pickup and wiring make a real circuit differ. Nothing here certifies electrical safety.';

  @override
  String ui3dNotReal(String parts) {
    return 'Sizes that are not real, check the maker\'s manual: $parts';
  }

  @override
  String ui3dSizes(String documented, String indicative, String unknown) {
    return 'Body sizes: $documented documented · $indicative indicative · $unknown unknown';
  }

  @override
  String get ui3dInterference => 'Possible interference';

  @override
  String get ui3dModeCopper => 'Copper';

  @override
  String get ui3dModeNet => 'Net highlight';

  @override
  String get ui3dModeExploded => 'Exploded';

  @override
  String get boardExpand3d => '3D only';

  @override
  String get boardShrink3d => '2D and 3D';

  @override
  String get accessStatusRead => 'External access: read';

  @override
  String get accessStatusEdit => 'External access: edit';

  @override
  String get navHome => 'Home';

  @override
  String get navSimulation => 'Simulation';

  @override
  String get navAssembly => 'Assembly';

  @override
  String get homeProject => 'Project';

  @override
  String get homeContinue => 'Continue with the open project';

  @override
  String get homeSaved => 'Saved projects';

  @override
  String get homeNoProjects =>
      'No saved project yet. Use Save to keep one here.';

  @override
  String homeMoreProjects(String count) {
    return 'And $count more: use Open.';
  }

  @override
  String get homeExamples => 'Learn with an example';

  @override
  String get homeHelp => 'Help and settings';

  @override
  String get newConfirm => 'Start a new circuit?';

  @override
  String get newConfirmText =>
      'The open circuit is replaced by an empty one. Undo brings it back; Save keeps it as a project.';

  @override
  String get openChoose => 'Open a saved project';

  @override
  String get recoverChoose => 'Recover a previous revision';

  @override
  String recoverItem(String number) {
    return 'Revision $number';
  }

  @override
  String get recoverNone => 'No earlier revision is stored.';

  @override
  String get settingsMenu => 'Settings';

  @override
  String get simulationMenu => 'Simulation';

  @override
  String get askSaveName => 'Save the project';

  @override
  String get statusRerun => 'Circuit changed • run the analysis again';

  @override
  String get statusRetry => 'The circuit changed meanwhile. Try again.';

  @override
  String statusNet(String net) {
    return 'Net $net';
  }

  @override
  String get plotZoomIn => 'Zoom in';

  @override
  String get plotZoomOut => 'Zoom out';

  @override
  String get plotFit => 'Fit all data (autoscale)';

  @override
  String get plotClearCursors => 'Remove cursors';

  @override
  String get plotCursorHint =>
      'Click to place cursors A and B • scroll to zoom, ⇧ scroll for the vertical scale • drag to pan';

  @override
  String plotColour(String name) {
    return 'Colour of $name';
  }

  @override
  String plotTrace(String name) {
    return 'Show or hide $name';
  }

  @override
  String get statusExportAsk => 'Exports ask where to save';

  @override
  String get statusNoEngine => 'ngspice unavailable';

  @override
  String statusSamples(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count samples',
      one: '1 sample',
    );
    return 'ngspice • $_temp0';
  }

  @override
  String statusExtracted(String board, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count samples',
      one: '1 sample',
    );
    return 'Simulated from the $board • $_temp0';
  }

  @override
  String statusExported(String name) {
    return 'Exported $name';
  }

  @override
  String statusExportFolder(String path) {
    return 'Exports go to $path';
  }

  @override
  String statusTopology(String count) {
    return 'Topology valid • $count nodes';
  }

  @override
  String statusLiveRunning(String mode) {
    return 'Live • $mode running';
  }

  @override
  String statusLiveFailed(String mode) {
    return 'Live • $mode failed';
  }

  @override
  String statusLiveCached(String mode, String count) {
    return 'Live • $mode • $count samples • cached';
  }

  @override
  String statusLiveDone(String mode, String count, String ms) {
    return 'Live • $mode • $count samples • $ms ms';
  }

  @override
  String get uiPause => 'Pause';

  @override
  String get uiPlayTransient => 'Play transient';

  @override
  String get assemblyNeedsBoard =>
      'Generate a valid layout first: assembly steps come from it.';

  @override
  String get askValue => 'SI value · 10k, 100n, 1Meg · M means milli';

  @override
  String get askPosition => 'Wiper fraction • 0 … 1';

  @override
  String get askModel => 'Model name or SPICE .model card';

  @override
  String get askProvenance => 'Model source / license';

  @override
  String get askNet => 'Net label • 0 for ground';

  @override
  String get askNote => 'Annotation or equation';

  @override
  String get askModelSource => 'Source, license and version of this model';

  @override
  String get fieldValue => 'Value';

  @override
  String get fieldPosition => 'Wiper';

  @override
  String get fieldModel => 'Model';

  @override
  String get fieldProvenance => 'Source';

  @override
  String get fieldTurnsRatio => 'Turns ratio';

  @override
  String get fieldCoupling => 'Coupling';

  @override
  String get fieldPrimary => 'Primary resistance';

  @override
  String get fieldSecondary => 'Secondary resistance';

  @override
  String get fieldHeater => 'Heater resistance';

  @override
  String get ratingsTitle => 'tolerance and nominal limits';

  @override
  String get ratingsHelp =>
      'Leave a limit empty when you do not know it: the check will report it as unknown. Values from the datasheet of your own part.';

  @override
  String get ratingsTolerance => 'Tolerance';

  @override
  String get ratingsPower => 'Maximum power';

  @override
  String get ratingsVoltage => 'Maximum voltage';

  @override
  String get ratingsCurrent => 'Maximum current';

  @override
  String get ratingsInvalid =>
      'Enter a positive number, for example 250m or 0.25';

  @override
  String get checkNotRun => 'Run Validate to check the layout.';

  @override
  String get checkProblems => 'Problems to fix';

  @override
  String get checkNominal => 'Nominal values, computed by ngspice at rest';

  @override
  String checkSpan(String value) {
    return 'Largest voltage between two nodes: $value';
  }

  @override
  String checkVoltage(String value) {
    return 'up to $value across it';
  }

  @override
  String checkCurrent(String value) {
    return 'peak $value';
  }

  @override
  String checkPower(String value) {
    return 'dissipates $value';
  }

  @override
  String get checkScope =>
      'Not included: transients, temperature, derating and your own parts.';

  @override
  String get checkBench => 'To check on the bench';

  @override
  String checkIndicative(String parts) {
    return '$parts: indicative dimensions and polarity, compare them with the real part.';
  }

  @override
  String get packageDocumented => 'Documented by a data sheet';

  @override
  String get packageUnverified => 'Not verified: cannot be mounted';

  @override
  String get packageTemplate =>
      'Indicative shape: compare it with the real part';

  @override
  String packagesHidden(int count, String needs) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count packages hidden: not rated for this circuit. Needed $needs',
      one: '1 package hidden: not rated for this circuit. Needed $needs',
    );
    return '$_temp0';
  }

  @override
  String packagesHiddenTransformer(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count packages hidden: turns ratio or direct current in the primary does not suit them',
      one:
          '1 package hidden: turns ratio or direct current in the primary does not suit it',
    );
    return '$_temp0';
  }

  @override
  String packagesHiddenValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count packages hidden: not offered for this value',
      one: '1 package hidden: not offered for this value',
    );
    return '$_temp0';
  }

  @override
  String packageTemperature(String low, String high) {
    return 'Temperature: $low to $high °C';
  }

  @override
  String packageBody(String size) {
    return 'Body: $size mm';
  }

  @override
  String get packageNoBody => 'Body size: unknown';

  @override
  String get packagePins => 'Terminals';

  @override
  String get packagePolarity => 'Polarity';

  @override
  String get packageOrientation => 'Orientation';

  @override
  String get packageLimits => 'Nominal limits';

  @override
  String get packageNoLimits => 'Nominal limits: unknown';

  @override
  String get packageSource => 'Source';

  @override
  String boardContacts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contacts',
      one: '1 contact',
    );
    return '$_temp0';
  }

  @override
  String get exampleRl => 'RL filter';

  @override
  String get exampleRlc => 'RLC resonance';

  @override
  String get examplePnp => 'PNP transistor stage';

  @override
  String get exampleTube => 'Triode stage (virtual)';

  @override
  String get exampleJfet => 'JFET stage';

  @override
  String get exampleMosfet => 'MOSFET stage';

  @override
  String get exampleIdealOpamp => 'Ideal op amp';

  @override
  String get exampleFeedbackFuzz => 'Feedback fuzz';

  @override
  String get exampleTubeScreamer => 'Tube Screamer, audio path';

  @override
  String get exampleTubeScreamerPowered => 'Tube Screamer, powered op amp';

  @override
  String get exampleOhm => 'Ohm’s law';

  @override
  String get exampleDiode => 'Diode curve';

  @override
  String get exampleHalfwave => 'Half-wave rectifier';

  @override
  String get exampleFullwave => 'Bridge rectifier';

  @override
  String get exampleActiveLpf => 'Active low-pass';

  @override
  String get exampleActiveHpf => 'Active high-pass';

  @override
  String get exampleDifferential => 'Difference amplifier';

  @override
  String get exampleBuffer => 'Unity-gain buffer';

  @override
  String get exampleCommonCollector => 'Emitter follower';

  @override
  String get exampleCommonBase => 'Common base';

  @override
  String get exampleTreble => 'Treble booster';

  @override
  String get examplePickup => 'Magnetic pickup';

  @override
  String get exampleCathodeFollower => 'Cathode follower (virtual)';

  @override
  String get exampleTubeClip => 'Triode clipping (virtual)';

  @override
  String get exampleAsymmetric => 'Asymmetric clipping';

  @override
  String get exampleOverdrive => 'Feedback overdrive';

  @override
  String get exampleInverting => 'Inverting amplifier';

  @override
  String get exampleSallenKey => 'Sallen-Key low-pass';

  @override
  String get exampleTone => 'Tone control';

  @override
  String get exampleTwinT => 'Twin-T notch';

  @override
  String get exampleWien => 'Wien network';

  @override
  String get boardJumper => 'Jumper';

  @override
  String get askGang => 'Paired control group';

  @override
  String askOptions(String mode) {
    return '$mode · options';
  }

  @override
  String get errModelSize => 'The model file is larger than 1 MB.';

  @override
  String get errModelSource => 'Model source is required.';

  @override
  String get errLabStale =>
      'Circuit changed while Signal Lab was open. Reopen before storing audio.';

  @override
  String get errLabNoWav => 'Load a WAV in Signal Lab first';

  @override
  String get anOp => 'Operating point';

  @override
  String get anDc => 'DC sweep';

  @override
  String get anNoise => 'Noise';

  @override
  String get anParameter => 'Parameter sweep';

  @override
  String get anTemperature => 'Temperature sweep';

  @override
  String get anImpedance => 'Input impedance';

  @override
  String get anCurrent => 'Source current';

  @override
  String get anDelay => 'Group delay';

  @override
  String get anSensitivity => 'Sensitivity';

  @override
  String labIntro(String source, String probe, String revision) {
    return 'Voltage source $source • probe $probe • revision $revision';
  }

  @override
  String get labUnavailable => 'unavailable';

  @override
  String labSaved(String name) {
    return 'Saved $name';
  }

  @override
  String get labCancelled => 'Cancelled';

  @override
  String get labOpenPanel => 'Open the panel first';

  @override
  String get labClosed => 'Closed';

  @override
  String get labStale =>
      'Circuit changed. Reopen this panel before simulating again.';

  @override
  String labAudioDone(String rate, String frames, String peak, String gain) {
    return '$rate Hz • $frames samples • peak $peak after the anti-alias filter • monitor gain $gain';
  }

  @override
  String get labImdNote => 'CCIF style, RSS of 2nd and 3rd order products';

  @override
  String labDrift(String percent) {
    return 'Cycle drift $percent% · not settled: increase settling cycles.';
  }

  @override
  String get labPeak => 'V peak';

  @override
  String get labSymbolic => 'Symbolic H(s)';

  @override
  String get labDry => 'A · Original';

  @override
  String get labWet => 'B · Processed';

  @override
  String get labPlayingDry => 'Playback started: original';

  @override
  String get labPlayingWet => 'Playback started: processed';

  @override
  String labPlayingOld(String revision, String now) {
    return 'from revision $revision; the circuit is now at revision $now. Reopen this panel to update.';
  }

  @override
  String get labPaused => 'Paused';

  @override
  String get labPlaying => 'Playing';

  @override
  String get labStopped => 'Stopped';

  @override
  String get labRawWav => 'Raw volts WAV';

  @override
  String get labWetWav => 'Processed WAV';

  @override
  String get labCircuitJson => 'Circuit JSON';

  @override
  String get labSchematicPng => 'Schematic PNG';

  @override
  String get labSchematicSvg => 'Schematic SVG';

  @override
  String get labPlotPng => 'Plot PNG';

  @override
  String get labPlotSvg => 'Plot SVG';

  @override
  String get labDataCsv => 'Data CSV';

  @override
  String get labReportJson => 'Report JSON';

  @override
  String get labMix => 'mix';

  @override
  String get labLeft => 'left';

  @override
  String get labRight => 'right';

  @override
  String ui3dWireThrough(String wire, String part) {
    return 'jumper $wire over $part';
  }

  @override
  String get optLog => 'Logarithmic';

  @override
  String get optLinear => 'Linear';

  @override
  String get optStep => 'Step';

  @override
  String get optSine => 'Sine';

  @override
  String get optSquare => 'Square';

  @override
  String get optTriangle => 'Triangle';

  @override
  String get optPulse => 'Single pulse';

  @override
  String get optRamp => 'Ramp';

  @override
  String get optPoints => 'Point list';

  @override
  String get optMetricOp => 'DC voltage';

  @override
  String get optMetricGain => 'Gain at one frequency';

  @override
  String get optMetricCutoff => 'Falling cutoff frequency';

  @override
  String get optFamilyAc => 'Frequency response';

  @override
  String get optFamilyDc => 'DC sweep';

  @override
  String get optFamilyTran => 'Transient analysis';

  @override
  String get optSource => 'Drive source';

  @override
  String get optScale => 'Frequency scale';

  @override
  String get optStart => 'Start';

  @override
  String get optStop => 'End';

  @override
  String get optCount => 'Number of points';

  @override
  String get optDecade => 'Points per decade';

  @override
  String get optWaveform => 'Waveform';

  @override
  String get optPointList => 'Times and voltages';

  @override
  String get optAmplitude => 'Amplitude';

  @override
  String get optOffset => 'DC offset';

  @override
  String get optFrequency => 'Frequency';

  @override
  String get optDelay => 'Delay';

  @override
  String get optRise => 'Edge duration';

  @override
  String get optWidth => 'Pulse width';

  @override
  String get optDuration => 'Duration';

  @override
  String get optMaxStep => 'Maximum time step';

  @override
  String get optPart => 'Component';

  @override
  String get optParts => 'Components (none: all)';

  @override
  String get optMetric => 'Measured quantity';

  @override
  String get optFrom => 'Lowest value';

  @override
  String get optTo => 'Highest value';

  @override
  String get optTolerance => 'Tolerance (0.05 = 5%)';

  @override
  String get optRandom => 'Random trials';

  @override
  String get optWorst => 'Worst case (both bounds)';

  @override
  String get optUniform => 'Uniform';

  @override
  String get optNormal => 'Normal, cut at the tolerance';

  @override
  String get optGaussian => 'Gaussian, 3 sigma = tolerance';

  @override
  String get optMethod => 'Method';

  @override
  String get optDistribution => 'Distribution';

  @override
  String get optSeed => 'Random seed';

  @override
  String get optDelta => 'Relative variation';

  @override
  String get optLow => 'Lower limit';

  @override
  String get optHigh => 'Upper limit';

  @override
  String get optValues => 'Values or models';

  @override
  String get optFamilyAnalysis => 'Analysis';

  @override
  String get optControl => 'Base currents (A) or gate voltages (V)';

  @override
  String get optAutomatic => 'Automatic';

  @override
  String get optDefault => 'automatic';

  @override
  String get optInvalid => 'Enter a valid value';

  @override
  String get optNoPart => 'The circuit has no suitable component.';

  @override
  String get optNone => 'This analysis has no options.';

  @override
  String get optSuffixHelp =>
      'You can write 10k, 2.5m, 1u, 1Meg. m is milli, Meg is mega.';

  @override
  String get optPointsHelp =>
      'Pairs separated by a semicolon, for example: 0 0; 1m 5; 2m 0';

  @override
  String get optValuesHelp =>
      '2 to 12, separated by commas, for example 1k, 4.7k, 10k. Use a decimal point here. For diodes and transistors you can list model names.';

  @override
  String get anZout => 'Output impedance';

  @override
  String get anFamily => 'Curve family';

  @override
  String get anCurves => 'Device curves';

  @override
  String get ercTitle => 'Electrical check';

  @override
  String get ercError => 'Error';

  @override
  String get ercWarning => 'Warning';

  @override
  String get ercInfo => 'Information';

  @override
  String get ercEmpty => 'The circuit has no components.';

  @override
  String get ercNoGround => 'No terminal is connected to ground (net 0).';

  @override
  String get ercNoSource => 'There is no voltage or current source.';

  @override
  String ercPartShorted(String parts, String nets) {
    return '$parts: all terminals are on net $nets.';
  }

  @override
  String ercGenericModel(String parts) {
    return '$parts uses a generic model, not a commercial part.';
  }

  @override
  String ercIdealLoop(String parts, String nets) {
    return '$parts closes a loop of ideal voltage sources or inductors ($nets). Add a small series resistance.';
  }

  @override
  String ercLooseTerminal(String parts, String nets) {
    return '$parts: net $nets has no other connection.';
  }

  @override
  String ercNoDcPath(String nets, String parts) {
    return 'No DC path to ground from: $nets ($parts).';
  }

  @override
  String ercNearlyShorted(String parts, String amps) {
    return '$parts: very low resistance across a source, about $amps.';
  }

  @override
  String ercShow(String part) {
    return 'Show $part';
  }

  @override
  String get ercScope =>
      'This check covers the schematic only. It says nothing about the safety of a real build.';

  @override
  String get ercClean => 'Electrical check: nothing to report';

  @override
  String opRegion(String region) {
    return 'Region: $region';
  }

  @override
  String get regionActive => 'active';

  @override
  String get regionSaturation => 'saturation';

  @override
  String get regionCutoff => 'cutoff';

  @override
  String get regionReverse => 'reverse';

  @override
  String get plotLoadLine => 'Load line and operating point';

  @override
  String get genericParameters => 'Illustrative generic parameters';

  @override
  String get variantZener => 'Zener diode 5.1 V';

  @override
  String get variantLed => 'Red LED';

  @override
  String get variantSchottky => 'Schottky diode';

  @override
  String get variantGermanium => 'Germanium diode';

  @override
  String get variantGePnp => 'Germanium PNP';

  @override
  String get variantPnp => 'Generic PNP';

  @override
  String get variantRotary => 'Rotary selector';

  @override
  String get variantElectrolytic => 'Polarized capacitor (electrolytic)';

  @override
  String get capacitorPolarized => 'Polarized: + and −';

  @override
  String get capacitorNonPolar => 'Not polarized';

  @override
  String get capacitorSwap => 'Swap + and −';

  @override
  String ercReversePolarity(String parts, String volts) {
    return '$parts: polarized capacitor the wrong way round ($volts from + to −). Swap + and −.';
  }

  @override
  String get libraryGeneric => 'Generic component';

  @override
  String get libraryGenericAction => 'Back to generic';

  @override
  String libraryCurrent(String name) {
    return 'Current component · $name';
  }

  @override
  String get libraryManufacturer => 'Manufacturer';

  @override
  String get libraryAllManufacturers => 'All manufacturers';

  @override
  String get libraryManage => 'My components';

  @override
  String get libraryPrevious => 'Previous models';

  @override
  String get libraryNext => 'Next models';

  @override
  String get libraryNoMatches => 'No matching models';

  @override
  String get libraryRetry => 'Retry search';

  @override
  String get libraryCharacteristics => 'Electrical characteristics';

  @override
  String get libraryOperatingConditions => 'Recommended operating conditions';

  @override
  String get libraryRatings => 'Absolute maximum ratings';

  @override
  String get libraryMinimum => 'min';

  @override
  String get libraryTypical => 'typ';

  @override
  String get libraryMaximum => 'max';

  @override
  String get librarySearchHint => 'Part or family';

  @override
  String get librarySearchLabel => 'Search models';

  @override
  String get librarySpecifications => 'Specifications';

  @override
  String get libraryCopyDatasheet => 'Copy datasheet link';

  @override
  String get libraryDatasheet => 'Datasheet';

  @override
  String get helpLibraryModels =>
      'Choose a generic part type from the left palette. Select the placed part and use Component library in the right inspector to filter by manufacturer or search for a compatible model. Back to generic removes the link. My components lets you create or remove your own records.';

  @override
  String get libraryButton => 'Component library…';

  @override
  String libraryLinked(String name) {
    return 'Library component: $name. Not validated against a real part.';
  }

  @override
  String get libraryTitle => 'Component library';

  @override
  String get libraryHelp =>
      'Data read from datasheets or entered by you. None is validated against a real part.';

  @override
  String get librarySearchTab => 'Search';

  @override
  String get libraryOwnTab => 'New, my own';

  @override
  String get librarySave => 'Save and use';

  @override
  String get libraryQuery => 'Part number, maker or family';

  @override
  String libraryCount(int shown, int total) {
    return '$shown of $total shown';
  }

  @override
  String get libraryOwn => 'Yours';

  @override
  String get libraryWithModel => 'With its own simulation card';

  @override
  String get libraryWithoutModel => 'Simulated with a generic model';

  @override
  String get libraryConsultOnly => 'For consultation only';

  @override
  String get libraryEstimates => 'Has estimated or unknown values';

  @override
  String get libraryRemove => 'Remove from my components';

  @override
  String get libraryName => 'Name';

  @override
  String get libraryEstimated => 'These numbers are estimates';

  @override
  String get libraryOwnHelp =>
      'Give what you know, in volts, amperes, ohms, henries or farads (for example 2.2e-6). Leave the rest empty.';

  @override
  String get libraryLink => 'Link transformer';

  @override
  String get libraryNeedsValues => 'Known values needed';

  @override
  String get libraryTransformerLimits =>
      'Core saturation, hysteresis and core losses are not simulated.';

  @override
  String get libraryTransformerValuesHelp =>
      'Enter known values for the same winding connection as the turns ratio. Use the resistance of each whole connected side.';

  @override
  String get libraryPrimaryInductance => 'Primary inductance (H)';

  @override
  String get libraryTurnsRatio => 'Turns ratio (Ns/Np, unitless)';

  @override
  String get libraryPrimaryResistance => 'Primary winding resistance (Ω)';

  @override
  String get librarySecondaryResistance => 'Secondary winding resistance (Ω)';

  @override
  String libraryPositiveNumber(String field) {
    return '$field needs a positive number.';
  }

  @override
  String libraryNotNumber(String field) {
    return '$field: not a number';
  }

  @override
  String get libraryBodyHelp =>
      'Measurements give this component its own body on the boards and in 3D. Leave them empty to use a standard one.';

  @override
  String get libraryShape => 'Shape';

  @override
  String get libraryLength => 'Length (mm)';

  @override
  String get libraryWidth => 'Width (mm)';

  @override
  String get libraryHeight => 'Height (mm)';

  @override
  String get libraryPitch => 'Pin spacing (mm)';

  @override
  String get libraryPins => 'Pins 1, 2, 3';

  @override
  String get libraryWire => 'Off the board, connected by wires';

  @override
  String get libraryThreeSides => 'Give all three measurements, or none';

  @override
  String get variantSingleOpAmp => 'Single op amp';

  @override
  String get variantQuadOpAmp => 'Quad op amp';

  @override
  String get variantComparator => 'Comparator (dual op amp, open loop)';

  @override
  String get variantGuide =>
      'Generic illustrative model. It does not describe a commercial part.';

  @override
  String get labWindow => 'Window';

  @override
  String get labHarmonics => 'Harmonics';

  @override
  String get labBand => 'THD+N band';

  @override
  String get labPower => 'Power spectrum';

  @override
  String get labPoles => 'Poles';

  @override
  String get labZeros => 'Zeros';

  @override
  String get labInputZ => 'Input impedance';

  @override
  String get labNodal => 'Nodal equations';

  @override
  String get labNoRoots => 'none';

  @override
  String get helpPlotTitle => 'Read and zoom a plot';

  @override
  String get helpPlotBody =>
      'The buttons above the plot zoom in, zoom out and fit. The wheel zooms at the pointer, Shift with the wheel zooms vertically, and dragging moves the view when zoomed.\nClick the plot to place cursor A, click again for B: the row shows the values, their difference and, for times, the corresponding frequency 1/Δt. X and Y switch between linear and logarithmic where it makes sense. Click a trace name to hide it, the dot to change its colour.\nNone of this changes the data: cursors read the samples computed by ngspice.';

  @override
  String get labDescription =>
      'Drive the circuit with a test signal or a WAV file, then measure, listen and export.';

  @override
  String get labTypeGroup => 'Analysis type';

  @override
  String get labFftHelp => 'Spectrum and harmonics of a sine';

  @override
  String get labImdHelp => 'Products created by two tones';

  @override
  String get labSymbolicHelp => 'Transfer function, poles and zeros';

  @override
  String get labSymbolicNote =>
      'This analysis works on formulas and needs no signal. The circuit must have a single voltage source connected to ground and only resistors, inductors and capacitors, up to 5 nodes and 8 parts.';

  @override
  String get labSourceGroup => 'Source';

  @override
  String get labSignalGroup => 'Signal';

  @override
  String get labProcessingGroup => 'Processing';

  @override
  String get labAdvancedGroup => 'Advanced settings';

  @override
  String get labAdvancedHelp =>
      'DC offset, harmonics, noise band and spectrum scale';

  @override
  String get labTone1 => 'First tone';

  @override
  String get labCycles => 'cycles';

  @override
  String get labSamples => 'samples';

  @override
  String get labFullBand => 'whole band';

  @override
  String get labScale => 'Spectrum scale';

  @override
  String get labScaleAmplitude => 'Amplitude';

  @override
  String get labScalePower => 'Power';

  @override
  String get labRun => 'Run analysis';

  @override
  String get labRunning => 'Simulation in progress…';

  @override
  String get labDone => 'Analysis completed';

  @override
  String get labResult => 'Result';

  @override
  String get labInteger => 'Enter a whole number';

  @override
  String labRange(String low, String high) {
    return 'Allowed range: $low to $high';
  }

  @override
  String get labToneOrder => 'The second tone must be higher than the first';

  @override
  String get labTipSource =>
      'The voltage source replaced by the test signal. The other sources keep their value.';

  @override
  String get labTipAmplitude =>
      'Peak value of the signal, not RMS. A 1 V peak sine is 0.707 V RMS. For a WAV file it is the voltage of a full-scale sample.';

  @override
  String get labTipOffset =>
      'Constant voltage added to the signal. It moves the operating point of a circuit coupled in DC.';

  @override
  String get labTipTones =>
      'Whole numbers. The ratio between the second tone and the greatest common divisor of the two cannot exceed 64: 1000 and 1100 Hz are fine.';

  @override
  String get labTipSettling =>
      'Periods simulated and discarded before measuring, so the capacitors reach steady state. If the result reports a drift, increase them.';

  @override
  String get labTipWindow =>
      'Weighting applied to the samples before the FFT. Hann suits most measurements; flat top reads amplitudes more precisely; rectangular needs a signal at steady state.';

  @override
  String get labTipHarmonics =>
      'How many multiples of the fundamental are included in the THD, counting the fundamental itself.';

  @override
  String get labTipBand =>
      'Upper limit for THD+N. It goes from 2 to 256 times the sine frequency. Leave it empty for the whole band.';

  @override
  String get labTipScale =>
      'Amplitude shows peak volts. Power shows RMS volts squared. THD does not change.';

  @override
  String get labFileGroup => 'Section of the file';

  @override
  String get labChannel => 'Channel';

  @override
  String get labTipRemoveDc =>
      'Only affects listening. The WAV in volts keeps the DC component.';

  @override
  String get labListenGroup => 'Listen and compare';

  @override
  String get labNoAudio =>
      'Load a WAV file, mono or stereo, 8 to 192 kHz. The circuit is simulated with that signal, then you can compare the original and the processed sound here.';

  @override
  String get labSaveAudio => 'Save the audio';

  @override
  String get labRawWavHelp => 'Simulated voltages, 64-bit floating point';

  @override
  String get labWetWavHelp => 'Same sound you hear with B, 24 bit';

  @override
  String get labExportCircuit => 'Circuit';

  @override
  String get labExportResult => 'Result shown in the plot';

  @override
  String get labNoResult => 'Run a simulation to export its plot and data.';

  @override
  String get labCircuitJsonHelp => 'The whole project, can be opened again';

  @override
  String get labImageHelp => 'Image for documents';

  @override
  String get labVectorHelp => 'Vector drawing, stays sharp at any size';

  @override
  String get labCsvHelp => 'Numbers of the plot, one row per point';

  @override
  String get labNetlistHelp => 'The input file given to ngspice';

  @override
  String get labReportHelp => 'Circuit and result together';

  @override
  String get optGroupSignal => 'Signal';

  @override
  String get optGroupRange => 'Calculation';

  @override
  String get optGroupMeasure => 'Measurement';

  @override
  String get optHelp =>
      'The values are saved with the project and used from the next run.';

  @override
  String get ercHelp =>
      'Problems found in the schematic, from the most serious.';

  @override
  String get accessHelp =>
      'Let an AI client on this Mac read or edit the open project.';

  @override
  String get accessConnection => 'Connection';

  @override
  String get accessLimitsTitle => 'Limits';

  @override
  String get cutHelp =>
      'Estimate from the layout of this revision. Nothing changes until you confirm.';

  @override
  String get cutParameters => 'Margins';

  @override
  String get cutSizes => 'Sizes';

  @override
  String get cutWarnings => 'To check';

  @override
  String get cutWorking => 'Computing the proposal…';

  @override
  String get helpIntro =>
      'How to use the app, from the first circuit to the board. Reading does not change the project.';

  @override
  String get boardOptionsTitle => 'Board options';

  @override
  String get boardOptionsHelp =>
      'Applied the next time you choose New or Generate. The current board does not change. Leave a size empty and Generate takes a larger board, or more boards, when the parts do not fit.';

  @override
  String get boardOptSize => 'Contacts';

  @override
  String get boardOptCopies => 'Boards side by side';

  @override
  String get boardOptSplit => 'Power rails split in half';

  @override
  String get boardOptSplitHelp =>
      'On many long breadboards the rails are not continuous.';

  @override
  String get boardOptRows => 'Rows of holes';

  @override
  String get boardOptCols => 'Columns of holes';

  @override
  String get boardOptPitch => 'Hole pitch';

  @override
  String get boardOptDirection => 'Strip direction';

  @override
  String get boardOptHorizontal => 'Horizontal';

  @override
  String get boardOptVertical => 'Vertical';

  @override
  String get liveModes => 'Analyses to update';

  @override
  String get liveDelay => 'Wait after a change';

  @override
  String get liveDelayHelp =>
      'Time without changes before the simulation starts.';

  @override
  String get catalogHelp =>
      'Parameters used by the simulation and where they come from.';

  @override
  String get pinoutHelp => 'Mounting data recorded for this package.';

  @override
  String get anPower => 'Power';

  @override
  String get anEnergy => 'Energy';

  @override
  String get anHeadroom => 'Headroom';

  @override
  String get anAudio => 'WAV audio';

  @override
  String optSpice(String command) {
    return 'SPICE command: $command';
  }

  @override
  String get optAdvanced => 'Advanced options';

  @override
  String get optAdvancedHelp => 'Automatic values suit most circuits.';

  @override
  String get labPreviewTitle => 'Theoretical preview';

  @override
  String get labPreviewHelp => 'Computed from the settings, not simulated.';

  @override
  String get labPreviewFile =>
      'From the WAV file and the full scale, not simulated.';

  @override
  String get labPreviewInvalid => 'Correct the values to see the preview.';

  @override
  String get labPreviewNoWave => 'This analysis uses no signal.';

  @override
  String get labPreviewNoFile =>
      'The signal appears here after you load a WAV file.';

  @override
  String get labPreviewUnread =>
      'The preview of this WAV format is not available. The simulation does not depend on it.';

  @override
  String get labQRange => 'Minimum / maximum';

  @override
  String get labQPp => 'Peak to peak';

  @override
  String get labQRms => 'RMS, without DC';

  @override
  String get labQRmsTotal => 'RMS, with DC';

  @override
  String get labQPeriod => 'Period';

  @override
  String get labQBeat => 'Repetition period';

  @override
  String get labQTime => 'Simulated time';

  @override
  String get labQResolution => 'FFT resolution';

  @override
  String get labQRate => 'Sample rate';

  @override
  String get labQDuration => 'Duration';

  @override
  String get labQDc => 'Mean value';

  @override
  String labResultTitle(String revision) {
    return 'Simulation result · revision $revision';
  }

  @override
  String get labResultNone =>
      'No result yet. Run the analysis to simulate the circuit with ngspice.';

  @override
  String get labResultStale => 'Computed with other settings';

  @override
  String labHarmonicRow(String n) {
    return 'Harmonic $n';
  }

  @override
  String get labFundamental => 'Fundamental, peak';

  @override
  String get liveModesHelp =>
      'Audio needs a WAV already loaded in the Signal Lab.';

  @override
  String get catalogParameters => 'SPICE parameters';

  @override
  String get helpChapters => 'Topics';

  @override
  String get labPeakAfter => 'Output peak, after the filter';

  @override
  String get labSymbolicMethod =>
      'Computed from the circuit equations and compared with an ngspice AC analysis.';

  @override
  String get labAdvancedImdHelp => 'DC offset';

  @override
  String get sideProbe => 'Measured node';

  @override
  String get optWarmup => 'Settling cycles';

  @override
  String get optWindowShort => 'Window';

  @override
  String get optHarmonicCount => 'Harmonics';

  @override
  String get optBandShort => 'Noise band';

  @override
  String get optSecondTone => 'Second tone';

  @override
  String get accessNoRequests =>
      'No client has connected since access was last turned on.';

  @override
  String get hazardTitle => 'DANGER: potentially lethal voltages';

  @override
  String get hazardReasonTube => 'The circuit contains vacuum tubes';

  @override
  String get hazardReasonMains => 'It is connected to the mains';

  @override
  String get hazardReasonVoltage => 'Voltages exceed 24 V';

  @override
  String get hazardLive =>
      'Never touch or work on the powered circuit. Live measurements are for qualified people, with suitable instruments and probes, using one hand.';

  @override
  String get hazardCapacitors =>
      'Capacitors stay charged after power off: discharge them through a resistor and check with a meter before touching.';

  @override
  String get hazardSupply =>
      'With mains: certified isolation, a fuse and a metal chassis bonded to protective earth.';

  @override
  String get hazardBoards =>
      'No breadboard: solder these circuits on boards rated for their voltage and current (turret board, or a PCB with adequate clearances). Common perfboard and stripboard are not.';

  @override
  String get hazardParts =>
      'Check pinout, voltage and power ratings of tubes, capacitors and resistors against their datasheets.';

  @override
  String get hazardLimits =>
      'Neither the simulation nor the connectivity check shows that a real build is safe.';

  @override
  String get ui3dOffBoard => 'off the board';

  @override
  String get labSnrNone => 'No measurable residual';

  @override
  String get fieldParallel => 'Devices in parallel';

  @override
  String powerHeading(String revision) {
    return 'Power and energy · Rev $revision';
  }

  @override
  String get powerMean => 'Average power';

  @override
  String get powerPeak => 'Peak power';

  @override
  String get powerEnergy => 'Energy';

  @override
  String get powerPeakV => 'Peak voltage';

  @override
  String get powerPeakA => 'Peak current';

  @override
  String get powerRmsA => 'RMS current';

  @override
  String powerPeakPin(String pin) {
    return 'Peak current, $pin';
  }

  @override
  String get powerStored => 'Stored energy at the end';

  @override
  String get powerStoredDelta => 'Change in stored energy';

  @override
  String get powerDissipated => 'Dissipated energy';

  @override
  String get probeFull => 'Six probes are already open. Close one first.';

  @override
  String get drawFailed =>
      'This part of the window could not be drawn. The project is not affected. Select something else or reopen the app.';

  @override
  String probeFeedbackPair(String parts) {
    return 'Possible two-transistor feedback pair ($parts)';
  }

  @override
  String get probeSuggestTime =>
      'Suggested from the connections only. The frequency view assumes small signals and cannot show clipping: use the time view.';

  @override
  String get probeSuggestFrequency =>
      'Suggested from the connections only. The curve is the response computed by ngspice for this circuit.';

  @override
  String get packageSearch => 'Search by name, maker or rating';

  @override
  String get packageCatalogHelp =>
      'Real parts state their datasheet; templates have indicative sizes.';

  @override
  String packageCount(String count, String total) {
    return '$count of $total';
  }

  @override
  String get packageNone => 'No package matches this search.';

  @override
  String get packageUse => 'Use';

  @override
  String get packageDetails => 'Details';

  @override
  String packageChooseFor(String id) {
    return 'Package for $id';
  }

  @override
  String get packageInUse => 'In use';

  @override
  String get guideY =>
      'Loudspeaker\nModelled by its measured electrical impedance: coil resistance and inductance, plus the mechanical resonance. Values describe the driver in free air, without enclosure. The resistance rises with heat in a real driver.';

  @override
  String get guideG =>
      'Microphone\nThe value is the sound pressure in pascal: 1 Pa is 94 dB SPL. In AC the gain is in V/Pa, and in the transient settings 1 V of amplitude stands for 1 Pa. Dynamic and condenser microphones use XLR numbering: 1 shield, 2 hot, 3 cold. A condenser needs 48 V phantom power, an electret capsule needs a bias resistor.';

  @override
  String get guideN =>
      'Meter\nConnect a voltmeter or VU meter in parallel and an ammeter in series. The value is the internal resistance, which loads the circuit as in a real instrument. 0 VU is +4 dBu, 1.228 V RMS on a sine wave. Needle movement is not modelled.';

  @override
  String get groupPassive => 'Passive';

  @override
  String get groupSources => 'Sources';

  @override
  String get groupAmplifiers => 'Op amps and blocks';

  @override
  String get groupConnections => 'Connectors and switches';

  @override
  String get groupMeters => 'Meters';

  @override
  String get variantRectifier => 'Rectifier diode';

  @override
  String get variantVaricap => 'Varicap diode';

  @override
  String get variantSubwoofer => 'Subwoofer 12″';

  @override
  String get variantHeadphone => 'Headphone 32 Ω';

  @override
  String get variantCondenser => 'Condenser microphone';

  @override
  String get variantElectret => 'Electret capsule';

  @override
  String get variantJackStereo => 'Stereo jack 6.35 mm';

  @override
  String get variantJackMini => 'Stereo jack 3.5 mm';

  @override
  String get variantXlr => 'XLR connector';

  @override
  String get typeTs => '6.35 mm jack, mono (TS)';

  @override
  String get typeTrs => '6.35 mm jack, stereo or balanced (TRS)';

  @override
  String get typeMiniTs => '3.5 mm jack, mono (TS)';

  @override
  String get typeMiniTrs => '3.5 mm jack, stereo (TRS)';

  @override
  String get typeMiniTrrs => '3.5 mm headset jack (TRRS)';

  @override
  String get typeXlr => 'XLR 3-pin, balanced';

  @override
  String get typeVoltmeter => 'Voltmeter';

  @override
  String get typeAmmeter => 'Ammeter';

  @override
  String get typeVu => 'VU meter';

  @override
  String get meterMean => 'Mean reading';

  @override
  String get meterRms => 'RMS reading';

  @override
  String get catalogSpeakers => 'Loudspeakers';

  @override
  String get catalogMicrophones => 'Microphones';

  @override
  String get exampleSpeakerImpedance => 'Loudspeaker impedance';

  @override
  String get exampleCrossover => 'Two-way crossover';

  @override
  String get exampleDynamicMic => 'Dynamic microphone, balanced preamp';

  @override
  String get examplePhantomMic => 'Condenser microphone, 48 V phantom';

  @override
  String get exampleElectretMic => 'Electret capsule';

  @override
  String get exampleLedMeter => 'LED with voltmeter and ammeter';

  @override
  String get exampleMainsPreamp => 'Preamplifier on mains or battery';

  @override
  String get exampleTubeAmp => 'Two-tube amplifier';

  @override
  String get exampleGermaniumFuzz => 'Germanium fuzz, Fuzz Face style';

  @override
  String get exampleBigMuff => 'Sustaining fuzz, Big Muff style';

  @override
  String get exampleRat => 'Distortion, Rat style';

  @override
  String get exampleBaxandall => 'Baxandall tone control';

  @override
  String get exampleTriodeLoadLine => 'Triode load line';

  @override
  String get exampleSingleEnded => 'Single-ended tube output stage';

  @override
  String ercBalancedTied(String parts, String nets) {
    return '$parts: hot and cold are on the same net $nets, so the balanced signal cancels.';
  }

  @override
  String ercBalancedGrounded(String parts) {
    return '$parts: one signal wire is tied to the shield. The connection is unbalanced and loses its noise rejection. This is correct only if intended, and never with a transformerless output or with phantom power.';
  }

  @override
  String ercShieldOpen(String parts, String nets) {
    return '$parts: pin 1 (shield) is on $nets, not on ground.';
  }

  @override
  String ercNoPhantom(String parts) {
    return '$parts: no 48 V phantom power found on pins 2 and 3. Use two equal 6.81 kΩ resistors from a 48 V supply.';
  }

  @override
  String ercPhantomUnequal(String parts) {
    return '$parts: the two phantom resistors differ by more than 1 %, which reduces noise rejection.';
  }

  @override
  String ercNoBias(String parts, String nets) {
    return '$parts: the electret capsule has no bias resistor on $nets.';
  }

  @override
  String ercLedUnlimited(String parts) {
    return '$parts: LED connected directly to a voltage source. Add a series resistor.';
  }

  @override
  String get tutStart => 'Tutorial';

  @override
  String get tutStartHome => 'Guided tutorial';

  @override
  String get tutExit => 'Close the tutorial';

  @override
  String get tutNext => 'Next';

  @override
  String get tutSkip => 'Skip';

  @override
  String get tutBack => 'Back';

  @override
  String get tutFinish => 'Finish';

  @override
  String get tutDone => '✓ Done';

  @override
  String get tutWaiting => 'Your turn…';

  @override
  String get tutAlready => '✓ Already done';

  @override
  String get tutChapterBuild => '1 · Build the circuit';

  @override
  String get tutChapterAnalyze => '2 · Analyse it';

  @override
  String get tutChapterBoard => '3 · Board, 3D and assembly';

  @override
  String get tutChapterMore => '4 · Examples, audio, probes and saving';

  @override
  String get tutChapterHum => '5 · Noise, hum, mains and battery';

  @override
  String get tutMainsExampleTitle => 'A circuit fed by the mains';

  @override
  String get tutMainsExampleText =>
      'To study hum we need a circuit with a supply. In “Examples” choose “Preamplifier on mains or battery”, or “Two-tube amplifier”. In both, on the right V2 stands for the transformer winding, four diodes rectify and the capacitors smooth; on the left is the amplifier.';

  @override
  String get tutOpenHumTitle => 'Open the hum window';

  @override
  String get tutOpenHumText =>
      'Open the “Simulation” menu and choose “Hum and grounding…”. A second guide starts there and explains every setting. Close that window when you are done: the tutorial goes on from here.';

  @override
  String get tutRealTitle => 'Real conditions';

  @override
  String get tutRealText =>
      'Turn on “Real conditions”, beside the Analysis heading. From now on the analyses also use the mains, the wires and the imperfections you set in the hum window.';

  @override
  String get tutRealTranTitle => 'Ideal and real together';

  @override
  String get tutRealTranText =>
      'Press TRAN. If the hum window opens, it still needs a result: turn on V2, compute and close it.';

  @override
  String get tutRealPlotTitle => 'Read the difference';

  @override
  String get tutRealPlotText =>
      'Green is the ideal circuit, orange the real one. What separates them is due to the imperfections you turned on. Turn some off in the hum window and press TRAN again to see which ones matter. Switch “Real conditions” off to go back to the usual analysis.';

  @override
  String tutProgress(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get tutWelcomeTitle => 'Guided tutorial';

  @override
  String get tutWelcomeText =>
      'Together we build a filter, analyse it and take it to a board. You do the actions on the real window: the tutorial moves on by itself when you do them. You can always skip a step, move this card by dragging its title, or close it.\n\nPress Next to start from the beginning, or pick a chapter: if the sheet lacks the right circuit, an example is loaded (Undo removes it).';

  @override
  String get tutNewTitle => 'A blank sheet';

  @override
  String get tutNewText =>
      'Open the File menu and choose New. If the app asks you to confirm, do so: Undo brings the previous circuit back.';

  @override
  String get tutPickSourceTitle => '1. The source';

  @override
  String get tutPickSourceText =>
      'The component library is on the left. Every circuit needs something to drive it: click “Voltage source”.';

  @override
  String get tutPlaceSourceTitle => 'Put it on the sheet';

  @override
  String get tutPlaceSourceText =>
      'Click the lit spot, on the left of the sheet. The symbol follows the pointer and every click places another one: here one is enough.';

  @override
  String get tutPickResistorTitle => '2. The resistor';

  @override
  String get tutPickResistorText =>
      'Now choose “Resistor” under Passive, or press the letter R. The other folders hold diodes, transistors, tubes, speakers and microphones: they are all placed the same way.';

  @override
  String get tutPlaceResistorTitle => 'Put it on the sheet';

  @override
  String get tutPlaceResistorText =>
      'Click the lit spot, towards the top middle. The resistor is fine lying flat.';

  @override
  String get tutPickCapacitorTitle => '3. The capacitor';

  @override
  String get tutPickCapacitorText =>
      'Choose “Capacitor”. A resistor and a capacitor make a low-pass filter: low notes pass, high notes are turned down.';

  @override
  String get tutPlaceCapacitorTitle => 'Put it on the sheet';

  @override
  String get tutPlaceCapacitorText =>
      'Click the lit spot, right of the resistor and lower.';

  @override
  String get tutWireInputTitle => '4. First wire';

  @override
  String get tutWireInputText =>
      'Click “Wire”. Then click the top dot of the source (the +) and after it the left dot of the resistor: the light shows which. The two points become one node.';

  @override
  String get tutWireOutputTitle => 'Second wire';

  @override
  String get tutWireOutputText =>
      'With “Wire” still active, click the right dot of the resistor and then the top dot of the capacitor. This point is the output of the filter.';

  @override
  String get tutGroundSourceTitle => '5. Ground';

  @override
  String get tutGroundSourceText =>
      'Every circuit has a 0 volt reference, ground. Click “GND” in the library and then the bottom dot of the source.';

  @override
  String get tutGroundCapacitorTitle => 'Ground here too';

  @override
  String get tutGroundCapacitorText =>
      'With “GND” active click the bottom dot of the capacitor. The circuit is complete.';

  @override
  String get tutValueTitle => '6. Change a value';

  @override
  String get tutValueText =>
      'Click “Select” at the top left, then the resistor. Its properties appear on the right: drag the lit slider, or press “Value” just above it and type 10000. A double click on the part works too.';

  @override
  String get tutOutputTitle => '7. Where to measure';

  @override
  String get tutOutputText =>
      'With “Select” active, click the point between resistor and capacitor. “Measured node” at the top right must show that node: you can also pick it from the list.';

  @override
  String get tutOpTitle => '8. Operating point';

  @override
  String get tutOpText =>
      'Press OP, then Run. It computes the resting DC voltages: here the output equals the source, because no DC flows through the capacitor.';

  @override
  String get tutAcTitle => '9. Frequency response';

  @override
  String get tutAcText =>
      'Press AC, then Run. The program tries the circuit at every frequency.';

  @override
  String get tutReadPlotTitle => 'Reading the plot';

  @override
  String get tutReadPlotText =>
      'The green curve is the gain in decibels, the orange one the phase. Low notes on the left, high on the right: the green curve falls to the right, so this is a low-pass. Where it has lost 3 dB is the cutoff frequency. Click the plot to set a cursor and read values, scroll to zoom.';

  @override
  String get tutPinTitle => '10. Compare two versions';

  @override
  String get tutPinText =>
      'Press “Pin trace” at the bottom: the current curve stays dimmed as a reference.';

  @override
  String get tutCompareValueTitle => 'Change the resistor';

  @override
  String get tutCompareValueText =>
      'Select the resistor again and change its value, for instance with the slider.';

  @override
  String get tutCompareAcTitle => 'Run it again';

  @override
  String get tutCompareAcText =>
      'Press AC once more, then Run: the new curve is drawn over the earlier one.';

  @override
  String get tutTranTitle => '11. The signal in time';

  @override
  String get tutTranText =>
      'Press TRAN, then Run: it shows the voltages instant by instant, like an oscilloscope. Here you see the capacitor charge as the source switches on. The other squares are the other analyses: hold the pointer over one to read what it does.';

  @override
  String get tutUndoTitle => '12. Undo';

  @override
  String get tutUndoText =>
      'Press Undo: the earlier value returns. Redo does the opposite. Experiment freely, nothing can be broken.';

  @override
  String get tutBreadboardTitle => '13. From schematic to board';

  @override
  String get tutBreadboardText =>
      'Click “Breadboard”: the solderless board. Next to it are “Perfboard” and “Stripboard” for soldered builds.';

  @override
  String get tutGenerateTitle => '14. Lay out the parts';

  @override
  String get tutGenerateText =>
      'Press “Generate Breadboard Layout”: the program puts the parts in holes and adds jumpers. You can then drag them by hand: a broken link raises a warning.';

  @override
  String get tutShow3dTitle => '15. See it in 3D';

  @override
  String get tutShow3dText =>
      'Press “Show 3D”. Drag to orbit, use + and − to zoom; “Mode” gives X-ray, wiring only or exploded views. Then press Next.';

  @override
  String get tutAssemblyTitle => '16. Step by step assembly';

  @override
  String get tutAssemblyText =>
      'Click “Assembly”: the program lists what to do one step at a time. Press “Done” and “Next” as you build for real.';

  @override
  String get tutExamplesTitle => 'Ready-made examples';

  @override
  String get tutExamplesText =>
      'The “Examples” menu holds finished circuits: filters, amplifiers, guitar pedals, tubes, speakers and microphones. The best way to learn: open one and press AC.';

  @override
  String get tutLabTitle => 'Signal Lab';

  @override
  String get tutLabText =>
      'Open the “Signal Lab”: spectrum and distortion (FFT and THD), listening to a WAV file run through the circuit, and export. The window explains each field; close it to return to the tutorial.';

  @override
  String get tutProbesTitle => 'Floating probes';

  @override
  String get tutProbesText =>
      'On the “Schematic” select a part and press one of the “Probe” buttons: a small panel opens on the schematic, measures that point and follows your changes.';

  @override
  String get tutSaveTitle => 'Saving';

  @override
  String get tutSaveText =>
      '“Save” keeps a named copy. The current draft is saved by itself, even if you quit. The File menu exports the project and a ZIP archive.';

  @override
  String get tutSettingsTitle => 'Language, theme and mode';

  @override
  String get tutSettingsText =>
      'Choose the language and theme here. “Mode” switches to Beginner, which explains each part and offers the analyses in words, or to Expert.';

  @override
  String get tutEndTitle => 'Your turn';

  @override
  String get tutEndText =>
      'You have seen the whole path: schematic, analysis, board, assembly. Run the tutorial again any time with the “Tutorial” button at the top. “Getting started” on Home has the details.';

  @override
  String get tutTurnSourceTitle => 'Turn it';

  @override
  String get tutTurnSourceText =>
      'Press Esc, or click “Select”, to put the tool down. The source lies flat: stand it up with ⌘R, the space bar or the “Rotate” button on the right (if it is not selected, click it first). The + must be on top.';

  @override
  String get tutTurnCapacitorTitle => 'Turn this one too';

  @override
  String get tutTurnCapacitorText =>
      'Press Esc, then with the capacitor selected press ⌘R (or “Rotate”), so that it runs from the output downwards.';

  @override
  String get turretboard => 'Turret board';

  @override
  String get navTurrets => 'Turrets';

  @override
  String get boardTurretOptionsHelp =>
      'Fields left empty are chosen by the program. Rows, spacing and size apply the next time you choose New or Generate. The minimum distance also checks the current board.';

  @override
  String get boardOptTurretPitch => 'Distance between turrets in a row';

  @override
  String get boardOptTurretSize => 'Turret diameter';

  @override
  String get boardOptTurretRows => 'Rows of turrets';

  @override
  String get boardOptTurretCols => 'Turrets in each row';

  @override
  String get boardOptTurretGap => 'Distance between rows, in turret steps';

  @override
  String get boardOptClearance => 'Minimum distance between different nets';

  @override
  String get boardOptClearanceHelp =>
      'Measured between turret edges. Take it from the applicable standard: the program does not suggest a value.';

  @override
  String get boardOptAutomatic => 'Automatic';

  @override
  String get boardOptNotChecked => 'Not checked';

  @override
  String get boardDrillLayer => 'drilling template';

  @override
  String stepTurrets(String count, String width, String height) {
    return 'Cut an insulating plate of $width × $height mm and fit $count turrets using the drilling template. Work with power disconnected. Connectivity is not safety certification.';
  }

  @override
  String stepUnder(String a, String z) {
    return 'Run insulated wire under the board from $a to $z. Solder endpoints. Check continuity.';
  }

  @override
  String get stepChassis =>
      'Fix the board on insulating standoffs and connect the metal chassis to protective earth. Check that nothing under the board touches the chassis.';

  @override
  String get ui3dTurretNotice =>
      '3D view • positions on the chassis and wire routes are indicative';

  @override
  String get groupDiodes => 'Diodes';

  @override
  String get groupTransistors => 'Transistors';

  @override
  String get groupTubes => 'Tubes';

  @override
  String get groupSpeakers => 'Speakers and headphones';

  @override
  String get groupMicrophones => 'Microphones';

  @override
  String get sheetSelectAll => 'Select all (⌘A)';

  @override
  String get sheetZoomIn => 'Zoom in (⌘+)';

  @override
  String get sheetZoomOut => 'Zoom out (⌘−)';

  @override
  String get sheetFit => 'Fit the circuit (⌘0)';

  @override
  String get hintSelect =>
      'Select: drag on empty space to select an area, drag a part to move it';

  @override
  String get hintWire =>
      'Wire: click two terminals, then two more. Esc to finish';

  @override
  String get hintGround => 'GND: click each terminal to ground. Esc to finish';

  @override
  String hintPlace(String part) {
    return '$part: each click places one. Space rotates, Esc to finish';
  }

  @override
  String wirePicked(String net) {
    return 'Wire on net $net';
  }

  @override
  String get wirePickedGround => 'Ground connection';

  @override
  String get wirePickedHelp =>
      'Delete removes only this stretch. The rest of the net stays connected.';

  @override
  String get labLevelMatch => 'Same loudness';

  @override
  String get labTipLevelMatch =>
      'Turns the louder of the two down, so that they compare at the same RMS level. The exported files do not change.';

  @override
  String get netlistTitle => 'Import SPICE netlist';

  @override
  String get netlistHelp =>
      'The components replace the current sheet; Undo brings it back. Directives in the text are never run.';

  @override
  String get netlistField => 'Netlist (the first line is its title)';

  @override
  String get netlistImport => 'Import';

  @override
  String netlistImported(String count) {
    return 'Components imported: $count';
  }

  @override
  String netlistRenamed(String list) {
    return 'Renamed: $list';
  }

  @override
  String get netlistCheck => 'Left out or to check';

  @override
  String get menuImportNetlist => 'Import SPICE netlist…';

  @override
  String get menuAutoLayout => 'Arrange schematic';

  @override
  String get menuSheet => 'Sheet settings…';

  @override
  String get sheetTitle => 'Sheet settings';

  @override
  String get sheetGrid => 'Grid step';

  @override
  String get sheetWire => 'Wire width';

  @override
  String get sheetThin => 'Thin';

  @override
  String get sheetMedium => 'Medium';

  @override
  String get sheetThick => 'Thick';

  @override
  String get sheetText => 'Size of notes and annotations';

  @override
  String get sheetNormal => 'Normal';

  @override
  String get sheetLarge => 'Large';

  @override
  String get sheetHuge => 'Very large';

  @override
  String get toolSupply => 'Supply rail (VCC)';

  @override
  String get toolTestPoint => 'Test point';

  @override
  String get toolText => 'Text';

  @override
  String get hintSupply => 'Click a terminal or a wire to name its net vcc.';

  @override
  String get hintTestPoint => 'Click a terminal to add or remove a test point.';

  @override
  String get hintText =>
      'Click an empty spot to write, or an annotation to change it.';

  @override
  String get errSupplyGround => 'A ground net cannot be a supply rail.';

  @override
  String get annotationTitle => 'Annotation';

  @override
  String get annotationHelp => 'Leave it empty to remove the annotation.';

  @override
  String get annotationField => 'Text';

  @override
  String get annotationOk => 'Apply';

  @override
  String get agentNoPlot => 'No result to show yet: run an analysis first.';

  @override
  String get hintHighlight =>
      'Shown at the request of an assistant. Esc clears the highlight.';

  @override
  String get saveAsAction => 'Save as…';

  @override
  String saveOver(String name) {
    return 'Replace the saved project $name?';
  }

  @override
  String get saveOverText =>
      'A project with this name exists. Its saved copy is replaced by the circuit on the sheet. This cannot be undone.';

  @override
  String get saveOverConfirm => 'Replace';

  @override
  String get revisionHelp =>
      'What changes if you go back to it from the current circuit.';

  @override
  String get revisionRestore => 'Restore';

  @override
  String get revisionSame => 'No difference from the current circuit.';

  @override
  String revisionAdded(String parts) {
    return 'Comes back: $parts';
  }

  @override
  String revisionRemoved(String parts) {
    return 'Goes away: $parts';
  }

  @override
  String revisionMoved(String parts) {
    return 'Moved on the sheet: $parts';
  }

  @override
  String revisionValue(String part, String before, String after) {
    return '$part: $before → $after';
  }

  @override
  String revisionWires(String part) {
    return '$part: connections changed';
  }

  @override
  String revisionOther(String part) {
    return '$part: other settings changed';
  }

  @override
  String get revisionNotes => 'Notes changed';

  @override
  String get revisionBoards => 'Boards changed';

  @override
  String get revisionAudio => 'Stored WAV changed';

  @override
  String get revisionSettings => 'Analysis settings changed';

  @override
  String get addDatasheet => 'Add datasheet';

  @override
  String get modelFileInclude => 'The file includes another one. Choose it now';

  @override
  String get askPinOrder =>
      'Pin order of the part (each pin of the model once)';

  @override
  String get modelFileNone => 'This file has no model for this kind of part.';

  @override
  String get modelFileChoose => 'Choose a model';

  @override
  String modelFileChooseSome(String count) {
    return 'Choose a model ($count of this kind cannot be used)';
  }

  @override
  String get labOversampling => 'Oversampling';

  @override
  String get labTipOversampling =>
      'Points computed for each WAV sample. More points reduce aliasing from distortion and take longer. 4× allows 48,000 samples, 8× allows 24,000.';

  @override
  String get labOutputRate => 'Output sample rate';

  @override
  String get labSameRate => 'Same as the WAV';

  @override
  String get labSourceOhms => 'Source resistance';

  @override
  String get labTipSourceOhms =>
      'Series resistance between the signal and the circuit. 0 is an ideal source; a guitar pickup is several kΩ plus its inductance, drawn on the schematic.';

  @override
  String get labTimeEquation => 'Differential equation';

  @override
  String get consoleTitle => 'Simulation console';

  @override
  String consoleRun(String revision, String mode, String probe) {
    return 'Revision $revision · $mode · probe $probe';
  }

  @override
  String get consoleLog => 'ngspice log';

  @override
  String get consoleNetlist => 'Netlist sent to ngspice';

  @override
  String consoleFailed(String revision) {
    return 'Failed run, revision $revision';
  }

  @override
  String get consoleEmpty =>
      'No simulation has run yet. Run an analysis, then open the console again.';

  @override
  String consoleTail(String shown, String total) {
    return 'Last $shown of $total lines; Copy takes them all.';
  }

  @override
  String get levelIdeal => 'Level 1 · ideal or illustrative model';

  @override
  String get levelDocumented => 'Level 2 · documented source';

  @override
  String get levelDeclared =>
      'Level 2 · source as you declared it, not checked';

  @override
  String get levelNone =>
      'No model here is level 3: that needs a comparison with measurements of the real part.';

  @override
  String get infoButton => 'Information';

  @override
  String get infoButtonHelp =>
      'Theory, formulas, types and use of this component';

  @override
  String infoSubtitle(String part) {
    return '$part · a short lesson in plain words';
  }

  @override
  String get infoTheory => 'Theory';

  @override
  String get infoFormulas => 'Formulas';

  @override
  String get infoTypes => 'Types';

  @override
  String get infoUse => 'Use';

  @override
  String get infoThisOne => 'The one in your circuit';

  @override
  String infoFamily(String name) {
    return 'The family: $name';
  }

  @override
  String get infoPicture => 'A way to picture it';

  @override
  String get infoUsedFor => 'What it is used for';

  @override
  String get infoCare => 'What to watch';

  @override
  String infoGraphNote(String formula) {
    return 'Drawn from $formula. It is not a simulation of your circuit.';
  }

  @override
  String get anSpectrum => 'Spectrum';

  @override
  String get guideSpectrum =>
      'Spectrum: the signal with its harmonics, and below them the noise of the parts. With Real conditions on, also the hum of the mains and of the wiring.';

  @override
  String get optSignalPeak => 'Signal amplitude (peak)';

  @override
  String get optSignalFrequency => 'Signal frequency';

  @override
  String get lineSignal => 'Signal';

  @override
  String get lineHarmonic => 'Harmonic';

  @override
  String get lineHarmonics => 'Harmonics';

  @override
  String get lineHum => 'Hum';

  @override
  String get noiseWho => 'Who makes the noise';

  @override
  String noiseSilent(String parts) {
    return 'No noise in the model of: $parts. A real part adds some.';
  }

  @override
  String get noiseNoHum => 'Without hum: turn on Real conditions to add it.';

  @override
  String get tutNoiseTitle => 'The signal and what lies below it';

  @override
  String get tutNoiseText =>
      'Press FFT, the “Spectrum” tile. The white line is the signal, the blue ones its harmonics: they are born when the circuit bends the wave. The green curve at the bottom is the noise of the resistors and transistors, which is always there. The pink lines are the hum, at 50 or 60 Hz and its multiples.';

  @override
  String get tutNoiseReadTitle => 'How clean is it?';

  @override
  String get tutNoiseReadText =>
      'In Results, “Signal to noise” tells how far the signal stands above the noise: 60 dB means a thousand times. “Signal to noise and hum” also counts the hum: if it is much lower, work on supply and wiring; if the two are close, work on the parts. “Who makes the noise” names them, the loudest first.';

  @override
  String get tutNoiseAcTitle => 'The filter and its disturbances';

  @override
  String get tutNoiseAcText =>
      'Press AC. The curve is the response of the circuit: hum adds to the signal and does not bend it. In pink, below, is how loud noise and hum are compared with the signal. Where they come close to the curve, you would hear them.';

  @override
  String get beginnerSpectrumHint =>
      'The signal, its harmonics and the noise below them.';

  @override
  String get scopeOpen => 'Live oscilloscope';

  @override
  String get scopeTitle => 'Oscilloscope';

  @override
  String get scopeGenerator => 'Generator';

  @override
  String get scopeNote => 'Musical note';

  @override
  String get scopeTwoTones => 'Two sines';

  @override
  String get scopeReal => 'Noise and hum';

  @override
  String get scopeOwnScale => 'Own scale for each trace';

  @override
  String get scopeLong => 'Show 50 ms';

  @override
  String get scopeUpdating => 'updating…';

  @override
  String get scopeIn => 'Input';

  @override
  String get scopeOut => 'Output';

  @override
  String get scopeInPeak => 'Input peak to peak';

  @override
  String get scopeOutPeak => 'Output peak to peak';

  @override
  String get scopeGain => 'Gain';

  @override
  String get scopeSnr => 'Signal to noise';

  @override
  String get scopeSnrHum => 'Signal to noise and hum';

  @override
  String get scopeSpectrum => 'Spectrum';

  @override
  String get scopeNoSource =>
      'Add a voltage source or a microphone: it is the generator.';

  @override
  String get scopeUnsettled =>
      'The wave has not fully settled: small differences between periods remain.';

  @override
  String get tutScopeTitle => 'The live oscilloscope';

  @override
  String get tutScopeText =>
      'Press “Live oscilloscope”. Blue is the input, green the output at the measured node. Move Frequency and Amplitude, or pick a square, a note or two sines: ngspice solves again at every move and the picture follows. Change the measured node or the value of a part and watch it react.';

  @override
  String get infoLimits =>
      'A short introduction: for a real part the datasheet decides.';

  @override
  String get sideExplore => 'Explore';

  @override
  String get sideComponent => 'Component';

  @override
  String get sideSelection => 'Selection';

  @override
  String get sideWire => 'Wire';

  @override
  String get sideResults => 'Results';

  @override
  String get sideNoResult =>
      'No result for this revision yet. Run an analysis above.';

  @override
  String get sideEdit => 'Edit';

  @override
  String get sideProperties => 'Properties';

  @override
  String get sideTerminals => 'Terminals and their nodes';

  @override
  String get sideMeasure => 'Measure on the schematic';

  @override
  String get sideModel => 'Model';

  @override
  String get sideRealPart => 'Real part';

  @override
  String get sideHoles => 'Holes on the board';

  @override
  String get sideQuick => 'Quick change, from a tenth to ten times';

  @override
  String get sideKnob => 'Position of the knob';

  @override
  String get sideOpen => 'Show the result of';

  @override
  String get sideCopy => 'Copy the data';

  @override
  String barRevision(String rev) {
    return 'Revision $rev';
  }

  @override
  String get barRevisionHelp =>
      'Every change to the project creates a new revision. Undo goes back to an earlier one.';

  @override
  String get barTool => 'Tool';

  @override
  String get barToolHelp => 'The tool in use and what a click does now';

  @override
  String get barStatus => 'Status';

  @override
  String get barStatusHelp => 'The last operation of the program';

  @override
  String get barEngine => 'Simulator';

  @override
  String get barEngineHelp => 'The program that solves the circuit';

  @override
  String get libraryIncompleteTitle => 'Need more values';

  @override
  String libraryMissing(String values) {
    return 'Missing: $values';
  }

  @override
  String get groupDigital => 'Logic and sensors';

  @override
  String get variantLogic => 'Logic circuit';

  @override
  String get variantAnalogSwitch => 'Analog switch';

  @override
  String get variantOptocoupler => 'Optocoupler';

  @override
  String get variantTemperatureSensor => 'Temperature sensor';

  @override
  String get variantCable => 'Cable';

  @override
  String get fieldCableMetres => 'Length (m)';

  @override
  String get fieldTemperature => 'Temperature (°C)';

  @override
  String get variantAnalogComparator => 'Comparator IC';

  @override
  String get variantOta => 'Transconductance amplifier';

  @override
  String get variantVca => 'Voltage-controlled amplifier';

  @override
  String get variantAnalogMultiplier => 'Analog multiplier';

  @override
  String get variantCompandor => 'Compandor';

  @override
  String get variantAudioPowerAmp => 'Audio power amplifier';

  @override
  String get variantAnalogTimer => 'Timer IC';

  @override
  String get variantAnalogOscillator => 'Waveform generator / PLL';

  @override
  String get variantBbd => 'Bucket-brigade delay';

  @override
  String get variantBbdClock => 'Two-phase clock driver';

  @override
  String get variantDigitalDelay => 'Digital delay IC';

  @override
  String get fieldBbdFrequency => 'Clock frequency (Hz)';

  @override
  String get fieldDigitalDelay => 'Delay (ms)';

  @override
  String get imageStale => 'out of date: the circuit changed';

  @override
  String get variantDynamic => 'Dynamic microphone';

  @override
  String get toolArea => 'Area';

  @override
  String get areaDraw => 'Draw an area';

  @override
  String get hintArea =>
      'Drag on the sheet to draw an area, then give it a name and a colour.';

  @override
  String get areaHelp =>
      'Drag the border or the title to move an area with what is inside (Option: the frame only). The bottom right corner resizes it. Double click changes name and colour.';

  @override
  String get saveNameRule =>
      'Letters, digits, - and _ only, at most 48, without spaces.';

  @override
  String get saveNameLabel => 'Project name';

  @override
  String get saveFileIn => 'Project file';

  @override
  String get saveChangeFolder => 'Change folder…';

  @override
  String get saveFailed => 'Saving failed';

  @override
  String saveFileOver(String name) {
    return 'Replace the file $name.zip?';
  }

  @override
  String get saveFileOverText =>
      'The chosen folder already has a file with this name. This cannot be undone.';

  @override
  String get quitTitle => 'Save the project before closing?';

  @override
  String quitTitleNamed(String name) {
    return 'Save the changes to $name?';
  }

  @override
  String get quitTextNew =>
      'This circuit is not a saved project yet. You can create one with a name and a folder. If you do not save, it stays only as a draft, which is lost when another project is opened or created.';

  @override
  String get quitText =>
      'If you do not save, the changes stay only in the draft, which is lost when another project is opened or created.';

  @override
  String get quitCreate => 'Create project…';

  @override
  String get quitDiscard => 'Don\'t save';

  @override
  String get quitUnknown => 'Cannot check whether work is saved';

  @override
  String get quitUnknownText =>
      'The engine does not answer. Closing may lose work that is not saved as a project.';

  @override
  String get quitAnyway => 'Close anyway';

  @override
  String get tipOp => 'DC voltages and currents at rest, with no signal.';

  @override
  String get tipAc => 'Gain and phase against frequency, for small signals.';

  @override
  String get tipTran => 'The voltage instant by instant, like an oscilloscope.';

  @override
  String get tipSpectrum =>
      'The signal, its harmonics and the noise by frequency.';

  @override
  String get tipOpDetails =>
      'The point at rest with current, power and region of each part.';

  @override
  String get tipCompression =>
      'Output level against input level: threshold and ratio of a compressor.';

  @override
  String get tipDc => 'The output while a source is swept in DC.';

  @override
  String get tipNoise =>
      'The noise of the components at the output, by frequency.';

  @override
  String get tipParameter =>
      'How a result changes as the value of one part changes.';

  @override
  String get tipTemperature => 'How the output changes with temperature.';

  @override
  String get tipMonte =>
      'Monte Carlo: the effect of the tolerances of the parts.';

  @override
  String get tipImpedance => 'The impedance the source sees, by frequency.';

  @override
  String get tipCurrent => 'The current of the source instant by instant.';

  @override
  String get tipDelay =>
      'Group delay: how long each frequency takes to get through.';

  @override
  String get tipSensitivity => 'Which parts matter most for the result.';

  @override
  String get tipZout => 'The output impedance, by frequency.';

  @override
  String get tipFamily =>
      'Several curves together, one for each value of a part.';

  @override
  String get tipCurves =>
      'The characteristic curves of a diode, transistor or valve.';

  @override
  String get optMissing => 'Enter a value';

  @override
  String get optAmplitudeNeeded =>
      'The source is at 0 V: enter the signal amplitude, for example 1';

  @override
  String get optAmplitudeProposed =>
      'The source is at 0 V, so a 1 V test signal is proposed. Change it if needed.';

  @override
  String get optHelpRun => 'What you change here is saved with the project.';
}
