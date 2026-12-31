// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_it.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('it'),
  ];

  /// No description provided for @externalAnalysisTitle.
  ///
  /// In en, this message translates to:
  /// **'AI analysis'**
  String get externalAnalysisTitle;

  /// No description provided for @externalAnalysisFailed.
  ///
  /// In en, this message translates to:
  /// **'Analysis failed'**
  String get externalAnalysisFailed;

  /// No description provided for @externalAnalysisDetails.
  ///
  /// In en, this message translates to:
  /// **'Result details'**
  String get externalAnalysisDetails;

  /// No description provided for @schematic.
  ///
  /// In en, this message translates to:
  /// **'Schematic'**
  String get schematic;

  /// No description provided for @breadboard.
  ///
  /// In en, this message translates to:
  /// **'Breadboard'**
  String get breadboard;

  /// No description provided for @perfboard.
  ///
  /// In en, this message translates to:
  /// **'Perfboard'**
  String get perfboard;

  /// No description provided for @stripboard.
  ///
  /// In en, this message translates to:
  /// **'Stripboard'**
  String get stripboard;

  /// No description provided for @signalLab.
  ///
  /// In en, this message translates to:
  /// **'Signal Lab'**
  String get signalLab;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @systemDefault.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get systemDefault;

  /// No description provided for @italian.
  ///
  /// In en, this message translates to:
  /// **'Italiano'**
  String get italian;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @select.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get select;

  /// No description provided for @wire.
  ///
  /// In en, this message translates to:
  /// **'Wire'**
  String get wire;

  /// No description provided for @ground.
  ///
  /// In en, this message translates to:
  /// **'Ground'**
  String get ground;

  /// No description provided for @resistor.
  ///
  /// In en, this message translates to:
  /// **'Resistor'**
  String get resistor;

  /// No description provided for @capacitor.
  ///
  /// In en, this message translates to:
  /// **'Capacitor'**
  String get capacitor;

  /// No description provided for @inductor.
  ///
  /// In en, this message translates to:
  /// **'Inductor'**
  String get inductor;

  /// No description provided for @voltageSource.
  ///
  /// In en, this message translates to:
  /// **'Voltage source'**
  String get voltageSource;

  /// No description provided for @currentSource.
  ///
  /// In en, this message translates to:
  /// **'Current source'**
  String get currentSource;

  /// No description provided for @diode.
  ///
  /// In en, this message translates to:
  /// **'Diode'**
  String get diode;

  /// No description provided for @transistor.
  ///
  /// In en, this message translates to:
  /// **'Transistor'**
  String get transistor;

  /// No description provided for @potentiometer.
  ///
  /// In en, this message translates to:
  /// **'Potentiometer'**
  String get potentiometer;

  /// No description provided for @operationalAmplifier.
  ///
  /// In en, this message translates to:
  /// **'Operational amplifier'**
  String get operationalAmplifier;

  /// No description provided for @switchComponent.
  ///
  /// In en, this message translates to:
  /// **'Switch'**
  String get switchComponent;

  /// No description provided for @connector.
  ///
  /// In en, this message translates to:
  /// **'Connector'**
  String get connector;

  /// No description provided for @transformer.
  ///
  /// In en, this message translates to:
  /// **'Transformer'**
  String get transformer;

  /// No description provided for @guideR.
  ///
  /// In en, this message translates to:
  /// **'Resistor\nLimits current and converts electrical energy into heat.\nFor an ideal linear resistor: V = R·I; absorbed power P = V·I.'**
  String get guideR;

  /// No description provided for @guideC.
  ///
  /// In en, this message translates to:
  /// **'Capacitor\nStores energy in an electric field and can couple or filter signals.\nFor constant capacitance: i = C·dv/dt; stored energy E = ½C·V².'**
  String get guideC;

  /// No description provided for @guideL.
  ///
  /// In en, this message translates to:
  /// **'Inductor\nStores energy in a magnetic field and opposes changes in current.\nFor constant inductance: v = L·di/dt; stored energy E = ½L·I².'**
  String get guideL;

  /// No description provided for @guideV.
  ///
  /// In en, this message translates to:
  /// **'Voltage source\nSets a specified voltage between its terminals. An ideal source has no current limit; real supplies do.'**
  String get guideV;

  /// No description provided for @guideI.
  ///
  /// In en, this message translates to:
  /// **'Current source\nSets a specified current through its terminals. An ideal source has unlimited voltage compliance; real sources do not.'**
  String get guideI;

  /// No description provided for @guideD.
  ///
  /// In en, this message translates to:
  /// **'Diode\nA semiconductor junction that conducts asymmetrically and can rectify or clip signals. Its current depends nonlinearly on voltage, temperature and model.'**
  String get guideD;

  /// No description provided for @guideQ.
  ///
  /// In en, this message translates to:
  /// **'BJT\nA bipolar transistor can amplify or switch. Collector current depends on base-emitter voltage and operating region; gain is not a universal constant.'**
  String get guideQ;

  /// No description provided for @guideJ.
  ///
  /// In en, this message translates to:
  /// **'JFET\nA junction field-effect transistor controls channel current with gate-source voltage. Its behavior depends on bias and the selected model.'**
  String get guideJ;

  /// No description provided for @guideM.
  ///
  /// In en, this message translates to:
  /// **'MOSFET\nA field-effect transistor controls channel current via gate voltage. Threshold is not the voltage for full conduction; device models and ratings matter.'**
  String get guideM;

  /// No description provided for @guideP.
  ///
  /// In en, this message translates to:
  /// **'Potentiometer\nAn adjustable resistive divider. Under load, the output depends on both resistance and the connected circuit.'**
  String get guideP;

  /// No description provided for @guideW.
  ///
  /// In en, this message translates to:
  /// **'LM3914 LED bar driver\nTen LEDs light in equal voltage steps, as a bar or a single dot. TI no longer makes it: check where you can get one.'**
  String get guideW;

  /// No description provided for @guideU.
  ///
  /// In en, this message translates to:
  /// **'Operational amplifier\nAmplifies differential input voltage, often with feedback. Ideal models omit limitations such as supply rails, bandwidth and output current.'**
  String get guideU;

  /// No description provided for @guideA.
  ///
  /// In en, this message translates to:
  /// **'Dual powered op amp\nAn amplifier with explicit power connections. Its behavior and limits depend on the chosen model and supply.'**
  String get guideA;

  /// No description provided for @guideS.
  ///
  /// In en, this message translates to:
  /// **'Switch\nChanges connectivity between terminals. Idealized models may omit contact resistance, bounce and voltage/current ratings.'**
  String get guideS;

  /// No description provided for @guideK.
  ///
  /// In en, this message translates to:
  /// **'Connector\nDefines external electrical terminals. Check the physical pinout and ratings before assembly.'**
  String get guideK;

  /// No description provided for @guideF.
  ///
  /// In en, this message translates to:
  /// **'Transformer\nCoupled windings transfer energy through magnetic flux. Induced voltage follows Faraday’s law; models can omit saturation and losses.'**
  String get guideF;

  /// No description provided for @guideT.
  ///
  /// In en, this message translates to:
  /// **'Triode\nA vacuum tube uses grid voltage to control plate current. Model behavior depends on bias; real tube circuits can contain dangerous voltages.'**
  String get guideT;

  /// No description provided for @guideH.
  ///
  /// In en, this message translates to:
  /// **'Multisection tube\nA virtual multi-terminal tube model. Check its model assumptions and pin mapping; real circuits can contain dangerous voltages.'**
  String get guideH;

  /// No description provided for @guideX.
  ///
  /// In en, this message translates to:
  /// **'Subcircuit\nA reusable circuit block. Its behavior, terminals and limitations depend on the selected model.'**
  String get guideX;

  /// No description provided for @paletteHint.
  ///
  /// In en, this message translates to:
  /// **'Hover over an element to learn its purpose and principles.'**
  String get paletteHint;

  /// No description provided for @newAction.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get newAction;

  /// No description provided for @saveAction.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveAction;

  /// No description provided for @openAction.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get openAction;

  /// No description provided for @modelsAction.
  ///
  /// In en, this message translates to:
  /// **'Models'**
  String get modelsAction;

  /// No description provided for @undoAction.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undoAction;

  /// No description provided for @redoAction.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get redoAction;

  /// No description provided for @presentAction.
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get presentAction;

  /// No description provided for @exitAction.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get exitAction;

  /// No description provided for @annotateAction.
  ///
  /// In en, this message translates to:
  /// **'Annotate'**
  String get annotateAction;

  /// No description provided for @examplesMenu.
  ///
  /// In en, this message translates to:
  /// **'Examples'**
  String get examplesMenu;

  /// No description provided for @helpTitle.
  ///
  /// In en, this message translates to:
  /// **'Getting started'**
  String get helpTitle;

  /// No description provided for @helpSearch.
  ///
  /// In en, this message translates to:
  /// **'Search the guide'**
  String get helpSearch;

  /// No description provided for @helpNoResults.
  ///
  /// In en, this message translates to:
  /// **'No matching topics'**
  String get helpNoResults;

  /// No description provided for @helpStartTitle.
  ///
  /// In en, this message translates to:
  /// **'Create, open and save a project'**
  String get helpStartTitle;

  /// No description provided for @helpStartBody.
  ///
  /// In en, this message translates to:
  /// **'File → New clears the drawing and Examples loads a ready circuit: both replace the current draft, and Undo brings it back. Home lists saved projects and first examples.\nSave stores a named snapshot (letters, digits, - and _). File → Open lists them. Saving under a used name asks before replacing the copy; Save as… starts from an empty name.\nThe current draft is kept automatically, also after quitting.'**
  String get helpStartBody;

  /// No description provided for @helpEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Place, select, move and rotate parts'**
  String get helpEditTitle;

  /// No description provided for @helpEditBody.
  ///
  /// In en, this message translates to:
  /// **'In Schematic open a folder on the left and choose a part, or press its letter: R resistor, C capacitor, L inductor, V and I sources, D diode, Q transistor, and so on; each letter is shown in the list. The symbol follows the pointer and every click places one. Space or ⌘R rotates it. Esc or the right button puts it down.\nWith Select, click a part to inspect it and drag it to move it. Drag on empty space to select an area, ⌘A selects everything: then drag one part to move them all. Space or ⌘R rotates the selection, Delete removes it. Shift+click adds or removes a part.\nThe wheel or a pinch zooms at the pointer, two fingers or a right-button drag move the sheet. ⌘0 fits the circuit; the same commands are at the bottom right.\nMoving the drawing never changes the electrical connections.'**
  String get helpEditBody;

  /// No description provided for @helpSimulationTitle.
  ///
  /// In en, this message translates to:
  /// **'Operating point'**
  String get helpSimulationTitle;

  /// No description provided for @helpSimulationBody.
  ///
  /// In en, this message translates to:
  /// **'OP computes the steady DC voltages and currents, with capacitors open and inductors shorted. Start here with transistors: if the bias is wrong, every other analysis will be too.\nOhm’s law V = R·I and power P = V·I link the numbers.\nResults appear on the schematic next to the nets, with the region of each transistor: active, saturation or cutoff. In the analysis panel, Device curves draws the output characteristics of one part, with the load line set by the rest of the circuit. The load line neglects the base current.'**
  String get helpSimulationBody;

  /// No description provided for @helpAudioTitle.
  ///
  /// In en, this message translates to:
  /// **'Import, simulate and compare audio'**
  String get helpAudioTitle;

  /// No description provided for @helpAudioBody.
  ///
  /// In en, this message translates to:
  /// **'Open Signal lab → Audio. Choose the driving source and the peak voltage that full scale represents, then Load and simulate a WAV. Up to 48,000 samples are processed offline, not in real time.\nYou can set the source resistance, the oversampling (more points, less aliasing, longer wait) and the rate of the resulting WAV.\nPlay original and processed to compare them: A/B uses one common gain, so the level difference is real. After changing the circuit use Resimulate WAV: the old result is no longer current. Playback volume is not the simulated voltage; start low.'**
  String get helpAudioBody;

  /// No description provided for @helpPhysicalTitle.
  ///
  /// In en, this message translates to:
  /// **'Build a breadboard, perfboard, stripboard or turret board'**
  String get helpPhysicalTitle;

  /// No description provided for @helpPhysicalBody.
  ///
  /// In en, this message translates to:
  /// **'Choose the board, then Generate, or New and place parts by hand with Place. Drag to move; Rotate, Lock and Package are in the bar. On a stripboard, Add cut interrupts a track between two holes.\nFor tube and high-voltage circuits use the turret board: parts go between turrets, tubes and transformers on the chassis. Options holds the minimum distance between nets, which you take from the applicable standard.\nValidate compares the copper with the schematic and finds shorts and missing links. As wired OP simulates what the board really connects.\nAlways check pinout, polarity and ratings on the real part. The program does not certify the safety of mains or high-voltage circuits.'**
  String get helpPhysicalBody;

  /// No description provided for @helpAiTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect an AI or MCP client'**
  String get helpAiTitle;

  /// No description provided for @helpAiBody.
  ///
  /// In en, this message translates to:
  /// **'External access is off until you turn it on with External access in the area row. Choose Read and simulate, or allow changes too, then copy the entry for Codex or Claude into the client configuration.\nThe client works on the project open here: its changes appear in this window and Undo reverts them. If you both edit, the older request is refused. Turning access off revokes it at once. Save before letting a client edit, and check its results.'**
  String get helpAiBody;

  /// No description provided for @exampleMore.
  ///
  /// In en, this message translates to:
  /// **'More examples…'**
  String get exampleMore;

  /// No description provided for @exampleRc.
  ///
  /// In en, this message translates to:
  /// **'RC low-pass filter'**
  String get exampleRc;

  /// No description provided for @exampleDivider.
  ///
  /// In en, this message translates to:
  /// **'Voltage divider'**
  String get exampleDivider;

  /// No description provided for @exampleHighpass.
  ///
  /// In en, this message translates to:
  /// **'RC high-pass filter'**
  String get exampleHighpass;

  /// No description provided for @exampleBjt.
  ///
  /// In en, this message translates to:
  /// **'Transistor amplifier'**
  String get exampleBjt;

  /// No description provided for @exampleClip.
  ///
  /// In en, this message translates to:
  /// **'Diode clipper'**
  String get exampleClip;

  /// No description provided for @exampleFuzz.
  ///
  /// In en, this message translates to:
  /// **'Fuzz stage'**
  String get exampleFuzz;

  /// No description provided for @exampleOpamp.
  ///
  /// In en, this message translates to:
  /// **'Non-inverting op-amp'**
  String get exampleOpamp;

  /// No description provided for @examplePot.
  ///
  /// In en, this message translates to:
  /// **'Potentiometer'**
  String get examplePot;

  /// No description provided for @boardMenu.
  ///
  /// In en, this message translates to:
  /// **'Board'**
  String get boardMenu;

  /// No description provided for @viewMenu.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get viewMenu;

  /// No description provided for @setupMenu.
  ///
  /// In en, this message translates to:
  /// **'Setup'**
  String get setupMenu;

  /// No description provided for @analysisHeading.
  ///
  /// In en, this message translates to:
  /// **'Analysis'**
  String get analysisHeading;

  /// No description provided for @optionsAction.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get optionsAction;

  /// No description provided for @runAction.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get runAction;

  /// No description provided for @inspectorHint.
  ///
  /// In en, this message translates to:
  /// **'Select a component to edit it. Drag it to move it, or drag on empty space to select an area. Click a pin to probe, a wire to select it.'**
  String get inspectorHint;

  /// No description provided for @guideSelect.
  ///
  /// In en, this message translates to:
  /// **'Select and inspect a component. Drag it to change its position without changing its electrical connections.'**
  String get guideSelect;

  /// No description provided for @guideWire.
  ///
  /// In en, this message translates to:
  /// **'Connect two terminals to the same electrical node. Kirchhoff’s current law states that the algebraic sum of currents at a node is zero.'**
  String get guideWire;

  /// No description provided for @guideGround.
  ///
  /// In en, this message translates to:
  /// **'Reference node for circuit voltages. Choosing a reference does not by itself provide protective earth or make a circuit safe.'**
  String get guideGround;

  /// No description provided for @guideOp.
  ///
  /// In en, this message translates to:
  /// **'Operating point: solves the DC voltages and currents for the selected models and bias conditions.'**
  String get guideOp;

  /// No description provided for @guideAc.
  ///
  /// In en, this message translates to:
  /// **'AC analysis: computes the small-signal frequency response about the DC operating point. It is not a large-signal distortion analysis.'**
  String get guideAc;

  /// No description provided for @guideTran.
  ///
  /// In en, this message translates to:
  /// **'Transient analysis: follows voltages and currents over time using the circuit models and the specified stimulus.'**
  String get guideTran;

  /// No description provided for @labTitle.
  ///
  /// In en, this message translates to:
  /// **'Signal lab & export'**
  String get labTitle;

  /// No description provided for @labAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Analysis'**
  String get labAnalysis;

  /// No description provided for @labAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get labAudio;

  /// No description provided for @labExport.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get labExport;

  /// No description provided for @labFrequency.
  ///
  /// In en, this message translates to:
  /// **'Sine frequency'**
  String get labFrequency;

  /// No description provided for @labAmplitude.
  ///
  /// In en, this message translates to:
  /// **'Peak / full scale'**
  String get labAmplitude;

  /// No description provided for @labTone2.
  ///
  /// In en, this message translates to:
  /// **'Second tone'**
  String get labTone2;

  /// No description provided for @labOffset.
  ///
  /// In en, this message translates to:
  /// **'DC offset'**
  String get labOffset;

  /// No description provided for @labSettling.
  ///
  /// In en, this message translates to:
  /// **'Settling cycles'**
  String get labSettling;

  /// No description provided for @labWav.
  ///
  /// In en, this message translates to:
  /// **'Offline processing, up to 48,000 samples. A and B are played with the same gain.'**
  String get labWav;

  /// No description provided for @labStartFrame.
  ///
  /// In en, this message translates to:
  /// **'Start frame'**
  String get labStartFrame;

  /// No description provided for @labLength.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get labLength;

  /// No description provided for @labRemoveDc.
  ///
  /// In en, this message translates to:
  /// **'Remove wet DC'**
  String get labRemoveDc;

  /// No description provided for @labLoad.
  ///
  /// In en, this message translates to:
  /// **'Load & simulate'**
  String get labLoad;

  /// No description provided for @labResimulate.
  ///
  /// In en, this message translates to:
  /// **'Resimulate WAV'**
  String get labResimulate;

  /// No description provided for @labClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get labClose;

  /// No description provided for @labCancelJob.
  ///
  /// In en, this message translates to:
  /// **'Cancel job'**
  String get labCancelJob;

  /// No description provided for @labDrive.
  ///
  /// In en, this message translates to:
  /// **'Drive source'**
  String get labDrive;

  /// No description provided for @labLoop.
  ///
  /// In en, this message translates to:
  /// **'Loop'**
  String get labLoop;

  /// No description provided for @labVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get labVolume;

  /// No description provided for @labStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get labStop;

  /// No description provided for @labPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get labPause;

  /// No description provided for @labResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get labResume;

  /// No description provided for @validateAction.
  ///
  /// In en, this message translates to:
  /// **'Validate'**
  String get validateAction;

  /// No description provided for @importZip.
  ///
  /// In en, this message translates to:
  /// **'Import ZIP'**
  String get importZip;

  /// No description provided for @exportZip.
  ///
  /// In en, this message translates to:
  /// **'Export ZIP'**
  String get exportZip;

  /// No description provided for @exportZipResults.
  ///
  /// In en, this message translates to:
  /// **'Export ZIP + results'**
  String get exportZipResults;

  /// No description provided for @exportFolder.
  ///
  /// In en, this message translates to:
  /// **'Export folder…'**
  String get exportFolder;

  /// No description provided for @askSave.
  ///
  /// In en, this message translates to:
  /// **'Ask where to save'**
  String get askSave;

  /// No description provided for @importJson.
  ///
  /// In en, this message translates to:
  /// **'Import JSON'**
  String get importJson;

  /// No description provided for @copyJson.
  ///
  /// In en, this message translates to:
  /// **'Copy JSON'**
  String get copyJson;

  /// No description provided for @recoverAction.
  ///
  /// In en, this message translates to:
  /// **'Recover'**
  String get recoverAction;

  /// No description provided for @clearWav.
  ///
  /// In en, this message translates to:
  /// **'Clear stored WAV'**
  String get clearWav;

  /// No description provided for @splitToggle.
  ///
  /// In en, this message translates to:
  /// **'Split view on or off'**
  String get splitToggle;

  /// No description provided for @dedicatedWindow.
  ///
  /// In en, this message translates to:
  /// **'Open dedicated window'**
  String get dedicatedWindow;

  /// No description provided for @liveSettings.
  ///
  /// In en, this message translates to:
  /// **'Live settings'**
  String get liveSettings;

  /// No description provided for @resetZoom.
  ///
  /// In en, this message translates to:
  /// **'Reset zoom'**
  String get resetZoom;

  /// No description provided for @fitWindow.
  ///
  /// In en, this message translates to:
  /// **'Fit to window'**
  String get fitWindow;

  /// No description provided for @toggleLibrary.
  ///
  /// In en, this message translates to:
  /// **'Toggle library'**
  String get toggleLibrary;

  /// No description provided for @toggleInspector.
  ///
  /// In en, this message translates to:
  /// **'Toggle inspector'**
  String get toggleInspector;

  /// No description provided for @acRange.
  ///
  /// In en, this message translates to:
  /// **'AC range'**
  String get acRange;

  /// No description provided for @transientSource.
  ///
  /// In en, this message translates to:
  /// **'Transient source'**
  String get transientSource;

  /// No description provided for @rotateAction.
  ///
  /// In en, this message translates to:
  /// **'Rotate'**
  String get rotateAction;

  /// No description provided for @duplicateAction.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get duplicateAction;

  /// No description provided for @deleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteAction;

  /// No description provided for @importModel.
  ///
  /// In en, this message translates to:
  /// **'Import model'**
  String get importModel;

  /// No description provided for @packagePinout.
  ///
  /// In en, this message translates to:
  /// **'Package & pinout'**
  String get packagePinout;

  /// No description provided for @toleranceRatings.
  ///
  /// In en, this message translates to:
  /// **'Tolerance & ratings'**
  String get toleranceRatings;

  /// No description provided for @modelCatalog.
  ///
  /// In en, this message translates to:
  /// **'Model catalog'**
  String get modelCatalog;

  /// No description provided for @reducedDcTeachingSets.
  ///
  /// In en, this message translates to:
  /// **'Reduced DC teaching sets · NPN'**
  String get reducedDcTeachingSets;

  /// No description provided for @modelCatalogDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'No verified vendor decks or experimental validation. Other built-in devices use ideal or generic models.'**
  String get modelCatalogDisclaimer;

  /// No description provided for @unavailableModels.
  ///
  /// In en, this message translates to:
  /// **'Unavailable models'**
  String get unavailableModels;

  /// No description provided for @changeTubeTerminalMap.
  ///
  /// In en, this message translates to:
  /// **'Change tube terminal map'**
  String get changeTubeTerminalMap;

  /// No description provided for @tubeTerminalMapWarning.
  ///
  /// In en, this message translates to:
  /// **'The new tube has a different terminal map. It will be disconnected for rewiring. Undo restores the previous type and wiring.'**
  String get tubeTerminalMapWarning;

  /// No description provided for @changeType.
  ///
  /// In en, this message translates to:
  /// **'Change type'**
  String get changeType;

  /// No description provided for @probeAction.
  ///
  /// In en, this message translates to:
  /// **'Probe {terminal}'**
  String probeAction(String terminal);

  /// No description provided for @probeMeasuring.
  ///
  /// In en, this message translates to:
  /// **'Measuring…'**
  String get probeMeasuring;

  /// No description provided for @probeFailed.
  ///
  /// In en, this message translates to:
  /// **'Measurement failed'**
  String get probeFailed;

  /// No description provided for @probeNoData.
  ///
  /// In en, this message translates to:
  /// **'No measurement'**
  String get probeNoData;

  /// No description provided for @probeNoInput.
  ///
  /// In en, this message translates to:
  /// **'Gain unavailable: input not observed'**
  String get probeNoInput;

  /// No description provided for @probeNoSignal.
  ///
  /// In en, this message translates to:
  /// **'No signal at this node: the gain is zero'**
  String get probeNoSignal;

  /// No description provided for @probeTimeView.
  ///
  /// In en, this message translates to:
  /// **'Time view'**
  String get probeTimeView;

  /// No description provided for @probeFrequencyView.
  ///
  /// In en, this message translates to:
  /// **'Frequency view'**
  String get probeFrequencyView;

  /// No description provided for @probeReference.
  ///
  /// In en, this message translates to:
  /// **'Compared with: {node} ▾'**
  String probeReference(String node);

  /// No description provided for @probeReferenceSource.
  ///
  /// In en, this message translates to:
  /// **'source ({node})'**
  String probeReferenceSource(String node);

  /// No description provided for @probeReferenceHelp.
  ///
  /// In en, this message translates to:
  /// **'Node the output is compared with. The source still drives the circuit.'**
  String get probeReferenceHelp;

  /// No description provided for @probeReferencePick.
  ///
  /// In en, this message translates to:
  /// **'Click on the schematic…'**
  String get probeReferencePick;

  /// No description provided for @probeReferencePicking.
  ///
  /// In en, this message translates to:
  /// **'Click a node on the schematic'**
  String get probeReferencePicking;

  /// No description provided for @probeReferenceFlat.
  ///
  /// In en, this message translates to:
  /// **'Node {node} carries almost no signal: choose another one.'**
  String probeReferenceFlat(String node);

  /// No description provided for @probeReferenceGone.
  ///
  /// In en, this message translates to:
  /// **'That node no longer exists: choose another one.'**
  String get probeReferenceGone;

  /// No description provided for @probeGround.
  ///
  /// In en, this message translates to:
  /// **'Ground cannot be measured'**
  String get probeGround;

  /// No description provided for @probeNoSource.
  ///
  /// In en, this message translates to:
  /// **'No stimulus source to use as input'**
  String get probeNoSource;

  /// No description provided for @probeSourceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The configured stimulus source is unavailable'**
  String get probeSourceUnavailable;

  /// No description provided for @probeDifferentialUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Differential source input is not supported yet'**
  String get probeDifferentialUnsupported;

  /// No description provided for @probeSourceGround.
  ///
  /// In en, this message translates to:
  /// **'Source positive node is ground'**
  String get probeSourceGround;

  /// No description provided for @probeRcLowPass.
  ///
  /// In en, this message translates to:
  /// **'Candidate RC low-pass ({parts})'**
  String probeRcLowPass(String parts);

  /// No description provided for @boardSelectHint.
  ///
  /// In en, this message translates to:
  /// **'Select a part or inspect a hole.'**
  String get boardSelectHint;

  /// No description provided for @boardChanged.
  ///
  /// In en, this message translates to:
  /// **'Circuit changed • select a part or inspect a hole.'**
  String get boardChanged;

  /// No description provided for @boardWorking.
  ///
  /// In en, this message translates to:
  /// **'Working…'**
  String get boardWorking;

  /// No description provided for @boardUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated • run Validate to check this revision'**
  String get boardUpdated;

  /// No description provided for @boardUnpowered.
  ///
  /// In en, this message translates to:
  /// **'Unpowered continuity checks only • no safety certification'**
  String get boardUnpowered;

  /// No description provided for @boardChooseFirst.
  ///
  /// In en, this message translates to:
  /// **'Choose a part first'**
  String get boardChooseFirst;

  /// No description provided for @boardSaveCancelled.
  ///
  /// In en, this message translates to:
  /// **'Save cancelled'**
  String get boardSaveCancelled;

  /// No description provided for @boardNoIssues.
  ///
  /// In en, this message translates to:
  /// **'No reported issues. Check actual package and ratings before use.'**
  String get boardNoIssues;

  /// No description provided for @boardCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get boardCancel;

  /// No description provided for @boardClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get boardClose;

  /// No description provided for @boardApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get boardApply;

  /// No description provided for @boardOptionsPrompt.
  ///
  /// In en, this message translates to:
  /// **'Board options • applied on New or Generate'**
  String get boardOptionsPrompt;

  /// No description provided for @boardExport.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get boardExport;

  /// No description provided for @boardNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get boardNew;

  /// No description provided for @boardUseOptions.
  ///
  /// In en, this message translates to:
  /// **'Use options'**
  String get boardUseOptions;

  /// No description provided for @boardReplaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace layout?'**
  String get boardReplaceTitle;

  /// No description provided for @boardReplaceBody.
  ///
  /// In en, this message translates to:
  /// **'Current placements and wiring will be cleared.'**
  String get boardReplaceBody;

  /// No description provided for @boardOptions.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get boardOptions;

  /// No description provided for @boardPackages.
  ///
  /// In en, this message translates to:
  /// **'Packages'**
  String get boardPackages;

  /// No description provided for @boardShow3d.
  ///
  /// In en, this message translates to:
  /// **'Show 3D'**
  String get boardShow3d;

  /// No description provided for @boardHide3d.
  ///
  /// In en, this message translates to:
  /// **'Hide 3D'**
  String get boardHide3d;

  /// No description provided for @boardValidate.
  ///
  /// In en, this message translates to:
  /// **'Validate'**
  String get boardValidate;

  /// No description provided for @boardInspect.
  ///
  /// In en, this message translates to:
  /// **'Inspect'**
  String get boardInspect;

  /// No description provided for @boardPan.
  ///
  /// In en, this message translates to:
  /// **'Pan'**
  String get boardPan;

  /// No description provided for @boardPlace.
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get boardPlace;

  /// No description provided for @boardAddJumper.
  ///
  /// In en, this message translates to:
  /// **'Add jumper'**
  String get boardAddJumper;

  /// No description provided for @boardRemoveJumper.
  ///
  /// In en, this message translates to:
  /// **'Remove jumper'**
  String get boardRemoveJumper;

  /// No description provided for @boardAddSolder.
  ///
  /// In en, this message translates to:
  /// **'Add solder'**
  String get boardAddSolder;

  /// No description provided for @boardRemoveSolder.
  ///
  /// In en, this message translates to:
  /// **'Remove solder'**
  String get boardRemoveSolder;

  /// No description provided for @boardAddCut.
  ///
  /// In en, this message translates to:
  /// **'Add cut'**
  String get boardAddCut;

  /// No description provided for @boardAreaTitle.
  ///
  /// In en, this message translates to:
  /// **'Occupied area'**
  String get boardAreaTitle;

  /// No description provided for @boardAreaOverlay.
  ///
  /// In en, this message translates to:
  /// **'Indicative outline · not a cut plan'**
  String get boardAreaOverlay;

  /// No description provided for @boardAreaHide.
  ///
  /// In en, this message translates to:
  /// **'Hide outline'**
  String get boardAreaHide;

  /// No description provided for @boardAreaEmpty.
  ///
  /// In en, this message translates to:
  /// **'There are no placed terminals, wires, solder links or cuts to measure.'**
  String get boardAreaEmpty;

  /// No description provided for @boardAreaHoles.
  ///
  /// In en, this message translates to:
  /// **'Occupied extent (columns × rows)'**
  String get boardAreaHoles;

  /// No description provided for @boardAreaCentres.
  ///
  /// In en, this message translates to:
  /// **'Distance between outer hole centres'**
  String get boardAreaCentres;

  /// No description provided for @boardAreaEnvelope.
  ///
  /// In en, this message translates to:
  /// **'Indicative envelope including component bodies'**
  String get boardAreaEnvelope;

  /// No description provided for @boardAreaMargin.
  ///
  /// In en, this message translates to:
  /// **'Illustrative edge margin'**
  String get boardAreaMargin;

  /// No description provided for @boardAreaUnknown.
  ///
  /// In en, this message translates to:
  /// **'External or unknown dimensions'**
  String get boardAreaUnknown;

  /// No description provided for @boardAreaExceeds.
  ///
  /// In en, this message translates to:
  /// **'The estimated envelope extends beyond the current board.'**
  String get boardAreaExceeds;

  /// No description provided for @boardAreaDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Estimate only: verify actual component dimensions, wire routes, copper continuity, edge margins and material tolerances before cutting. The layout has not been changed or certified.'**
  String get boardAreaDisclaimer;

  /// No description provided for @boardRemoveCut.
  ///
  /// In en, this message translates to:
  /// **'Remove cut'**
  String get boardRemoveCut;

  /// No description provided for @boardTop.
  ///
  /// In en, this message translates to:
  /// **'Top'**
  String get boardTop;

  /// No description provided for @boardBottom.
  ///
  /// In en, this message translates to:
  /// **'Bottom'**
  String get boardBottom;

  /// No description provided for @boardCopper.
  ///
  /// In en, this message translates to:
  /// **'Copper'**
  String get boardCopper;

  /// No description provided for @boardPart.
  ///
  /// In en, this message translates to:
  /// **'Part'**
  String get boardPart;

  /// No description provided for @boardPackage.
  ///
  /// In en, this message translates to:
  /// **'Package'**
  String get boardPackage;

  /// No description provided for @boardRotate.
  ///
  /// In en, this message translates to:
  /// **'Rotate'**
  String get boardRotate;

  /// No description provided for @boardLock.
  ///
  /// In en, this message translates to:
  /// **'Lock'**
  String get boardLock;

  /// No description provided for @boardUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get boardUnlock;

  /// No description provided for @boardSpan.
  ///
  /// In en, this message translates to:
  /// **'Span'**
  String get boardSpan;

  /// No description provided for @boardUnplace.
  ///
  /// In en, this message translates to:
  /// **'Unplace'**
  String get boardUnplace;

  /// No description provided for @boardPinout.
  ///
  /// In en, this message translates to:
  /// **'Pinout'**
  String get boardPinout;

  /// No description provided for @boardOptimize.
  ///
  /// In en, this message translates to:
  /// **'Optimize'**
  String get boardOptimize;

  /// No description provided for @boardAssembly.
  ///
  /// In en, this message translates to:
  /// **'Assembly'**
  String get boardAssembly;

  /// No description provided for @boardEndGuide.
  ///
  /// In en, this message translates to:
  /// **'End guide'**
  String get boardEndGuide;

  /// No description provided for @boardAsWired.
  ///
  /// In en, this message translates to:
  /// **'As wired OP'**
  String get boardAsWired;

  /// No description provided for @boardCircuitEdit.
  ///
  /// In en, this message translates to:
  /// **'Circuit edit'**
  String get boardCircuitEdit;

  /// No description provided for @boardAdoptTitle.
  ///
  /// In en, this message translates to:
  /// **'Adopt physical connections?'**
  String get boardAdoptTitle;

  /// No description provided for @boardAdoptBody.
  ///
  /// In en, this message translates to:
  /// **'Replace schematic connectivity with this layout. Layout edits alone never change the schematic.'**
  String get boardAdoptBody;

  /// No description provided for @boardResetView.
  ///
  /// In en, this message translates to:
  /// **'Reset view'**
  String get boardResetView;

  /// No description provided for @boardBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get boardBack;

  /// No description provided for @boardDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get boardDone;

  /// No description provided for @boardReopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen'**
  String get boardReopen;

  /// No description provided for @boardNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get boardNext;

  /// No description provided for @boardExpand.
  ///
  /// In en, this message translates to:
  /// **'Expand board'**
  String get boardExpand;

  /// No description provided for @boardEmpty.
  ///
  /// In en, this message translates to:
  /// **'Create a board or generate a layout.\nCheck package, polarity and ratings before assembly.'**
  String get boardEmpty;

  /// No description provided for @boardInfo.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get boardInfo;

  /// No description provided for @boardPhysicalValidation.
  ///
  /// In en, this message translates to:
  /// **'Physical validation'**
  String get boardPhysicalValidation;

  /// No description provided for @boardAsWiredTitle.
  ///
  /// In en, this message translates to:
  /// **'As wired • operating point'**
  String get boardAsWiredTitle;

  /// No description provided for @boardUnchecked.
  ///
  /// In en, this message translates to:
  /// **'Unchecked'**
  String get boardUnchecked;

  /// No description provided for @boardNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'Layout needs attention'**
  String get boardNeedsAttention;

  /// No description provided for @boardConnectivityValid.
  ///
  /// In en, this message translates to:
  /// **'Connectivity valid'**
  String get boardConnectivityValid;

  /// No description provided for @boardConnectivityUnchecked.
  ///
  /// In en, this message translates to:
  /// **'Connectivity unchecked'**
  String get boardConnectivityUnchecked;

  /// No description provided for @boardRatings.
  ///
  /// In en, this message translates to:
  /// **'Ratings'**
  String get boardRatings;

  /// No description provided for @boardAssemblyVerified.
  ///
  /// In en, this message translates to:
  /// **'Assembly verified'**
  String get boardAssemblyVerified;

  /// No description provided for @boardAssemblyUnverified.
  ///
  /// In en, this message translates to:
  /// **'Assembly unverified'**
  String get boardAssemblyUnverified;

  /// No description provided for @boardRunValidate.
  ///
  /// In en, this message translates to:
  /// **'Run Validate to check the layout.'**
  String get boardRunValidate;

  /// No description provided for @boardComponents.
  ///
  /// In en, this message translates to:
  /// **'components'**
  String get boardComponents;

  /// No description provided for @boardSolderLayer.
  ///
  /// In en, this message translates to:
  /// **'solder'**
  String get boardSolderLayer;

  /// No description provided for @boardCopperLayer.
  ///
  /// In en, this message translates to:
  /// **'copper'**
  String get boardCopperLayer;

  /// No description provided for @boardCutsLayer.
  ///
  /// In en, this message translates to:
  /// **'cuts'**
  String get boardCutsLayer;

  /// No description provided for @boardJumpersLayer.
  ///
  /// In en, this message translates to:
  /// **'jumpers'**
  String get boardJumpersLayer;

  /// No description provided for @boardBomLayer.
  ///
  /// In en, this message translates to:
  /// **'BOM'**
  String get boardBomLayer;

  /// No description provided for @boardProjectLayer.
  ///
  /// In en, this message translates to:
  /// **'project'**
  String get boardProjectLayer;

  /// No description provided for @boardAssemblyLayer.
  ///
  /// In en, this message translates to:
  /// **'assembly'**
  String get boardAssemblyLayer;

  /// No description provided for @boardWiringLayer.
  ///
  /// In en, this message translates to:
  /// **'wiring'**
  String get boardWiringLayer;

  /// No description provided for @boardGenerate.
  ///
  /// In en, this message translates to:
  /// **'Generate {board} Layout'**
  String boardGenerate(String board);

  /// No description provided for @boardTool.
  ///
  /// In en, this message translates to:
  /// **'Tool • {tool}'**
  String boardTool(String tool);

  /// No description provided for @boardFromHole.
  ///
  /// In en, this message translates to:
  /// **'From {hole} • select the second hole'**
  String boardFromHole(String hole);

  /// No description provided for @boardClickHole.
  ///
  /// In en, this message translates to:
  /// **'Click a hole for {part}'**
  String boardClickHole(String part);

  /// No description provided for @boardPackageChosen.
  ///
  /// In en, this message translates to:
  /// **'{part}: {package}. Click a hole or generate the layout.'**
  String boardPackageChosen(String part, String package);

  /// No description provided for @boardSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved {name}'**
  String boardSaved(String name);

  /// No description provided for @boardPending.
  ///
  /// In en, this message translates to:
  /// **'Pending board • {settings}'**
  String boardPending(String settings);

  /// No description provided for @boardProgress.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total} done • Step {step}/{total}  {text}'**
  String boardProgress(String done, String total, String step, String text);

  /// No description provided for @boardRatingScreened.
  ///
  /// In en, this message translates to:
  /// **'screened'**
  String get boardRatingScreened;

  /// No description provided for @boardRatingNotRated.
  ///
  /// In en, this message translates to:
  /// **'not-rated'**
  String get boardRatingNotRated;

  /// No description provided for @boardRatingNotRun.
  ///
  /// In en, this message translates to:
  /// **'not-run'**
  String get boardRatingNotRun;

  /// No description provided for @probeRcHighPass.
  ///
  /// In en, this message translates to:
  /// **'Possible RC high-pass ({parts})'**
  String probeRcHighPass(String parts);

  /// No description provided for @probeDivider.
  ///
  /// In en, this message translates to:
  /// **'Possible voltage divider ({parts})'**
  String probeDivider(String parts);

  /// No description provided for @probeClipper.
  ///
  /// In en, this message translates to:
  /// **'Possible diode clipping network ({parts})'**
  String probeClipper(String parts);

  /// No description provided for @probeInverting.
  ///
  /// In en, this message translates to:
  /// **'Possible inverting amplifier ({parts})'**
  String probeInverting(String parts);

  /// No description provided for @probeNonInverting.
  ///
  /// In en, this message translates to:
  /// **'Possible non-inverting amplifier ({parts})'**
  String probeNonInverting(String parts);

  /// No description provided for @probeBuffer.
  ///
  /// In en, this message translates to:
  /// **'Possible buffer ({parts})'**
  String probeBuffer(String parts);

  /// No description provided for @probeCommonEmitter.
  ///
  /// In en, this message translates to:
  /// **'Possible common-emitter stage ({parts})'**
  String probeCommonEmitter(String parts);

  /// No description provided for @probeFollower.
  ///
  /// In en, this message translates to:
  /// **'Possible emitter follower ({parts})'**
  String probeFollower(String parts);

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @uiMode.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get uiMode;

  /// No description provided for @uiBeginner.
  ///
  /// In en, this message translates to:
  /// **'Beginner'**
  String get uiBeginner;

  /// No description provided for @uiExpert.
  ///
  /// In en, this message translates to:
  /// **'Expert'**
  String get uiExpert;

  /// No description provided for @beginnerPick.
  ///
  /// In en, this message translates to:
  /// **'Select a component to learn what it does and what it is connected to.'**
  String get beginnerPick;

  /// No description provided for @beginnerValue.
  ///
  /// In en, this message translates to:
  /// **'Value: {value}'**
  String beginnerValue(String value);

  /// No description provided for @beginnerConnection.
  ///
  /// In en, this message translates to:
  /// **'Terminal {terminal} → node {node}, with {others}'**
  String beginnerConnection(String terminal, String node, String others);

  /// No description provided for @beginnerAlone.
  ///
  /// In en, this message translates to:
  /// **'Terminal {terminal} → node {node}, nothing else connected'**
  String beginnerAlone(String terminal, String node);

  /// No description provided for @beginnerVoltages.
  ///
  /// In en, this message translates to:
  /// **'Voltages'**
  String get beginnerVoltages;

  /// No description provided for @beginnerVoltagesHint.
  ///
  /// In en, this message translates to:
  /// **'Resting voltage of each node (DC operating point).'**
  String get beginnerVoltagesHint;

  /// No description provided for @beginnerCurrents.
  ///
  /// In en, this message translates to:
  /// **'Currents and consumption'**
  String get beginnerCurrents;

  /// No description provided for @beginnerCurrentsHint.
  ///
  /// In en, this message translates to:
  /// **'Currents and power at the DC operating point.'**
  String get beginnerCurrentsHint;

  /// No description provided for @beginnerResponse.
  ///
  /// In en, this message translates to:
  /// **'Frequency response'**
  String get beginnerResponse;

  /// No description provided for @beginnerResponseHint.
  ///
  /// In en, this message translates to:
  /// **'How much of each frequency passes, and its phase (AC).'**
  String get beginnerResponseHint;

  /// No description provided for @beginnerTime.
  ///
  /// In en, this message translates to:
  /// **'Signal over time'**
  String get beginnerTime;

  /// No description provided for @beginnerTimeHint.
  ///
  /// In en, this message translates to:
  /// **'The waveform at the chosen node (transient).'**
  String get beginnerTimeHint;

  /// No description provided for @beginnerSound.
  ///
  /// In en, this message translates to:
  /// **'Sound and distortion'**
  String get beginnerSound;

  /// No description provided for @beginnerSoundHint.
  ///
  /// In en, this message translates to:
  /// **'Spectrum, THD and listening in the signal lab.'**
  String get beginnerSoundHint;

  /// No description provided for @beginnerAssembly.
  ///
  /// In en, this message translates to:
  /// **'To build it, open Breadboard, Perfboard or Stripboard and follow the assembly steps. Check ratings first.'**
  String get beginnerAssembly;

  /// No description provided for @uiCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get uiCancel;

  /// No description provided for @uiApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get uiApply;

  /// No description provided for @uiClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get uiClose;

  /// No description provided for @uiStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get uiStop;

  /// No description provided for @uiHide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get uiHide;

  /// No description provided for @uiClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get uiClear;

  /// No description provided for @uiFlipH.
  ///
  /// In en, this message translates to:
  /// **'Flip H'**
  String get uiFlipH;

  /// No description provided for @uiFlipV.
  ///
  /// In en, this message translates to:
  /// **'Flip V'**
  String get uiFlipV;

  /// No description provided for @uiGang.
  ///
  /// In en, this message translates to:
  /// **'Gang'**
  String get uiGang;

  /// No description provided for @uiPreferred.
  ///
  /// In en, this message translates to:
  /// **'Standard values'**
  String get uiPreferred;

  /// No description provided for @uiType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get uiType;

  /// No description provided for @uiTubeType.
  ///
  /// In en, this message translates to:
  /// **'Tube type (virtual)'**
  String get uiTubeType;

  /// No description provided for @uiLabExport.
  ///
  /// In en, this message translates to:
  /// **'Lab / Export'**
  String get uiLabExport;

  /// No description provided for @realConditions.
  ///
  /// In en, this message translates to:
  /// **'Real conditions'**
  String get realConditions;

  /// No description provided for @realConditionsHelp.
  ///
  /// In en, this message translates to:
  /// **'Hum, mains, wiring and the noise of the parts, set in Hum and grounding. TRAN, AC, spectrum and noise show the disturbances; the other analyses use the real supply. Each result says what was applied.'**
  String get realConditionsHelp;

  /// No description provided for @conditionSupply.
  ///
  /// In en, this message translates to:
  /// **'real mains supply'**
  String get conditionSupply;

  /// No description provided for @conditionsApplied.
  ///
  /// In en, this message translates to:
  /// **'Real conditions applied: {list}.'**
  String conditionsApplied(String list);

  /// No description provided for @conditionsIgnored.
  ///
  /// In en, this message translates to:
  /// **'Not applied to this analysis: {list}.'**
  String conditionsIgnored(String list);

  /// No description provided for @conditionsNone.
  ///
  /// In en, this message translates to:
  /// **'Real conditions: nothing acts on this analysis.'**
  String get conditionsNone;

  /// No description provided for @realSettings.
  ///
  /// In en, this message translates to:
  /// **'Real condition settings…'**
  String get realSettings;

  /// No description provided for @conditionsNoHum.
  ///
  /// In en, this message translates to:
  /// **'With these settings the hum is zero: there is no mains supply, nearby cable or transformer.'**
  String get conditionsNoHum;

  /// No description provided for @realIdeal.
  ///
  /// In en, this message translates to:
  /// **'ideal'**
  String get realIdeal;

  /// No description provided for @realReal.
  ///
  /// In en, this message translates to:
  /// **'real'**
  String get realReal;

  /// No description provided for @humMarksClose.
  ///
  /// In en, this message translates to:
  /// **'Hide hum marks'**
  String get humMarksClose;

  /// No description provided for @uiHum.
  ///
  /// In en, this message translates to:
  /// **'Hum and grounding…'**
  String get uiHum;

  /// No description provided for @uiCopyNetlist.
  ///
  /// In en, this message translates to:
  /// **'Copy netlist'**
  String get uiCopyNetlist;

  /// No description provided for @uiCopyRows.
  ///
  /// In en, this message translates to:
  /// **'Copy rows'**
  String get uiCopyRows;

  /// No description provided for @uiCopyLog.
  ///
  /// In en, this message translates to:
  /// **'Copy log'**
  String get uiCopyLog;

  /// No description provided for @uiFreezeA.
  ///
  /// In en, this message translates to:
  /// **'Freeze A'**
  String get uiFreezeA;

  /// No description provided for @uiClearRef.
  ///
  /// In en, this message translates to:
  /// **'Clear ref'**
  String get uiClearRef;

  /// No description provided for @uiPinTrace.
  ///
  /// In en, this message translates to:
  /// **'Pin trace'**
  String get uiPinTrace;

  /// No description provided for @uiEnlargeResults.
  ///
  /// In en, this message translates to:
  /// **'Enlarge'**
  String get uiEnlargeResults;

  /// No description provided for @uiRestoreResults.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get uiRestoreResults;

  /// No description provided for @uiReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get uiReady;

  /// No description provided for @uiWorking.
  ///
  /// In en, this message translates to:
  /// **'Working…'**
  String get uiWorking;

  /// No description provided for @uiSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get uiSaved;

  /// No description provided for @uiConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get uiConnecting;

  /// No description provided for @uiApplyTo.
  ///
  /// In en, this message translates to:
  /// **'Apply to {id}'**
  String uiApplyTo(String id);

  /// No description provided for @uiPartsSelected.
  ///
  /// In en, this message translates to:
  /// **'{count} parts selected'**
  String uiPartsSelected(String count);

  /// No description provided for @uiSwitch.
  ///
  /// In en, this message translates to:
  /// **'Switch {state}'**
  String uiSwitch(String state);

  /// No description provided for @uiLiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Live Simulation'**
  String get uiLiveTitle;

  /// No description provided for @uiLiveHint.
  ///
  /// In en, this message translates to:
  /// **'Fast analyses first. Sliders commit on release. Audio reuses the source attached to the circuit.'**
  String get uiLiveHint;

  /// No description provided for @uiDebounce.
  ///
  /// In en, this message translates to:
  /// **'Debounce  {ms} ms'**
  String uiDebounce(String ms);

  /// No description provided for @uiOpTitle.
  ///
  /// In en, this message translates to:
  /// **'Operating point • current enters terminal'**
  String get uiOpTitle;

  /// No description provided for @uiAbsorbed.
  ///
  /// In en, this message translates to:
  /// **'Absorbed power'**
  String get uiAbsorbed;

  /// No description provided for @ui3dNotice.
  ///
  /// In en, this message translates to:
  /// **'3D view • positions beside the board and wire routes are indicative'**
  String get ui3dNotice;

  /// No description provided for @ui3dReset.
  ///
  /// In en, this message translates to:
  /// **'Reset camera'**
  String get ui3dReset;

  /// No description provided for @ui3dFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus selection'**
  String get ui3dFocus;

  /// No description provided for @ui3dChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a board view'**
  String get ui3dChoose;

  /// No description provided for @ui3dView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get ui3dView;

  /// No description provided for @ui3dProjection.
  ///
  /// In en, this message translates to:
  /// **'Projection'**
  String get ui3dProjection;

  /// No description provided for @ui3dOrthographic.
  ///
  /// In en, this message translates to:
  /// **'Orthographic'**
  String get ui3dOrthographic;

  /// No description provided for @ui3dPerspective.
  ///
  /// In en, this message translates to:
  /// **'Perspective'**
  String get ui3dPerspective;

  /// No description provided for @ui3dIsometric.
  ///
  /// In en, this message translates to:
  /// **'Isometric'**
  String get ui3dIsometric;

  /// No description provided for @ui3dTop.
  ///
  /// In en, this message translates to:
  /// **'Top'**
  String get ui3dTop;

  /// No description provided for @ui3dBottom.
  ///
  /// In en, this message translates to:
  /// **'Bottom'**
  String get ui3dBottom;

  /// No description provided for @ui3dFront.
  ///
  /// In en, this message translates to:
  /// **'Front'**
  String get ui3dFront;

  /// No description provided for @ui3dBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get ui3dBack;

  /// No description provided for @ui3dLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get ui3dLeft;

  /// No description provided for @ui3dRight.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get ui3dRight;

  /// No description provided for @ui3dJumper.
  ///
  /// In en, this message translates to:
  /// **'Jumper: {from} → {to}'**
  String ui3dJumper(String from, String to);

  /// No description provided for @layoutDesign.
  ///
  /// In en, this message translates to:
  /// **'Layout: circuit design'**
  String get layoutDesign;

  /// No description provided for @layoutAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Layout: scientific analysis'**
  String get layoutAnalysis;

  /// No description provided for @layoutAudio.
  ///
  /// In en, this message translates to:
  /// **'Layout: audio processing'**
  String get layoutAudio;

  /// No description provided for @layoutAssembly.
  ///
  /// In en, this message translates to:
  /// **'Layout: physical assembly'**
  String get layoutAssembly;

  /// No description provided for @layoutPresentation.
  ///
  /// In en, this message translates to:
  /// **'Layout: presentation'**
  String get layoutPresentation;

  /// No description provided for @layoutReset.
  ///
  /// In en, this message translates to:
  /// **'Reset layout'**
  String get layoutReset;

  /// No description provided for @ui3dMode.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get ui3dMode;

  /// No description provided for @ui3dModeTip.
  ///
  /// In en, this message translates to:
  /// **'Choose how component bodies are drawn'**
  String get ui3dModeTip;

  /// No description provided for @ui3dModeNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get ui3dModeNormal;

  /// No description provided for @ui3dModeXray.
  ///
  /// In en, this message translates to:
  /// **'X-ray'**
  String get ui3dModeXray;

  /// No description provided for @ui3dModeWiring.
  ///
  /// In en, this message translates to:
  /// **'Wiring'**
  String get ui3dModeWiring;

  /// No description provided for @ui3dModeFocus.
  ///
  /// In en, this message translates to:
  /// **'Component focus'**
  String get ui3dModeFocus;

  /// No description provided for @stepPrepare.
  ///
  /// In en, this message translates to:
  /// **'Prepare the {board} with power disconnected. Check pitch {pitch} mm, contact groups, lead fit, polarity and ratings. Connectivity is not safety certification.'**
  String stepPrepare(String board, String pitch);

  /// No description provided for @stepWarning.
  ///
  /// In en, this message translates to:
  /// **'Check before installation. {detail}'**
  String stepWarning(String detail);

  /// No description provided for @stepCut.
  ///
  /// In en, this message translates to:
  /// **'Break copper between {a} and {z}. Verify isolation before linking.'**
  String stepCut(String a, String z);

  /// No description provided for @stepActionInsert.
  ///
  /// In en, this message translates to:
  /// **'Insert'**
  String get stepActionInsert;

  /// No description provided for @stepActionWire.
  ///
  /// In en, this message translates to:
  /// **'Wire external'**
  String get stepActionWire;

  /// No description provided for @stepTerminal.
  ///
  /// In en, this message translates to:
  /// **'{number} {label} ({terminal}) to {hole}'**
  String stepTerminal(
    String number,
    String label,
    String terminal,
    String hole,
  );

  /// No description provided for @stepInsert.
  ///
  /// In en, this message translates to:
  /// **'{action} {id} {value} {units} · {name} · {rotation}°. {orientation}. {terminals}. {polarity} Check each terminal.'**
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
  );

  /// No description provided for @stepSolder.
  ///
  /// In en, this message translates to:
  /// **'Solder {id} at {holes}. Inspect for bridges.'**
  String stepSolder(String id, String holes);

  /// No description provided for @stepJoinSolder.
  ///
  /// In en, this message translates to:
  /// **'Join by solder'**
  String get stepJoinSolder;

  /// No description provided for @stepJoinJumper.
  ///
  /// In en, this message translates to:
  /// **'Run insulated jumper'**
  String get stepJoinJumper;

  /// No description provided for @stepSolderEndpoints.
  ///
  /// In en, this message translates to:
  /// **'Solder endpoints. '**
  String get stepSolderEndpoints;

  /// No description provided for @stepJoin.
  ///
  /// In en, this message translates to:
  /// **'{action} from {a} to {z}. {endpoints}Check continuity.'**
  String stepJoin(String action, String a, String z, String endpoints);

  /// No description provided for @stepContinuity.
  ///
  /// In en, this message translates to:
  /// **'With power disconnected check continuity across {holes}.'**
  String stepContinuity(String holes);

  /// No description provided for @stepBridges.
  ///
  /// In en, this message translates to:
  /// **'Check for unintended bridges between distinct nets represented by {holes}. Allow for paths through components. Verify independently before power.'**
  String stepBridges(String holes);

  /// No description provided for @ui3dModePinout.
  ///
  /// In en, this message translates to:
  /// **'Pinout'**
  String get ui3dModePinout;

  /// No description provided for @workflowGuide.
  ///
  /// In en, this message translates to:
  /// **'Workflow guide'**
  String get workflowGuide;

  /// No description provided for @workflowDesign.
  ///
  /// In en, this message translates to:
  /// **'Design'**
  String get workflowDesign;

  /// No description provided for @workflowSimulate.
  ///
  /// In en, this message translates to:
  /// **'Simulate'**
  String get workflowSimulate;

  /// No description provided for @workflowListen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get workflowListen;

  /// No description provided for @workflowPrototype.
  ///
  /// In en, this message translates to:
  /// **'Prototype'**
  String get workflowPrototype;

  /// No description provided for @workflowValidate.
  ///
  /// In en, this message translates to:
  /// **'Validate'**
  String get workflowValidate;

  /// No description provided for @workflowBuild.
  ///
  /// In en, this message translates to:
  /// **'Build'**
  String get workflowBuild;

  /// No description provided for @workflowShow.
  ///
  /// In en, this message translates to:
  /// **'Show workflow guide'**
  String get workflowShow;

  /// No description provided for @workflowHide.
  ///
  /// In en, this message translates to:
  /// **'Hide workflow guide'**
  String get workflowHide;

  /// No description provided for @cutTitle.
  ///
  /// In en, this message translates to:
  /// **'Board size and cut'**
  String get cutTitle;

  /// No description provided for @cutMargin.
  ///
  /// In en, this message translates to:
  /// **'Margin around holes and bodies'**
  String get cutMargin;

  /// No description provided for @cutTolerance.
  ///
  /// In en, this message translates to:
  /// **'Extra material per cut side'**
  String get cutTolerance;

  /// No description provided for @cutInvalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a margin from 0 to 50 mm and an allowance from 0 to 10 mm.'**
  String get cutInvalidNumber;

  /// No description provided for @cutFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished board'**
  String get cutFinished;

  /// No description provided for @cutHoles.
  ///
  /// In en, this message translates to:
  /// **'holes'**
  String get cutHoles;

  /// No description provided for @cutRough.
  ///
  /// In en, this message translates to:
  /// **'Rough cut, before filing'**
  String get cutRough;

  /// No description provided for @cutEdgeDistance.
  ///
  /// In en, this message translates to:
  /// **'Outermost hole centre to edge'**
  String get cutEdgeDistance;

  /// No description provided for @cutSides.
  ///
  /// In en, this message translates to:
  /// **'Sides to cut'**
  String get cutSides;

  /// No description provided for @cutNone.
  ///
  /// In en, this message translates to:
  /// **'None, the board already has this size'**
  String get cutNone;

  /// No description provided for @cutLeft.
  ///
  /// In en, this message translates to:
  /// **'left'**
  String get cutLeft;

  /// No description provided for @cutRight.
  ///
  /// In en, this message translates to:
  /// **'right'**
  String get cutRight;

  /// No description provided for @cutTop.
  ///
  /// In en, this message translates to:
  /// **'top'**
  String get cutTop;

  /// No description provided for @cutBottom.
  ///
  /// In en, this message translates to:
  /// **'bottom'**
  String get cutBottom;

  /// No description provided for @cutMissingDimensions.
  ///
  /// In en, this message translates to:
  /// **'Unknown body dimensions, not included'**
  String get cutMissingDimensions;

  /// No description provided for @cutExternalParts.
  ///
  /// In en, this message translates to:
  /// **'Parts mounted off the board, not included'**
  String get cutExternalParts;

  /// No description provided for @cutWirePaths.
  ///
  /// In en, this message translates to:
  /// **'Path of external wires not defined'**
  String get cutWirePaths;

  /// No description provided for @cutIndicative.
  ///
  /// In en, this message translates to:
  /// **'Indicative dimensions, measure the real part'**
  String get cutIndicative;

  /// No description provided for @cutOverlap.
  ///
  /// In en, this message translates to:
  /// **'Overlapping bodies'**
  String get cutOverlap;

  /// No description provided for @cutJumperCrosses.
  ///
  /// In en, this message translates to:
  /// **'Jumper passes over a body'**
  String get cutJumperCrosses;

  /// No description provided for @cutMarginLimited.
  ///
  /// In en, this message translates to:
  /// **'The requested margin does not fit on'**
  String get cutMarginLimited;

  /// No description provided for @cutBeyondEdge.
  ///
  /// In en, this message translates to:
  /// **'A body extends beyond the edge on'**
  String get cutBeyondEdge;

  /// No description provided for @cutNotValid.
  ///
  /// In en, this message translates to:
  /// **'The layout does not pass validation: fix it before cutting'**
  String get cutNotValid;

  /// No description provided for @cutDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Cuts fall midway between two rows of holes. This is an estimate from the stored geometry, not a certification: measure the board, the parts and the kerf of your tool first.'**
  String get cutDisclaimer;

  /// No description provided for @cutShow.
  ///
  /// In en, this message translates to:
  /// **'Show outline'**
  String get cutShow;

  /// No description provided for @cutOutline.
  ///
  /// In en, this message translates to:
  /// **'Proposed cut'**
  String get cutOutline;

  /// No description provided for @cutApply.
  ///
  /// In en, this message translates to:
  /// **'Resize the board…'**
  String get cutApply;

  /// No description provided for @cutConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Confirm resize'**
  String get cutConfirmAction;

  /// No description provided for @cutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Only empty rows and columns are removed. Parts, links, track cuts and nets are kept, but holes are renamed from A1 and assembly progress restarts. Undo restores the board.'**
  String get cutConfirm;

  /// No description provided for @cutApplied.
  ///
  /// In en, this message translates to:
  /// **'Board resized • Undo restores it'**
  String get cutApplied;

  /// No description provided for @cutOccupiedRows.
  ///
  /// In en, this message translates to:
  /// **'Occupied rows'**
  String get cutOccupiedRows;

  /// No description provided for @cutCompatible.
  ///
  /// In en, this message translates to:
  /// **'Compatible sizes (points)'**
  String get cutCompatible;

  /// No description provided for @cutNoPreset.
  ///
  /// In en, this message translates to:
  /// **'None of the presets'**
  String get cutNoPreset;

  /// No description provided for @cutBreadboardNote.
  ///
  /// In en, this message translates to:
  /// **'A breadboard is never cut: choose a compatible size. The layout has not been changed.'**
  String get cutBreadboardNote;

  /// No description provided for @cutLayer.
  ///
  /// In en, this message translates to:
  /// **'cut plan'**
  String get cutLayer;

  /// No description provided for @areaSection.
  ///
  /// In en, this message translates to:
  /// **'Areas'**
  String get areaSection;

  /// No description provided for @areaTitle.
  ///
  /// In en, this message translates to:
  /// **'Area of the schematic'**
  String get areaTitle;

  /// No description provided for @areaNew.
  ///
  /// In en, this message translates to:
  /// **'New area'**
  String get areaNew;

  /// No description provided for @areaEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get areaEdit;

  /// No description provided for @areaDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get areaDelete;

  /// No description provided for @areaFit.
  ///
  /// In en, this message translates to:
  /// **'Fit to selection'**
  String get areaFit;

  /// No description provided for @areaName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get areaName;

  /// No description provided for @areaColour.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get areaColour;

  /// No description provided for @areaBorder.
  ///
  /// In en, this message translates to:
  /// **'Border'**
  String get areaBorder;

  /// No description provided for @areaSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get areaSave;

  /// No description provided for @areaBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get areaBlue;

  /// No description provided for @areaGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get areaGreen;

  /// No description provided for @areaViolet.
  ///
  /// In en, this message translates to:
  /// **'Violet'**
  String get areaViolet;

  /// No description provided for @areaPink.
  ///
  /// In en, this message translates to:
  /// **'Pink'**
  String get areaPink;

  /// No description provided for @areaAmber.
  ///
  /// In en, this message translates to:
  /// **'Amber'**
  String get areaAmber;

  /// No description provided for @areaRed.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get areaRed;

  /// No description provided for @areaGrey.
  ///
  /// In en, this message translates to:
  /// **'Grey'**
  String get areaGrey;

  /// No description provided for @areaThin.
  ///
  /// In en, this message translates to:
  /// **'Thin'**
  String get areaThin;

  /// No description provided for @areaThick.
  ///
  /// In en, this message translates to:
  /// **'Thick'**
  String get areaThick;

  /// No description provided for @areaDashed.
  ///
  /// In en, this message translates to:
  /// **'Dashed'**
  String get areaDashed;

  /// No description provided for @accessMenu.
  ///
  /// In en, this message translates to:
  /// **'External access'**
  String get accessMenu;

  /// No description provided for @accessWorking.
  ///
  /// In en, this message translates to:
  /// **'The AI is still working'**
  String get accessWorking;

  /// No description provided for @accessTitle.
  ///
  /// In en, this message translates to:
  /// **'External access for AI and MCP clients'**
  String get accessTitle;

  /// No description provided for @accessOn.
  ///
  /// In en, this message translates to:
  /// **'External access is on'**
  String get accessOn;

  /// No description provided for @accessOff.
  ///
  /// In en, this message translates to:
  /// **'External access is off'**
  String get accessOff;

  /// No description provided for @accessOffDetail.
  ///
  /// In en, this message translates to:
  /// **'Only this window can use the project'**
  String get accessOffDetail;

  /// No description provided for @accessPermission.
  ///
  /// In en, this message translates to:
  /// **'What the client may do'**
  String get accessPermission;

  /// No description provided for @accessRead.
  ///
  /// In en, this message translates to:
  /// **'Read and simulate'**
  String get accessRead;

  /// No description provided for @accessEdit.
  ///
  /// In en, this message translates to:
  /// **'Also modify the project'**
  String get accessEdit;

  /// No description provided for @accessReadDetail.
  ///
  /// In en, this message translates to:
  /// **'The client can read the circuit, run analyses and request validation, parts lists and exports. It cannot change anything.'**
  String get accessReadDetail;

  /// No description provided for @accessEditDetail.
  ///
  /// In en, this message translates to:
  /// **'The client can also change, replace or open projects. Every change is a revision that you can undo.'**
  String get accessEditDetail;

  /// No description provided for @accessSetup.
  ///
  /// In en, this message translates to:
  /// **'Connect a client'**
  String get accessSetup;

  /// No description provided for @accessSetupDetail.
  ///
  /// In en, this message translates to:
  /// **'Add one of these entries to the client configuration, then restart the client. No password is needed or shown here.'**
  String get accessSetupDetail;

  /// No description provided for @accessCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get accessCopy;

  /// No description provided for @accessCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get accessCopied;

  /// No description provided for @accessActivity.
  ///
  /// In en, this message translates to:
  /// **'External requests: {count}'**
  String accessActivity(String count);

  /// No description provided for @accessLimits.
  ///
  /// In en, this message translates to:
  /// **'Access works only on this Mac, gets a new credential each time you turn it on, and ends when you turn it off or quit. Turning it off also stops the analyses started by the client. It is not a barrier against other programs running under your own user account, which can read your files.'**
  String get accessLimits;

  /// No description provided for @helpRecoverTitle.
  ///
  /// In en, this message translates to:
  /// **'Undo, recover, import and export'**
  String get helpRecoverTitle;

  /// No description provided for @helpRecoverBody.
  ///
  /// In en, this message translates to:
  /// **'Undo and Redo move through the changes, including those made by an external client. File → Recover lists earlier revisions, shows how each differs from the current circuit and restores one as a new one, so nothing is lost.\nFile → Export ZIP writes a portable project; Export ZIP + results adds netlists and tables with checksums. File → Import ZIP or Import JSON replaces the draft.\nFile → Export folder… sets where files are saved.'**
  String get helpRecoverBody;

  /// No description provided for @helpFindTitle.
  ///
  /// In en, this message translates to:
  /// **'Where to find commands'**
  String get helpFindTitle;

  /// No description provided for @helpFindBody.
  ///
  /// In en, this message translates to:
  /// **'The top bar holds project commands. The row below switches between Home, Schematic, Simulation, the three boards, Assembly, External access and Signal lab. The left list holds the parts; the right panel shows the selected part and the analyses.\nView shows or hides panels and changes the arrangement. Mode → Beginner shows fewer controls on the same project; Expert shows all of them. Rest the pointer on a part or a button for an explanation.'**
  String get helpFindBody;

  /// No description provided for @helpNodesTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect nodes and ground'**
  String get helpNodesTitle;

  /// No description provided for @helpNodesBody.
  ///
  /// In en, this message translates to:
  /// **'Choose Wire (W) and click two terminals, or drag from one to the other: they become the same node, that is the same voltage. Wire stays active for the next connection, and it can also start or end on an existing wire. With Select, click one stretch of wire and press Delete to remove only that one. By Kirchhoff’s current law, the currents entering a node add up to zero.\nEvery circuit needs GND, node 0: it is the reference from which voltages are measured, not a protective earth.\nTopology is which terminals share a node; the position on the sheet does not matter. File → Validate finds missing ground and floating nodes.\nThe check lists errors, warnings and information together, and Show selects the part.'**
  String get helpNodesBody;

  /// No description provided for @helpValuesTitle.
  ///
  /// In en, this message translates to:
  /// **'Values, units and model parameters'**
  String get helpValuesTitle;

  /// No description provided for @helpValuesBody.
  ///
  /// In en, this message translates to:
  /// **'Select a part and edit its value. 10k, 4.7k, 100n and 1u are accepted; m is milli and Meg is mega.\nDiodes, transistors and other devices also have a model, which decides how they behave. Simulation → Models lists the built-in ones: they are reduced or generic teaching models, not verified manufacturer data. Import model reads .lib, .mod, .cir, .spice and .sub files, lists the models that fit the part and ignores every other SPICE directive. Add datasheet notes the name and hash of the PDF next to the source; the file stays where it is.\nThe Zener, LED, Schottky, germanium, PNP and comparator entries use illustrative generic parameters. In Curve family you can compare several values, or several models, of one part.'**
  String get helpValuesBody;

  /// No description provided for @helpFrequencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Frequency response'**
  String get helpFrequencyTitle;

  /// No description provided for @helpFrequencyBody.
  ///
  /// In en, this message translates to:
  /// **'Choose the output node, then AC. Gain is output divided by input: in dB it is 20·log10(gain), and −3 dB is about 0.707. Phase is the angle between them.\nFor an ideal RC filter the cutoff is 1/(2πRC). AC treats the circuit as linear around the operating point, so it never shows distortion. Simulation → AC range changes the limits.'**
  String get helpFrequencyBody;

  /// No description provided for @helpWavesTitle.
  ///
  /// In en, this message translates to:
  /// **'Waveforms, FFT and distortion'**
  String get helpWavesTitle;

  /// No description provided for @helpWavesBody.
  ///
  /// In en, this message translates to:
  /// **'TRAN follows the voltages in time. Simulation → Transient source chooses step, sine, square or triangle.\nIn Signal lab, FFT splits the periodic signal into harmonics. THD is the root sum of squares of harmonics 2 to 10 divided by the fundamental: it can exceed 100 % when the harmonics together are larger than the fundamental, as in a fuzz. Raise Settling cycles until the result stops changing. IMD uses two tones.\nPulse, ramp and point list are also available. The measurements include 10–90 % transition time, overshoot and maximum slope. In Signal lab you can choose window, number of harmonics, THD+N band and power spectrum. Symbolic H(s) also gives poles, zeros, input impedance and nodal equations for circuits of R, L, C and one voltage source.'**
  String get helpWavesBody;

  /// No description provided for @helpPowerTitle.
  ///
  /// In en, this message translates to:
  /// **'Power and energy'**
  String get helpPowerTitle;

  /// No description provided for @helpPowerBody.
  ///
  /// In en, this message translates to:
  /// **'Power gives the average and peak for each part: positive is absorbed, negative is delivered. In a complete circuit the total is zero within numerical error.\nEnergy is the integral of power over time. A capacitor stores ½·C·V² and an inductor ½·L·I²; resistors turn it into heat. Real parts also need margin for temperature.'**
  String get helpPowerBody;

  /// No description provided for @helpLiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Live analysis and A/B comparison'**
  String get helpLiveTitle;

  /// No description provided for @helpLiveBody.
  ///
  /// In en, this message translates to:
  /// **'Simulation → Live settings selects analyses that rerun after each change. A new change cancels the run in progress, and results of an older revision are never shown as current.\nFreeze A keeps the present curve while you change the circuit. Pin trace overlays a reference on the plot.'**
  String get helpLiveBody;

  /// No description provided for @helpProbeTitle.
  ///
  /// In en, this message translates to:
  /// **'Smart Probe'**
  String get helpProbeTitle;

  /// No description provided for @helpProbeBody.
  ///
  /// In en, this message translates to:
  /// **'Select a component in Schematic and press Probe in the inspector, one button per terminal. The panel shows voltage, gain or waveform computed by ngspice for the current revision, and it can be moved, resized or switched between frequency and time. Open several to compare nodes.\n“Possible low-pass” and similar labels come from the connections only: they are hints. No label means the block was not recognised.'**
  String get helpProbeBody;

  /// No description provided for @helpCutTitle.
  ///
  /// In en, this message translates to:
  /// **'Measure and cut the board'**
  String get helpCutTitle;

  /// No description provided for @helpCutBody.
  ///
  /// In en, this message translates to:
  /// **'On a perfboard or stripboard, Size and cut shows occupied holes, the distance between the outermost hole centres, the finished size with margin and the rough size with allowance. Changing the numbers only updates the preview.\nResize the board asks for confirmation, removes only empty rows and columns and can be undone. Export the plan as PDF and check the 10 mm bar on paper. It is an estimate. A breadboard is never cut.'**
  String get helpCutBody;

  /// No description provided for @helpAssemblyTitle.
  ///
  /// In en, this message translates to:
  /// **'Assembly mode and 3D view'**
  String get helpAssemblyTitle;

  /// No description provided for @helpAssemblyBody.
  ///
  /// In en, this message translates to:
  /// **'When the layout is valid, Assembly lists one step at a time: mark it Done to continue. Work with power disconnected and check continuity where asked.\nShow 3D opens the board next to the plan: drag to turn, right-drag to pan, scroll to zoom. Selecting a part in one view selects it in the other, and the current step is highlighted. Bodies are drawn from catalogue sizes when known, otherwise with indicative shapes outlined in amber. Mode shows copper, wiring, one net or an exploded view; possible interference is listed above the scene and is only as reliable as the sizes.'**
  String get helpAssemblyBody;

  /// No description provided for @helpTruthTitle.
  ///
  /// In en, this message translates to:
  /// **'Simulation, approximation and real measurement'**
  String get helpTruthTitle;

  /// No description provided for @helpTruthBody.
  ///
  /// In en, this message translates to:
  /// **'Simulated values are computed by ngspice from the models: they are only as good as the models. Approximate values, such as ideal amplifiers or indicative dimensions, are marked as such. Real values come only from an instrument on the finished circuit.\nTolerances, temperature, noise pickup and wiring make a real circuit differ. Nothing here certifies electrical safety.'**
  String get helpTruthBody;

  /// No description provided for @ui3dNotReal.
  ///
  /// In en, this message translates to:
  /// **'Sizes that are not real, check the maker\'s manual: {parts}'**
  String ui3dNotReal(String parts);

  /// No description provided for @ui3dSizes.
  ///
  /// In en, this message translates to:
  /// **'Body sizes: {documented} documented · {indicative} indicative · {unknown} unknown'**
  String ui3dSizes(String documented, String indicative, String unknown);

  /// No description provided for @ui3dInterference.
  ///
  /// In en, this message translates to:
  /// **'Possible interference'**
  String get ui3dInterference;

  /// No description provided for @ui3dModeCopper.
  ///
  /// In en, this message translates to:
  /// **'Copper'**
  String get ui3dModeCopper;

  /// No description provided for @ui3dModeNet.
  ///
  /// In en, this message translates to:
  /// **'Net highlight'**
  String get ui3dModeNet;

  /// No description provided for @ui3dModeExploded.
  ///
  /// In en, this message translates to:
  /// **'Exploded'**
  String get ui3dModeExploded;

  /// No description provided for @boardExpand3d.
  ///
  /// In en, this message translates to:
  /// **'3D only'**
  String get boardExpand3d;

  /// No description provided for @boardShrink3d.
  ///
  /// In en, this message translates to:
  /// **'2D and 3D'**
  String get boardShrink3d;

  /// No description provided for @accessStatusRead.
  ///
  /// In en, this message translates to:
  /// **'External access: read'**
  String get accessStatusRead;

  /// No description provided for @accessStatusEdit.
  ///
  /// In en, this message translates to:
  /// **'External access: edit'**
  String get accessStatusEdit;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navSimulation.
  ///
  /// In en, this message translates to:
  /// **'Simulation'**
  String get navSimulation;

  /// No description provided for @navAssembly.
  ///
  /// In en, this message translates to:
  /// **'Assembly'**
  String get navAssembly;

  /// No description provided for @homeProject.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get homeProject;

  /// No description provided for @homeContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue with the open project'**
  String get homeContinue;

  /// No description provided for @homeSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved projects'**
  String get homeSaved;

  /// No description provided for @homeNoProjects.
  ///
  /// In en, this message translates to:
  /// **'No saved project yet. Use Save to keep one here.'**
  String get homeNoProjects;

  /// No description provided for @homeMoreProjects.
  ///
  /// In en, this message translates to:
  /// **'And {count} more: use Open.'**
  String homeMoreProjects(String count);

  /// No description provided for @homeExamples.
  ///
  /// In en, this message translates to:
  /// **'Learn with an example'**
  String get homeExamples;

  /// No description provided for @homeHelp.
  ///
  /// In en, this message translates to:
  /// **'Help and settings'**
  String get homeHelp;

  /// No description provided for @newConfirm.
  ///
  /// In en, this message translates to:
  /// **'Start a new circuit?'**
  String get newConfirm;

  /// No description provided for @newConfirmText.
  ///
  /// In en, this message translates to:
  /// **'The open circuit is replaced by an empty one. Undo brings it back; Save keeps it as a project.'**
  String get newConfirmText;

  /// No description provided for @openChoose.
  ///
  /// In en, this message translates to:
  /// **'Open a saved project'**
  String get openChoose;

  /// No description provided for @recoverChoose.
  ///
  /// In en, this message translates to:
  /// **'Recover a previous revision'**
  String get recoverChoose;

  /// No description provided for @recoverItem.
  ///
  /// In en, this message translates to:
  /// **'Revision {number}'**
  String recoverItem(String number);

  /// No description provided for @recoverNone.
  ///
  /// In en, this message translates to:
  /// **'No earlier revision is stored.'**
  String get recoverNone;

  /// No description provided for @settingsMenu.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsMenu;

  /// No description provided for @simulationMenu.
  ///
  /// In en, this message translates to:
  /// **'Simulation'**
  String get simulationMenu;

  /// No description provided for @askSaveName.
  ///
  /// In en, this message translates to:
  /// **'Save the project'**
  String get askSaveName;

  /// No description provided for @statusRerun.
  ///
  /// In en, this message translates to:
  /// **'Circuit changed • run the analysis again'**
  String get statusRerun;

  /// No description provided for @statusRetry.
  ///
  /// In en, this message translates to:
  /// **'The circuit changed meanwhile. Try again.'**
  String get statusRetry;

  /// No description provided for @statusNet.
  ///
  /// In en, this message translates to:
  /// **'Net {net}'**
  String statusNet(String net);

  /// No description provided for @plotZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get plotZoomIn;

  /// No description provided for @plotZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get plotZoomOut;

  /// No description provided for @plotFit.
  ///
  /// In en, this message translates to:
  /// **'Fit all data (autoscale)'**
  String get plotFit;

  /// No description provided for @plotClearCursors.
  ///
  /// In en, this message translates to:
  /// **'Remove cursors'**
  String get plotClearCursors;

  /// No description provided for @plotCursorHint.
  ///
  /// In en, this message translates to:
  /// **'Click to place cursors A and B • scroll to zoom, ⇧ scroll for the vertical scale • drag to pan'**
  String get plotCursorHint;

  /// No description provided for @plotColour.
  ///
  /// In en, this message translates to:
  /// **'Colour of {name}'**
  String plotColour(String name);

  /// No description provided for @plotTrace.
  ///
  /// In en, this message translates to:
  /// **'Show or hide {name}'**
  String plotTrace(String name);

  /// No description provided for @statusExportAsk.
  ///
  /// In en, this message translates to:
  /// **'Exports ask where to save'**
  String get statusExportAsk;

  /// No description provided for @statusNoEngine.
  ///
  /// In en, this message translates to:
  /// **'ngspice unavailable'**
  String get statusNoEngine;

  /// No description provided for @statusSamples.
  ///
  /// In en, this message translates to:
  /// **'ngspice • {count, plural, one{1 sample} other{{count} samples}}'**
  String statusSamples(int count);

  /// No description provided for @statusExtracted.
  ///
  /// In en, this message translates to:
  /// **'Simulated from the {board} • {count, plural, one{1 sample} other{{count} samples}}'**
  String statusExtracted(String board, int count);

  /// No description provided for @statusExported.
  ///
  /// In en, this message translates to:
  /// **'Exported {name}'**
  String statusExported(String name);

  /// No description provided for @statusExportFolder.
  ///
  /// In en, this message translates to:
  /// **'Exports go to {path}'**
  String statusExportFolder(String path);

  /// No description provided for @statusTopology.
  ///
  /// In en, this message translates to:
  /// **'Topology valid • {count} nodes'**
  String statusTopology(String count);

  /// No description provided for @statusLiveRunning.
  ///
  /// In en, this message translates to:
  /// **'Live • {mode} running'**
  String statusLiveRunning(String mode);

  /// No description provided for @statusLiveFailed.
  ///
  /// In en, this message translates to:
  /// **'Live • {mode} failed'**
  String statusLiveFailed(String mode);

  /// No description provided for @statusLiveCached.
  ///
  /// In en, this message translates to:
  /// **'Live • {mode} • {count} samples • cached'**
  String statusLiveCached(String mode, String count);

  /// No description provided for @statusLiveDone.
  ///
  /// In en, this message translates to:
  /// **'Live • {mode} • {count} samples • {ms} ms'**
  String statusLiveDone(String mode, String count, String ms);

  /// No description provided for @uiPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get uiPause;

  /// No description provided for @uiPlayTransient.
  ///
  /// In en, this message translates to:
  /// **'Play transient'**
  String get uiPlayTransient;

  /// No description provided for @assemblyNeedsBoard.
  ///
  /// In en, this message translates to:
  /// **'Generate a valid layout first: assembly steps come from it.'**
  String get assemblyNeedsBoard;

  /// No description provided for @askValue.
  ///
  /// In en, this message translates to:
  /// **'SI value · 10k, 100n, 1Meg · M means milli'**
  String get askValue;

  /// No description provided for @askPosition.
  ///
  /// In en, this message translates to:
  /// **'Wiper fraction • 0 … 1'**
  String get askPosition;

  /// No description provided for @askModel.
  ///
  /// In en, this message translates to:
  /// **'Model name or SPICE .model card'**
  String get askModel;

  /// No description provided for @askProvenance.
  ///
  /// In en, this message translates to:
  /// **'Model source / license'**
  String get askProvenance;

  /// No description provided for @askNet.
  ///
  /// In en, this message translates to:
  /// **'Net label • 0 for ground'**
  String get askNet;

  /// No description provided for @askNote.
  ///
  /// In en, this message translates to:
  /// **'Annotation or equation'**
  String get askNote;

  /// No description provided for @askModelSource.
  ///
  /// In en, this message translates to:
  /// **'Source, license and version of this model'**
  String get askModelSource;

  /// No description provided for @fieldValue.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get fieldValue;

  /// No description provided for @fieldPosition.
  ///
  /// In en, this message translates to:
  /// **'Wiper'**
  String get fieldPosition;

  /// No description provided for @fieldModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get fieldModel;

  /// No description provided for @fieldProvenance.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get fieldProvenance;

  /// No description provided for @fieldTurnsRatio.
  ///
  /// In en, this message translates to:
  /// **'Turns ratio'**
  String get fieldTurnsRatio;

  /// No description provided for @fieldCoupling.
  ///
  /// In en, this message translates to:
  /// **'Coupling'**
  String get fieldCoupling;

  /// No description provided for @fieldPrimary.
  ///
  /// In en, this message translates to:
  /// **'Primary resistance'**
  String get fieldPrimary;

  /// No description provided for @fieldSecondary.
  ///
  /// In en, this message translates to:
  /// **'Secondary resistance'**
  String get fieldSecondary;

  /// No description provided for @fieldHeater.
  ///
  /// In en, this message translates to:
  /// **'Heater resistance'**
  String get fieldHeater;

  /// No description provided for @ratingsTitle.
  ///
  /// In en, this message translates to:
  /// **'tolerance and nominal limits'**
  String get ratingsTitle;

  /// No description provided for @ratingsHelp.
  ///
  /// In en, this message translates to:
  /// **'Leave a limit empty when you do not know it: the check will report it as unknown. Values from the datasheet of your own part.'**
  String get ratingsHelp;

  /// No description provided for @ratingsTolerance.
  ///
  /// In en, this message translates to:
  /// **'Tolerance'**
  String get ratingsTolerance;

  /// No description provided for @ratingsPower.
  ///
  /// In en, this message translates to:
  /// **'Maximum power'**
  String get ratingsPower;

  /// No description provided for @ratingsVoltage.
  ///
  /// In en, this message translates to:
  /// **'Maximum voltage'**
  String get ratingsVoltage;

  /// No description provided for @ratingsCurrent.
  ///
  /// In en, this message translates to:
  /// **'Maximum current'**
  String get ratingsCurrent;

  /// No description provided for @ratingsInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a positive number, for example 250m or 0.25'**
  String get ratingsInvalid;

  /// No description provided for @checkNotRun.
  ///
  /// In en, this message translates to:
  /// **'Run Validate to check the layout.'**
  String get checkNotRun;

  /// No description provided for @checkProblems.
  ///
  /// In en, this message translates to:
  /// **'Problems to fix'**
  String get checkProblems;

  /// No description provided for @checkNominal.
  ///
  /// In en, this message translates to:
  /// **'Nominal values, computed by ngspice at rest'**
  String get checkNominal;

  /// No description provided for @checkSpan.
  ///
  /// In en, this message translates to:
  /// **'Largest voltage between two nodes: {value}'**
  String checkSpan(String value);

  /// No description provided for @checkVoltage.
  ///
  /// In en, this message translates to:
  /// **'up to {value} across it'**
  String checkVoltage(String value);

  /// No description provided for @checkCurrent.
  ///
  /// In en, this message translates to:
  /// **'peak {value}'**
  String checkCurrent(String value);

  /// No description provided for @checkPower.
  ///
  /// In en, this message translates to:
  /// **'dissipates {value}'**
  String checkPower(String value);

  /// No description provided for @checkScope.
  ///
  /// In en, this message translates to:
  /// **'Not included: transients, temperature, derating and your own parts.'**
  String get checkScope;

  /// No description provided for @checkBench.
  ///
  /// In en, this message translates to:
  /// **'To check on the bench'**
  String get checkBench;

  /// No description provided for @checkIndicative.
  ///
  /// In en, this message translates to:
  /// **'{parts}: indicative dimensions and polarity, compare them with the real part.'**
  String checkIndicative(String parts);

  /// No description provided for @packageDocumented.
  ///
  /// In en, this message translates to:
  /// **'Documented by a data sheet'**
  String get packageDocumented;

  /// No description provided for @packageUnverified.
  ///
  /// In en, this message translates to:
  /// **'Not verified: cannot be mounted'**
  String get packageUnverified;

  /// No description provided for @packageTemplate.
  ///
  /// In en, this message translates to:
  /// **'Indicative shape: compare it with the real part'**
  String get packageTemplate;

  /// No description provided for @packagesHidden.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 package hidden: not rated for this circuit. Needed {needs}} other{{count} packages hidden: not rated for this circuit. Needed {needs}}}'**
  String packagesHidden(int count, String needs);

  /// No description provided for @packagesHiddenTransformer.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 package hidden: turns ratio or direct current in the primary does not suit it} other{{count} packages hidden: turns ratio or direct current in the primary does not suit them}}'**
  String packagesHiddenTransformer(int count);

  /// No description provided for @packagesHiddenValue.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 package hidden: not offered for this value} other{{count} packages hidden: not offered for this value}}'**
  String packagesHiddenValue(int count);

  /// No description provided for @packageTemperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature: {low} to {high} °C'**
  String packageTemperature(String low, String high);

  /// No description provided for @packageBody.
  ///
  /// In en, this message translates to:
  /// **'Body: {size} mm'**
  String packageBody(String size);

  /// No description provided for @packageNoBody.
  ///
  /// In en, this message translates to:
  /// **'Body size: unknown'**
  String get packageNoBody;

  /// No description provided for @packagePins.
  ///
  /// In en, this message translates to:
  /// **'Terminals'**
  String get packagePins;

  /// No description provided for @packagePolarity.
  ///
  /// In en, this message translates to:
  /// **'Polarity'**
  String get packagePolarity;

  /// No description provided for @packageOrientation.
  ///
  /// In en, this message translates to:
  /// **'Orientation'**
  String get packageOrientation;

  /// No description provided for @packageLimits.
  ///
  /// In en, this message translates to:
  /// **'Nominal limits'**
  String get packageLimits;

  /// No description provided for @packageNoLimits.
  ///
  /// In en, this message translates to:
  /// **'Nominal limits: unknown'**
  String get packageNoLimits;

  /// No description provided for @packageSource.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get packageSource;

  /// No description provided for @boardContacts.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 contact} other{{count} contacts}}'**
  String boardContacts(int count);

  /// No description provided for @exampleRl.
  ///
  /// In en, this message translates to:
  /// **'RL filter'**
  String get exampleRl;

  /// No description provided for @exampleRlc.
  ///
  /// In en, this message translates to:
  /// **'RLC resonance'**
  String get exampleRlc;

  /// No description provided for @examplePnp.
  ///
  /// In en, this message translates to:
  /// **'PNP transistor stage'**
  String get examplePnp;

  /// No description provided for @exampleTube.
  ///
  /// In en, this message translates to:
  /// **'Triode stage (virtual)'**
  String get exampleTube;

  /// No description provided for @exampleJfet.
  ///
  /// In en, this message translates to:
  /// **'JFET stage'**
  String get exampleJfet;

  /// No description provided for @exampleMosfet.
  ///
  /// In en, this message translates to:
  /// **'MOSFET stage'**
  String get exampleMosfet;

  /// No description provided for @exampleIdealOpamp.
  ///
  /// In en, this message translates to:
  /// **'Ideal op amp'**
  String get exampleIdealOpamp;

  /// No description provided for @exampleFeedbackFuzz.
  ///
  /// In en, this message translates to:
  /// **'Feedback fuzz'**
  String get exampleFeedbackFuzz;

  /// No description provided for @exampleTubeScreamer.
  ///
  /// In en, this message translates to:
  /// **'Tube Screamer, audio path'**
  String get exampleTubeScreamer;

  /// No description provided for @exampleTubeScreamerPowered.
  ///
  /// In en, this message translates to:
  /// **'Tube Screamer, powered op amp'**
  String get exampleTubeScreamerPowered;

  /// No description provided for @exampleOhm.
  ///
  /// In en, this message translates to:
  /// **'Ohm’s law'**
  String get exampleOhm;

  /// No description provided for @exampleDiode.
  ///
  /// In en, this message translates to:
  /// **'Diode curve'**
  String get exampleDiode;

  /// No description provided for @exampleHalfwave.
  ///
  /// In en, this message translates to:
  /// **'Half-wave rectifier'**
  String get exampleHalfwave;

  /// No description provided for @exampleFullwave.
  ///
  /// In en, this message translates to:
  /// **'Bridge rectifier'**
  String get exampleFullwave;

  /// No description provided for @exampleActiveLpf.
  ///
  /// In en, this message translates to:
  /// **'Active low-pass'**
  String get exampleActiveLpf;

  /// No description provided for @exampleActiveHpf.
  ///
  /// In en, this message translates to:
  /// **'Active high-pass'**
  String get exampleActiveHpf;

  /// No description provided for @exampleDifferential.
  ///
  /// In en, this message translates to:
  /// **'Difference amplifier'**
  String get exampleDifferential;

  /// No description provided for @exampleBuffer.
  ///
  /// In en, this message translates to:
  /// **'Unity-gain buffer'**
  String get exampleBuffer;

  /// No description provided for @exampleCommonCollector.
  ///
  /// In en, this message translates to:
  /// **'Emitter follower'**
  String get exampleCommonCollector;

  /// No description provided for @exampleCommonBase.
  ///
  /// In en, this message translates to:
  /// **'Common base'**
  String get exampleCommonBase;

  /// No description provided for @exampleTreble.
  ///
  /// In en, this message translates to:
  /// **'Treble booster'**
  String get exampleTreble;

  /// No description provided for @examplePickup.
  ///
  /// In en, this message translates to:
  /// **'Magnetic pickup'**
  String get examplePickup;

  /// No description provided for @exampleCathodeFollower.
  ///
  /// In en, this message translates to:
  /// **'Cathode follower (virtual)'**
  String get exampleCathodeFollower;

  /// No description provided for @exampleTubeClip.
  ///
  /// In en, this message translates to:
  /// **'Triode clipping (virtual)'**
  String get exampleTubeClip;

  /// No description provided for @exampleAsymmetric.
  ///
  /// In en, this message translates to:
  /// **'Asymmetric clipping'**
  String get exampleAsymmetric;

  /// No description provided for @exampleOverdrive.
  ///
  /// In en, this message translates to:
  /// **'Feedback overdrive'**
  String get exampleOverdrive;

  /// No description provided for @exampleInverting.
  ///
  /// In en, this message translates to:
  /// **'Inverting amplifier'**
  String get exampleInverting;

  /// No description provided for @exampleSallenKey.
  ///
  /// In en, this message translates to:
  /// **'Sallen-Key low-pass'**
  String get exampleSallenKey;

  /// No description provided for @exampleTone.
  ///
  /// In en, this message translates to:
  /// **'Tone control'**
  String get exampleTone;

  /// No description provided for @exampleTwinT.
  ///
  /// In en, this message translates to:
  /// **'Twin-T notch'**
  String get exampleTwinT;

  /// No description provided for @exampleWien.
  ///
  /// In en, this message translates to:
  /// **'Wien network'**
  String get exampleWien;

  /// No description provided for @boardJumper.
  ///
  /// In en, this message translates to:
  /// **'Jumper'**
  String get boardJumper;

  /// No description provided for @askGang.
  ///
  /// In en, this message translates to:
  /// **'Paired control group'**
  String get askGang;

  /// No description provided for @askOptions.
  ///
  /// In en, this message translates to:
  /// **'{mode} · options'**
  String askOptions(String mode);

  /// No description provided for @errModelSize.
  ///
  /// In en, this message translates to:
  /// **'The model file is larger than 1 MB.'**
  String get errModelSize;

  /// No description provided for @errModelSource.
  ///
  /// In en, this message translates to:
  /// **'Model source is required.'**
  String get errModelSource;

  /// No description provided for @errLabStale.
  ///
  /// In en, this message translates to:
  /// **'Circuit changed while Signal Lab was open. Reopen before storing audio.'**
  String get errLabStale;

  /// No description provided for @errLabNoWav.
  ///
  /// In en, this message translates to:
  /// **'Load a WAV in Signal Lab first'**
  String get errLabNoWav;

  /// No description provided for @anOp.
  ///
  /// In en, this message translates to:
  /// **'Operating point'**
  String get anOp;

  /// No description provided for @anDc.
  ///
  /// In en, this message translates to:
  /// **'DC sweep'**
  String get anDc;

  /// No description provided for @anNoise.
  ///
  /// In en, this message translates to:
  /// **'Noise'**
  String get anNoise;

  /// No description provided for @anParameter.
  ///
  /// In en, this message translates to:
  /// **'Parameter sweep'**
  String get anParameter;

  /// No description provided for @anTemperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature sweep'**
  String get anTemperature;

  /// No description provided for @anImpedance.
  ///
  /// In en, this message translates to:
  /// **'Input impedance'**
  String get anImpedance;

  /// No description provided for @anCurrent.
  ///
  /// In en, this message translates to:
  /// **'Source current'**
  String get anCurrent;

  /// No description provided for @anDelay.
  ///
  /// In en, this message translates to:
  /// **'Group delay'**
  String get anDelay;

  /// No description provided for @anSensitivity.
  ///
  /// In en, this message translates to:
  /// **'Sensitivity'**
  String get anSensitivity;

  /// No description provided for @labIntro.
  ///
  /// In en, this message translates to:
  /// **'Voltage source {source} • probe {probe} • revision {revision}'**
  String labIntro(String source, String probe, String revision);

  /// No description provided for @labUnavailable.
  ///
  /// In en, this message translates to:
  /// **'unavailable'**
  String get labUnavailable;

  /// No description provided for @labSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved {name}'**
  String labSaved(String name);

  /// No description provided for @labCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get labCancelled;

  /// No description provided for @labOpenPanel.
  ///
  /// In en, this message translates to:
  /// **'Open the panel first'**
  String get labOpenPanel;

  /// No description provided for @labClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get labClosed;

  /// No description provided for @labStale.
  ///
  /// In en, this message translates to:
  /// **'Circuit changed. Reopen this panel before simulating again.'**
  String get labStale;

  /// No description provided for @labAudioDone.
  ///
  /// In en, this message translates to:
  /// **'{rate} Hz • {frames} samples • peak {peak} after the anti-alias filter • monitor gain {gain}'**
  String labAudioDone(String rate, String frames, String peak, String gain);

  /// No description provided for @labImdNote.
  ///
  /// In en, this message translates to:
  /// **'CCIF style, RSS of 2nd and 3rd order products'**
  String get labImdNote;

  /// No description provided for @labDrift.
  ///
  /// In en, this message translates to:
  /// **'Cycle drift {percent}% · not settled: increase settling cycles.'**
  String labDrift(String percent);

  /// No description provided for @labPeak.
  ///
  /// In en, this message translates to:
  /// **'V peak'**
  String get labPeak;

  /// No description provided for @labSymbolic.
  ///
  /// In en, this message translates to:
  /// **'Symbolic H(s)'**
  String get labSymbolic;

  /// No description provided for @labDry.
  ///
  /// In en, this message translates to:
  /// **'A · Original'**
  String get labDry;

  /// No description provided for @labWet.
  ///
  /// In en, this message translates to:
  /// **'B · Processed'**
  String get labWet;

  /// No description provided for @labPlayingDry.
  ///
  /// In en, this message translates to:
  /// **'Playback started: original'**
  String get labPlayingDry;

  /// No description provided for @labPlayingWet.
  ///
  /// In en, this message translates to:
  /// **'Playback started: processed'**
  String get labPlayingWet;

  /// No description provided for @labPlayingOld.
  ///
  /// In en, this message translates to:
  /// **'from revision {revision}; the circuit is now at revision {now}. Reopen this panel to update.'**
  String labPlayingOld(String revision, String now);

  /// No description provided for @labPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get labPaused;

  /// No description provided for @labPlaying.
  ///
  /// In en, this message translates to:
  /// **'Playing'**
  String get labPlaying;

  /// No description provided for @labStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get labStopped;

  /// No description provided for @labRawWav.
  ///
  /// In en, this message translates to:
  /// **'Raw volts WAV'**
  String get labRawWav;

  /// No description provided for @labWetWav.
  ///
  /// In en, this message translates to:
  /// **'Processed WAV'**
  String get labWetWav;

  /// No description provided for @labCircuitJson.
  ///
  /// In en, this message translates to:
  /// **'Circuit JSON'**
  String get labCircuitJson;

  /// No description provided for @labSchematicPng.
  ///
  /// In en, this message translates to:
  /// **'Schematic PNG'**
  String get labSchematicPng;

  /// No description provided for @labSchematicSvg.
  ///
  /// In en, this message translates to:
  /// **'Schematic SVG'**
  String get labSchematicSvg;

  /// No description provided for @labPlotPng.
  ///
  /// In en, this message translates to:
  /// **'Plot PNG'**
  String get labPlotPng;

  /// No description provided for @labPlotSvg.
  ///
  /// In en, this message translates to:
  /// **'Plot SVG'**
  String get labPlotSvg;

  /// No description provided for @labDataCsv.
  ///
  /// In en, this message translates to:
  /// **'Data CSV'**
  String get labDataCsv;

  /// No description provided for @labReportJson.
  ///
  /// In en, this message translates to:
  /// **'Report JSON'**
  String get labReportJson;

  /// No description provided for @labMix.
  ///
  /// In en, this message translates to:
  /// **'mix'**
  String get labMix;

  /// No description provided for @labLeft.
  ///
  /// In en, this message translates to:
  /// **'left'**
  String get labLeft;

  /// No description provided for @labRight.
  ///
  /// In en, this message translates to:
  /// **'right'**
  String get labRight;

  /// No description provided for @ui3dWireThrough.
  ///
  /// In en, this message translates to:
  /// **'jumper {wire} over {part}'**
  String ui3dWireThrough(String wire, String part);

  /// No description provided for @optLog.
  ///
  /// In en, this message translates to:
  /// **'Logarithmic'**
  String get optLog;

  /// No description provided for @optLinear.
  ///
  /// In en, this message translates to:
  /// **'Linear'**
  String get optLinear;

  /// No description provided for @optStep.
  ///
  /// In en, this message translates to:
  /// **'Step'**
  String get optStep;

  /// No description provided for @optSine.
  ///
  /// In en, this message translates to:
  /// **'Sine'**
  String get optSine;

  /// No description provided for @optSquare.
  ///
  /// In en, this message translates to:
  /// **'Square'**
  String get optSquare;

  /// No description provided for @optTriangle.
  ///
  /// In en, this message translates to:
  /// **'Triangle'**
  String get optTriangle;

  /// No description provided for @optPulse.
  ///
  /// In en, this message translates to:
  /// **'Single pulse'**
  String get optPulse;

  /// No description provided for @optRamp.
  ///
  /// In en, this message translates to:
  /// **'Ramp'**
  String get optRamp;

  /// No description provided for @optPoints.
  ///
  /// In en, this message translates to:
  /// **'Point list'**
  String get optPoints;

  /// No description provided for @optMetricOp.
  ///
  /// In en, this message translates to:
  /// **'DC voltage'**
  String get optMetricOp;

  /// No description provided for @optMetricGain.
  ///
  /// In en, this message translates to:
  /// **'Gain at one frequency'**
  String get optMetricGain;

  /// No description provided for @optMetricCutoff.
  ///
  /// In en, this message translates to:
  /// **'Falling cutoff frequency'**
  String get optMetricCutoff;

  /// No description provided for @optFamilyAc.
  ///
  /// In en, this message translates to:
  /// **'Frequency response'**
  String get optFamilyAc;

  /// No description provided for @optFamilyDc.
  ///
  /// In en, this message translates to:
  /// **'DC sweep'**
  String get optFamilyDc;

  /// No description provided for @optFamilyTran.
  ///
  /// In en, this message translates to:
  /// **'Transient analysis'**
  String get optFamilyTran;

  /// No description provided for @optSource.
  ///
  /// In en, this message translates to:
  /// **'Drive source'**
  String get optSource;

  /// No description provided for @optScale.
  ///
  /// In en, this message translates to:
  /// **'Frequency scale'**
  String get optScale;

  /// No description provided for @optStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get optStart;

  /// No description provided for @optStop.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get optStop;

  /// No description provided for @optCount.
  ///
  /// In en, this message translates to:
  /// **'Number of points'**
  String get optCount;

  /// No description provided for @optDecade.
  ///
  /// In en, this message translates to:
  /// **'Points per decade'**
  String get optDecade;

  /// No description provided for @optWaveform.
  ///
  /// In en, this message translates to:
  /// **'Waveform'**
  String get optWaveform;

  /// No description provided for @optPointList.
  ///
  /// In en, this message translates to:
  /// **'Times and voltages'**
  String get optPointList;

  /// No description provided for @optAmplitude.
  ///
  /// In en, this message translates to:
  /// **'Amplitude'**
  String get optAmplitude;

  /// No description provided for @optOffset.
  ///
  /// In en, this message translates to:
  /// **'DC offset'**
  String get optOffset;

  /// No description provided for @optFrequency.
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get optFrequency;

  /// No description provided for @optDelay.
  ///
  /// In en, this message translates to:
  /// **'Delay'**
  String get optDelay;

  /// No description provided for @optRise.
  ///
  /// In en, this message translates to:
  /// **'Edge duration'**
  String get optRise;

  /// No description provided for @optWidth.
  ///
  /// In en, this message translates to:
  /// **'Pulse width'**
  String get optWidth;

  /// No description provided for @optDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get optDuration;

  /// No description provided for @optMaxStep.
  ///
  /// In en, this message translates to:
  /// **'Maximum time step'**
  String get optMaxStep;

  /// No description provided for @optPart.
  ///
  /// In en, this message translates to:
  /// **'Component'**
  String get optPart;

  /// No description provided for @optParts.
  ///
  /// In en, this message translates to:
  /// **'Components (none: all)'**
  String get optParts;

  /// No description provided for @optMetric.
  ///
  /// In en, this message translates to:
  /// **'Measured quantity'**
  String get optMetric;

  /// No description provided for @optFrom.
  ///
  /// In en, this message translates to:
  /// **'Lowest value'**
  String get optFrom;

  /// No description provided for @optTo.
  ///
  /// In en, this message translates to:
  /// **'Highest value'**
  String get optTo;

  /// No description provided for @optTolerance.
  ///
  /// In en, this message translates to:
  /// **'Tolerance (0.05 = 5%)'**
  String get optTolerance;

  /// No description provided for @optRandom.
  ///
  /// In en, this message translates to:
  /// **'Random trials'**
  String get optRandom;

  /// No description provided for @optWorst.
  ///
  /// In en, this message translates to:
  /// **'Worst case (both bounds)'**
  String get optWorst;

  /// No description provided for @optUniform.
  ///
  /// In en, this message translates to:
  /// **'Uniform'**
  String get optUniform;

  /// No description provided for @optNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal, cut at the tolerance'**
  String get optNormal;

  /// No description provided for @optGaussian.
  ///
  /// In en, this message translates to:
  /// **'Gaussian, 3 sigma = tolerance'**
  String get optGaussian;

  /// No description provided for @optMethod.
  ///
  /// In en, this message translates to:
  /// **'Method'**
  String get optMethod;

  /// No description provided for @optDistribution.
  ///
  /// In en, this message translates to:
  /// **'Distribution'**
  String get optDistribution;

  /// No description provided for @optSeed.
  ///
  /// In en, this message translates to:
  /// **'Random seed'**
  String get optSeed;

  /// No description provided for @optDelta.
  ///
  /// In en, this message translates to:
  /// **'Relative variation'**
  String get optDelta;

  /// No description provided for @optLow.
  ///
  /// In en, this message translates to:
  /// **'Lower limit'**
  String get optLow;

  /// No description provided for @optHigh.
  ///
  /// In en, this message translates to:
  /// **'Upper limit'**
  String get optHigh;

  /// No description provided for @optValues.
  ///
  /// In en, this message translates to:
  /// **'Values or models'**
  String get optValues;

  /// No description provided for @optFamilyAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Analysis'**
  String get optFamilyAnalysis;

  /// No description provided for @optControl.
  ///
  /// In en, this message translates to:
  /// **'Base currents (A) or gate voltages (V)'**
  String get optControl;

  /// No description provided for @optAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get optAutomatic;

  /// No description provided for @optDefault.
  ///
  /// In en, this message translates to:
  /// **'automatic'**
  String get optDefault;

  /// No description provided for @optInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid value'**
  String get optInvalid;

  /// No description provided for @optNoPart.
  ///
  /// In en, this message translates to:
  /// **'The circuit has no suitable component.'**
  String get optNoPart;

  /// No description provided for @optNone.
  ///
  /// In en, this message translates to:
  /// **'This analysis has no options.'**
  String get optNone;

  /// No description provided for @optSuffixHelp.
  ///
  /// In en, this message translates to:
  /// **'You can write 10k, 2.5m, 1u, 1Meg. m is milli, Meg is mega.'**
  String get optSuffixHelp;

  /// No description provided for @optPointsHelp.
  ///
  /// In en, this message translates to:
  /// **'Pairs separated by a semicolon, for example: 0 0; 1m 5; 2m 0'**
  String get optPointsHelp;

  /// No description provided for @optValuesHelp.
  ///
  /// In en, this message translates to:
  /// **'2 to 12, separated by commas, for example 1k, 4.7k, 10k. Use a decimal point here. For diodes and transistors you can list model names.'**
  String get optValuesHelp;

  /// No description provided for @anZout.
  ///
  /// In en, this message translates to:
  /// **'Output impedance'**
  String get anZout;

  /// No description provided for @anFamily.
  ///
  /// In en, this message translates to:
  /// **'Curve family'**
  String get anFamily;

  /// No description provided for @anCurves.
  ///
  /// In en, this message translates to:
  /// **'Device curves'**
  String get anCurves;

  /// No description provided for @ercTitle.
  ///
  /// In en, this message translates to:
  /// **'Electrical check'**
  String get ercTitle;

  /// No description provided for @ercError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get ercError;

  /// No description provided for @ercWarning.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get ercWarning;

  /// No description provided for @ercInfo.
  ///
  /// In en, this message translates to:
  /// **'Information'**
  String get ercInfo;

  /// No description provided for @ercEmpty.
  ///
  /// In en, this message translates to:
  /// **'The circuit has no components.'**
  String get ercEmpty;

  /// No description provided for @ercNoGround.
  ///
  /// In en, this message translates to:
  /// **'No terminal is connected to ground (net 0).'**
  String get ercNoGround;

  /// No description provided for @ercNoSource.
  ///
  /// In en, this message translates to:
  /// **'There is no voltage or current source.'**
  String get ercNoSource;

  /// No description provided for @ercPartShorted.
  ///
  /// In en, this message translates to:
  /// **'{parts}: all terminals are on net {nets}.'**
  String ercPartShorted(String parts, String nets);

  /// No description provided for @ercGenericModel.
  ///
  /// In en, this message translates to:
  /// **'{parts} uses a generic model, not a commercial part.'**
  String ercGenericModel(String parts);

  /// No description provided for @ercIdealLoop.
  ///
  /// In en, this message translates to:
  /// **'{parts} closes a loop of ideal voltage sources or inductors ({nets}). Add a small series resistance.'**
  String ercIdealLoop(String parts, String nets);

  /// No description provided for @ercLooseTerminal.
  ///
  /// In en, this message translates to:
  /// **'{parts}: net {nets} has no other connection.'**
  String ercLooseTerminal(String parts, String nets);

  /// No description provided for @ercNoDcPath.
  ///
  /// In en, this message translates to:
  /// **'No DC path to ground from: {nets} ({parts}).'**
  String ercNoDcPath(String nets, String parts);

  /// No description provided for @ercNearlyShorted.
  ///
  /// In en, this message translates to:
  /// **'{parts}: very low resistance across a source, about {amps}.'**
  String ercNearlyShorted(String parts, String amps);

  /// No description provided for @ercShow.
  ///
  /// In en, this message translates to:
  /// **'Show {part}'**
  String ercShow(String part);

  /// No description provided for @ercScope.
  ///
  /// In en, this message translates to:
  /// **'This check covers the schematic only. It says nothing about the safety of a real build.'**
  String get ercScope;

  /// No description provided for @ercClean.
  ///
  /// In en, this message translates to:
  /// **'Electrical check: nothing to report'**
  String get ercClean;

  /// No description provided for @opRegion.
  ///
  /// In en, this message translates to:
  /// **'Region: {region}'**
  String opRegion(String region);

  /// No description provided for @regionActive.
  ///
  /// In en, this message translates to:
  /// **'active'**
  String get regionActive;

  /// No description provided for @regionSaturation.
  ///
  /// In en, this message translates to:
  /// **'saturation'**
  String get regionSaturation;

  /// No description provided for @regionCutoff.
  ///
  /// In en, this message translates to:
  /// **'cutoff'**
  String get regionCutoff;

  /// No description provided for @regionReverse.
  ///
  /// In en, this message translates to:
  /// **'reverse'**
  String get regionReverse;

  /// No description provided for @plotLoadLine.
  ///
  /// In en, this message translates to:
  /// **'Load line and operating point'**
  String get plotLoadLine;

  /// No description provided for @genericParameters.
  ///
  /// In en, this message translates to:
  /// **'Illustrative generic parameters'**
  String get genericParameters;

  /// No description provided for @variantZener.
  ///
  /// In en, this message translates to:
  /// **'Zener diode 5.1 V'**
  String get variantZener;

  /// No description provided for @variantLed.
  ///
  /// In en, this message translates to:
  /// **'Red LED'**
  String get variantLed;

  /// No description provided for @variantSchottky.
  ///
  /// In en, this message translates to:
  /// **'Schottky diode'**
  String get variantSchottky;

  /// No description provided for @variantGermanium.
  ///
  /// In en, this message translates to:
  /// **'Germanium diode'**
  String get variantGermanium;

  /// No description provided for @variantGePnp.
  ///
  /// In en, this message translates to:
  /// **'Germanium PNP'**
  String get variantGePnp;

  /// No description provided for @variantPnp.
  ///
  /// In en, this message translates to:
  /// **'Generic PNP'**
  String get variantPnp;

  /// No description provided for @variantRotary.
  ///
  /// In en, this message translates to:
  /// **'Rotary selector'**
  String get variantRotary;

  /// No description provided for @variantElectrolytic.
  ///
  /// In en, this message translates to:
  /// **'Polarized capacitor (electrolytic)'**
  String get variantElectrolytic;

  /// No description provided for @capacitorPolarized.
  ///
  /// In en, this message translates to:
  /// **'Polarized: + and −'**
  String get capacitorPolarized;

  /// No description provided for @capacitorNonPolar.
  ///
  /// In en, this message translates to:
  /// **'Not polarized'**
  String get capacitorNonPolar;

  /// No description provided for @capacitorSwap.
  ///
  /// In en, this message translates to:
  /// **'Swap + and −'**
  String get capacitorSwap;

  /// No description provided for @ercReversePolarity.
  ///
  /// In en, this message translates to:
  /// **'{parts}: polarized capacitor the wrong way round ({volts} from + to −). Swap + and −.'**
  String ercReversePolarity(String parts, String volts);

  /// No description provided for @libraryGeneric.
  ///
  /// In en, this message translates to:
  /// **'Generic component'**
  String get libraryGeneric;

  /// No description provided for @libraryGenericAction.
  ///
  /// In en, this message translates to:
  /// **'Back to generic'**
  String get libraryGenericAction;

  /// No description provided for @libraryCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current component · {name}'**
  String libraryCurrent(String name);

  /// No description provided for @libraryManufacturer.
  ///
  /// In en, this message translates to:
  /// **'Manufacturer'**
  String get libraryManufacturer;

  /// No description provided for @libraryAllManufacturers.
  ///
  /// In en, this message translates to:
  /// **'All manufacturers'**
  String get libraryAllManufacturers;

  /// No description provided for @libraryManage.
  ///
  /// In en, this message translates to:
  /// **'My components'**
  String get libraryManage;

  /// No description provided for @libraryPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous models'**
  String get libraryPrevious;

  /// No description provided for @libraryNext.
  ///
  /// In en, this message translates to:
  /// **'Next models'**
  String get libraryNext;

  /// No description provided for @libraryNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No matching models'**
  String get libraryNoMatches;

  /// No description provided for @libraryRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry search'**
  String get libraryRetry;

  /// No description provided for @libraryCharacteristics.
  ///
  /// In en, this message translates to:
  /// **'Electrical characteristics'**
  String get libraryCharacteristics;

  /// No description provided for @libraryOperatingConditions.
  ///
  /// In en, this message translates to:
  /// **'Recommended operating conditions'**
  String get libraryOperatingConditions;

  /// No description provided for @libraryRatings.
  ///
  /// In en, this message translates to:
  /// **'Absolute maximum ratings'**
  String get libraryRatings;

  /// No description provided for @libraryMinimum.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get libraryMinimum;

  /// No description provided for @libraryTypical.
  ///
  /// In en, this message translates to:
  /// **'typ'**
  String get libraryTypical;

  /// No description provided for @libraryMaximum.
  ///
  /// In en, this message translates to:
  /// **'max'**
  String get libraryMaximum;

  /// No description provided for @librarySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Part or family'**
  String get librarySearchHint;

  /// No description provided for @librarySearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search models'**
  String get librarySearchLabel;

  /// No description provided for @librarySpecifications.
  ///
  /// In en, this message translates to:
  /// **'Specifications'**
  String get librarySpecifications;

  /// No description provided for @libraryCopyDatasheet.
  ///
  /// In en, this message translates to:
  /// **'Copy datasheet link'**
  String get libraryCopyDatasheet;

  /// No description provided for @libraryDatasheet.
  ///
  /// In en, this message translates to:
  /// **'Datasheet'**
  String get libraryDatasheet;

  /// No description provided for @helpLibraryModels.
  ///
  /// In en, this message translates to:
  /// **'Choose a generic part type from the left palette. Select the placed part and use Component library in the right inspector to filter by manufacturer or search for a compatible model. Back to generic removes the link. My components lets you create or remove your own records.'**
  String get helpLibraryModels;

  /// No description provided for @libraryButton.
  ///
  /// In en, this message translates to:
  /// **'Component library…'**
  String get libraryButton;

  /// No description provided for @libraryLinked.
  ///
  /// In en, this message translates to:
  /// **'Library component: {name}. Not validated against a real part.'**
  String libraryLinked(String name);

  /// No description provided for @libraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Component library'**
  String get libraryTitle;

  /// No description provided for @libraryHelp.
  ///
  /// In en, this message translates to:
  /// **'Data read from datasheets or entered by you. None is validated against a real part.'**
  String get libraryHelp;

  /// No description provided for @librarySearchTab.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get librarySearchTab;

  /// No description provided for @libraryOwnTab.
  ///
  /// In en, this message translates to:
  /// **'New, my own'**
  String get libraryOwnTab;

  /// No description provided for @librarySave.
  ///
  /// In en, this message translates to:
  /// **'Save and use'**
  String get librarySave;

  /// No description provided for @libraryQuery.
  ///
  /// In en, this message translates to:
  /// **'Part number, maker or family'**
  String get libraryQuery;

  /// No description provided for @libraryCount.
  ///
  /// In en, this message translates to:
  /// **'{shown} of {total} shown'**
  String libraryCount(int shown, int total);

  /// No description provided for @libraryOwn.
  ///
  /// In en, this message translates to:
  /// **'Yours'**
  String get libraryOwn;

  /// No description provided for @libraryWithModel.
  ///
  /// In en, this message translates to:
  /// **'With its own simulation card'**
  String get libraryWithModel;

  /// No description provided for @libraryWithoutModel.
  ///
  /// In en, this message translates to:
  /// **'Simulated with a generic model'**
  String get libraryWithoutModel;

  /// No description provided for @libraryConsultOnly.
  ///
  /// In en, this message translates to:
  /// **'For consultation only'**
  String get libraryConsultOnly;

  /// No description provided for @libraryEstimates.
  ///
  /// In en, this message translates to:
  /// **'Has estimated or unknown values'**
  String get libraryEstimates;

  /// No description provided for @libraryRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from my components'**
  String get libraryRemove;

  /// No description provided for @libraryName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get libraryName;

  /// No description provided for @libraryEstimated.
  ///
  /// In en, this message translates to:
  /// **'These numbers are estimates'**
  String get libraryEstimated;

  /// No description provided for @libraryOwnHelp.
  ///
  /// In en, this message translates to:
  /// **'Give what you know, in volts, amperes, ohms, henries or farads (for example 2.2e-6). Leave the rest empty.'**
  String get libraryOwnHelp;

  /// No description provided for @libraryLink.
  ///
  /// In en, this message translates to:
  /// **'Link transformer'**
  String get libraryLink;

  /// No description provided for @libraryNeedsValues.
  ///
  /// In en, this message translates to:
  /// **'Known values needed'**
  String get libraryNeedsValues;

  /// No description provided for @libraryTransformerLimits.
  ///
  /// In en, this message translates to:
  /// **'Core saturation, hysteresis and core losses are not simulated.'**
  String get libraryTransformerLimits;

  /// No description provided for @libraryTransformerValuesHelp.
  ///
  /// In en, this message translates to:
  /// **'Enter known values for the same winding connection as the turns ratio. Use the resistance of each whole connected side.'**
  String get libraryTransformerValuesHelp;

  /// No description provided for @libraryPrimaryInductance.
  ///
  /// In en, this message translates to:
  /// **'Primary inductance (H)'**
  String get libraryPrimaryInductance;

  /// No description provided for @libraryTurnsRatio.
  ///
  /// In en, this message translates to:
  /// **'Turns ratio (Ns/Np, unitless)'**
  String get libraryTurnsRatio;

  /// No description provided for @libraryPrimaryResistance.
  ///
  /// In en, this message translates to:
  /// **'Primary winding resistance (Ω)'**
  String get libraryPrimaryResistance;

  /// No description provided for @librarySecondaryResistance.
  ///
  /// In en, this message translates to:
  /// **'Secondary winding resistance (Ω)'**
  String get librarySecondaryResistance;

  /// No description provided for @libraryPositiveNumber.
  ///
  /// In en, this message translates to:
  /// **'{field} needs a positive number.'**
  String libraryPositiveNumber(String field);

  /// No description provided for @libraryNotNumber.
  ///
  /// In en, this message translates to:
  /// **'{field}: not a number'**
  String libraryNotNumber(String field);

  /// No description provided for @libraryBodyHelp.
  ///
  /// In en, this message translates to:
  /// **'Measurements give this component its own body on the boards and in 3D. Leave them empty to use a standard one.'**
  String get libraryBodyHelp;

  /// No description provided for @libraryShape.
  ///
  /// In en, this message translates to:
  /// **'Shape'**
  String get libraryShape;

  /// No description provided for @libraryLength.
  ///
  /// In en, this message translates to:
  /// **'Length (mm)'**
  String get libraryLength;

  /// No description provided for @libraryWidth.
  ///
  /// In en, this message translates to:
  /// **'Width (mm)'**
  String get libraryWidth;

  /// No description provided for @libraryHeight.
  ///
  /// In en, this message translates to:
  /// **'Height (mm)'**
  String get libraryHeight;

  /// No description provided for @libraryPitch.
  ///
  /// In en, this message translates to:
  /// **'Pin spacing (mm)'**
  String get libraryPitch;

  /// No description provided for @libraryPins.
  ///
  /// In en, this message translates to:
  /// **'Pins 1, 2, 3'**
  String get libraryPins;

  /// No description provided for @libraryWire.
  ///
  /// In en, this message translates to:
  /// **'Off the board, connected by wires'**
  String get libraryWire;

  /// No description provided for @libraryThreeSides.
  ///
  /// In en, this message translates to:
  /// **'Give all three measurements, or none'**
  String get libraryThreeSides;

  /// No description provided for @variantSingleOpAmp.
  ///
  /// In en, this message translates to:
  /// **'Single op amp'**
  String get variantSingleOpAmp;

  /// No description provided for @variantQuadOpAmp.
  ///
  /// In en, this message translates to:
  /// **'Quad op amp'**
  String get variantQuadOpAmp;

  /// No description provided for @variantComparator.
  ///
  /// In en, this message translates to:
  /// **'Comparator (dual op amp, open loop)'**
  String get variantComparator;

  /// No description provided for @variantGuide.
  ///
  /// In en, this message translates to:
  /// **'Generic illustrative model. It does not describe a commercial part.'**
  String get variantGuide;

  /// No description provided for @labWindow.
  ///
  /// In en, this message translates to:
  /// **'Window'**
  String get labWindow;

  /// No description provided for @labHarmonics.
  ///
  /// In en, this message translates to:
  /// **'Harmonics'**
  String get labHarmonics;

  /// No description provided for @labBand.
  ///
  /// In en, this message translates to:
  /// **'THD+N band'**
  String get labBand;

  /// No description provided for @labPower.
  ///
  /// In en, this message translates to:
  /// **'Power spectrum'**
  String get labPower;

  /// No description provided for @labPoles.
  ///
  /// In en, this message translates to:
  /// **'Poles'**
  String get labPoles;

  /// No description provided for @labZeros.
  ///
  /// In en, this message translates to:
  /// **'Zeros'**
  String get labZeros;

  /// No description provided for @labInputZ.
  ///
  /// In en, this message translates to:
  /// **'Input impedance'**
  String get labInputZ;

  /// No description provided for @labNodal.
  ///
  /// In en, this message translates to:
  /// **'Nodal equations'**
  String get labNodal;

  /// No description provided for @labNoRoots.
  ///
  /// In en, this message translates to:
  /// **'none'**
  String get labNoRoots;

  /// No description provided for @helpPlotTitle.
  ///
  /// In en, this message translates to:
  /// **'Read and zoom a plot'**
  String get helpPlotTitle;

  /// No description provided for @helpPlotBody.
  ///
  /// In en, this message translates to:
  /// **'The buttons above the plot zoom in, zoom out and fit. The wheel zooms at the pointer, Shift with the wheel zooms vertically, and dragging moves the view when zoomed.\nClick the plot to place cursor A, click again for B: the row shows the values, their difference and, for times, the corresponding frequency 1/Δt. X and Y switch between linear and logarithmic where it makes sense. Click a trace name to hide it, the dot to change its colour.\nNone of this changes the data: cursors read the samples computed by ngspice.'**
  String get helpPlotBody;

  /// No description provided for @labDescription.
  ///
  /// In en, this message translates to:
  /// **'Drive the circuit with a test signal or a WAV file, then measure, listen and export.'**
  String get labDescription;

  /// No description provided for @labTypeGroup.
  ///
  /// In en, this message translates to:
  /// **'Analysis type'**
  String get labTypeGroup;

  /// No description provided for @labFftHelp.
  ///
  /// In en, this message translates to:
  /// **'Spectrum and harmonics of a sine'**
  String get labFftHelp;

  /// No description provided for @labImdHelp.
  ///
  /// In en, this message translates to:
  /// **'Products created by two tones'**
  String get labImdHelp;

  /// No description provided for @labSymbolicHelp.
  ///
  /// In en, this message translates to:
  /// **'Transfer function, poles and zeros'**
  String get labSymbolicHelp;

  /// No description provided for @labSymbolicNote.
  ///
  /// In en, this message translates to:
  /// **'This analysis works on formulas and needs no signal. The circuit must have a single voltage source connected to ground and only resistors, inductors and capacitors, up to 5 nodes and 8 parts.'**
  String get labSymbolicNote;

  /// No description provided for @labSourceGroup.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get labSourceGroup;

  /// No description provided for @labSignalGroup.
  ///
  /// In en, this message translates to:
  /// **'Signal'**
  String get labSignalGroup;

  /// No description provided for @labProcessingGroup.
  ///
  /// In en, this message translates to:
  /// **'Processing'**
  String get labProcessingGroup;

  /// No description provided for @labAdvancedGroup.
  ///
  /// In en, this message translates to:
  /// **'Advanced settings'**
  String get labAdvancedGroup;

  /// No description provided for @labAdvancedHelp.
  ///
  /// In en, this message translates to:
  /// **'DC offset, harmonics, noise band and spectrum scale'**
  String get labAdvancedHelp;

  /// No description provided for @labTone1.
  ///
  /// In en, this message translates to:
  /// **'First tone'**
  String get labTone1;

  /// No description provided for @labCycles.
  ///
  /// In en, this message translates to:
  /// **'cycles'**
  String get labCycles;

  /// No description provided for @labSamples.
  ///
  /// In en, this message translates to:
  /// **'samples'**
  String get labSamples;

  /// No description provided for @labFullBand.
  ///
  /// In en, this message translates to:
  /// **'whole band'**
  String get labFullBand;

  /// No description provided for @labScale.
  ///
  /// In en, this message translates to:
  /// **'Spectrum scale'**
  String get labScale;

  /// No description provided for @labScaleAmplitude.
  ///
  /// In en, this message translates to:
  /// **'Amplitude'**
  String get labScaleAmplitude;

  /// No description provided for @labScalePower.
  ///
  /// In en, this message translates to:
  /// **'Power'**
  String get labScalePower;

  /// No description provided for @labRun.
  ///
  /// In en, this message translates to:
  /// **'Run analysis'**
  String get labRun;

  /// No description provided for @labRunning.
  ///
  /// In en, this message translates to:
  /// **'Simulation in progress…'**
  String get labRunning;

  /// No description provided for @labDone.
  ///
  /// In en, this message translates to:
  /// **'Analysis completed'**
  String get labDone;

  /// No description provided for @labResult.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get labResult;

  /// No description provided for @labInteger.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number'**
  String get labInteger;

  /// No description provided for @labRange.
  ///
  /// In en, this message translates to:
  /// **'Allowed range: {low} to {high}'**
  String labRange(String low, String high);

  /// No description provided for @labToneOrder.
  ///
  /// In en, this message translates to:
  /// **'The second tone must be higher than the first'**
  String get labToneOrder;

  /// No description provided for @labTipSource.
  ///
  /// In en, this message translates to:
  /// **'The voltage source replaced by the test signal. The other sources keep their value.'**
  String get labTipSource;

  /// No description provided for @labTipAmplitude.
  ///
  /// In en, this message translates to:
  /// **'Peak value of the signal, not RMS. A 1 V peak sine is 0.707 V RMS. For a WAV file it is the voltage of a full-scale sample.'**
  String get labTipAmplitude;

  /// No description provided for @labTipOffset.
  ///
  /// In en, this message translates to:
  /// **'Constant voltage added to the signal. It moves the operating point of a circuit coupled in DC.'**
  String get labTipOffset;

  /// No description provided for @labTipTones.
  ///
  /// In en, this message translates to:
  /// **'Whole numbers. The ratio between the second tone and the greatest common divisor of the two cannot exceed 64: 1000 and 1100 Hz are fine.'**
  String get labTipTones;

  /// No description provided for @labTipSettling.
  ///
  /// In en, this message translates to:
  /// **'Periods simulated and discarded before measuring, so the capacitors reach steady state. If the result reports a drift, increase them.'**
  String get labTipSettling;

  /// No description provided for @labTipWindow.
  ///
  /// In en, this message translates to:
  /// **'Weighting applied to the samples before the FFT. Hann suits most measurements; flat top reads amplitudes more precisely; rectangular needs a signal at steady state.'**
  String get labTipWindow;

  /// No description provided for @labTipHarmonics.
  ///
  /// In en, this message translates to:
  /// **'How many multiples of the fundamental are included in the THD, counting the fundamental itself.'**
  String get labTipHarmonics;

  /// No description provided for @labTipBand.
  ///
  /// In en, this message translates to:
  /// **'Upper limit for THD+N. It goes from 2 to 256 times the sine frequency. Leave it empty for the whole band.'**
  String get labTipBand;

  /// No description provided for @labTipScale.
  ///
  /// In en, this message translates to:
  /// **'Amplitude shows peak volts. Power shows RMS volts squared. THD does not change.'**
  String get labTipScale;

  /// No description provided for @labFileGroup.
  ///
  /// In en, this message translates to:
  /// **'Section of the file'**
  String get labFileGroup;

  /// No description provided for @labChannel.
  ///
  /// In en, this message translates to:
  /// **'Channel'**
  String get labChannel;

  /// No description provided for @labTipRemoveDc.
  ///
  /// In en, this message translates to:
  /// **'Only affects listening. The WAV in volts keeps the DC component.'**
  String get labTipRemoveDc;

  /// No description provided for @labListenGroup.
  ///
  /// In en, this message translates to:
  /// **'Listen and compare'**
  String get labListenGroup;

  /// No description provided for @labNoAudio.
  ///
  /// In en, this message translates to:
  /// **'Load a WAV file, mono or stereo, 8 to 192 kHz. The circuit is simulated with that signal, then you can compare the original and the processed sound here.'**
  String get labNoAudio;

  /// No description provided for @labSaveAudio.
  ///
  /// In en, this message translates to:
  /// **'Save the audio'**
  String get labSaveAudio;

  /// No description provided for @labRawWavHelp.
  ///
  /// In en, this message translates to:
  /// **'Simulated voltages, 64-bit floating point'**
  String get labRawWavHelp;

  /// No description provided for @labWetWavHelp.
  ///
  /// In en, this message translates to:
  /// **'Same sound you hear with B, 24 bit'**
  String get labWetWavHelp;

  /// No description provided for @labExportCircuit.
  ///
  /// In en, this message translates to:
  /// **'Circuit'**
  String get labExportCircuit;

  /// No description provided for @labExportResult.
  ///
  /// In en, this message translates to:
  /// **'Result shown in the plot'**
  String get labExportResult;

  /// No description provided for @labNoResult.
  ///
  /// In en, this message translates to:
  /// **'Run a simulation to export its plot and data.'**
  String get labNoResult;

  /// No description provided for @labCircuitJsonHelp.
  ///
  /// In en, this message translates to:
  /// **'The whole project, can be opened again'**
  String get labCircuitJsonHelp;

  /// No description provided for @labImageHelp.
  ///
  /// In en, this message translates to:
  /// **'Image for documents'**
  String get labImageHelp;

  /// No description provided for @labVectorHelp.
  ///
  /// In en, this message translates to:
  /// **'Vector drawing, stays sharp at any size'**
  String get labVectorHelp;

  /// No description provided for @labCsvHelp.
  ///
  /// In en, this message translates to:
  /// **'Numbers of the plot, one row per point'**
  String get labCsvHelp;

  /// No description provided for @labNetlistHelp.
  ///
  /// In en, this message translates to:
  /// **'The input file given to ngspice'**
  String get labNetlistHelp;

  /// No description provided for @labReportHelp.
  ///
  /// In en, this message translates to:
  /// **'Circuit and result together'**
  String get labReportHelp;

  /// No description provided for @optGroupSignal.
  ///
  /// In en, this message translates to:
  /// **'Signal'**
  String get optGroupSignal;

  /// No description provided for @optGroupRange.
  ///
  /// In en, this message translates to:
  /// **'Calculation'**
  String get optGroupRange;

  /// No description provided for @optGroupMeasure.
  ///
  /// In en, this message translates to:
  /// **'Measurement'**
  String get optGroupMeasure;

  /// No description provided for @optHelp.
  ///
  /// In en, this message translates to:
  /// **'The values are saved with the project and used from the next run.'**
  String get optHelp;

  /// No description provided for @ercHelp.
  ///
  /// In en, this message translates to:
  /// **'Problems found in the schematic, from the most serious.'**
  String get ercHelp;

  /// No description provided for @accessHelp.
  ///
  /// In en, this message translates to:
  /// **'Let an AI client on this Mac read or edit the open project.'**
  String get accessHelp;

  /// No description provided for @accessConnection.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get accessConnection;

  /// No description provided for @accessLimitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Limits'**
  String get accessLimitsTitle;

  /// No description provided for @cutHelp.
  ///
  /// In en, this message translates to:
  /// **'Estimate from the layout of this revision. Nothing changes until you confirm.'**
  String get cutHelp;

  /// No description provided for @cutParameters.
  ///
  /// In en, this message translates to:
  /// **'Margins'**
  String get cutParameters;

  /// No description provided for @cutSizes.
  ///
  /// In en, this message translates to:
  /// **'Sizes'**
  String get cutSizes;

  /// No description provided for @cutWarnings.
  ///
  /// In en, this message translates to:
  /// **'To check'**
  String get cutWarnings;

  /// No description provided for @cutWorking.
  ///
  /// In en, this message translates to:
  /// **'Computing the proposal…'**
  String get cutWorking;

  /// No description provided for @helpIntro.
  ///
  /// In en, this message translates to:
  /// **'How to use the app, from the first circuit to the board. Reading does not change the project.'**
  String get helpIntro;

  /// No description provided for @boardOptionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Board options'**
  String get boardOptionsTitle;

  /// No description provided for @boardOptionsHelp.
  ///
  /// In en, this message translates to:
  /// **'Applied the next time you choose New or Generate. The current board does not change. Leave a size empty and Generate takes a larger board, or more boards, when the parts do not fit.'**
  String get boardOptionsHelp;

  /// No description provided for @boardOptSize.
  ///
  /// In en, this message translates to:
  /// **'Contacts'**
  String get boardOptSize;

  /// No description provided for @boardOptCopies.
  ///
  /// In en, this message translates to:
  /// **'Boards side by side'**
  String get boardOptCopies;

  /// No description provided for @boardOptSplit.
  ///
  /// In en, this message translates to:
  /// **'Power rails split in half'**
  String get boardOptSplit;

  /// No description provided for @boardOptSplitHelp.
  ///
  /// In en, this message translates to:
  /// **'On many long breadboards the rails are not continuous.'**
  String get boardOptSplitHelp;

  /// No description provided for @boardOptRows.
  ///
  /// In en, this message translates to:
  /// **'Rows of holes'**
  String get boardOptRows;

  /// No description provided for @boardOptCols.
  ///
  /// In en, this message translates to:
  /// **'Columns of holes'**
  String get boardOptCols;

  /// No description provided for @boardOptPitch.
  ///
  /// In en, this message translates to:
  /// **'Hole pitch'**
  String get boardOptPitch;

  /// No description provided for @boardOptDirection.
  ///
  /// In en, this message translates to:
  /// **'Strip direction'**
  String get boardOptDirection;

  /// No description provided for @boardOptHorizontal.
  ///
  /// In en, this message translates to:
  /// **'Horizontal'**
  String get boardOptHorizontal;

  /// No description provided for @boardOptVertical.
  ///
  /// In en, this message translates to:
  /// **'Vertical'**
  String get boardOptVertical;

  /// No description provided for @liveModes.
  ///
  /// In en, this message translates to:
  /// **'Analyses to update'**
  String get liveModes;

  /// No description provided for @liveDelay.
  ///
  /// In en, this message translates to:
  /// **'Wait after a change'**
  String get liveDelay;

  /// No description provided for @liveDelayHelp.
  ///
  /// In en, this message translates to:
  /// **'Time without changes before the simulation starts.'**
  String get liveDelayHelp;

  /// No description provided for @catalogHelp.
  ///
  /// In en, this message translates to:
  /// **'Parameters used by the simulation and where they come from.'**
  String get catalogHelp;

  /// No description provided for @pinoutHelp.
  ///
  /// In en, this message translates to:
  /// **'Mounting data recorded for this package.'**
  String get pinoutHelp;

  /// No description provided for @anPower.
  ///
  /// In en, this message translates to:
  /// **'Power'**
  String get anPower;

  /// No description provided for @anEnergy.
  ///
  /// In en, this message translates to:
  /// **'Energy'**
  String get anEnergy;

  /// No description provided for @anHeadroom.
  ///
  /// In en, this message translates to:
  /// **'Headroom'**
  String get anHeadroom;

  /// No description provided for @anAudio.
  ///
  /// In en, this message translates to:
  /// **'WAV audio'**
  String get anAudio;

  /// No description provided for @optSpice.
  ///
  /// In en, this message translates to:
  /// **'SPICE command: {command}'**
  String optSpice(String command);

  /// No description provided for @optAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced options'**
  String get optAdvanced;

  /// No description provided for @optAdvancedHelp.
  ///
  /// In en, this message translates to:
  /// **'Automatic values suit most circuits.'**
  String get optAdvancedHelp;

  /// No description provided for @labPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Theoretical preview'**
  String get labPreviewTitle;

  /// No description provided for @labPreviewHelp.
  ///
  /// In en, this message translates to:
  /// **'Computed from the settings, not simulated.'**
  String get labPreviewHelp;

  /// No description provided for @labPreviewFile.
  ///
  /// In en, this message translates to:
  /// **'From the WAV file and the full scale, not simulated.'**
  String get labPreviewFile;

  /// No description provided for @labPreviewInvalid.
  ///
  /// In en, this message translates to:
  /// **'Correct the values to see the preview.'**
  String get labPreviewInvalid;

  /// No description provided for @labPreviewNoWave.
  ///
  /// In en, this message translates to:
  /// **'This analysis uses no signal.'**
  String get labPreviewNoWave;

  /// No description provided for @labPreviewNoFile.
  ///
  /// In en, this message translates to:
  /// **'The signal appears here after you load a WAV file.'**
  String get labPreviewNoFile;

  /// No description provided for @labPreviewUnread.
  ///
  /// In en, this message translates to:
  /// **'The preview of this WAV format is not available. The simulation does not depend on it.'**
  String get labPreviewUnread;

  /// No description provided for @labQRange.
  ///
  /// In en, this message translates to:
  /// **'Minimum / maximum'**
  String get labQRange;

  /// No description provided for @labQPp.
  ///
  /// In en, this message translates to:
  /// **'Peak to peak'**
  String get labQPp;

  /// No description provided for @labQRms.
  ///
  /// In en, this message translates to:
  /// **'RMS, without DC'**
  String get labQRms;

  /// No description provided for @labQRmsTotal.
  ///
  /// In en, this message translates to:
  /// **'RMS, with DC'**
  String get labQRmsTotal;

  /// No description provided for @labQPeriod.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get labQPeriod;

  /// No description provided for @labQBeat.
  ///
  /// In en, this message translates to:
  /// **'Repetition period'**
  String get labQBeat;

  /// No description provided for @labQTime.
  ///
  /// In en, this message translates to:
  /// **'Simulated time'**
  String get labQTime;

  /// No description provided for @labQResolution.
  ///
  /// In en, this message translates to:
  /// **'FFT resolution'**
  String get labQResolution;

  /// No description provided for @labQRate.
  ///
  /// In en, this message translates to:
  /// **'Sample rate'**
  String get labQRate;

  /// No description provided for @labQDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get labQDuration;

  /// No description provided for @labQDc.
  ///
  /// In en, this message translates to:
  /// **'Mean value'**
  String get labQDc;

  /// No description provided for @labResultTitle.
  ///
  /// In en, this message translates to:
  /// **'Simulation result · revision {revision}'**
  String labResultTitle(String revision);

  /// No description provided for @labResultNone.
  ///
  /// In en, this message translates to:
  /// **'No result yet. Run the analysis to simulate the circuit with ngspice.'**
  String get labResultNone;

  /// No description provided for @labResultStale.
  ///
  /// In en, this message translates to:
  /// **'Computed with other settings'**
  String get labResultStale;

  /// No description provided for @labHarmonicRow.
  ///
  /// In en, this message translates to:
  /// **'Harmonic {n}'**
  String labHarmonicRow(String n);

  /// No description provided for @labFundamental.
  ///
  /// In en, this message translates to:
  /// **'Fundamental, peak'**
  String get labFundamental;

  /// No description provided for @liveModesHelp.
  ///
  /// In en, this message translates to:
  /// **'Audio needs a WAV already loaded in the Signal Lab.'**
  String get liveModesHelp;

  /// No description provided for @catalogParameters.
  ///
  /// In en, this message translates to:
  /// **'SPICE parameters'**
  String get catalogParameters;

  /// No description provided for @helpChapters.
  ///
  /// In en, this message translates to:
  /// **'Topics'**
  String get helpChapters;

  /// No description provided for @labPeakAfter.
  ///
  /// In en, this message translates to:
  /// **'Output peak, after the filter'**
  String get labPeakAfter;

  /// No description provided for @labSymbolicMethod.
  ///
  /// In en, this message translates to:
  /// **'Computed from the circuit equations and compared with an ngspice AC analysis.'**
  String get labSymbolicMethod;

  /// No description provided for @labAdvancedImdHelp.
  ///
  /// In en, this message translates to:
  /// **'DC offset'**
  String get labAdvancedImdHelp;

  /// No description provided for @sideProbe.
  ///
  /// In en, this message translates to:
  /// **'Measured node'**
  String get sideProbe;

  /// No description provided for @optWarmup.
  ///
  /// In en, this message translates to:
  /// **'Settling cycles'**
  String get optWarmup;

  /// No description provided for @optWindowShort.
  ///
  /// In en, this message translates to:
  /// **'Window'**
  String get optWindowShort;

  /// No description provided for @optHarmonicCount.
  ///
  /// In en, this message translates to:
  /// **'Harmonics'**
  String get optHarmonicCount;

  /// No description provided for @optBandShort.
  ///
  /// In en, this message translates to:
  /// **'Noise band'**
  String get optBandShort;

  /// No description provided for @optSecondTone.
  ///
  /// In en, this message translates to:
  /// **'Second tone'**
  String get optSecondTone;

  /// No description provided for @accessNoRequests.
  ///
  /// In en, this message translates to:
  /// **'No client has connected since access was last turned on.'**
  String get accessNoRequests;

  /// No description provided for @hazardTitle.
  ///
  /// In en, this message translates to:
  /// **'DANGER: potentially lethal voltages'**
  String get hazardTitle;

  /// No description provided for @hazardReasonTube.
  ///
  /// In en, this message translates to:
  /// **'The circuit contains vacuum tubes'**
  String get hazardReasonTube;

  /// No description provided for @hazardReasonMains.
  ///
  /// In en, this message translates to:
  /// **'It is connected to the mains'**
  String get hazardReasonMains;

  /// No description provided for @hazardReasonVoltage.
  ///
  /// In en, this message translates to:
  /// **'Voltages exceed 24 V'**
  String get hazardReasonVoltage;

  /// No description provided for @hazardLive.
  ///
  /// In en, this message translates to:
  /// **'Never touch or work on the powered circuit. Live measurements are for qualified people, with suitable instruments and probes, using one hand.'**
  String get hazardLive;

  /// No description provided for @hazardCapacitors.
  ///
  /// In en, this message translates to:
  /// **'Capacitors stay charged after power off: discharge them through a resistor and check with a meter before touching.'**
  String get hazardCapacitors;

  /// No description provided for @hazardSupply.
  ///
  /// In en, this message translates to:
  /// **'With mains: certified isolation, a fuse and a metal chassis bonded to protective earth.'**
  String get hazardSupply;

  /// No description provided for @hazardBoards.
  ///
  /// In en, this message translates to:
  /// **'No breadboard: solder these circuits on boards rated for their voltage and current (turret board, or a PCB with adequate clearances). Common perfboard and stripboard are not.'**
  String get hazardBoards;

  /// No description provided for @hazardParts.
  ///
  /// In en, this message translates to:
  /// **'Check pinout, voltage and power ratings of tubes, capacitors and resistors against their datasheets.'**
  String get hazardParts;

  /// No description provided for @hazardLimits.
  ///
  /// In en, this message translates to:
  /// **'Neither the simulation nor the connectivity check shows that a real build is safe.'**
  String get hazardLimits;

  /// No description provided for @ui3dOffBoard.
  ///
  /// In en, this message translates to:
  /// **'off the board'**
  String get ui3dOffBoard;

  /// No description provided for @labSnrNone.
  ///
  /// In en, this message translates to:
  /// **'No measurable residual'**
  String get labSnrNone;

  /// No description provided for @fieldParallel.
  ///
  /// In en, this message translates to:
  /// **'Devices in parallel'**
  String get fieldParallel;

  /// No description provided for @powerHeading.
  ///
  /// In en, this message translates to:
  /// **'Power and energy · Rev {revision}'**
  String powerHeading(String revision);

  /// No description provided for @powerMean.
  ///
  /// In en, this message translates to:
  /// **'Average power'**
  String get powerMean;

  /// No description provided for @powerPeak.
  ///
  /// In en, this message translates to:
  /// **'Peak power'**
  String get powerPeak;

  /// No description provided for @powerEnergy.
  ///
  /// In en, this message translates to:
  /// **'Energy'**
  String get powerEnergy;

  /// No description provided for @powerPeakV.
  ///
  /// In en, this message translates to:
  /// **'Peak voltage'**
  String get powerPeakV;

  /// No description provided for @powerPeakA.
  ///
  /// In en, this message translates to:
  /// **'Peak current'**
  String get powerPeakA;

  /// No description provided for @powerRmsA.
  ///
  /// In en, this message translates to:
  /// **'RMS current'**
  String get powerRmsA;

  /// No description provided for @powerPeakPin.
  ///
  /// In en, this message translates to:
  /// **'Peak current, {pin}'**
  String powerPeakPin(String pin);

  /// No description provided for @powerStored.
  ///
  /// In en, this message translates to:
  /// **'Stored energy at the end'**
  String get powerStored;

  /// No description provided for @powerStoredDelta.
  ///
  /// In en, this message translates to:
  /// **'Change in stored energy'**
  String get powerStoredDelta;

  /// No description provided for @powerDissipated.
  ///
  /// In en, this message translates to:
  /// **'Dissipated energy'**
  String get powerDissipated;

  /// No description provided for @probeFull.
  ///
  /// In en, this message translates to:
  /// **'Six probes are already open. Close one first.'**
  String get probeFull;

  /// No description provided for @drawFailed.
  ///
  /// In en, this message translates to:
  /// **'This part of the window could not be drawn. The project is not affected. Select something else or reopen the app.'**
  String get drawFailed;

  /// No description provided for @probeFeedbackPair.
  ///
  /// In en, this message translates to:
  /// **'Possible two-transistor feedback pair ({parts})'**
  String probeFeedbackPair(String parts);

  /// No description provided for @probeSuggestTime.
  ///
  /// In en, this message translates to:
  /// **'Suggested from the connections only. The frequency view assumes small signals and cannot show clipping: use the time view.'**
  String get probeSuggestTime;

  /// No description provided for @probeSuggestFrequency.
  ///
  /// In en, this message translates to:
  /// **'Suggested from the connections only. The curve is the response computed by ngspice for this circuit.'**
  String get probeSuggestFrequency;

  /// No description provided for @packageSearch.
  ///
  /// In en, this message translates to:
  /// **'Search by name, maker or rating'**
  String get packageSearch;

  /// No description provided for @packageCatalogHelp.
  ///
  /// In en, this message translates to:
  /// **'Real parts state their datasheet; templates have indicative sizes.'**
  String get packageCatalogHelp;

  /// No description provided for @packageCount.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total}'**
  String packageCount(String count, String total);

  /// No description provided for @packageNone.
  ///
  /// In en, this message translates to:
  /// **'No package matches this search.'**
  String get packageNone;

  /// No description provided for @packageUse.
  ///
  /// In en, this message translates to:
  /// **'Use'**
  String get packageUse;

  /// No description provided for @packageDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get packageDetails;

  /// No description provided for @packageChooseFor.
  ///
  /// In en, this message translates to:
  /// **'Package for {id}'**
  String packageChooseFor(String id);

  /// No description provided for @packageInUse.
  ///
  /// In en, this message translates to:
  /// **'In use'**
  String get packageInUse;

  /// No description provided for @guideY.
  ///
  /// In en, this message translates to:
  /// **'Loudspeaker\nModelled by its measured electrical impedance: coil resistance and inductance, plus the mechanical resonance. Values describe the driver in free air, without enclosure. The resistance rises with heat in a real driver.'**
  String get guideY;

  /// No description provided for @guideG.
  ///
  /// In en, this message translates to:
  /// **'Microphone\nThe value is the sound pressure in pascal: 1 Pa is 94 dB SPL. In AC the gain is in V/Pa, and in the transient settings 1 V of amplitude stands for 1 Pa. Dynamic and condenser microphones use XLR numbering: 1 shield, 2 hot, 3 cold. A condenser needs 48 V phantom power, an electret capsule needs a bias resistor.'**
  String get guideG;

  /// No description provided for @guideN.
  ///
  /// In en, this message translates to:
  /// **'Meter\nConnect a voltmeter or VU meter in parallel and an ammeter in series. The value is the internal resistance, which loads the circuit as in a real instrument. 0 VU is +4 dBu, 1.228 V RMS on a sine wave. Needle movement is not modelled.'**
  String get guideN;

  /// No description provided for @groupPassive.
  ///
  /// In en, this message translates to:
  /// **'Passive'**
  String get groupPassive;

  /// No description provided for @groupSources.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get groupSources;

  /// No description provided for @groupAmplifiers.
  ///
  /// In en, this message translates to:
  /// **'Op amps and blocks'**
  String get groupAmplifiers;

  /// No description provided for @groupConnections.
  ///
  /// In en, this message translates to:
  /// **'Connectors and switches'**
  String get groupConnections;

  /// No description provided for @groupMeters.
  ///
  /// In en, this message translates to:
  /// **'Meters'**
  String get groupMeters;

  /// No description provided for @variantRectifier.
  ///
  /// In en, this message translates to:
  /// **'Rectifier diode'**
  String get variantRectifier;

  /// No description provided for @variantVaricap.
  ///
  /// In en, this message translates to:
  /// **'Varicap diode'**
  String get variantVaricap;

  /// No description provided for @variantSubwoofer.
  ///
  /// In en, this message translates to:
  /// **'Subwoofer 12″'**
  String get variantSubwoofer;

  /// No description provided for @variantHeadphone.
  ///
  /// In en, this message translates to:
  /// **'Headphone 32 Ω'**
  String get variantHeadphone;

  /// No description provided for @variantCondenser.
  ///
  /// In en, this message translates to:
  /// **'Condenser microphone'**
  String get variantCondenser;

  /// No description provided for @variantElectret.
  ///
  /// In en, this message translates to:
  /// **'Electret capsule'**
  String get variantElectret;

  /// No description provided for @variantJackStereo.
  ///
  /// In en, this message translates to:
  /// **'Stereo jack 6.35 mm'**
  String get variantJackStereo;

  /// No description provided for @variantJackMini.
  ///
  /// In en, this message translates to:
  /// **'Stereo jack 3.5 mm'**
  String get variantJackMini;

  /// No description provided for @variantXlr.
  ///
  /// In en, this message translates to:
  /// **'XLR connector'**
  String get variantXlr;

  /// No description provided for @typeTs.
  ///
  /// In en, this message translates to:
  /// **'6.35 mm jack, mono (TS)'**
  String get typeTs;

  /// No description provided for @typeTrs.
  ///
  /// In en, this message translates to:
  /// **'6.35 mm jack, stereo or balanced (TRS)'**
  String get typeTrs;

  /// No description provided for @typeMiniTs.
  ///
  /// In en, this message translates to:
  /// **'3.5 mm jack, mono (TS)'**
  String get typeMiniTs;

  /// No description provided for @typeMiniTrs.
  ///
  /// In en, this message translates to:
  /// **'3.5 mm jack, stereo (TRS)'**
  String get typeMiniTrs;

  /// No description provided for @typeMiniTrrs.
  ///
  /// In en, this message translates to:
  /// **'3.5 mm headset jack (TRRS)'**
  String get typeMiniTrrs;

  /// No description provided for @typeXlr.
  ///
  /// In en, this message translates to:
  /// **'XLR 3-pin, balanced'**
  String get typeXlr;

  /// No description provided for @typeVoltmeter.
  ///
  /// In en, this message translates to:
  /// **'Voltmeter'**
  String get typeVoltmeter;

  /// No description provided for @typeAmmeter.
  ///
  /// In en, this message translates to:
  /// **'Ammeter'**
  String get typeAmmeter;

  /// No description provided for @typeVu.
  ///
  /// In en, this message translates to:
  /// **'VU meter'**
  String get typeVu;

  /// No description provided for @meterMean.
  ///
  /// In en, this message translates to:
  /// **'Mean reading'**
  String get meterMean;

  /// No description provided for @meterRms.
  ///
  /// In en, this message translates to:
  /// **'RMS reading'**
  String get meterRms;

  /// No description provided for @catalogSpeakers.
  ///
  /// In en, this message translates to:
  /// **'Loudspeakers'**
  String get catalogSpeakers;

  /// No description provided for @catalogMicrophones.
  ///
  /// In en, this message translates to:
  /// **'Microphones'**
  String get catalogMicrophones;

  /// No description provided for @exampleSpeakerImpedance.
  ///
  /// In en, this message translates to:
  /// **'Loudspeaker impedance'**
  String get exampleSpeakerImpedance;

  /// No description provided for @exampleCrossover.
  ///
  /// In en, this message translates to:
  /// **'Two-way crossover'**
  String get exampleCrossover;

  /// No description provided for @exampleDynamicMic.
  ///
  /// In en, this message translates to:
  /// **'Dynamic microphone, balanced preamp'**
  String get exampleDynamicMic;

  /// No description provided for @examplePhantomMic.
  ///
  /// In en, this message translates to:
  /// **'Condenser microphone, 48 V phantom'**
  String get examplePhantomMic;

  /// No description provided for @exampleElectretMic.
  ///
  /// In en, this message translates to:
  /// **'Electret capsule'**
  String get exampleElectretMic;

  /// No description provided for @exampleLedMeter.
  ///
  /// In en, this message translates to:
  /// **'LED with voltmeter and ammeter'**
  String get exampleLedMeter;

  /// No description provided for @exampleMainsPreamp.
  ///
  /// In en, this message translates to:
  /// **'Preamplifier on mains or battery'**
  String get exampleMainsPreamp;

  /// No description provided for @exampleTubeAmp.
  ///
  /// In en, this message translates to:
  /// **'Two-tube amplifier'**
  String get exampleTubeAmp;

  /// No description provided for @exampleGermaniumFuzz.
  ///
  /// In en, this message translates to:
  /// **'Germanium fuzz, Fuzz Face style'**
  String get exampleGermaniumFuzz;

  /// No description provided for @exampleBigMuff.
  ///
  /// In en, this message translates to:
  /// **'Sustaining fuzz, Big Muff style'**
  String get exampleBigMuff;

  /// No description provided for @exampleRat.
  ///
  /// In en, this message translates to:
  /// **'Distortion, Rat style'**
  String get exampleRat;

  /// No description provided for @exampleBaxandall.
  ///
  /// In en, this message translates to:
  /// **'Baxandall tone control'**
  String get exampleBaxandall;

  /// No description provided for @exampleTriodeLoadLine.
  ///
  /// In en, this message translates to:
  /// **'Triode load line'**
  String get exampleTriodeLoadLine;

  /// No description provided for @exampleSingleEnded.
  ///
  /// In en, this message translates to:
  /// **'Single-ended tube output stage'**
  String get exampleSingleEnded;

  /// No description provided for @ercBalancedTied.
  ///
  /// In en, this message translates to:
  /// **'{parts}: hot and cold are on the same net {nets}, so the balanced signal cancels.'**
  String ercBalancedTied(String parts, String nets);

  /// No description provided for @ercBalancedGrounded.
  ///
  /// In en, this message translates to:
  /// **'{parts}: one signal wire is tied to the shield. The connection is unbalanced and loses its noise rejection. This is correct only if intended, and never with a transformerless output or with phantom power.'**
  String ercBalancedGrounded(String parts);

  /// No description provided for @ercShieldOpen.
  ///
  /// In en, this message translates to:
  /// **'{parts}: pin 1 (shield) is on {nets}, not on ground.'**
  String ercShieldOpen(String parts, String nets);

  /// No description provided for @ercNoPhantom.
  ///
  /// In en, this message translates to:
  /// **'{parts}: no 48 V phantom power found on pins 2 and 3. Use two equal 6.81 kΩ resistors from a 48 V supply.'**
  String ercNoPhantom(String parts);

  /// No description provided for @ercPhantomUnequal.
  ///
  /// In en, this message translates to:
  /// **'{parts}: the two phantom resistors differ by more than 1 %, which reduces noise rejection.'**
  String ercPhantomUnequal(String parts);

  /// No description provided for @ercNoBias.
  ///
  /// In en, this message translates to:
  /// **'{parts}: the electret capsule has no bias resistor on {nets}.'**
  String ercNoBias(String parts, String nets);

  /// No description provided for @ercLedUnlimited.
  ///
  /// In en, this message translates to:
  /// **'{parts}: LED connected directly to a voltage source. Add a series resistor.'**
  String ercLedUnlimited(String parts);

  /// No description provided for @tutStart.
  ///
  /// In en, this message translates to:
  /// **'Tutorial'**
  String get tutStart;

  /// No description provided for @tutStartHome.
  ///
  /// In en, this message translates to:
  /// **'Guided tutorial'**
  String get tutStartHome;

  /// No description provided for @tutExit.
  ///
  /// In en, this message translates to:
  /// **'Close the tutorial'**
  String get tutExit;

  /// No description provided for @tutNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get tutNext;

  /// No description provided for @tutSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get tutSkip;

  /// No description provided for @tutBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get tutBack;

  /// No description provided for @tutFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get tutFinish;

  /// No description provided for @tutDone.
  ///
  /// In en, this message translates to:
  /// **'✓ Done'**
  String get tutDone;

  /// No description provided for @tutWaiting.
  ///
  /// In en, this message translates to:
  /// **'Your turn…'**
  String get tutWaiting;

  /// No description provided for @tutAlready.
  ///
  /// In en, this message translates to:
  /// **'✓ Already done'**
  String get tutAlready;

  /// No description provided for @tutChapterBuild.
  ///
  /// In en, this message translates to:
  /// **'1 · Build the circuit'**
  String get tutChapterBuild;

  /// No description provided for @tutChapterAnalyze.
  ///
  /// In en, this message translates to:
  /// **'2 · Analyse it'**
  String get tutChapterAnalyze;

  /// No description provided for @tutChapterBoard.
  ///
  /// In en, this message translates to:
  /// **'3 · Board, 3D and assembly'**
  String get tutChapterBoard;

  /// No description provided for @tutChapterMore.
  ///
  /// In en, this message translates to:
  /// **'4 · Examples, audio, probes and saving'**
  String get tutChapterMore;

  /// No description provided for @tutChapterHum.
  ///
  /// In en, this message translates to:
  /// **'5 · Noise, hum, mains and battery'**
  String get tutChapterHum;

  /// No description provided for @tutMainsExampleTitle.
  ///
  /// In en, this message translates to:
  /// **'A circuit fed by the mains'**
  String get tutMainsExampleTitle;

  /// No description provided for @tutMainsExampleText.
  ///
  /// In en, this message translates to:
  /// **'To study hum we need a circuit with a supply. In “Examples” choose “Preamplifier on mains or battery”, or “Two-tube amplifier”. In both, on the right V2 stands for the transformer winding, four diodes rectify and the capacitors smooth; on the left is the amplifier.'**
  String get tutMainsExampleText;

  /// No description provided for @tutOpenHumTitle.
  ///
  /// In en, this message translates to:
  /// **'Open the hum window'**
  String get tutOpenHumTitle;

  /// No description provided for @tutOpenHumText.
  ///
  /// In en, this message translates to:
  /// **'Open the “Simulation” menu and choose “Hum and grounding…”. A second guide starts there and explains every setting. Close that window when you are done: the tutorial goes on from here.'**
  String get tutOpenHumText;

  /// No description provided for @tutRealTitle.
  ///
  /// In en, this message translates to:
  /// **'Real conditions'**
  String get tutRealTitle;

  /// No description provided for @tutRealText.
  ///
  /// In en, this message translates to:
  /// **'Turn on “Real conditions”, beside the Analysis heading. From now on the analyses also use the mains, the wires and the imperfections you set in the hum window.'**
  String get tutRealText;

  /// No description provided for @tutRealTranTitle.
  ///
  /// In en, this message translates to:
  /// **'Ideal and real together'**
  String get tutRealTranTitle;

  /// No description provided for @tutRealTranText.
  ///
  /// In en, this message translates to:
  /// **'Press TRAN. If the hum window opens, it still needs a result: turn on V2, compute and close it.'**
  String get tutRealTranText;

  /// No description provided for @tutRealPlotTitle.
  ///
  /// In en, this message translates to:
  /// **'Read the difference'**
  String get tutRealPlotTitle;

  /// No description provided for @tutRealPlotText.
  ///
  /// In en, this message translates to:
  /// **'Green is the ideal circuit, orange the real one. What separates them is due to the imperfections you turned on. Turn some off in the hum window and press TRAN again to see which ones matter. Switch “Real conditions” off to go back to the usual analysis.'**
  String get tutRealPlotText;

  /// No description provided for @tutProgress.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String tutProgress(int step, int total);

  /// No description provided for @tutWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Guided tutorial'**
  String get tutWelcomeTitle;

  /// No description provided for @tutWelcomeText.
  ///
  /// In en, this message translates to:
  /// **'Together we build a filter, analyse it and take it to a board. You do the actions on the real window: the tutorial moves on by itself when you do them. You can always skip a step, move this card by dragging its title, or close it.\n\nPress Next to start from the beginning, or pick a chapter: if the sheet lacks the right circuit, an example is loaded (Undo removes it).'**
  String get tutWelcomeText;

  /// No description provided for @tutNewTitle.
  ///
  /// In en, this message translates to:
  /// **'A blank sheet'**
  String get tutNewTitle;

  /// No description provided for @tutNewText.
  ///
  /// In en, this message translates to:
  /// **'Open the File menu and choose New. If the app asks you to confirm, do so: Undo brings the previous circuit back.'**
  String get tutNewText;

  /// No description provided for @tutPickSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'1. The source'**
  String get tutPickSourceTitle;

  /// No description provided for @tutPickSourceText.
  ///
  /// In en, this message translates to:
  /// **'The component library is on the left. Every circuit needs something to drive it: click “Voltage source”.'**
  String get tutPickSourceText;

  /// No description provided for @tutPlaceSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'Put it on the sheet'**
  String get tutPlaceSourceTitle;

  /// No description provided for @tutPlaceSourceText.
  ///
  /// In en, this message translates to:
  /// **'Click the lit spot, on the left of the sheet. The symbol follows the pointer and every click places another one: here one is enough.'**
  String get tutPlaceSourceText;

  /// No description provided for @tutPickResistorTitle.
  ///
  /// In en, this message translates to:
  /// **'2. The resistor'**
  String get tutPickResistorTitle;

  /// No description provided for @tutPickResistorText.
  ///
  /// In en, this message translates to:
  /// **'Now choose “Resistor” under Passive, or press the letter R. The other folders hold diodes, transistors, tubes, speakers and microphones: they are all placed the same way.'**
  String get tutPickResistorText;

  /// No description provided for @tutPlaceResistorTitle.
  ///
  /// In en, this message translates to:
  /// **'Put it on the sheet'**
  String get tutPlaceResistorTitle;

  /// No description provided for @tutPlaceResistorText.
  ///
  /// In en, this message translates to:
  /// **'Click the lit spot, towards the top middle. The resistor is fine lying flat.'**
  String get tutPlaceResistorText;

  /// No description provided for @tutPickCapacitorTitle.
  ///
  /// In en, this message translates to:
  /// **'3. The capacitor'**
  String get tutPickCapacitorTitle;

  /// No description provided for @tutPickCapacitorText.
  ///
  /// In en, this message translates to:
  /// **'Choose “Capacitor”. A resistor and a capacitor make a low-pass filter: low notes pass, high notes are turned down.'**
  String get tutPickCapacitorText;

  /// No description provided for @tutPlaceCapacitorTitle.
  ///
  /// In en, this message translates to:
  /// **'Put it on the sheet'**
  String get tutPlaceCapacitorTitle;

  /// No description provided for @tutPlaceCapacitorText.
  ///
  /// In en, this message translates to:
  /// **'Click the lit spot, right of the resistor and lower.'**
  String get tutPlaceCapacitorText;

  /// No description provided for @tutWireInputTitle.
  ///
  /// In en, this message translates to:
  /// **'4. First wire'**
  String get tutWireInputTitle;

  /// No description provided for @tutWireInputText.
  ///
  /// In en, this message translates to:
  /// **'Click “Wire”. Then click the top dot of the source (the +) and after it the left dot of the resistor: the light shows which. The two points become one node.'**
  String get tutWireInputText;

  /// No description provided for @tutWireOutputTitle.
  ///
  /// In en, this message translates to:
  /// **'Second wire'**
  String get tutWireOutputTitle;

  /// No description provided for @tutWireOutputText.
  ///
  /// In en, this message translates to:
  /// **'With “Wire” still active, click the right dot of the resistor and then the top dot of the capacitor. This point is the output of the filter.'**
  String get tutWireOutputText;

  /// No description provided for @tutGroundSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'5. Ground'**
  String get tutGroundSourceTitle;

  /// No description provided for @tutGroundSourceText.
  ///
  /// In en, this message translates to:
  /// **'Every circuit has a 0 volt reference, ground. Click “GND” in the library and then the bottom dot of the source.'**
  String get tutGroundSourceText;

  /// No description provided for @tutGroundCapacitorTitle.
  ///
  /// In en, this message translates to:
  /// **'Ground here too'**
  String get tutGroundCapacitorTitle;

  /// No description provided for @tutGroundCapacitorText.
  ///
  /// In en, this message translates to:
  /// **'With “GND” active click the bottom dot of the capacitor. The circuit is complete.'**
  String get tutGroundCapacitorText;

  /// No description provided for @tutValueTitle.
  ///
  /// In en, this message translates to:
  /// **'6. Change a value'**
  String get tutValueTitle;

  /// No description provided for @tutValueText.
  ///
  /// In en, this message translates to:
  /// **'Click “Select” at the top left, then the resistor. Its properties appear on the right: drag the lit slider, or press “Value” just above it and type 10000. A double click on the part works too.'**
  String get tutValueText;

  /// No description provided for @tutOutputTitle.
  ///
  /// In en, this message translates to:
  /// **'7. Where to measure'**
  String get tutOutputTitle;

  /// No description provided for @tutOutputText.
  ///
  /// In en, this message translates to:
  /// **'With “Select” active, click the point between resistor and capacitor. “Measured node” at the top right must show that node: you can also pick it from the list.'**
  String get tutOutputText;

  /// No description provided for @tutOpTitle.
  ///
  /// In en, this message translates to:
  /// **'8. Operating point'**
  String get tutOpTitle;

  /// No description provided for @tutOpText.
  ///
  /// In en, this message translates to:
  /// **'Press OP, then Run. It computes the resting DC voltages: here the output equals the source, because no DC flows through the capacitor.'**
  String get tutOpText;

  /// No description provided for @tutAcTitle.
  ///
  /// In en, this message translates to:
  /// **'9. Frequency response'**
  String get tutAcTitle;

  /// No description provided for @tutAcText.
  ///
  /// In en, this message translates to:
  /// **'Press AC, then Run. The program tries the circuit at every frequency.'**
  String get tutAcText;

  /// No description provided for @tutReadPlotTitle.
  ///
  /// In en, this message translates to:
  /// **'Reading the plot'**
  String get tutReadPlotTitle;

  /// No description provided for @tutReadPlotText.
  ///
  /// In en, this message translates to:
  /// **'The green curve is the gain in decibels, the orange one the phase. Low notes on the left, high on the right: the green curve falls to the right, so this is a low-pass. Where it has lost 3 dB is the cutoff frequency. Click the plot to set a cursor and read values, scroll to zoom.'**
  String get tutReadPlotText;

  /// No description provided for @tutPinTitle.
  ///
  /// In en, this message translates to:
  /// **'10. Compare two versions'**
  String get tutPinTitle;

  /// No description provided for @tutPinText.
  ///
  /// In en, this message translates to:
  /// **'Press “Pin trace” at the bottom: the current curve stays dimmed as a reference.'**
  String get tutPinText;

  /// No description provided for @tutCompareValueTitle.
  ///
  /// In en, this message translates to:
  /// **'Change the resistor'**
  String get tutCompareValueTitle;

  /// No description provided for @tutCompareValueText.
  ///
  /// In en, this message translates to:
  /// **'Select the resistor again and change its value, for instance with the slider.'**
  String get tutCompareValueText;

  /// No description provided for @tutCompareAcTitle.
  ///
  /// In en, this message translates to:
  /// **'Run it again'**
  String get tutCompareAcTitle;

  /// No description provided for @tutCompareAcText.
  ///
  /// In en, this message translates to:
  /// **'Press AC once more, then Run: the new curve is drawn over the earlier one.'**
  String get tutCompareAcText;

  /// No description provided for @tutTranTitle.
  ///
  /// In en, this message translates to:
  /// **'11. The signal in time'**
  String get tutTranTitle;

  /// No description provided for @tutTranText.
  ///
  /// In en, this message translates to:
  /// **'Press TRAN, then Run: it shows the voltages instant by instant, like an oscilloscope. Here you see the capacitor charge as the source switches on. The other squares are the other analyses: hold the pointer over one to read what it does.'**
  String get tutTranText;

  /// No description provided for @tutUndoTitle.
  ///
  /// In en, this message translates to:
  /// **'12. Undo'**
  String get tutUndoTitle;

  /// No description provided for @tutUndoText.
  ///
  /// In en, this message translates to:
  /// **'Press Undo: the earlier value returns. Redo does the opposite. Experiment freely, nothing can be broken.'**
  String get tutUndoText;

  /// No description provided for @tutBreadboardTitle.
  ///
  /// In en, this message translates to:
  /// **'13. From schematic to board'**
  String get tutBreadboardTitle;

  /// No description provided for @tutBreadboardText.
  ///
  /// In en, this message translates to:
  /// **'Click “Breadboard”: the solderless board. Next to it are “Perfboard” and “Stripboard” for soldered builds.'**
  String get tutBreadboardText;

  /// No description provided for @tutGenerateTitle.
  ///
  /// In en, this message translates to:
  /// **'14. Lay out the parts'**
  String get tutGenerateTitle;

  /// No description provided for @tutGenerateText.
  ///
  /// In en, this message translates to:
  /// **'Press “Generate Breadboard Layout”: the program puts the parts in holes and adds jumpers. You can then drag them by hand: a broken link raises a warning.'**
  String get tutGenerateText;

  /// No description provided for @tutShow3dTitle.
  ///
  /// In en, this message translates to:
  /// **'15. See it in 3D'**
  String get tutShow3dTitle;

  /// No description provided for @tutShow3dText.
  ///
  /// In en, this message translates to:
  /// **'Press “Show 3D”. Drag to orbit, use + and − to zoom; “Mode” gives X-ray, wiring only or exploded views. Then press Next.'**
  String get tutShow3dText;

  /// No description provided for @tutAssemblyTitle.
  ///
  /// In en, this message translates to:
  /// **'16. Step by step assembly'**
  String get tutAssemblyTitle;

  /// No description provided for @tutAssemblyText.
  ///
  /// In en, this message translates to:
  /// **'Click “Assembly”: the program lists what to do one step at a time. Press “Done” and “Next” as you build for real.'**
  String get tutAssemblyText;

  /// No description provided for @tutExamplesTitle.
  ///
  /// In en, this message translates to:
  /// **'Ready-made examples'**
  String get tutExamplesTitle;

  /// No description provided for @tutExamplesText.
  ///
  /// In en, this message translates to:
  /// **'The “Examples” menu holds finished circuits: filters, amplifiers, guitar pedals, tubes, speakers and microphones. The best way to learn: open one and press AC.'**
  String get tutExamplesText;

  /// No description provided for @tutLabTitle.
  ///
  /// In en, this message translates to:
  /// **'Signal Lab'**
  String get tutLabTitle;

  /// No description provided for @tutLabText.
  ///
  /// In en, this message translates to:
  /// **'Open the “Signal Lab”: spectrum and distortion (FFT and THD), listening to a WAV file run through the circuit, and export. The window explains each field; close it to return to the tutorial.'**
  String get tutLabText;

  /// No description provided for @tutProbesTitle.
  ///
  /// In en, this message translates to:
  /// **'Floating probes'**
  String get tutProbesTitle;

  /// No description provided for @tutProbesText.
  ///
  /// In en, this message translates to:
  /// **'On the “Schematic” select a part and press one of the “Probe” buttons: a small panel opens on the schematic, measures that point and follows your changes.'**
  String get tutProbesText;

  /// No description provided for @tutSaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Saving'**
  String get tutSaveTitle;

  /// No description provided for @tutSaveText.
  ///
  /// In en, this message translates to:
  /// **'“Save” keeps a named copy. The current draft is saved by itself, even if you quit. The File menu exports the project and a ZIP archive.'**
  String get tutSaveText;

  /// No description provided for @tutSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Language, theme and mode'**
  String get tutSettingsTitle;

  /// No description provided for @tutSettingsText.
  ///
  /// In en, this message translates to:
  /// **'Choose the language and theme here. “Mode” switches to Beginner, which explains each part and offers the analyses in words, or to Expert.'**
  String get tutSettingsText;

  /// No description provided for @tutEndTitle.
  ///
  /// In en, this message translates to:
  /// **'Your turn'**
  String get tutEndTitle;

  /// No description provided for @tutEndText.
  ///
  /// In en, this message translates to:
  /// **'You have seen the whole path: schematic, analysis, board, assembly. Run the tutorial again any time with the “Tutorial” button at the top. “Getting started” on Home has the details.'**
  String get tutEndText;

  /// No description provided for @tutTurnSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn it'**
  String get tutTurnSourceTitle;

  /// No description provided for @tutTurnSourceText.
  ///
  /// In en, this message translates to:
  /// **'Press Esc, or click “Select”, to put the tool down. The source lies flat: stand it up with ⌘R, the space bar or the “Rotate” button on the right (if it is not selected, click it first). The + must be on top.'**
  String get tutTurnSourceText;

  /// No description provided for @tutTurnCapacitorTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn this one too'**
  String get tutTurnCapacitorTitle;

  /// No description provided for @tutTurnCapacitorText.
  ///
  /// In en, this message translates to:
  /// **'Press Esc, then with the capacitor selected press ⌘R (or “Rotate”), so that it runs from the output downwards.'**
  String get tutTurnCapacitorText;

  /// No description provided for @turretboard.
  ///
  /// In en, this message translates to:
  /// **'Turret board'**
  String get turretboard;

  /// No description provided for @navTurrets.
  ///
  /// In en, this message translates to:
  /// **'Turrets'**
  String get navTurrets;

  /// No description provided for @boardTurretOptionsHelp.
  ///
  /// In en, this message translates to:
  /// **'Fields left empty are chosen by the program. Rows, spacing and size apply the next time you choose New or Generate. The minimum distance also checks the current board.'**
  String get boardTurretOptionsHelp;

  /// No description provided for @boardOptTurretPitch.
  ///
  /// In en, this message translates to:
  /// **'Distance between turrets in a row'**
  String get boardOptTurretPitch;

  /// No description provided for @boardOptTurretSize.
  ///
  /// In en, this message translates to:
  /// **'Turret diameter'**
  String get boardOptTurretSize;

  /// No description provided for @boardOptTurretRows.
  ///
  /// In en, this message translates to:
  /// **'Rows of turrets'**
  String get boardOptTurretRows;

  /// No description provided for @boardOptTurretCols.
  ///
  /// In en, this message translates to:
  /// **'Turrets in each row'**
  String get boardOptTurretCols;

  /// No description provided for @boardOptTurretGap.
  ///
  /// In en, this message translates to:
  /// **'Distance between rows, in turret steps'**
  String get boardOptTurretGap;

  /// No description provided for @boardOptClearance.
  ///
  /// In en, this message translates to:
  /// **'Minimum distance between different nets'**
  String get boardOptClearance;

  /// No description provided for @boardOptClearanceHelp.
  ///
  /// In en, this message translates to:
  /// **'Measured between turret edges. Take it from the applicable standard: the program does not suggest a value.'**
  String get boardOptClearanceHelp;

  /// No description provided for @boardOptAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get boardOptAutomatic;

  /// No description provided for @boardOptNotChecked.
  ///
  /// In en, this message translates to:
  /// **'Not checked'**
  String get boardOptNotChecked;

  /// No description provided for @boardDrillLayer.
  ///
  /// In en, this message translates to:
  /// **'drilling template'**
  String get boardDrillLayer;

  /// No description provided for @stepTurrets.
  ///
  /// In en, this message translates to:
  /// **'Cut an insulating plate of {width} × {height} mm and fit {count} turrets using the drilling template. Work with power disconnected. Connectivity is not safety certification.'**
  String stepTurrets(String count, String width, String height);

  /// No description provided for @stepUnder.
  ///
  /// In en, this message translates to:
  /// **'Run insulated wire under the board from {a} to {z}. Solder endpoints. Check continuity.'**
  String stepUnder(String a, String z);

  /// No description provided for @stepChassis.
  ///
  /// In en, this message translates to:
  /// **'Fix the board on insulating standoffs and connect the metal chassis to protective earth. Check that nothing under the board touches the chassis.'**
  String get stepChassis;

  /// No description provided for @ui3dTurretNotice.
  ///
  /// In en, this message translates to:
  /// **'3D view • positions on the chassis and wire routes are indicative'**
  String get ui3dTurretNotice;

  /// No description provided for @groupDiodes.
  ///
  /// In en, this message translates to:
  /// **'Diodes'**
  String get groupDiodes;

  /// No description provided for @groupTransistors.
  ///
  /// In en, this message translates to:
  /// **'Transistors'**
  String get groupTransistors;

  /// No description provided for @groupTubes.
  ///
  /// In en, this message translates to:
  /// **'Tubes'**
  String get groupTubes;

  /// No description provided for @groupSpeakers.
  ///
  /// In en, this message translates to:
  /// **'Speakers and headphones'**
  String get groupSpeakers;

  /// No description provided for @groupMicrophones.
  ///
  /// In en, this message translates to:
  /// **'Microphones'**
  String get groupMicrophones;

  /// No description provided for @sheetSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all (⌘A)'**
  String get sheetSelectAll;

  /// No description provided for @sheetZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in (⌘+)'**
  String get sheetZoomIn;

  /// No description provided for @sheetZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out (⌘−)'**
  String get sheetZoomOut;

  /// No description provided for @sheetFit.
  ///
  /// In en, this message translates to:
  /// **'Fit the circuit (⌘0)'**
  String get sheetFit;

  /// No description provided for @hintSelect.
  ///
  /// In en, this message translates to:
  /// **'Select: drag on empty space to select an area, drag a part to move it'**
  String get hintSelect;

  /// No description provided for @hintWire.
  ///
  /// In en, this message translates to:
  /// **'Wire: click two terminals, then two more. Esc to finish'**
  String get hintWire;

  /// No description provided for @hintGround.
  ///
  /// In en, this message translates to:
  /// **'GND: click each terminal to ground. Esc to finish'**
  String get hintGround;

  /// No description provided for @hintPlace.
  ///
  /// In en, this message translates to:
  /// **'{part}: each click places one. Space rotates, Esc to finish'**
  String hintPlace(String part);

  /// No description provided for @wirePicked.
  ///
  /// In en, this message translates to:
  /// **'Wire on net {net}'**
  String wirePicked(String net);

  /// No description provided for @wirePickedGround.
  ///
  /// In en, this message translates to:
  /// **'Ground connection'**
  String get wirePickedGround;

  /// No description provided for @wirePickedHelp.
  ///
  /// In en, this message translates to:
  /// **'Delete removes only this stretch. The rest of the net stays connected.'**
  String get wirePickedHelp;

  /// No description provided for @labLevelMatch.
  ///
  /// In en, this message translates to:
  /// **'Same loudness'**
  String get labLevelMatch;

  /// No description provided for @labTipLevelMatch.
  ///
  /// In en, this message translates to:
  /// **'Turns the louder of the two down, so that they compare at the same RMS level. The exported files do not change.'**
  String get labTipLevelMatch;

  /// No description provided for @netlistTitle.
  ///
  /// In en, this message translates to:
  /// **'Import SPICE netlist'**
  String get netlistTitle;

  /// No description provided for @netlistHelp.
  ///
  /// In en, this message translates to:
  /// **'The components replace the current sheet; Undo brings it back. Directives in the text are never run.'**
  String get netlistHelp;

  /// No description provided for @netlistField.
  ///
  /// In en, this message translates to:
  /// **'Netlist (the first line is its title)'**
  String get netlistField;

  /// No description provided for @netlistImport.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get netlistImport;

  /// No description provided for @netlistImported.
  ///
  /// In en, this message translates to:
  /// **'Components imported: {count}'**
  String netlistImported(String count);

  /// No description provided for @netlistRenamed.
  ///
  /// In en, this message translates to:
  /// **'Renamed: {list}'**
  String netlistRenamed(String list);

  /// No description provided for @netlistCheck.
  ///
  /// In en, this message translates to:
  /// **'Left out or to check'**
  String get netlistCheck;

  /// No description provided for @menuImportNetlist.
  ///
  /// In en, this message translates to:
  /// **'Import SPICE netlist…'**
  String get menuImportNetlist;

  /// No description provided for @menuAutoLayout.
  ///
  /// In en, this message translates to:
  /// **'Arrange schematic'**
  String get menuAutoLayout;

  /// No description provided for @menuSheet.
  ///
  /// In en, this message translates to:
  /// **'Sheet settings…'**
  String get menuSheet;

  /// No description provided for @sheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Sheet settings'**
  String get sheetTitle;

  /// No description provided for @sheetGrid.
  ///
  /// In en, this message translates to:
  /// **'Grid step'**
  String get sheetGrid;

  /// No description provided for @sheetWire.
  ///
  /// In en, this message translates to:
  /// **'Wire width'**
  String get sheetWire;

  /// No description provided for @sheetThin.
  ///
  /// In en, this message translates to:
  /// **'Thin'**
  String get sheetThin;

  /// No description provided for @sheetMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get sheetMedium;

  /// No description provided for @sheetThick.
  ///
  /// In en, this message translates to:
  /// **'Thick'**
  String get sheetThick;

  /// No description provided for @sheetText.
  ///
  /// In en, this message translates to:
  /// **'Size of notes and annotations'**
  String get sheetText;

  /// No description provided for @sheetNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get sheetNormal;

  /// No description provided for @sheetLarge.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get sheetLarge;

  /// No description provided for @sheetHuge.
  ///
  /// In en, this message translates to:
  /// **'Very large'**
  String get sheetHuge;

  /// No description provided for @toolSupply.
  ///
  /// In en, this message translates to:
  /// **'Supply rail (VCC)'**
  String get toolSupply;

  /// No description provided for @toolTestPoint.
  ///
  /// In en, this message translates to:
  /// **'Test point'**
  String get toolTestPoint;

  /// No description provided for @toolText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get toolText;

  /// No description provided for @hintSupply.
  ///
  /// In en, this message translates to:
  /// **'Click a terminal or a wire to name its net vcc.'**
  String get hintSupply;

  /// No description provided for @hintTestPoint.
  ///
  /// In en, this message translates to:
  /// **'Click a terminal to add or remove a test point.'**
  String get hintTestPoint;

  /// No description provided for @hintText.
  ///
  /// In en, this message translates to:
  /// **'Click an empty spot to write, or an annotation to change it.'**
  String get hintText;

  /// No description provided for @errSupplyGround.
  ///
  /// In en, this message translates to:
  /// **'A ground net cannot be a supply rail.'**
  String get errSupplyGround;

  /// No description provided for @annotationTitle.
  ///
  /// In en, this message translates to:
  /// **'Annotation'**
  String get annotationTitle;

  /// No description provided for @annotationHelp.
  ///
  /// In en, this message translates to:
  /// **'Leave it empty to remove the annotation.'**
  String get annotationHelp;

  /// No description provided for @annotationField.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get annotationField;

  /// No description provided for @annotationOk.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get annotationOk;

  /// No description provided for @agentNoPlot.
  ///
  /// In en, this message translates to:
  /// **'No result to show yet: run an analysis first.'**
  String get agentNoPlot;

  /// No description provided for @hintHighlight.
  ///
  /// In en, this message translates to:
  /// **'Shown at the request of an assistant. Esc clears the highlight.'**
  String get hintHighlight;

  /// No description provided for @saveAsAction.
  ///
  /// In en, this message translates to:
  /// **'Save as…'**
  String get saveAsAction;

  /// No description provided for @saveOver.
  ///
  /// In en, this message translates to:
  /// **'Replace the saved project {name}?'**
  String saveOver(String name);

  /// No description provided for @saveOverText.
  ///
  /// In en, this message translates to:
  /// **'A project with this name exists. Its saved copy is replaced by the circuit on the sheet. This cannot be undone.'**
  String get saveOverText;

  /// No description provided for @saveOverConfirm.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get saveOverConfirm;

  /// No description provided for @revisionHelp.
  ///
  /// In en, this message translates to:
  /// **'What changes if you go back to it from the current circuit.'**
  String get revisionHelp;

  /// No description provided for @revisionRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get revisionRestore;

  /// No description provided for @revisionSame.
  ///
  /// In en, this message translates to:
  /// **'No difference from the current circuit.'**
  String get revisionSame;

  /// No description provided for @revisionAdded.
  ///
  /// In en, this message translates to:
  /// **'Comes back: {parts}'**
  String revisionAdded(String parts);

  /// No description provided for @revisionRemoved.
  ///
  /// In en, this message translates to:
  /// **'Goes away: {parts}'**
  String revisionRemoved(String parts);

  /// No description provided for @revisionMoved.
  ///
  /// In en, this message translates to:
  /// **'Moved on the sheet: {parts}'**
  String revisionMoved(String parts);

  /// No description provided for @revisionValue.
  ///
  /// In en, this message translates to:
  /// **'{part}: {before} → {after}'**
  String revisionValue(String part, String before, String after);

  /// No description provided for @revisionWires.
  ///
  /// In en, this message translates to:
  /// **'{part}: connections changed'**
  String revisionWires(String part);

  /// No description provided for @revisionOther.
  ///
  /// In en, this message translates to:
  /// **'{part}: other settings changed'**
  String revisionOther(String part);

  /// No description provided for @revisionNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes changed'**
  String get revisionNotes;

  /// No description provided for @revisionBoards.
  ///
  /// In en, this message translates to:
  /// **'Boards changed'**
  String get revisionBoards;

  /// No description provided for @revisionAudio.
  ///
  /// In en, this message translates to:
  /// **'Stored WAV changed'**
  String get revisionAudio;

  /// No description provided for @revisionSettings.
  ///
  /// In en, this message translates to:
  /// **'Analysis settings changed'**
  String get revisionSettings;

  /// No description provided for @addDatasheet.
  ///
  /// In en, this message translates to:
  /// **'Add datasheet'**
  String get addDatasheet;

  /// No description provided for @modelFileInclude.
  ///
  /// In en, this message translates to:
  /// **'The file includes another one. Choose it now'**
  String get modelFileInclude;

  /// No description provided for @askPinOrder.
  ///
  /// In en, this message translates to:
  /// **'Pin order of the part (each pin of the model once)'**
  String get askPinOrder;

  /// No description provided for @modelFileNone.
  ///
  /// In en, this message translates to:
  /// **'This file has no model for this kind of part.'**
  String get modelFileNone;

  /// No description provided for @modelFileChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a model'**
  String get modelFileChoose;

  /// No description provided for @modelFileChooseSome.
  ///
  /// In en, this message translates to:
  /// **'Choose a model ({count} of this kind cannot be used)'**
  String modelFileChooseSome(String count);

  /// No description provided for @labOversampling.
  ///
  /// In en, this message translates to:
  /// **'Oversampling'**
  String get labOversampling;

  /// No description provided for @labTipOversampling.
  ///
  /// In en, this message translates to:
  /// **'Points computed for each WAV sample. More points reduce aliasing from distortion and take longer. 4× allows 48,000 samples, 8× allows 24,000.'**
  String get labTipOversampling;

  /// No description provided for @labOutputRate.
  ///
  /// In en, this message translates to:
  /// **'Output sample rate'**
  String get labOutputRate;

  /// No description provided for @labSameRate.
  ///
  /// In en, this message translates to:
  /// **'Same as the WAV'**
  String get labSameRate;

  /// No description provided for @labSourceOhms.
  ///
  /// In en, this message translates to:
  /// **'Source resistance'**
  String get labSourceOhms;

  /// No description provided for @labTipSourceOhms.
  ///
  /// In en, this message translates to:
  /// **'Series resistance between the signal and the circuit. 0 is an ideal source; a guitar pickup is several kΩ plus its inductance, drawn on the schematic.'**
  String get labTipSourceOhms;

  /// No description provided for @labTimeEquation.
  ///
  /// In en, this message translates to:
  /// **'Differential equation'**
  String get labTimeEquation;

  /// No description provided for @consoleTitle.
  ///
  /// In en, this message translates to:
  /// **'Simulation console'**
  String get consoleTitle;

  /// No description provided for @consoleRun.
  ///
  /// In en, this message translates to:
  /// **'Revision {revision} · {mode} · probe {probe}'**
  String consoleRun(String revision, String mode, String probe);

  /// No description provided for @consoleLog.
  ///
  /// In en, this message translates to:
  /// **'ngspice log'**
  String get consoleLog;

  /// No description provided for @consoleNetlist.
  ///
  /// In en, this message translates to:
  /// **'Netlist sent to ngspice'**
  String get consoleNetlist;

  /// No description provided for @consoleFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed run, revision {revision}'**
  String consoleFailed(String revision);

  /// No description provided for @consoleEmpty.
  ///
  /// In en, this message translates to:
  /// **'No simulation has run yet. Run an analysis, then open the console again.'**
  String get consoleEmpty;

  /// No description provided for @consoleTail.
  ///
  /// In en, this message translates to:
  /// **'Last {shown} of {total} lines; Copy takes them all.'**
  String consoleTail(String shown, String total);

  /// No description provided for @levelIdeal.
  ///
  /// In en, this message translates to:
  /// **'Level 1 · ideal or illustrative model'**
  String get levelIdeal;

  /// No description provided for @levelDocumented.
  ///
  /// In en, this message translates to:
  /// **'Level 2 · documented source'**
  String get levelDocumented;

  /// No description provided for @levelDeclared.
  ///
  /// In en, this message translates to:
  /// **'Level 2 · source as you declared it, not checked'**
  String get levelDeclared;

  /// No description provided for @levelNone.
  ///
  /// In en, this message translates to:
  /// **'No model here is level 3: that needs a comparison with measurements of the real part.'**
  String get levelNone;

  /// No description provided for @infoButton.
  ///
  /// In en, this message translates to:
  /// **'Information'**
  String get infoButton;

  /// No description provided for @infoButtonHelp.
  ///
  /// In en, this message translates to:
  /// **'Theory, formulas, types and use of this component'**
  String get infoButtonHelp;

  /// No description provided for @infoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{part} · a short lesson in plain words'**
  String infoSubtitle(String part);

  /// No description provided for @infoTheory.
  ///
  /// In en, this message translates to:
  /// **'Theory'**
  String get infoTheory;

  /// No description provided for @infoFormulas.
  ///
  /// In en, this message translates to:
  /// **'Formulas'**
  String get infoFormulas;

  /// No description provided for @infoTypes.
  ///
  /// In en, this message translates to:
  /// **'Types'**
  String get infoTypes;

  /// No description provided for @infoUse.
  ///
  /// In en, this message translates to:
  /// **'Use'**
  String get infoUse;

  /// No description provided for @infoThisOne.
  ///
  /// In en, this message translates to:
  /// **'The one in your circuit'**
  String get infoThisOne;

  /// No description provided for @infoFamily.
  ///
  /// In en, this message translates to:
  /// **'The family: {name}'**
  String infoFamily(String name);

  /// No description provided for @infoPicture.
  ///
  /// In en, this message translates to:
  /// **'A way to picture it'**
  String get infoPicture;

  /// No description provided for @infoUsedFor.
  ///
  /// In en, this message translates to:
  /// **'What it is used for'**
  String get infoUsedFor;

  /// No description provided for @infoCare.
  ///
  /// In en, this message translates to:
  /// **'What to watch'**
  String get infoCare;

  /// No description provided for @infoGraphNote.
  ///
  /// In en, this message translates to:
  /// **'Drawn from {formula}. It is not a simulation of your circuit.'**
  String infoGraphNote(String formula);

  /// No description provided for @anSpectrum.
  ///
  /// In en, this message translates to:
  /// **'Spectrum'**
  String get anSpectrum;

  /// No description provided for @guideSpectrum.
  ///
  /// In en, this message translates to:
  /// **'Spectrum: the signal with its harmonics, and below them the noise of the parts. With Real conditions on, also the hum of the mains and of the wiring.'**
  String get guideSpectrum;

  /// No description provided for @optSignalPeak.
  ///
  /// In en, this message translates to:
  /// **'Signal amplitude (peak)'**
  String get optSignalPeak;

  /// No description provided for @optSignalFrequency.
  ///
  /// In en, this message translates to:
  /// **'Signal frequency'**
  String get optSignalFrequency;

  /// No description provided for @lineSignal.
  ///
  /// In en, this message translates to:
  /// **'Signal'**
  String get lineSignal;

  /// No description provided for @lineHarmonic.
  ///
  /// In en, this message translates to:
  /// **'Harmonic'**
  String get lineHarmonic;

  /// No description provided for @lineHarmonics.
  ///
  /// In en, this message translates to:
  /// **'Harmonics'**
  String get lineHarmonics;

  /// No description provided for @lineHum.
  ///
  /// In en, this message translates to:
  /// **'Hum'**
  String get lineHum;

  /// No description provided for @noiseWho.
  ///
  /// In en, this message translates to:
  /// **'Who makes the noise'**
  String get noiseWho;

  /// No description provided for @noiseSilent.
  ///
  /// In en, this message translates to:
  /// **'No noise in the model of: {parts}. A real part adds some.'**
  String noiseSilent(String parts);

  /// No description provided for @noiseNoHum.
  ///
  /// In en, this message translates to:
  /// **'Without hum: turn on Real conditions to add it.'**
  String get noiseNoHum;

  /// No description provided for @tutNoiseTitle.
  ///
  /// In en, this message translates to:
  /// **'The signal and what lies below it'**
  String get tutNoiseTitle;

  /// No description provided for @tutNoiseText.
  ///
  /// In en, this message translates to:
  /// **'Press FFT, the “Spectrum” tile. The white line is the signal, the blue ones its harmonics: they are born when the circuit bends the wave. The green curve at the bottom is the noise of the resistors and transistors, which is always there. The pink lines are the hum, at 50 or 60 Hz and its multiples.'**
  String get tutNoiseText;

  /// No description provided for @tutNoiseReadTitle.
  ///
  /// In en, this message translates to:
  /// **'How clean is it?'**
  String get tutNoiseReadTitle;

  /// No description provided for @tutNoiseReadText.
  ///
  /// In en, this message translates to:
  /// **'In Results, “Signal to noise” tells how far the signal stands above the noise: 60 dB means a thousand times. “Signal to noise and hum” also counts the hum: if it is much lower, work on supply and wiring; if the two are close, work on the parts. “Who makes the noise” names them, the loudest first.'**
  String get tutNoiseReadText;

  /// No description provided for @tutNoiseAcTitle.
  ///
  /// In en, this message translates to:
  /// **'The filter and its disturbances'**
  String get tutNoiseAcTitle;

  /// No description provided for @tutNoiseAcText.
  ///
  /// In en, this message translates to:
  /// **'Press AC. The curve is the response of the circuit: hum adds to the signal and does not bend it. In pink, below, is how loud noise and hum are compared with the signal. Where they come close to the curve, you would hear them.'**
  String get tutNoiseAcText;

  /// No description provided for @beginnerSpectrumHint.
  ///
  /// In en, this message translates to:
  /// **'The signal, its harmonics and the noise below them.'**
  String get beginnerSpectrumHint;

  /// No description provided for @scopeOpen.
  ///
  /// In en, this message translates to:
  /// **'Live oscilloscope'**
  String get scopeOpen;

  /// No description provided for @scopeTitle.
  ///
  /// In en, this message translates to:
  /// **'Oscilloscope'**
  String get scopeTitle;

  /// No description provided for @scopeGenerator.
  ///
  /// In en, this message translates to:
  /// **'Generator'**
  String get scopeGenerator;

  /// No description provided for @scopeNote.
  ///
  /// In en, this message translates to:
  /// **'Musical note'**
  String get scopeNote;

  /// No description provided for @scopeTwoTones.
  ///
  /// In en, this message translates to:
  /// **'Two sines'**
  String get scopeTwoTones;

  /// No description provided for @scopeReal.
  ///
  /// In en, this message translates to:
  /// **'Noise and hum'**
  String get scopeReal;

  /// No description provided for @scopeOwnScale.
  ///
  /// In en, this message translates to:
  /// **'Own scale for each trace'**
  String get scopeOwnScale;

  /// No description provided for @scopeLong.
  ///
  /// In en, this message translates to:
  /// **'Show 50 ms'**
  String get scopeLong;

  /// No description provided for @scopeUpdating.
  ///
  /// In en, this message translates to:
  /// **'updating…'**
  String get scopeUpdating;

  /// No description provided for @scopeIn.
  ///
  /// In en, this message translates to:
  /// **'Input'**
  String get scopeIn;

  /// No description provided for @scopeOut.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get scopeOut;

  /// No description provided for @scopeInPeak.
  ///
  /// In en, this message translates to:
  /// **'Input peak to peak'**
  String get scopeInPeak;

  /// No description provided for @scopeOutPeak.
  ///
  /// In en, this message translates to:
  /// **'Output peak to peak'**
  String get scopeOutPeak;

  /// No description provided for @scopeGain.
  ///
  /// In en, this message translates to:
  /// **'Gain'**
  String get scopeGain;

  /// No description provided for @scopeSnr.
  ///
  /// In en, this message translates to:
  /// **'Signal to noise'**
  String get scopeSnr;

  /// No description provided for @scopeSnrHum.
  ///
  /// In en, this message translates to:
  /// **'Signal to noise and hum'**
  String get scopeSnrHum;

  /// No description provided for @scopeSpectrum.
  ///
  /// In en, this message translates to:
  /// **'Spectrum'**
  String get scopeSpectrum;

  /// No description provided for @scopeNoSource.
  ///
  /// In en, this message translates to:
  /// **'Add a voltage source or a microphone: it is the generator.'**
  String get scopeNoSource;

  /// No description provided for @scopeUnsettled.
  ///
  /// In en, this message translates to:
  /// **'The wave has not fully settled: small differences between periods remain.'**
  String get scopeUnsettled;

  /// No description provided for @tutScopeTitle.
  ///
  /// In en, this message translates to:
  /// **'The live oscilloscope'**
  String get tutScopeTitle;

  /// No description provided for @tutScopeText.
  ///
  /// In en, this message translates to:
  /// **'Press “Live oscilloscope”. Blue is the input, green the output at the measured node. Move Frequency and Amplitude, or pick a square, a note or two sines: ngspice solves again at every move and the picture follows. Change the measured node or the value of a part and watch it react.'**
  String get tutScopeText;

  /// No description provided for @infoLimits.
  ///
  /// In en, this message translates to:
  /// **'A short introduction: for a real part the datasheet decides.'**
  String get infoLimits;

  /// No description provided for @sideExplore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get sideExplore;

  /// No description provided for @sideComponent.
  ///
  /// In en, this message translates to:
  /// **'Component'**
  String get sideComponent;

  /// No description provided for @sideSelection.
  ///
  /// In en, this message translates to:
  /// **'Selection'**
  String get sideSelection;

  /// No description provided for @sideWire.
  ///
  /// In en, this message translates to:
  /// **'Wire'**
  String get sideWire;

  /// No description provided for @sideResults.
  ///
  /// In en, this message translates to:
  /// **'Results'**
  String get sideResults;

  /// No description provided for @sideNoResult.
  ///
  /// In en, this message translates to:
  /// **'No result for this revision yet. Run an analysis above.'**
  String get sideNoResult;

  /// No description provided for @sideEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get sideEdit;

  /// No description provided for @sideProperties.
  ///
  /// In en, this message translates to:
  /// **'Properties'**
  String get sideProperties;

  /// No description provided for @sideTerminals.
  ///
  /// In en, this message translates to:
  /// **'Terminals and their nodes'**
  String get sideTerminals;

  /// No description provided for @sideMeasure.
  ///
  /// In en, this message translates to:
  /// **'Measure on the schematic'**
  String get sideMeasure;

  /// No description provided for @sideModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get sideModel;

  /// No description provided for @sideRealPart.
  ///
  /// In en, this message translates to:
  /// **'Real part'**
  String get sideRealPart;

  /// No description provided for @sideHoles.
  ///
  /// In en, this message translates to:
  /// **'Holes on the board'**
  String get sideHoles;

  /// No description provided for @sideQuick.
  ///
  /// In en, this message translates to:
  /// **'Quick change, from a tenth to ten times'**
  String get sideQuick;

  /// No description provided for @sideKnob.
  ///
  /// In en, this message translates to:
  /// **'Position of the knob'**
  String get sideKnob;

  /// No description provided for @sideOpen.
  ///
  /// In en, this message translates to:
  /// **'Show the result of'**
  String get sideOpen;

  /// No description provided for @sideCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy the data'**
  String get sideCopy;

  /// No description provided for @barRevision.
  ///
  /// In en, this message translates to:
  /// **'Revision {rev}'**
  String barRevision(String rev);

  /// No description provided for @barRevisionHelp.
  ///
  /// In en, this message translates to:
  /// **'Every change to the project creates a new revision. Undo goes back to an earlier one.'**
  String get barRevisionHelp;

  /// No description provided for @barTool.
  ///
  /// In en, this message translates to:
  /// **'Tool'**
  String get barTool;

  /// No description provided for @barToolHelp.
  ///
  /// In en, this message translates to:
  /// **'The tool in use and what a click does now'**
  String get barToolHelp;

  /// No description provided for @barStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get barStatus;

  /// No description provided for @barStatusHelp.
  ///
  /// In en, this message translates to:
  /// **'The last operation of the program'**
  String get barStatusHelp;

  /// No description provided for @barEngine.
  ///
  /// In en, this message translates to:
  /// **'Simulator'**
  String get barEngine;

  /// No description provided for @barEngineHelp.
  ///
  /// In en, this message translates to:
  /// **'The program that solves the circuit'**
  String get barEngineHelp;

  /// No description provided for @libraryIncompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Need more values'**
  String get libraryIncompleteTitle;

  /// No description provided for @libraryMissing.
  ///
  /// In en, this message translates to:
  /// **'Missing: {values}'**
  String libraryMissing(String values);

  /// No description provided for @groupDigital.
  ///
  /// In en, this message translates to:
  /// **'Logic and sensors'**
  String get groupDigital;

  /// No description provided for @variantLogic.
  ///
  /// In en, this message translates to:
  /// **'Logic circuit'**
  String get variantLogic;

  /// No description provided for @variantAnalogSwitch.
  ///
  /// In en, this message translates to:
  /// **'Analog switch'**
  String get variantAnalogSwitch;

  /// No description provided for @variantOptocoupler.
  ///
  /// In en, this message translates to:
  /// **'Optocoupler'**
  String get variantOptocoupler;

  /// No description provided for @variantTemperatureSensor.
  ///
  /// In en, this message translates to:
  /// **'Temperature sensor'**
  String get variantTemperatureSensor;

  /// No description provided for @variantCable.
  ///
  /// In en, this message translates to:
  /// **'Cable'**
  String get variantCable;

  /// No description provided for @fieldCableMetres.
  ///
  /// In en, this message translates to:
  /// **'Length (m)'**
  String get fieldCableMetres;

  /// No description provided for @fieldTemperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature (°C)'**
  String get fieldTemperature;

  /// No description provided for @variantAnalogComparator.
  ///
  /// In en, this message translates to:
  /// **'Comparator IC'**
  String get variantAnalogComparator;

  /// No description provided for @variantOta.
  ///
  /// In en, this message translates to:
  /// **'Transconductance amplifier'**
  String get variantOta;

  /// No description provided for @variantVca.
  ///
  /// In en, this message translates to:
  /// **'Voltage-controlled amplifier'**
  String get variantVca;

  /// No description provided for @variantAnalogMultiplier.
  ///
  /// In en, this message translates to:
  /// **'Analog multiplier'**
  String get variantAnalogMultiplier;

  /// No description provided for @variantCompandor.
  ///
  /// In en, this message translates to:
  /// **'Compandor'**
  String get variantCompandor;

  /// No description provided for @variantAudioPowerAmp.
  ///
  /// In en, this message translates to:
  /// **'Audio power amplifier'**
  String get variantAudioPowerAmp;

  /// No description provided for @variantAnalogTimer.
  ///
  /// In en, this message translates to:
  /// **'Timer IC'**
  String get variantAnalogTimer;

  /// No description provided for @variantAnalogOscillator.
  ///
  /// In en, this message translates to:
  /// **'Waveform generator / PLL'**
  String get variantAnalogOscillator;

  /// No description provided for @variantBbd.
  ///
  /// In en, this message translates to:
  /// **'Bucket-brigade delay'**
  String get variantBbd;

  /// No description provided for @variantBbdClock.
  ///
  /// In en, this message translates to:
  /// **'Two-phase clock driver'**
  String get variantBbdClock;

  /// No description provided for @variantDigitalDelay.
  ///
  /// In en, this message translates to:
  /// **'Digital delay IC'**
  String get variantDigitalDelay;

  /// No description provided for @fieldBbdFrequency.
  ///
  /// In en, this message translates to:
  /// **'Clock frequency (Hz)'**
  String get fieldBbdFrequency;

  /// No description provided for @fieldDigitalDelay.
  ///
  /// In en, this message translates to:
  /// **'Delay (ms)'**
  String get fieldDigitalDelay;

  /// No description provided for @imageStale.
  ///
  /// In en, this message translates to:
  /// **'out of date: the circuit changed'**
  String get imageStale;

  /// No description provided for @variantDynamic.
  ///
  /// In en, this message translates to:
  /// **'Dynamic microphone'**
  String get variantDynamic;

  /// No description provided for @toolArea.
  ///
  /// In en, this message translates to:
  /// **'Area'**
  String get toolArea;

  /// No description provided for @areaDraw.
  ///
  /// In en, this message translates to:
  /// **'Draw an area'**
  String get areaDraw;

  /// No description provided for @hintArea.
  ///
  /// In en, this message translates to:
  /// **'Drag on the sheet to draw an area, then give it a name and a colour.'**
  String get hintArea;

  /// No description provided for @areaHelp.
  ///
  /// In en, this message translates to:
  /// **'Drag the border or the title to move an area with what is inside (Option: the frame only). The bottom right corner resizes it. Double click changes name and colour.'**
  String get areaHelp;

  /// No description provided for @saveNameRule.
  ///
  /// In en, this message translates to:
  /// **'Letters, digits, - and _ only, at most 48, without spaces.'**
  String get saveNameRule;

  /// No description provided for @saveNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Project name'**
  String get saveNameLabel;

  /// No description provided for @saveFileIn.
  ///
  /// In en, this message translates to:
  /// **'Project file'**
  String get saveFileIn;

  /// No description provided for @saveChangeFolder.
  ///
  /// In en, this message translates to:
  /// **'Change folder…'**
  String get saveChangeFolder;

  /// No description provided for @saveFailed.
  ///
  /// In en, this message translates to:
  /// **'Saving failed'**
  String get saveFailed;

  /// No description provided for @saveFileOver.
  ///
  /// In en, this message translates to:
  /// **'Replace the file {name}.zip?'**
  String saveFileOver(String name);

  /// No description provided for @saveFileOverText.
  ///
  /// In en, this message translates to:
  /// **'The chosen folder already has a file with this name. This cannot be undone.'**
  String get saveFileOverText;

  /// No description provided for @quitTitle.
  ///
  /// In en, this message translates to:
  /// **'Save the project before closing?'**
  String get quitTitle;

  /// No description provided for @quitTitleNamed.
  ///
  /// In en, this message translates to:
  /// **'Save the changes to {name}?'**
  String quitTitleNamed(String name);

  /// No description provided for @quitTextNew.
  ///
  /// In en, this message translates to:
  /// **'This circuit is not a saved project yet. You can create one with a name and a folder. If you do not save, it stays only as a draft, which is lost when another project is opened or created.'**
  String get quitTextNew;

  /// No description provided for @quitText.
  ///
  /// In en, this message translates to:
  /// **'If you do not save, the changes stay only in the draft, which is lost when another project is opened or created.'**
  String get quitText;

  /// No description provided for @quitCreate.
  ///
  /// In en, this message translates to:
  /// **'Create project…'**
  String get quitCreate;

  /// No description provided for @quitDiscard.
  ///
  /// In en, this message translates to:
  /// **'Don\'t save'**
  String get quitDiscard;

  /// No description provided for @quitUnknown.
  ///
  /// In en, this message translates to:
  /// **'Cannot check whether work is saved'**
  String get quitUnknown;

  /// No description provided for @quitUnknownText.
  ///
  /// In en, this message translates to:
  /// **'The engine does not answer. Closing may lose work that is not saved as a project.'**
  String get quitUnknownText;

  /// No description provided for @quitAnyway.
  ///
  /// In en, this message translates to:
  /// **'Close anyway'**
  String get quitAnyway;

  /// No description provided for @tipOp.
  ///
  /// In en, this message translates to:
  /// **'DC voltages and currents at rest, with no signal.'**
  String get tipOp;

  /// No description provided for @tipAc.
  ///
  /// In en, this message translates to:
  /// **'Gain and phase against frequency, for small signals.'**
  String get tipAc;

  /// No description provided for @tipTran.
  ///
  /// In en, this message translates to:
  /// **'The voltage instant by instant, like an oscilloscope.'**
  String get tipTran;

  /// No description provided for @tipSpectrum.
  ///
  /// In en, this message translates to:
  /// **'The signal, its harmonics and the noise by frequency.'**
  String get tipSpectrum;

  /// No description provided for @tipOpDetails.
  ///
  /// In en, this message translates to:
  /// **'The point at rest with current, power and region of each part.'**
  String get tipOpDetails;

  /// No description provided for @tipCompression.
  ///
  /// In en, this message translates to:
  /// **'Output level against input level: threshold and ratio of a compressor.'**
  String get tipCompression;

  /// No description provided for @tipDc.
  ///
  /// In en, this message translates to:
  /// **'The output while a source is swept in DC.'**
  String get tipDc;

  /// No description provided for @tipNoise.
  ///
  /// In en, this message translates to:
  /// **'The noise of the components at the output, by frequency.'**
  String get tipNoise;

  /// No description provided for @tipParameter.
  ///
  /// In en, this message translates to:
  /// **'How a result changes as the value of one part changes.'**
  String get tipParameter;

  /// No description provided for @tipTemperature.
  ///
  /// In en, this message translates to:
  /// **'How the output changes with temperature.'**
  String get tipTemperature;

  /// No description provided for @tipMonte.
  ///
  /// In en, this message translates to:
  /// **'Monte Carlo: the effect of the tolerances of the parts.'**
  String get tipMonte;

  /// No description provided for @tipImpedance.
  ///
  /// In en, this message translates to:
  /// **'The impedance the source sees, by frequency.'**
  String get tipImpedance;

  /// No description provided for @tipCurrent.
  ///
  /// In en, this message translates to:
  /// **'The current of the source instant by instant.'**
  String get tipCurrent;

  /// No description provided for @tipDelay.
  ///
  /// In en, this message translates to:
  /// **'Group delay: how long each frequency takes to get through.'**
  String get tipDelay;

  /// No description provided for @tipSensitivity.
  ///
  /// In en, this message translates to:
  /// **'Which parts matter most for the result.'**
  String get tipSensitivity;

  /// No description provided for @tipZout.
  ///
  /// In en, this message translates to:
  /// **'The output impedance, by frequency.'**
  String get tipZout;

  /// No description provided for @tipFamily.
  ///
  /// In en, this message translates to:
  /// **'Several curves together, one for each value of a part.'**
  String get tipFamily;

  /// No description provided for @tipCurves.
  ///
  /// In en, this message translates to:
  /// **'The characteristic curves of a diode, transistor or valve.'**
  String get tipCurves;

  /// No description provided for @optMissing.
  ///
  /// In en, this message translates to:
  /// **'Enter a value'**
  String get optMissing;

  /// No description provided for @optAmplitudeNeeded.
  ///
  /// In en, this message translates to:
  /// **'The source is at 0 V: enter the signal amplitude, for example 1'**
  String get optAmplitudeNeeded;

  /// No description provided for @optAmplitudeProposed.
  ///
  /// In en, this message translates to:
  /// **'The source is at 0 V, so a 1 V test signal is proposed. Change it if needed.'**
  String get optAmplitudeProposed;

  /// No description provided for @optHelpRun.
  ///
  /// In en, this message translates to:
  /// **'What you change here is saved with the project.'**
  String get optHelpRun;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'it'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'it':
      return AppLocalizationsIt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
