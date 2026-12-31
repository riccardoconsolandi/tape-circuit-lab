import '../dynamic_transfer.dart' show dynamicTransferName;
import '../analysis_options.dart' show optionChoice;
import 'si.dart';
import '../l10n/app_localizations.dart';
import 'backend_messages.dart';

/// Analysis settings as `name value`, without internal switches.
List<String> optionLines(AppLocalizations l, Object? options) => [
  if (options is Map)
    for (final e in options.entries)
      if (e.value is num || e.value is String)
        optionLine(l, '${e.key}', e.value),
];

/// `amplitude: 0.5` reads "Amplitude 500 mV".
String optionLine(AppLocalizations l, String key, Object value) {
  final (label, unit) = switch (key) {
    'source' => (l.labDrive, ''),
    'amplitude' => (l.optAmplitude, 'V'),
    'offset' => (l.optOffset, 'V'),
    'frequency' => (l.optFrequency, 'Hz'),
    'frequency2' => (l.optSecondTone, 'Hz'),
    'warmup_cycles' => (l.optWarmup, null),
    'window' => (l.optWindowShort, ''),
    'harmonics' => (l.optHarmonicCount, null),
    'band_hz' => (l.optBandShort, 'Hz'),
    'scale' => (l.optScale, ''),
    'waveform' => (l.optWaveform, ''),
    'maxstep' => (l.optMaxStep, 's'),
    _ => (uiLabel(l, key), null),
  };
  final text = value is num && unit != null
      ? siValue(value, unit)
      : value is String
      ? optionChoice(l, value)
      : '$value';
  return '$label $text';
}

final _unit = RegExp(r'^(.*?),? (V rms|V RMS|V|A|W|J|Hz|%|dB|s)$');

/// A measured quantity as label and value, with the unit beside the number.
(String, String) measuredFigure(String label, num value) {
  final match = RegExp(r'(per|al) s$').hasMatch(label)
      ? null
      : _unit.firstMatch(label);
  final unit = match?.group(2) ?? '';
  return (
    match?.group(1) ?? label,
    unit == '%'
        ? '${value.toStringAsPrecision(4)} %'
        : unit == 'dB'
        ? '${value.toStringAsFixed(1)} dB'
        : unit.isEmpty
        ? value.toStringAsPrecision(5)
        : siValue(value, unit, digits: 5),
  );
}

/// Every analysis of the side column, with the short name on its square.
const analysisTiles = [
  ('op', 'OP'),
  ('ac', 'AC'),
  ('tran', 'TRAN'),
  ('spectrum', 'FFT'),
  ('op_details', 'OP+'),
  ('dynamic_transfer', 'COMP'),
  ('dc', 'DC'),
  ('noise', 'NOISE'),
  ('parameter', 'PARAM'),
  ('temperature', 'TEMP'),
  ('monte', 'MC'),
  ('impedance', 'IMP'),
  ('current', 'CURR'),
  ('group_delay', 'DELAY'),
  ('sensitivity', 'SENS'),
  ('zout', 'ZOUT'),
  ('family', 'FAM'),
  ('curves', 'CURVE'),
];

/// One sentence on what an analysis does, shown over its square.
String analysisTip(AppLocalizations l, String mode) => switch (mode) {
  'op' => l.tipOp,
  'ac' => l.tipAc,
  'tran' => l.tipTran,
  'spectrum' => l.tipSpectrum,
  'op_details' => l.tipOpDetails,
  'dynamic_transfer' => l.tipCompression,
  'dc' => l.tipDc,
  'noise' => l.tipNoise,
  'parameter' => l.tipParameter,
  'temperature' => l.tipTemperature,
  'monte' => l.tipMonte,
  'impedance' => l.tipImpedance,
  'current' => l.tipCurrent,
  'group_delay' => l.tipDelay,
  'sensitivity' => l.tipSensitivity,
  'zout' => l.tipZout,
  'family' => l.tipFamily,
  'curves' => l.tipCurves,
  _ => analysisName(l, mode),
};

/// Name of an analysis; the engine's own mode key when it has none.
String analysisName(AppLocalizations l, String mode) => switch (mode) {
  'dynamic_transfer' => dynamicTransferName(l),
  'op' || 'op_details' => l.anOp,
  'ac' => l.optFamilyAc,
  'tran' => l.optFamilyTran,
  'dc' => l.anDc,
  'noise' => l.anNoise,
  'spectrum' => l.anSpectrum,
  'parameter' => l.anParameter,
  'temperature' => l.anTemperature,
  'impedance' => l.anImpedance,
  'current' => l.anCurrent,
  'group_delay' => l.anDelay,
  'sensitivity' => l.anSensitivity,
  'zout' => l.anZout,
  'family' => l.anFamily,
  'curves' => l.anCurves,
  'monte' => 'Monte Carlo',
  'fft' => 'FFT + THD',
  'power' => l.anPower,
  'energy' => l.anEnergy,
  'headroom' => l.anHeadroom,
  'audio' => l.anAudio,
  'hum' => l.lineHum,
  _ => mode.toUpperCase(),
};

/// Which real conditions a result was computed with, and which it left out.
List<String> conditionLines(AppLocalizations l, Map data) {
  if (data['conditions'] case final Map found) {
    String names(Object? list) => [
      for (final name in list as List)
        switch (name) {
          'supply' => l.conditionSupply,
          'hum' => l.lineHum,
          'noise' => l.anNoise,
          _ => '$name',
        },
    ].join(', ');
    return [
      if ((found['applied'] as List).isNotEmpty)
        l.conditionsApplied(names(found['applied']))
      else
        l.conditionsNone,
      if ((found['ignored'] as List).isNotEmpty)
        l.conditionsIgnored(names(found['ignored'])),
      // Otherwise turning real conditions on seems to do nothing.
      if (data['noise_report'] case {'hum_V': final num hum} when hum < 1e-9)
        l.conditionsNoHum,
    ];
  }
  return const [];
}

/// Power and energy of one part as label and value, in a fixed order. Fields
/// this version does not know are left out instead of breaking the panel.
List<(String, String)> powerFigures(
  AppLocalizations l,
  Map data, [
  List<String> pins = const [],
]) {
  final rows = <(String, String)>[];
  void add(String label, Object? value, String unit) {
    if (value is num) rows.add((label, siValue(value, unit, digits: 5)));
  }

  add(l.powerMean, data['mean_W'], 'W');
  add(l.powerPeak, data['peak_W'], 'W');
  add(l.powerEnergy, data['energy_J'], 'J');
  add(l.powerPeakV, data['peak_V'], 'V');
  add(l.powerPeakA, data['peak_A'], 'A');
  add(l.powerRmsA, data['rms_A'], 'A');
  // Two terminals carry the same current: no need to repeat it.
  if (data['terminal_peak_A'] case final Map all when all.length > 2) {
    for (final (i, e) in all.entries.indexed) {
      add(l.powerPeakPin(i < pins.length ? pins[i] : '${e.key}'), e.value, 'A');
    }
  }
  if (data['reading'] case final Map shown) {
    rows.addAll(meterFigures(shown, l));
  }
  add(l.powerStored, data['final_stored_J'], 'J');
  add(l.powerStoredDelta, data['delta_stored_J'], 'J');
  add(l.powerDissipated, data['dissipated_J'], 'J');
  return rows;
}

/// Reading of a meter. The needle movement of a VU meter is not modelled.
List<(String, String)> meterFigures(Map reading, [AppLocalizations? l]) => [
  if (reading['vu'] case final num vu)
    ('VU', '${vu.toStringAsFixed(1)} VU')
  else if (reading.containsKey('vu'))
    ('VU', '−∞ VU'),
  for (final (key, unit) in const [
    ('mean_V', 'V'),
    ('mean_A', 'A'),
    ('rms_V', 'V'),
    ('rms_A', 'A'),
  ])
    if (reading[key] case final num value)
      (
        key.startsWith('rms') ? l?.meterRms ?? 'RMS' : l?.meterMean ?? 'DC',
        siValue(value, unit, digits: 5),
      ),
];

/// Maps stable command identifiers to generated, localized labels.
String uiLabel(AppLocalizations l, String key) => switch (key) {
  'New' => l.newAction,
  'Save' => l.saveAction,
  'Save as…' => l.saveAsAction,
  'Open' => l.openAction,
  'Models' => l.modelsAction,
  'Undo' => l.undoAction,
  'Redo' => l.redoAction,
  'Present' => l.presentAction,
  'Exit' => l.exitAction,
  'Annotate' => l.annotateAction,
  'Examples' => l.examplesMenu,
  'Board' => l.boardMenu,
  'schematic' => l.schematic,
  'breadboard' => l.breadboard,
  'perfboard' => l.perfboard,
  'stripboard' => l.stripboard,
  'turretboard' => l.turretboard,
  'View' => l.viewMenu,
  'Open guide' => l.helpTitle,
  'Setup' => l.setupMenu,
  'Simulation' => l.simulationMenu,
  'Settings' => l.settingsMenu,
  'Options' => l.optionsAction,
  'Run' => l.runAction,
  'Validate' => l.validateAction,
  'Import ZIP' => l.importZip,
  'Export ZIP' => l.exportZip,
  'Export ZIP + results' => l.exportZipResults,
  'Export folder…' => l.exportFolder,
  'Ask where to save' => l.askSave,
  'Import JSON' => l.importJson,
  'Copy JSON' => l.copyJson,
  'Recover' => l.recoverAction,
  'Clear stored WAV' => l.clearWav,
  'split on/off' => l.splitToggle,
  'Open dedicated window' => l.dedicatedWindow,
  'Live settings' => l.liveSettings,
  'Reset zoom' => l.resetZoom,
  'Fit to window' => l.fitWindow,
  'Toggle library' => l.toggleLibrary,
  'Toggle inspector' => l.toggleInspector,
  'AC range' => l.acRange,
  'Transient source' => l.transientSource,
  'Rotate' => l.rotateAction,
  'Duplicate' => l.duplicateAction,
  'Delete' => l.deleteAction,
  'Import model' => l.importModel,
  'Add datasheet' => l.addDatasheet,
  'Package & pinout' => l.packagePinout,
  'Tolerance & ratings' => l.toleranceRatings,
  'Cancel' => l.uiCancel,
  'Close' => l.uiClose,
  'Hide' => l.uiHide,
  'Clear' => l.uiClear,
  'Flip H' => l.uiFlipH,
  'Flip V' => l.uiFlipV,
  'Gang' => l.uiGang,
  'Preferred' => l.uiPreferred,
  'Type' => l.uiType,
  'Tube type (virtual)' => l.uiTubeType,
  'Lab / Export' => l.uiLabExport,
  'Hum and grounding' => l.uiHum,
  'Console' => l.consoleTitle,
  'Import netlist' => l.menuImportNetlist,
  'Arrange schematic' => l.menuAutoLayout,
  'Sheet settings' => l.menuSheet,
  'Copy netlist' => l.uiCopyNetlist,
  'Copy rows' => l.uiCopyRows,
  'Copy log' => l.uiCopyLog,
  'Freeze A' => l.uiFreezeA,
  'Clear ref' => l.uiClearRef,
  'Pin trace' => l.uiPinTrace,
  'Enlarge results' => l.uiEnlargeResults,
  'Restore results' => l.uiRestoreResults,
  'Ready' => l.uiReady,
  'Working…' => l.uiWorking,
  'Saved' => l.uiSaved,
  'Connecting…' => l.uiConnecting,
  'Select' => l.select,
  'Wire' => l.wire,
  'ts' => l.typeTs,
  'trs' => l.typeTrs,
  'ts-3.5' => l.typeMiniTs,
  'trs-3.5' => l.typeMiniTrs,
  'trrs-3.5' => l.typeMiniTrrs,
  'xlr3' => l.typeXlr,
  'rca' => 'RCA',
  'voltmeter' => l.typeVoltmeter,
  'ammeter' => l.typeAmmeter,
  'vu' => l.typeVu,
  'layout:design' => l.layoutDesign,
  'layout:analysis' => l.layoutAnalysis,
  'layout:audio' => l.layoutAudio,
  'layout:assembly' => l.layoutAssembly,
  'layout:presentation' => l.layoutPresentation,
  'layout:reset' => l.layoutReset,
  'workflow:toggle' => l.workflowGuide,
  _ => key,
};

String? uiGuide(AppLocalizations l, String key) => switch (key) {
  'Select' => l.guideSelect,
  'Wire' => l.guideWire,
  'GND' => l.guideGround,
  'OP' => l.guideOp,
  'AC' => l.guideAc,
  'TRAN' => l.guideTran,
  'SPECTRUM' => l.guideSpectrum,
  _ => null,
};

/// Status messages are kept in one neutral form and shown in the current
/// language, so switching language also translates the message on screen.
String uiStatus(AppLocalizations l, String s) {
  final fixed = switch (s) {
    'Circuit changed • rerun analysis' => l.statusRerun,
    'Circuit changed. Retry.' => l.statusRetry,
    'Exports ask for a location' => l.statusExportAsk,
    'ngspice unavailable' => l.statusNoEngine,
    _ => null,
  };
  if (fixed != null) return fixed;
  for (final (pattern, text) in <(String, String Function(List<String>))>[
    (r'ngspice  •  (\d+) samples', (g) => l.statusSamples(int.parse(g[0]))),
    (
      r'Extracted (\w+) • (\d+) samples',
      (g) => l.statusExtracted(uiLabel(l, g[0]), int.parse(g[1])),
    ),
    (r'Exported (.+)', (g) => l.statusExported(g[0])),
    (r'Exports go to (.+)', (g) => l.statusExportFolder(g[0])),
    (r'Topology valid • (\d+) nodes', (g) => l.statusTopology(g[0])),
    (
      r'Live • (\w+) running',
      (g) => l.statusLiveRunning(analysisName(l, g[0])),
    ),
    (r'Live • (\w+) failed', (g) => l.statusLiveFailed(analysisName(l, g[0]))),
    (
      r'Live • (\w+) • (\d+) samples • cached',
      (g) => l.statusLiveCached(analysisName(l, g[0]), g[1]),
    ),
    (
      r'Live • (\w+) • (\d+) samples • (\d+) ms',
      (g) => l.statusLiveDone(analysisName(l, g[0]), g[1], g[2]),
    ),
  ]) {
    final match = RegExp('^$pattern\$').firstMatch(s);
    if (match != null) {
      return text([
        for (var i = 1; i <= match.groupCount; i++) match.group(i)!,
      ]);
    }
  }
  final label = uiLabel(l, s);
  return label == s ? backendText(l.localeName, s) : label;
}
