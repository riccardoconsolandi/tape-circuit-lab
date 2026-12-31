import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:io';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart' show ValueListenable, listEquals;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'design_system/dialog.dart';
import 'design_system/brand.dart';
import 'design_system/hazard_banner.dart';
import 'design_system/live_settings.dart';
import 'design_system/model_catalog.dart';
import 'physical_editor/package_dialog.dart';
import 'physical_editor/package_text.dart';
import 'lab.dart';
import 'design_system/pin_names.dart';
import 'design_system/workflow_guide.dart';
import 'design_system/example_menu.dart';
import 'design_system/example_notes.dart';
import 'design_system/home_page.dart';
import 'design_system/external_access.dart';
import 'design_system/getting_started.dart';
import 'design_system/panel_layout.dart';
import 'design_system/ratings_dialog.dart';
import 'design_system/backend_messages.dart';
import 'design_system/beginner_panel.dart';
import 'design_system/workspace_navigation.dart';
import 'analysis_options.dart';
import 'dynamic_transfer.dart';
import 'design_system/themes.dart';
import 'design_system/tutorial.dart';
import 'design_system/tutorial_steps.dart';
import 'electrical_check.dart';
import 'library_dialog.dart';
import 'library_inspector.dart';
import 'design_system/component_guides.dart';
import 'design_system/component_info.dart';
import 'design_system/side_panel.dart';
import 'design_system/schematic_wires.dart';
import 'design_system/sheet_areas.dart';
import 'design_system/sheet_view.dart';
import 'design_system/si.dart';
import 'design_system/ui_text.dart';
import 'design_system/error_text.dart';
import 'hum_dialog.dart' show showHum;
import 'hum_marks.dart';
import 'hum_text.dart';
import 'netlist_dialog.dart';
import 'project_dialog.dart';
import 'design_system/simulation_console.dart';
import 'revision_dialog.dart';
import 'sheet_dialogs.dart';
import 'interactive_lab/axis_ticks.dart';
import 'interactive_lab/probe_board.dart';
import 'interactive_lab/scope_panel.dart';
import 'interactive_lab/probe_layer.dart';
import 'l10n/app_localizations.dart';
import 'multipin_symbols.dart';
import 'part_types.dart';
import 'physical_editor/editor.dart' show PhysicalEditor;
import 'physical_editor/render.dart' show BoardGeometry, PhysicalPainter;
part 'drawing.dart';
part 'plot_panel.dart';
part 'external_analysis.dart';
part 'project_images.dart';
part 'interactive_lab/controls.dart';

typedef Json = Map<String, dynamic>;

final api = Provider(
  (ref) => Dio(
    BaseOptions(
      baseUrl:
          'http://127.0.0.1:${Platform.environment['TAPE_PORT'] ?? '8765'}/api/',
      headers: {
        'Authorization': 'Bearer ${Platform.environment['TAPE_TOKEN']}',
      },
    ),
  ),
);
void main(List<String> args) {
  final view =
      Platform.environment['TAPE_INITIAL_WORKSPACE'] ??
      args.firstOrNull?.replaceFirst('/', '') ??
      'schematic';
  ErrorWidget.builder = DrawFailure.new;
  runApp(
    ProviderScope(
      child: Lab(nativePrompts: Platform.isMacOS, initialWorkspace: view),
    ),
  );
}

class Lab extends StatefulWidget {
  final bool nativePrompts;
  final String initialWorkspace;
  const Lab({
    super.key,
    this.nativePrompts = false,
    this.initialWorkspace = 'schematic',
  });
  @override
  State<Lab> createState() => _LabState();
}

class _LabState extends State<Lab> {
  String language = 'system';
  int languageChange = 0;
  String theme = 'dark';

  @override
  void initState() {
    super.initState();
    if (widget.nativePrompts) {
      final generation = languageChange;
      native('language-get')
          .then((value) {
            if (mounted &&
                generation == languageChange &&
                ['it', 'en'].contains(value)) {
              setState(() => language = value as String);
            }
          })
          .catchError((_) {});
      native('theme-get')
          .then((value) {
            if (mounted && themes.containsKey(value)) {
              setState(() => theme = value as String);
            }
          })
          .catchError((_) {});
    }
  }

  static const themes = {
    'dark': ThemeMode.dark,
    'light': ThemeMode.light,
    'system': ThemeMode.system,
  };

  void setThemeChoice(String value) {
    if (!themes.containsKey(value)) return;
    setState(() => theme = value);
    if (widget.nativePrompts) {
      native('theme-set', value).catchError((_) => null);
    }
  }

  void setLanguage(String value) {
    if (!['system', 'it', 'en'].contains(value)) return;
    languageChange++;
    setState(() => language = value);
    if (widget.nativePrompts) {
      native('language-set', value).catchError((_) => null);
    }
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: TapeTheme.light,
    darkTheme: TapeTheme.dark,
    themeMode: themes[theme],
    locale: language == 'system' ? null : Locale(language),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: Desk(
      nativePrompts: widget.nativePrompts,
      initialWorkspace: widget.initialWorkspace,
      language: language,
      onLanguageChanged: setLanguage,
      themeChoice: theme,
      onThemeChanged: setThemeChoice,
    ),
  );
}

bool get _editingText {
  final context = FocusManager.instance.primaryFocus?.context;
  return context?.widget is EditableText ||
      context?.findAncestorWidgetOfExactType<EditableText>() != null;
}

class _EditorShortcuts extends StatelessWidget {
  final Map<SingleActivator, VoidCallback> bindings;
  final Widget child;
  const _EditorShortcuts({required this.bindings, required this.child});

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    onKeyEvent: (_, event) {
      if (_editingText) return KeyEventResult.ignored;
      for (final entry in bindings.entries) {
        if (entry.key.accepts(event, HardwareKeyboard.instance)) {
          entry.value();
          return KeyEventResult.handled;
        }
      }
      return KeyEventResult.ignored;
    },
    child: child,
  );
}

class Desk extends ConsumerStatefulWidget {
  final bool nativePrompts;
  final String initialWorkspace;
  final String language;
  final ValueChanged<String>? onLanguageChanged;
  final String themeChoice;
  final ValueChanged<String>? onThemeChanged;
  const Desk({
    super.key,
    this.nativePrompts = false,
    this.initialWorkspace = 'schematic',
    this.language = 'system',
    this.onLanguageChanged,
    this.themeChoice = 'dark',
    this.onThemeChanged,
  });
  @override
  ConsumerState<Desk> createState() => _Desk();
}

class _Desk extends ConsumerState<Desk> {
  Timer? timer;
  WebSocket? socket;
  Timer? socketRetry;
  bool beginner = false;
  int modeChange = 0;
  bool workflowGuide = false;
  String? workflowStep;

  /// Area shown in the navigation when it is more than a plain workspace.
  String? area;
  List<String>? savedProjects;

  void go(String id) {
    switch (id) {
      case 'home':
        setState(() {
          area = 'home';
          savedProjects = null;
        });
        unawaited(loadProjects());
      case 'simulation':
        setState(() {
          applyLayout(layoutPresets['analysis']!);
          area = 'simulation';
        });
      case 'assembly':
        setState(() {
          if (workspace == 'schematic') {
            final layouts = circuit['layouts'] as Map? ?? {};
            workspace = views
                .skip(1)
                .firstWhere(layouts.containsKey, orElse: () => usualBoard);
          }
          area = 'assembly';
        });
      default:
        setState(() {
          // The library was only hidden by the simulation arrangement.
          if (area == 'simulation') libraryVisible = true;
          area = null;
          workspace = id;
        });
    }
  }

  Future<void> loadProjects() async {
    try {
      final names = await send('list');
      if (mounted) setState(() => savedProjects = List<String>.from(names));
    } catch (e) {
      if (mounted) setState(() => savedProjects = const []);
      error(e);
    }
  }

  Future<void> openProject(String name) async {
    leaveHome();
    await run('open', {'name': name});
  }

  /// From Home a newly opened circuit starts on its schematic.
  void leaveHome() {
    if (area == 'home') {
      go('schematic');
    } else {
      setState(() => area = null);
    }
  }

  Future<void> openExample(String name) async {
    leaveHome();
    view.value = Matrix4.identity();
    await run('example', {'name': name});
  }

  /// Replacing a circuit is undoable, but still asks when there is one.
  Future<void> newProject() async {
    if (parts.isNotEmpty) {
      final l = AppLocalizations.of(context);
      final ok = await tapeConfirm(
        context,
        title: l.newConfirm,
        text: l.newConfirmText,
        confirm: l.newAction,
      );
      if (!ok || !mounted) return;
    }
    setState(() {
      area = null;
      workspace = 'schematic';
    });
    await run('replace', {
      'circuit': {'parts': []},
      'detached': true,
    });
    projectName = null;
  }

  void showGuide() => showDialog<void>(
    context: context,
    builder: (_) => const GettingStarted(),
  );

  bool tutorial = false;
  int labOpened = 0, humOpened = 0;
  final screenKey = GlobalKey();

  void startTutorial() {
    setState(() {
      tutorial = true;
      presenting = false;
      plotFull = false;
      area = null;
      workspace = 'schematic';
      tool = 'Select';
      wire = wireFrom = null;
      picked = null;
      openGroups.addAll({'passive', 'sources'});
      inspectorVisible = true;
      libraryVisible = true;
    });
  }

  /// Later chapters work on a filter: load the RC one if there is none.
  void chooseChapter(int chapter) {
    bool has(String kind) => parts.any((p) => '${p['id']}'.startsWith(kind));
    // A plot left open would take half the room of the boards.
    if (chapter > 2) {
      setState(() {
        result = null;
        plotFull = false;
        scopeOpen = false;
      });
    }
    // Hum needs a circuit fed by the mains, which the filter is not.
    if (chapter == 5) {
      if (!mainsFed(parts)) unawaited(openExample('mains_preamp'));
      return;
    }
    if (chapter > 1 && !(has('R') && has('C'))) unawaited(openExample('rc'));
  }

  TutorialFacts get tutorialFacts => TutorialFacts(
    parts: parts,
    rev: rev,
    labOpened: labOpened,
    humOpened: humOpened,
    flags: {
      if (realConditions) 'real',
      if (scopeOpen) 'scope',
      if (result?['part'] == AppLocalizations.of(context).realConditions ||
          result?['noise_report']?['hum_V'] != null)
        'real-result',
    },
    tool: tool,
    selected: selected,
    wire: wire,
    probe: probe,
    workspace: workspace,
    area: area,
    result: result,
    resultMode: result?['mode'] as String?,
    pinned: reference != null,
    boards: {
      for (final k in (circuit['layouts'] as Map? ?? const {}).keys) '$k',
    },
  );

  /// Screen rectangle of a pin, a part or a free spot of the schematic.
  Rect? tutorialPoint(String name) {
    final bits = name.split(':');
    if (bits.length < 2) return null;
    final sheet = canvasKey.currentContext?.findRenderObject() as RenderBox?;
    if (sheet == null || !sheet.attached) return null;
    Offset at;
    var reach = 24.0;
    if (bits[0] == 'spot') {
      at = Offset(double.parse(bits[1]), double.parse(bits[2]));
      reach = 40;
    } else {
      final found = parts
          .where((p) => '${p['id']}'.startsWith(bits[1]))
          .firstOrNull;
      if (found == null) return null;
      if (bits[0] == 'part') {
        at = center(found);
        reach = 46;
      } else {
        if (found[bits[2]] == null) return null;
        at = pin(found, bits[2]);
        reach = 18;
      }
    }
    return Rect.fromPoints(
      sheet.localToGlobal(at - Offset(reach, reach)),
      sheet.localToGlobal(at + Offset(reach, reach)),
    );
  }

  /// The guide only moves around the app: it never blocks or runs anything.
  void chooseWorkflowStep(String step) {
    setState(() {
      workflowStep = step;
      area = null;
      switch (step) {
        case 'design' || 'simulate':
          workspace = 'schematic';
          inspectorVisible = true;
        case 'prototype' || 'build':
          if (workspace == 'schematic') workspace = usualBoard;
      }
    });
    if (step == 'listen') unawaited(openSignalLab());
    if (step == 'validate') unawaited(file('Validate'));
  }

  Timer? layoutSave;
  String? savedLayout;

  /// Nothing is stored until the previous choice has been read and applied.
  bool layoutLoaded = false;

  PanelLayout currentLayout() => PanelLayout(
    workspace: workspace,
    // Hidden by the simulation arrangement, not by the user.
    library: libraryVisible || area == 'simulation',
    inspector: inspectorVisible,
    split: split,
    inspectorWidth: inspectorWidth,
    plotHeight: plotHeight,
    viewerShare: viewerShare,
  );

  void applyLayout(PanelLayout l) {
    area = null;
    workspace = l.workspace;
    libraryVisible = l.library;
    inspectorVisible = l.inspector;
    split = l.split;
    inspectorWidth = l.inspectorWidth;
    plotHeight = l.plotHeight;
    viewerShare = l.viewerShare;
  }

  /// Layout preferences are stored natively, shortly after the last change.
  void scheduleLayoutSave() {
    if (!widget.nativePrompts || !layoutLoaded) return;
    final text = jsonEncode(currentLayout().toJson());
    if (text == savedLayout) return;
    layoutSave?.cancel();
    layoutSave = Timer(const Duration(milliseconds: 500), () {
      savedLayout = text;
      native('layout-set', text).catchError((_) => null);
    });
  }

  void loadLayout() {
    if (!widget.nativePrompts) return;
    native('layout-get')
        .then((value) async {
          if (!mounted || value is! String || value.isEmpty) return;
          final stored = PanelLayout.fromJson(jsonDecode(value));
          if (stored == null) return;
          savedLayout = value;
          await showStoredLayout(stored);
        })
        .catchError((_) {})
        .whenComplete(() {
          if (mounted) setState(() => layoutLoaded = true);
        });
  }

  /// A board editor mounted before the first state would ask the backend
  /// for packages with an unknown revision, so wait until one is known.
  Future<void> showStoredLayout(PanelLayout stored) async {
    for (var i = 0; i < 100 && mounted && rev < 0; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    if (mounted && rev >= 0) setState(() => applyLayout(stored));
  }

  Future<void> chooseLayout(String name) async {
    if (name == 'presentation') {
      if (!presenting) await presentation();
      return;
    }
    if (presenting) await presentation();
    if (!mounted) return;
    setState(() => applyLayout(layoutPresets[name] ?? defaultLayout));
  }

  void loadMode() {
    if (!widget.nativePrompts) return;
    final generation = modeChange;
    native('mode-get')
        .then((value) {
          if (mounted && generation == modeChange) {
            setState(() => beginner = value == 'beginner');
          }
        })
        .catchError((_) {});
  }

  /// Only the controls change: the project, the engine and results stay.
  void setMode(String value) {
    modeChange++;
    setState(() => beginner = value == 'beginner');
    if (widget.nativePrompts) {
      native('mode-set', value).catchError((_) => null);
    }
  }

  Widget modeMenu() {
    final l = AppLocalizations.of(context);
    return PopupMenuButton<String>(
      tooltip: l.uiMode,
      onSelected: setMode,
      itemBuilder: (_) => [
        for (final (value, label) in [
          ('beginner', l.uiBeginner),
          ('expert', l.uiExpert),
        ])
          CheckedPopupMenuItem(
            height: 30,
            value: value,
            checked: (value == 'beginner') == beginner,
            child: Text(label),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Text('${l.uiMode} ▾', style: TapeTokens.of(context).control),
      ),
    );
  }

  Future<void> connect() async {
    try {
      final options = ref.read(api).options;
      final url = Uri.parse(
        options.baseUrl,
      ).replace(scheme: 'ws', path: '/events');
      final ws = await WebSocket.connect(
        url.toString(),
        headers: options.headers,
      );
      if (!mounted) {
        await ws.close();
        return;
      }
      socket = ws;
      await for (final msg in ws) {
        if (!mounted) return;
        final data = jsonDecode(msg);
        if (data['revision'] > rev) await refresh();
        if (data['event'] == 'presentation.updated') unawaited(showAgent());
        if (data['event'] == 'assistant.updated' ||
            data['event'] == 'external_analysis.updated') {
          unawaited(refresh());
        }
      }
    } catch (_) {
      /* HTTP polling remains available. */
    }
    socket = null;
    if (mounted) {
      socketRetry = Timer(
        const Duration(seconds: 3),
        () => unawaited(connect()),
      );
    }
  }

  Json circuit = {'parts': []};
  List get parts => circuit['parts'];
  int rev = -1;
  String status = 'Connecting…', probe = '', tool = 'Select';
  String? selected, wire;

  /// What an assistant asked to show: parts, a net, and the request counter.
  Set<String> lit = const {};
  String? litNet;
  int shownSeq = 0;

  /// The step an assistant says it is on, and whether the result in view is the
  /// one it measured: live analyses then leave it there.
  String? assistantStep;
  bool agentResult = false;
  Json? externalAnalysis;
  String? externalAnalysisId;
  int analysisRefresh = 0;
  double wireWidth = 1.6, textScale = 1;
  Set<String> group = {};
  // Keeps the shortcuts alive after a panel button that later disappears had the focus.
  final keys = FocusNode();
  Offset? boxStart, boxNow;
  // The selected area, and the one in the hand with how far it has gone.
  int? pickedArea;
  (int, bool)? areaHold;
  Offset areaBy = Offset.zero;
  Json? result;

  /// TRAN shows the output with hum and mains imperfections beside the ideal one.
  bool realConditions = false;
  bool busy = false;
  final boardKey = GlobalKey(), plotKey = GlobalKey();
  final view = TransformationController();
  String? job;
  Json? reference, library;
  bool externalOn = false, externalEdit = false, assistantWorking = false;
  String? engine;
  bool checking = false;
  Future<void> checkService() async {
    if (checking || library != null) return;
    checking = true;
    try {
      final health = await send('health');
      final catalog = await send('library');
      if (!mounted) return;
      setState(() {
        engine =
            health['ngspice']?.toString().split(' ').first ??
            'ngspice unavailable';
        library = catalog;
      });
      // The indicator is secondary: its failure must not replace the status.
      unawaited(
        askExternal({'action': 'status'}).then(noteExternal).catchError((_) {}),
      );
    } catch (e) {
      error(e);
    } finally {
      checking = false;
    }
  }

  void noteExternal(Map state) {
    if (!mounted) return;
    setState(() {
      externalOn = state['enabled'] == true;
      if (!externalOn) {
        assistantWorking = false;
        assistantStep = null;
        externalAnalysis = null;
        externalAnalysisId = null;
        analysisRefresh++;
      }
      externalEdit = externalOn && state['mode'] == 'edit';
    });
  }

  Future<Map> askExternal(Map<String, dynamic> data) async =>
      await send('external_access', data) as Map;

  void showExternalAccess() => showDialog<void>(
    context: context,
    builder: (_) =>
        ExternalAccessDialog(send: askExternal, onChanged: noteExternal),
  );

  Future<void> showLibrary() async {
    final data = library;
    if (data == null) return;
    final target = part;
    final model = await showDialog<String>(
      context: context,
      builder: (_) =>
          ModelCatalogDialog(data: data, part: target?['id'] as String?),
    );
    if (model == null || !mounted) return;
    final i = parts.indexOf(target);
    if (i >= 0) edit((l) => l[i]['model'] = model);
  }

  late final probes = ProbeBoard(send: (op, data) => send(op, data))
    ..addListener(rememberProbes);
  Timer? probeSave;
  String savedProbes = '[]';
  bool probesAsked = false, probesRestored = false;

  Future<void> restoreProbes() async {
    probesAsked = true;
    try {
      final reply = await send('probe_layout');
      if (!mounted) return;
      final panels = reply is Map ? reply['panels'] : null;
      if (panels is List) {
        savedProbes = jsonEncode(panels);
        probes.restore(panels);
      }
    } catch (_) {
      // Panels are a convenience: the project works without them.
    }
    probesRestored = true;
  }

  /// Saves the arrangement shortly after it changes; never before it was read.
  void rememberProbes() {
    if (!probesRestored) return;
    final text = jsonEncode(probes.layout());
    if (text == savedProbes) return;
    savedProbes = text;
    probeSave?.cancel();
    probeSave = Timer(const Duration(milliseconds: 300), () {
      send('save_probe_layout', {
        'panels': probes.layout(),
      }).catchError((_) => null);
    });
  }

  bool presenting = false;

  /// The live oscilloscope stands where the results are drawn.
  bool scopeOpen = false;
  Widget scopePanel() => TapeTheme.instrument(
    ScopePanel(
      send: send,
      revision: rev,
      probe: probe,
      parts: parts,
      initial: {
        ...?options['hum_window'],
        ...?options['tran'],
        ...?options['spectrum'],
      },
      real: realConditions,
      hum: options['hum'] == null
          ? null
          : (Json.from(options['hum']!)
              ..remove('signal')
              ..remove('trace')),
      onReal: (on) => setState(() => realConditions = on),
      onSettings: openHum,
      onClose: () => setState(() => scopeOpen = false),
    ),
  );

  void openScope() => setState(() {
    scopeOpen = true;
    plotFull = false;
    // The screen and its generator need more room than a curve.
    plotHeight = math.max(plotHeight, 330);
  });

  /// The results take the whole work area until restored.
  bool plotFull = false;
  bool get plotExpanded => plotFull && result != null && area != 'home';
  final plotPanelKey = GlobalKey();
  Json? transferOptions;
  Json? transferProgress;
  Widget resultsPlot() => result?['mode'] == 'dynamic_transfer'
      ? DynamicTransferResult(result: result!)
      : TapeTheme.instrument(
          PlotPanel(
            key: plotPanelKey,
            data: result!,
            reference: reference,
            repaintKey: plotKey,
          ),
        );
  double progress = 0;
  Timer? playback;
  bool libraryVisible = true, inspectorVisible = true;
  double inspectorWidth = 296, plotHeight = 224;
  double viewerShare = defaultLayout.viewerShare;

  /// The tab Signal Lab starts on.
  final String mode = 'dc';
  int? dragging;

  /// Where the wire being drawn starts, and the drawn wire that is selected.
  Offset? wireFrom;
  WirePiece? picked;

  /// The pointer on the sheet, for what the tool holds. Null when it is away.
  final pointer = ValueNotifier<Offset?>(null);
  Offset? pressedAt;
  bool pressMoved = false;

  /// Open folders of the palette.
  final openGroups = {'passive'};
  Offset? origin, preview;
  final viewKey = GlobalKey();

  /// The last automatic fit and the canvas size it was made for. While the
  /// view still equals [fitted] the user has not moved it.
  Matrix4? fitted;
  Size? fittedSize;
  final canvasKey = GlobalKey();
  final options = <String, Json>{};
  Json copy() => jsonDecode(jsonEncode(circuit));
  Json? get part => parts.where((p) => p['id'] == selected).firstOrNull;
  List<String> get nodes => (<String>{
    for (final p in parts)
      for (final k in pins(p)) p[k],
  }..remove('0')).toList()..sort();
  @override
  void initState() {
    super.initState();
    loadMode();
    loadLayout();
    if (views.contains(widget.initialWorkspace)) {
      workspace = widget.initialWorkspace;
    }
    exportSink = (name, bytes) async {
      try {
        final response = await ref
            .read(api)
            .post(
              'save_file',
              data: {'name': name, 'bytes': base64Encode(bytes)},
            );
        final actualName = (response.data['path'] as String).split('/').last;
        if (mounted) setState(() => status = 'Exported $actualName');
        return actualName;
      } catch (_) {
        return null;
      }
    };
    // A dedicated window closes on its own: the editor keeps the project.
    if (widget.nativePrompts &&
        Platform.environment['TAPE_DETACHED_WINDOW'] != '1') {
      exitQuestion = AppLifecycleListener(onExitRequested: leaving);
    }
    refresh();
    connect();
    timer = Timer.periodic(const Duration(seconds: 3), (_) => refresh());
  }

  @override
  void dispose() {
    probeSave?.cancel();
    layoutSave?.cancel();
    probes.dispose();
    view.dispose();
    pointer.dispose();
    keys.dispose();
    exitQuestion?.dispose();
    socketRetry?.cancel();
    socket?.close();
    timer?.cancel();
    playback?.cancel();
    cancelLive();
    super.dispose();
  }

  Future<dynamic> send(String op, [Json? data]) async =>
      (await ref.read(api).post(op, data: {'revision': rev, ...?data})).data;
  bool explicitProbe = false;

  String defaultProbe(List<String> available) {
    final driven = <String>{};
    final connections = <String, int>{};
    for (final p in parts) {
      if ('VIG'.contains((p['id'] as String)[0])) {
        driven.addAll([p['a'] as String, p['b'] as String]);
      }
      for (final pin in pins(p)) {
        final node = p[pin] as String;
        connections.update(node, (count) => count + 1, ifAbsent: () => 1);
      }
    }
    final outputs = available.where((node) => !driven.contains(node));
    if (outputs.contains('out')) return 'out';
    return outputs.where((node) => connections[node]! > 1).firstOrNull ??
        outputs.firstOrNull ??
        available.firstOrNull ??
        '';
  }

  void accept(Json d) {
    if (d['revision'] <= rev) return;
    final obsoleteManual = job;
    if (obsoleteManual != null) {
      unawaited(
        send('cancel', {'job': obsoleteManual}).catchError((_) => null),
      );
    }
    rev = d['revision'];
    circuit = d['circuit'];
    // A selection made in another circuit must not offer commands here.
    final ids = {for (final p in parts) p['id']};
    if (!ids.contains(selected)) selected = null;
    group = group.where(ids.contains).toSet();
    areaHold = null;
    if ((pickedArea ?? 0) >= areas.length) pickedArea = null;
    if (group.length < 2) group = {};
    probes.update(rev, circuit);
    if (!probesAsked) unawaited(restoreProbes());
    options
      ..clear()
      ..addAll(
        (circuit['analysis_settings'] as Map? ?? {}).map(
          (key, value) =>
              MapEntry(key as String, Map<String, dynamic>.from(value as Map)),
        ),
      );
    result = null;
    playback?.cancel();
    unawaited(native('stop').catchError((_) => null));
    progress = 0;
    wire = null;
    wireFrom = null;
    picked = null;
    dragging = null;
    preview = null;
    final available = nodes;
    if (!available.contains(probe)) explicitProbe = false;
    if (!explicitProbe) probe = defaultProbe(available);
    status = 'Ready';
    scheduleLive();
  }

  /// The last message that came from a failed ngspice run, for the console.
  ({String text, int revision})? failedRun;

  void noteFailedRun(String text) {
    if (text.contains('ngspice')) failedRun = (text: text, revision: rev);
  }

  void error(Object e) {
    if (mounted) {
      setState(() {
        status = errorText(e);
        noteFailedRun(status);
      });
    }
  }

  Future<void> refresh() async {
    final request = ++analysisRefresh;
    try {
      final d = await send('state', {
        'analysis_since': externalAnalysisId ?? '',
      });
      if (mounted && status == engineGone) setState(() => status = 'Ready');
      if (mounted && library == null) unawaited(checkService());
      final working = d['assistant_working'] == true;
      final step = switch (d['assistant_step']) {
        {
          'text': final String text,
          'index': final int i,
          'total': final int n,
        } =>
          '$i/$n · $text',
        {'text': final String text} => text,
        _ => null,
      };
      if (mounted && (working != assistantWorking || step != assistantStep)) {
        setState(() {
          assistantWorking = working;
          assistantStep = step;
        });
      }
      if (mounted && d['revision'] > rev) {
        // A circuit changed by another window or client is brought into view
        // unless the user has moved or zoomed this one.
        final follow = rev < 0 || view.value == (fitted ?? Matrix4.identity());
        setState(() {
          accept(d);
          dragging = null;
          preview = null;
        });
        if (follow && parts.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && !allInSight) fitView();
          });
        }
      }
      if (mounted && request == analysisRefresh && d['revision'] == rev) {
        final id = d['external_analysis_id'] as String?;
        if (id != externalAnalysisId) {
          setState(() {
            externalAnalysisId = id;
            externalAnalysis = d['external_analysis'];
          });
        }
      }
    } catch (e) {
      error(e);
    }
  }

  Future<void> run(String op, [Json? data]) async {
    if (busy) return;
    setState(() {
      busy = true;
      status = 'Working…';
    });
    try {
      dynamic d;
      if (op == 'simulate') {
        final started = await send('start', data);
        if (!mounted) return;
        setState(() => job = started['job']);
        while (mounted) {
          await Future<void>.delayed(const Duration(milliseconds: 120));
          if (!mounted) return;
          final reply = await send('job', {'job': job});
          if (reply['status'] == 'running') {
            final next = reply['progress'] as Json?;
            if (next != null &&
                transferProgress?['completed'] != next['completed']) {
              setState(() => transferProgress = next);
            }
            continue;
          }
          if (reply['status'] != 'done') {
            throw StateError(reply['error'] ?? reply['status']);
          }
          d = reply['result'];
          final latest = await send('state');
          if (!mounted) return;
          if (latest['revision'] != d['revision'] || rev != d['revision']) {
            setState(() {
              accept(latest);
              status = 'Circuit changed • rerun analysis';
            });
            return;
          }
          break;
        }
      } else {
        d = await send(op, data);
      }
      if (!mounted) return;
      setState(() {
        if (op == 'simulate') {
          playback?.cancel();
          progress = 0;
          failedRun = null;
          agentResult = false;
          result = d;
          scopeOpen = false;
          status = 'ngspice  •  ${d['rows'].length} samples';
        } else if (op == 'save') {
          status = 'Saved';
          projectName = data?['name'];
        } else {
          if (op == 'open') projectName = data?['name'];
          if (op == 'example' || op == 'import') projectName = null;
          accept(d);
          if (const {'example', 'open', 'new', 'auto_layout'}.contains(op)) {
            // After the frame, when the canvas has its final size.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) fitView();
            });
          }
        }
      });
      if (op == 'open' || op == 'import') await restoreAnalyses();
    } catch (e) {
      error(e);
    } finally {
      if (mounted) {
        setState(() {
          job = null;
          transferProgress = null;
          busy = false;
        });
      }
    }
  }

  void edit(void Function(List) apply) {
    final d = copy();
    final before = {
      for (final p in d['parts']) p['id']: center(p as Map<String, dynamic>),
    };
    apply(d['parts']);
    carryAreas(d, before);
    final room = makeRoom(d['parts']);
    for (final a in d['annotations'] as List? ?? const []) {
      a['x'] += room.dx.round();
      a['y'] += room.dy.round();
    }
    for (final a in d['areas'] as List? ?? const []) {
      a['x'] += room.dx.round();
      a['y'] += room.dy.round();
    }
    unawaited(applyEdit(d, room));
  }

  /// An area whose parts all move together moves with them.
  void carryAreas(Json d, Map<dynamic, Offset> before) {
    final now = {
      for (final p in d['parts']) p['id']: center(p as Map<String, dynamic>),
    };
    for (final a in d['areas'] as List? ?? const []) {
      final rect = areaRect(a);
      final shifts = {
        for (final MapEntry(:key, :value) in before.entries)
          if (rect.contains(value)) now[key] == null ? null : now[key]! - value,
      };
      final by = shifts.length == 1 ? shifts.single : null;
      if (by == null || by == Offset.zero) continue;
      a['x'] += by.dx.round();
      a['y'] += by.dy.round();
    }
  }

  List get areas => circuit['areas'] as List? ?? const [];

  Future<void> storeAreas(List list) => run('replace', {
    'circuit': {...circuit, 'areas': list},
  });

  Iterable<Offset> get selectedCentres => [
    for (final p in parts)
      if (group.contains(p['id']) || p['id'] == selected)
        center(p as Map<String, dynamic>),
  ];

  /// The rectangle that holds the selected parts together with their names.
  Map<String, dynamic> areaForSelection() {
    var box = areaRect(areaAround(selectedCentres));
    for (final p in parts) {
      if (group.contains(p['id']) || p['id'] == selected) {
        box = box.expandToInclude(partNameRect(p).inflate(8));
      }
    }
    return {
      'x': box.left.floor(),
      'y': box.top.floor(),
      'width': box.width.ceil(),
      'height': box.height.ceil(),
    };
  }

  /// A new area around the selection, or new name and style for area [index].
  Future<void> editArea([int? index, Rect? drawn]) async {
    final list = [for (final a in areas) Json.from(a)];
    if (index == null && drawn == null && selectedCentres.isEmpty) return;
    final revision = rev;
    final written = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => AreaDialog(
        initial: index != null
            ? list[index]
            : {
                ...drawn == null
                    ? areaForSelection()
                    : {
                        'x': math.max(0, snap(drawn.left).toInt()),
                        'y': math.max(0, snap(drawn.top).toInt()),
                        'width': snap(drawn.width).toInt(),
                        'height': snap(drawn.height).toInt(),
                      },
                'color': freshAreaColour(list),
              },
        taken: {
          for (final (i, a) in list.indexed)
            if (i != index) '${a['name']}',
        },
      ),
    );
    if (written == null || !mounted || rev != revision) return;
    index == null ? list.add(written) : list[index] = written;
    await storeAreas(list);
  }

  Widget areaPanel() {
    final l = AppLocalizations.of(context);
    final t = TapeTokens.of(context);
    final some = selectedCentres.isNotEmpty;
    return SideSection(
      title: l.areaSection,
      children: [
        for (final (i, a) in areas.indexed)
          SideGroup(
            caption: '${a['name']}',
            child: SideActions(
              children: [
                SideButton(label: l.areaEdit, onPressed: () => editArea(i)),
                if (some)
                  SideButton(
                    label: l.areaFit,
                    onPressed: () => storeAreas([
                      for (final (j, other) in areas.indexed)
                        j == i
                            ? {...Json.from(other), ...areaForSelection()}
                            : other,
                    ]),
                  ),
                SideButton(
                  label: l.areaDelete,
                  onPressed: () => storeAreas([...areas]..removeAt(i)),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: TapeSpace.md),
          child: SideActions(
            children: [
              SideButton(
                key: const ValueKey('area-draw'),
                label: l.areaDraw,
                icon: Icons.crop_free,
                onPressed: () => pick('Area'),
              ),
              if (some)
                SideButton(
                  key: const ValueKey('area-new'),
                  label: l.areaNew,
                  icon: Icons.crop_square,
                  onPressed: editArea,
                ),
            ],
          ),
        ),
        Text(l.areaHelp, style: t.description),
      ],
    );
  }

  /// The sheet starts at zero. What is drawn above or to the left of it moves
  /// the whole circuit in; the view follows, so nothing seems to move.
  Offset makeRoom(List next) {
    Offset room(String k) {
      num least(List l) => [
        for (final p in l)
          if (p[k] is num) p[k] as num,
      ].fold(double.infinity, math.min);
      final now = least(next);
      final by = now < 40 && now < least(parts)
          ? ((40 - now) / 20).ceil() * 20
          : 0;
      if (by > 0) {
        for (final p in next) {
          p[k] += by;
        }
      }
      return k == 'x' ? Offset(by.toDouble(), 0) : Offset(0, by.toDouble());
    }

    return room('x') + room('y');
  }

  /// Clicks made with a drawing tool while the last one is being stored wait
  /// for it, so that quick clicks are not lost.
  final waiting = <(String, Offset)>[];
  bool storing = false;
  Future<void> applyEdit(Json circuit, Offset room) async {
    if (busy) return;
    final before = rev;
    storing = true;
    await run('replace', {'circuit': circuit});
    storing = false;
    if (!mounted || rev == before) {
      waiting.clear();
      return;
    }
    if (room != Offset.zero) {
      view.value = view.value.clone()
        ..translateByDouble(-room.dx, -room.dy, 0, 1);
      for (final (i, (tool, at)) in waiting.indexed) {
        waiting[i] = (tool, at + room);
      }
    }
    if (waiting.isNotEmpty) {
      final (tool, at) = waiting.removeAt(0);
      act(tool, at);
    }
  }

  Future<String?> ask(String label, String initial) async {
    final revision = rev;
    String? value;
    if (!mounted) return null;
    value = await tapePrompt(
      context,
      title: label,
      initial: initial,
      maxLines: label.contains('.model') ? 6 : 1,
    );
    if (!mounted || revision != rev) {
      error('Circuit changed. Retry.');
      return null;
    }
    return value?.trim();
  }

  /// Name last opened or saved: only a proposal, saving always shows it.
  String? projectName;

  Future<void> project(String op) async {
    final l = AppLocalizations.of(context);
    try {
      if (op == 'open') {
        final names = List<String>.from(await send('list'));
        if (!mounted) return;
        final name = await chooseFrom(
          context,
          l.openChoose,
          names,
          (n) => n,
          empty: l.homeNoProjects,
        );
        if (name != null) await openProject(name);
        return;
      }
      await saveAs();
    } catch (e) {
      error(e);
    }
  }

  /// Ask name and folder, then save. True when the project is saved.
  Future<bool> saveAs([Json? status]) async {
    final l = AppLocalizations.of(context);
    status ??= Json.from(await send('draft_status') as Map);
    if (!mounted) return false;
    final asked = rev;
    final target = await showDialog<ProjectTarget>(
      context: context,
      builder: (_) => SaveProjectDialog(
        initialName: status!['name'] as String? ?? projectName ?? '',
        initialFolder:
            (status['folder'] ?? status['default_folder']) as String?,
        pickFolder: (current) async {
          try {
            return await native('pickFolder', current) as String?;
          } catch (e) {
            error(e);
            return null;
          }
        },
      ),
    );
    if (!mounted || target == null) return false;
    if (rev != asked) {
      error('Circuit changed. Retry.');
      return false;
    }
    final taken = List<String>.from(await send('list')).contains(target.name);
    if (!mounted) return false;
    if (taken &&
        !await tapeConfirm(
          context,
          title: l.saveOver(target.name),
          text: l.saveOverText,
          confirm: l.saveOverConfirm,
        )) {
      return false;
    }
    if (!mounted) return false;
    return store(target.name, target.folder, taken);
  }

  /// Save the draft. A failure is shown in a window: nothing was saved.
  Future<bool> store(String name, String? folder, bool overwrite) async {
    final l = AppLocalizations.of(context);
    try {
      await send('save', {
        'name': name,
        'folder': ?folder,
        if (overwrite) 'overwrite': true,
      });
    } catch (e) {
      if (!mounted) return false;
      final reply = e is DioException ? '${e.response?.data}' : '';
      if (!overwrite && reply.contains('File already exists')) {
        if (!await tapeConfirm(
              context,
              title: l.saveFileOver(name),
              text: l.saveFileOverText,
              confirm: l.saveOverConfirm,
            ) ||
            !mounted) {
          return false;
        }
        return store(name, folder, true);
      }
      error(e);
      await showSaveFailed(context, errorText(e));
      return false;
    }
    if (mounted) {
      setState(() {
        status = 'Saved';
        projectName = name;
      });
    }
    return true;
  }

  AppLifecycleListener? exitQuestion;
  bool leavingAsked = false;

  /// Every way of closing the application passes here.
  Future<ui.AppExitResponse> leaving() async {
    if (leavingAsked) return ui.AppExitResponse.cancel;
    leavingAsked = true;
    try {
      return await mayLeave()
          ? ui.AppExitResponse.exit
          : ui.AppExitResponse.cancel;
    } catch (e) {
      error(e);
      return ui.AppExitResponse.cancel;
    } finally {
      leavingAsked = false;
    }
  }

  Future<bool> mayLeave() async {
    final l = AppLocalizations.of(context);
    Json draft;
    try {
      draft = Json.from(
        await send('draft_status').timeout(const Duration(seconds: 10)) as Map,
      );
    } catch (_) {
      // Without an answer the person decides: the window must still close.
      return mounted &&
          await tapeConfirm(
            context,
            title: l.quitUnknown,
            text: l.quitUnknownText,
            confirm: l.quitAnyway,
          );
    }
    if (!mounted) return false;
    if (draft['changed'] != true) return true;
    final name = draft['name'] as String?;
    final choice = await askBeforeQuit(context, name);
    if (!mounted || choice == null) return false;
    if (choice == QuitChoice.discard) return true;
    return name == null ? saveAs(draft) : store(name, null, true);
  }

  String? previousTap;

  /// When the buttons went down, as the system reports it: a slow frame between
  /// two clicks must not turn a double click into two single ones.
  Duration pressTime = Duration.zero;
  Duration? lastTap;

  /// Probe waiting for its reference node to be clicked.
  int? pickingReference;
  void tap(Offset at) {
    if (pickingReference case final id?) {
      // A click away from any node, or on ground, only ends the choice.
      final node = netAt(at)?.$1;
      if (node != null && node != '0') probes.setReference(id, node);
      setState(() => pickingReference = null);
      return;
    }
    if (busy) {
      if (storing && tool != 'Select') waiting.add((tool, at));
      return;
    }
    act(tool, at);
  }

  /// Takes a tool and forgets what the previous one was doing.
  void pick(String next) {
    setState(() {
      tool = next;
      pickedArea = null;
      wire = null;
      wireFrom = null;
      picked = null;
      turns = 0;
      waiting.clear();
    });
    keys.requestFocus();
  }

  /// Escape and the right button: first the wire being drawn, then the tool,
  /// then the selection.
  void done() {
    if (wire != null && tool == 'Wire') {
      setState(() => wire = wireFrom = null);
      waiting.clear();
    } else if (tool != 'Select') {
      pick('Select');
    } else {
      setState(() {
        wire = null;
        picked = null;
        group = {};
        selected = null;
        lit = const {};
        litNet = null;
        pickedArea = null;
      });
    }
  }

  /// The net under a click with its exact point: a terminal first, then a wire.
  (String, Offset)? netAt(Offset at) {
    for (final p in parts.reversed) {
      for (final k in pins(p)) {
        if ((pin(p, k) - at).distance < 15) return (p[k], pin(p, k));
      }
    }
    final piece = wireAt(parts, at, 10);
    return piece == null ? null : (piece.net, piece.nearest(at).$2);
  }

  /// Wires stay in hand: after a connection the next click starts another one.
  void connectAt(Offset at) {
    final hit = netAt(at);
    if (hit == null) return;
    final (n, point) = hit;
    final start = wire;
    if (start == null) {
      setState(() {
        wire = n;
        wireFrom = point;
      });
      return;
    }
    if (start == n) {
      setState(() => wire = wireFrom = null);
      return;
    }
    // Ground wins, then a name given by the user over an automatic one.
    final automatic = RegExp(r'^n[a-z][0-9]+[a-r]$');
    final target = n == '0'
        ? '0'
        : start != '0' && automatic.hasMatch(start) && !automatic.hasMatch(n)
        ? n
        : start;
    edit((l) {
      for (final q in l) {
        for (final t in pins(q)) {
          if (q[t] == n || q[t] == start) q[t] = target;
        }
      }
    });
  }

  void groundAt(Offset at) {
    final net = netAt(at)?.$1;
    if (net == null || net == '0') return;
    edit((l) {
      for (final q in l) {
        for (final t in pins(q)) {
          if (q[t] == net) q[t] = '0';
        }
      }
    });
  }

  /// Chooses the measured node. The result on screen belongs to the old one.
  void measure(String node) {
    explicitProbe = true;
    if (node == probe) return;
    probe = node;
    result = null;
    if (!busy) status = 'Ready';
    scheduleLive();
  }

  void act(String tool, Offset at) {
    if (placeable(tool)) return place(tool, at);
    if (tool == 'Select' && pickedArea != null) {
      final held = areaAt(areas, at, textScale)?.$1;
      if (held != pickedArea) setState(() => pickedArea = null);
    }
    if (tool == 'Area') return;
    if (tool == 'Wire') return connectAt(at);
    if (tool == 'GND') return groundAt(at);
    if (tool == 'VCC') return supplyAt(at);
    if (tool == 'TP') return testPointAt(at);
    if (tool == 'Text') {
      unawaited(textAt(at));
      return;
    }
    for (final p in parts.reversed) {
      for (final k in pins(p)) {
        if ((pin(p, k) - at).distance < 15) {
          setState(() {
            picked = null;
            wire = wire == p[k] ? null : p[k];
            if (p[k] != '0') measure(p[k]);
          });
          return;
        }
        // The ground symbol is the wire of a grounded terminal.
        if (p[k] == '0' && groundSymbol.shift(pin(p, k)).contains(at)) {
          final q = pin(p, k);
          pickWire(WirePiece('0', [q, q + const Offset(0, 12)]));
          return;
        }
      }
    }
    if (wireAt(parts, at) case final piece?) {
      pickWire(piece);
      return;
    }
    if (!parts.any((p) => onPart(p, at))) {
      if (areaAt(areas, at, textScale) case (final held, _)) {
        final again =
            previousTap == 'area $held' &&
            lastTap != null &&
            (pressTime - lastTap!).inMilliseconds < 350;
        setState(() {
          wire = null;
          picked = null;
          group = {};
          selected = null;
          pickedArea = held;
        });
        previousTap = 'area $held';
        lastTap = again ? null : pressTime;
        if (again) unawaited(editArea(held));
        return;
      }
    }
    for (final p in parts.reversed) {
      if (!onPart(p, at)) continue;
      if (HardwareKeyboard.instance.isShiftPressed) {
        final next = {...group, ?selected};
        if (!next.remove(p['id'])) next.add(p['id']);
        setState(() {
          picked = null;
          group = next;
          selected = next.length == 1 ? next.first : null;
        });
        return;
      }
      if (previousTap == p['id'] &&
          lastTap != null &&
          (pressTime - lastTap!).inMilliseconds < 350) {
        lastTap = null;
        change(p, 'value');
      } else {
        lastTap = pressTime;
        previousTap = p['id'];
        setState(() {
          picked = null;
          selected = p['id'];
          group = {};
        });
      }
      return;
    }
    setState(() {
      selected = null;
      group = {};
      wire = null;
      picked = null;
    });
  }

  void pickWire(WirePiece piece) => setState(() {
    picked = piece;
    selected = null;
    group = {};
    wire = null;
  });

  /// Removes one drawn wire: the terminals on its smaller side get a net of
  /// their own and everything else stays connected.
  /// Terminals of one net called vcc are drawn with the supply symbol.
  void supplyAt(Offset at) {
    final hit = netAt(at);
    if (hit == null || hit.$1 == 'vcc') return;
    final n = hit.$1;
    if (n == '0') {
      error(AppLocalizations.of(context).errSupplyGround);
      return;
    }
    if (probe == n) probe = 'vcc';
    edit((l) {
      for (final q in l) {
        for (final t in pins(q)) {
          if (q[t] == n) q[t] = 'vcc';
        }
      }
    });
  }

  void testPointAt(Offset at) {
    for (final p in parts.reversed) {
      for (final k in pins(p)) {
        if ((pin(p, k) - at).distance >= 15) continue;
        edit((l) {
          final q = l.firstWhere((q) => q['id'] == p['id']);
          final marks = '${q['probes'] ?? ''}';
          q['probes'] = marks.contains(k)
              ? marks.replaceAll(k, '')
              : '$marks$k';
        });
        return;
      }
    }
  }

  List get annotations => circuit['annotations'] as List? ?? const [];

  /// Writes a new annotation, or changes the one under the pointer.
  Future<void> textAt(Offset at) async {
    final list = [for (final a in annotations) Json.from(a)];
    final i = list.lastIndexWhere(
      (a) => annotationRect(a, textScale).inflate(4).contains(at),
    );
    final revision = rev;
    final written = await showDialog<String>(
      context: context,
      builder: (_) =>
          AnnotationDialog(initial: i < 0 ? '' : '${list[i]['text']}'),
    );
    if (written == null || !mounted || rev != revision) return;
    final text = written.trim();
    if (i < 0) {
      if (text.isEmpty) return;
      list.add({'x': snap(at.dx), 'y': snap(at.dy), 'text': text});
    } else if (text.isEmpty) {
      list.removeAt(i);
    } else {
      list[i]['text'] = text;
    }
    await run('replace', {
      'circuit': {...circuit, 'annotations': list},
    });
  }

  Future<void> importNetlist() => showDialog<void>(
    context: context,
    builder: (_) => NetlistDialog(
      post: send,
      onImported: (reply) {
        setState(() {
          accept(reply);
          selected = null;
          group = {};
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) fitView();
        });
      },
    ),
  );

  Future<void> sheetSettings() => showDialog<void>(
    context: context,
    builder: (_) => SheetSettingsDialog(
      initial: (grid: gridStep, wire: wireWidth, text: textScale),
      onChanged: (v) => setState(() {
        gridStep = v.grid;
        wireWidth = v.wire;
        textScale = v.text;
      }),
    ),
  );

  /// Draws what an assistant asked to see. The project does not change.
  Future<void> showAgent() async {
    try {
      final state = (await send('get_presentation'))['presentation'];
      if (!mounted || state['seq'] == shownSeq) return;
      shownSeq = state['seq'];
      final last = '${state['last']}';
      if (last == 'open_view') return go('${state['view']}');
      Json? measured;
      if (last == 'show_plot' && state['job'] != null) {
        final reply = await send('job', {'job': state['job']});
        if (!mounted || state['seq'] != shownSeq) return;
        measured = reply['result'];
        // The drawing moved on while the result was on its way.
        if (measured?['revision'] != rev) return;
      }
      if (last == 'set_presentation_mode' && state['active'] != presenting) {
        await presentation(tell: false);
        if (!mounted) return;
      }
      setState(() {
        if (measured != null) {
          playback?.cancel();
          progress = 0;
          agentResult = true;
          scopeOpen = false;
          result = named(AppLocalizations.of(context), measured);
          status = 'ngspice  •  ${measured['rows'].length} samples';
        }
        lit = Set<String>.from(state['parts']);
        litNet = state['net'];
        if (last.startsWith('highlight_') || last.startsWith('show_')) {
          area = null;
          workspace = 'schematic';
          plotFull = last == 'show_plot' && result != null;
        }
        if (last == 'show_plot' && result == null) {
          status = AppLocalizations.of(context).agentNoPlot;
        }
      });
      // A window already open is left as it is.
      if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
      if (last == 'show_operating_point') await analyze('op');
      if (last == 'show_equations') await openSignalLab(mode: 'symbolic');
    } catch (e) {
      error(e);
    }
  }

  void cutWire() {
    final piece = picked;
    if (piece == null || busy) return;
    final all = netPins(parts);
    final Set<Offset> leaving;
    if (piece.net == '0') {
      leaving = {piece.points.first};
    } else {
      final pieces = wirePieces(schematicWires(parts), all);
      final same = pieces
          .where((q) => listEquals(q.points, piece.points))
          .firstOrNull;
      if (same == null) return;
      leaving = detachedBy(same, pieces, all);
    }
    if (leaving.isEmpty) {
      setState(() => picked = null);
      return;
    }
    String? name;
    edit((l) {
      for (final q in l) {
        for (final t in pins(q)) {
          if (q[t] != piece.net || !leaving.contains(pin(q, t))) continue;
          if (name == null) {
            final base = 'n${'${q['id']}'.toLowerCase()}$t';
            var free = base, i = 1;
            while (all.containsKey(free)) {
              free = '${base}_${i++}';
            }
            name = free;
          }
          q[t] = name;
        }
      }
    });
  }

  /// A new part as it would be placed at [at], turned as the user chose.
  Json newPart(String tool, Offset at, [Json? source]) {
    final variant = variants[tool];
    final kind = variant?.$1 ?? tool;
    int i = 1;
    while (parts.any((p) => p['id'] == '$kind$i') ||
        nodes.any((n) => n.startsWith('n${kind.toLowerCase()}$i'))) {
      i++;
    }
    final id = '$kind$i', net = 'n${id.toLowerCase()}';
    final p = <String, dynamic>{
      'value': components[kind]!.$2,
      if (kind == 'A') 'model': 'dual-opamp',
      if (kind == 'S') ...{'model': 'spst', 'position': 0},
      if (kind == 'W') 'model': 'lm3914',
      if (kind == 'K') 'model': 'ts',
      if (kind == 'F') 'model': 'transformer',
      if (kind == 'Y') ...{'model': 'visaton-frs8', 'watts': 30},
      if (kind == 'G') 'model': 'dynamic',
      if (kind == 'N') 'model': 'voltmeter',
      if (kind == 'H') 'model': 'dual-triode',
      if (kind == 'X') ...{
        'model': '.subckt gain ip im out\nE1 out 0 ip im 100\n.ends gain',
        'provenance': 'Local ideal VCVS teaching model',
      },
      ...?variant?.$2,
      'vertical': turns.isOdd,
      'reversed': turns > 1,
      ...?source,
      'id': id,
      'x': snap(at.dx),
      'y': snap(at.dy),
      for (final k
          in (source != null
              ? pins(source)
              : terminalKeys.take(
                  terminalCount(kind, (variant?.$2 ?? const {})['model']),
                )))
        k: '$net$k',
    };
    if (kind == 'H' && p['model'] == 'pentode') p['d'] = p['e'];
    return p;
  }

  /// Quarter turns of the part in hand, clockwise.
  int turns = 0;

  /// Puts a part on the sheet and keeps the tool, ready for the next one.
  /// A terminal dropped exactly on another one is connected to it.
  void place(String kind, Offset at, [Json? source]) {
    if (busy || rev < 0) return;
    final p = newPart(kind, at, source);
    // A second click on the same spot would hide a part under another.
    if (parts.any((q) => (center(q) - center(p)).distance < 20)) return;
    final there = {
      for (final q in parts)
        for (final k in pins(q)) pin(q, k): q[k],
    };
    for (final k in pins(p)) {
      if (there[pin(p, k)] case final String net) p[k] = net;
    }
    selected = p['id'];
    group = {};
    edit((l) => l.add(p));
  }

  /// The board alone in view, where rotating the hidden symbol would look
  /// like a command that did nothing.
  String? get boardInView =>
      workspace == 'schematic' || split || area == 'home' ? null : workspace;
  bool canRotate(Json p) {
    final board = boardInView;
    return board == null ||
        circuit['layouts']?[board]?['placements']?[p['id']] != null;
  }

  void rotate() {
    final p = part;
    if (p == null || !canRotate(p)) return;
    if (boardInView case final board?) {
      unawaited(
        physicalCommand('rotate_component', {'kind': board, 'id': p['id']}),
      );
      return;
    }
    edit((l) {
      final q = l[parts.indexOf(p)];
      if (q['vertical']) q['reversed'] = q['reversed'] != true;
      q['vertical'] = !q['vertical'];
    });
  }

  /// The rotate key turns what is in hand, else the selection.
  void turn() {
    if (boardInView == null && placeable(tool)) {
      setState(() => turns = (turns + 1) % 4);
    } else if (boardInView == null && group.length > 1) {
      rotateGroup();
    } else {
      rotate();
    }
  }

  /// A quarter turn clockwise about the middle of the group.
  void rotateGroup() {
    if (group.length < 2 || busy) return;
    var box = Rect.zero;
    for (final (i, p) in parts.where((p) => group.contains(p['id'])).indexed) {
      final o = center(p), spot = Rect.fromPoints(o, o);
      box = i == 0 ? spot : box.expandToInclude(spot);
    }
    final mid = Offset(
      snap(box.center.dx).toDouble(),
      snap(box.center.dy).toDouble(),
    );
    edit((l) {
      for (final q in l) {
        if (!group.contains(q['id'])) continue;
        final d = center(q) - mid;
        q['x'] = snap(mid.dx - d.dy);
        q['y'] = snap(mid.dy + d.dx);
        if (q['vertical'] == true) q['reversed'] = q['reversed'] != true;
        q['vertical'] = q['vertical'] != true;
      }
    });
  }

  void remove() {
    if (pickedArea case final held? when held < areas.length) {
      pickedArea = null;
      unawaited(storeAreas([...areas]..removeAt(held)));
      return;
    }
    if (picked != null) {
      cutWire();
      return;
    }
    if (group.length > 1) {
      edit((l) => l.removeWhere((q) => group.contains(q['id'])));
      setState(() => group = {});
      return;
    }
    if (part != null) edit((l) => l.removeAt(parts.indexOf(part)));
  }

  void selectAll() => setState(() {
    tool = 'Select';
    picked = null;
    wire = wireFrom = null;
    group = {for (final p in parts) p['id'] as String};
    selected = null;
  });

  /// Copies the group with new ids. Every non-ground net of a copy is new, so a copy
  /// shares only ground with the original and is wired in by the user.
  void duplicateGroup() {
    if (group.length < 2 || busy) return;
    insertCopies([
      for (final q in parts)
        if (group.contains(q['id'])) Map<String, dynamic>.from(q),
    ]);
  }

  /// Adds copies of [sources] with new ids. One old net maps to one new net, so wires
  /// between the copied parts survive; ground stays ground and no copy shares a net with
  /// the original circuit.
  void insertCopies(
    List<Map<String, dynamic>> sources, {
    num dx = 80,
    num dy = 100,
  }) {
    if (sources.isEmpty || busy) return;
    final copies = <String>{};
    edit((l) {
      final used = {for (final q in l) q['id'] as String};
      final taken = {
        for (final q in l)
          for (final t in pins(q)) q[t] as String,
      };
      final renamed = <String, String>{};
      var counter = 1;
      String net(String old) {
        if (old == '0') return '0';
        return renamed.putIfAbsent(old, () {
          String name;
          do {
            name = 'c${counter++}_$old';
            if (name.length > 31) name = name.substring(0, 31);
          } while (taken.contains(name));
          taken.add(name);
          return name;
        });
      }

      for (final src in sources) {
        final kind = (src['id'] as String)[0];
        var i = 1;
        while (used.contains('$kind$i')) {
          i++;
        }
        final id = '$kind$i';
        used.add(id);
        copies.add(id);
        final q = Map<String, dynamic>.from(src)
          ..['id'] = id
          ..['x'] = ((src['x'] ?? 100) as num) + dx
          ..['y'] = ((src['y'] ?? 100) as num) + dy;
        for (final t in pins(src)) {
          q[t] = net(src[t] as String);
        }
        l.add(q);
      }
    });
    setState(() {
      group = copies.length > 1 ? copies : {};
      selected = copies.length == 1 ? copies.first : null;
    });
  }

  /// Copy puts the selected parts on the system clipboard as JSON, so they can be
  /// pasted into another circuit or another window.
  Future<void> copyParts() async {
    final ids = group.length > 1 ? group : {?selected};
    final chosen = [
      for (final q in parts)
        if (ids.contains(q['id'])) q,
    ];
    if (chosen.isEmpty) return;
    await Clipboard.setData(
      ClipboardData(text: jsonEncode({'tape_parts': chosen})),
    );
    if (mounted) setState(() => status = '${chosen.length} part(s) copied');
  }

  Future<void> pasteParts() async {
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    if (text == null || busy) return;
    try {
      final data = jsonDecode(text);
      final list = data is Map ? data['tape_parts'] : null;
      if (list is! List || list.isEmpty || list.length > 200) return;
      final sources = <Map<String, dynamic>>[
        for (final q in list)
          if (q is Map &&
              q['id'] is String &&
              q['a'] is String &&
              q['b'] is String &&
              RegExp(
                r'^[RCLVIDQJMPUTXASKHFYGNW][1-9][0-9]{0,5}$',
              ).hasMatch(q['id']))
            Map<String, dynamic>.from(q),
      ];
      insertCopies(sources);
    } on FormatException {
      return;
    }
  }

  /// Flips the group about its own centre. A part whose pin axis lies along the flipped
  /// axis is also turned 180 degrees, which swaps its pin ends. Nets are untouched.
  void flipGroup(bool horizontal) {
    if (group.length < 2 || busy) return;
    final members = [
      for (final q in parts)
        if (group.contains(q['id'])) q,
    ];
    final axis = [
      for (final q in members) (q[horizontal ? 'x' : 'y'] as num).toDouble(),
    ];
    final mid = (axis.reduce(math.min) + axis.reduce(math.max)) / 2;
    edit((l) {
      for (final q in l) {
        if (!group.contains(q['id'])) continue;
        final k = horizontal ? 'x' : 'y';
        q[k] = snap(2 * mid - (q[k] as num).toDouble());
        if ((q['vertical'] == true) != horizontal) {
          q['reversed'] = q['reversed'] != true;
        }
      }
    });
  }

  /// The active tool and how to use it, for the status bar.
  String toolHint(AppLocalizations l) => area == 'home' || boardInView != null
      ? toolName(l, 'Select')
      : switch (tool) {
          'Select' when lit.isNotEmpty || litNet != null => l.hintHighlight,
          'Select' => l.hintSelect,
          'Wire' => l.hintWire,
          'GND' => l.hintGround,
          'VCC' => l.hintSupply,
          'TP' => l.hintTestPoint,
          'Text' => l.hintText,
          'Area' => l.hintArea,
          _ => l.hintPlace(toolName(l, tool)),
        };

  Widget wirePanel(WirePiece piece) {
    final l = AppLocalizations.of(context);
    final t = TapeTokens.of(context);
    return SideSection(
      title: l.sideWire,
      children: [
        Text(
          piece.net == '0' ? l.wirePickedGround : l.wirePicked(piece.net),
          style: t.partTitle.copyWith(fontSize: 14, color: t.warning),
        ),
        const SizedBox(height: TapeSpace.xs),
        Text(l.wirePickedHelp, style: t.description),
        const SizedBox(height: TapeSpace.md),
        SideActions(
          children: [
            button('Delete', cutWire, icon: Icons.delete_outline, danger: true),
          ],
        ),
      ],
    );
  }

  Widget groupPanel() {
    final l = AppLocalizations.of(context);
    final t = TapeTokens.of(context);
    return SideSection(
      title: l.sideSelection,
      children: [
        Text(
          l.uiPartsSelected('${group.length}'),
          style: t.partTitle.copyWith(fontSize: 14, color: t.warning),
        ),
        SideGroup(
          caption: l.sideEdit,
          child: SideActions(
            children: [
              button('Duplicate', duplicateGroup, icon: Icons.copy_outlined),
              button('Rotate', rotateGroup, icon: Icons.rotate_right),
              button('Flip H', () => flipGroup(true)),
              button('Flip V', () => flipGroup(false)),
              button(
                'Delete',
                remove,
                icon: Icons.delete_outline,
                danger: true,
              ),
              button('Clear', () => setState(() => group = {})),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> tellPresentation() async {
    try {
      final state = (await send('get_presentation'))['presentation'];
      if (state is! Map || state['active'] == presenting) return;
      await send('set_presentation_mode', {'active': presenting});
    } catch (_) {
      // Only assistants read it: the window is right either way.
    }
  }

  Future<void> presentation({bool tell = true}) async {
    try {
      await native('toggle');
      playback?.cancel();
      if (mounted) setState(() => presenting = !presenting);
      // An assistant that asked for full screen learns that it was left.
      if (tell && mounted) unawaited(tellPresentation());
    } catch (e) {
      error(e);
    }
  }

  Future<void> file(String action) async {
    if (action == 'Clear stored WAV') {
      await run('clear_audio');
      return;
    }
    final revision = rev;
    try {
      if (action == 'Validate') {
        final d = await send('check');
        final List findings = d['findings'];
        if (!mounted) return;
        if (findings.isEmpty) {
          setState(() => status = AppLocalizations.of(context).ercClean);
          return;
        }
        final show = await showDialog<String>(
          context: context,
          builder: (_) => ElectricalCheckDialog(findings: findings),
        );
        if (show != null && mounted && parts.any((p) => p['id'] == show)) {
          if (workspace != 'schematic') go('schematic');
          setState(() {
            selected = show;
            group = {};
          });
        }
      } else if (action == 'Export ZIP') {
        final d = await send('export', {'images': await projectImages()});
        final saved = await native('save', {
          'name': 'project.zip',
          'bytes': base64Decode(d['archive']),
        });
        if (mounted && (saved is String || saved == true)) {
          setState(
            () =>
                status = 'Exported ${saved is String ? saved : 'project.zip'}',
          );
        }
      } else if (action == 'Export ZIP + results') {
        // Circuit, netlists, CSV and SHA-256 manifest from fresh OP and AC runs.
        final d = await send('export', {
          'include': ['op', 'ac'],
          'images': await projectImages(),
        });
        final saved = await native('save', {
          'name': 'project-results.zip',
          'bytes': base64Decode(d['archive']),
        });
        if (mounted && (saved is String || saved == true)) {
          setState(
            () => status =
                'Exported ${saved is String ? saved : 'project-results.zip'}',
          );
        }
      } else if (action == 'Export folder…') {
        final path = await native('folder');
        if (mounted && path is String) {
          setState(() => status = 'Exports go to $path');
        }
      } else if (action == 'Ask where to save') {
        await native('folder', 'clear');
        if (mounted) setState(() => status = 'Exports ask for a location');
      } else if (action == 'Import ZIP') {
        final bytes = await native('open', 'zip');
        if (bytes != null && mounted && rev == revision) {
          await run('import', {'archive': base64Encode(bytes)});
        }
      } else if (action == 'Import JSON') {
        final bytes = await native('open', 'json');
        if (bytes != null && mounted && rev == revision) {
          await run('replace', {
            'circuit': jsonDecode(utf8.decode(bytes)),
            'detached': true,
          });
        }
      } else if (action == 'Recover') {
        final history = await send('history');
        if (!mounted) return;
        final l = AppLocalizations.of(context);
        final target = await chooseFrom<int>(
          context,
          l.recoverChoose,
          [
            for (final n in (history as List).cast<int>())
              if (n != rev) n,
          ].take(50).toList(),
          (n) => l.recoverItem('$n'),
          empty: l.recoverNone,
        );
        if (target == null || !mounted) return;
        // What going back would change, before doing it.
        final changes = await send('compare_revisions', {
          'a': rev,
          'b': target,
        });
        if (!mounted) return;
        if (await confirmRevision(context, target, changes) && mounted) {
          setState(() => area = null);
          await run('recover', {'target': target});
        }
      } else if (action == 'Copy JSON') {
        await Clipboard.setData(ClipboardData(text: jsonEncode(circuit)));
      } else if (action == 'Note / equation') {
        final before = shownNote;
        final text = await ask(AppLocalizations.of(context).askNote, before);
        // Closing the dialog on an untouched translation is not an edit.
        if (text != null && text != before) {
          await run('replace', {
            'circuit': {...circuit, 'notes': text},
          });
        }
      }
    } catch (e) {
      error(e);
    }
  }

  /// The transient with everything the hum window describes, next to the ideal one.
  Future<void> analyzeReal([Json? given]) async {
    if (options['hum'] == null) {
      // It describes the mains and the wiring, which the schematic does not know.
      await openHum();
      if (!mounted || options['hum'] == null) return;
    }
    final l = AppLocalizations.of(context);
    final hum = Json.from(options['hum']!)..remove('signal');
    final tran = given ?? options['tran'] ?? const <String, dynamic>{};
    final source = given?['source'] ?? options['hum_window']?['source'];
    final amplitude =
        tran['amplitude'] ?? options['hum_window']?['amplitude'] ?? 0;
    await run('simulate', {
      'mode': 'real',
      'probe': probe,
      'options': {
        ...hum,
        'trace': {
          if (source is String && amplitude is num && amplitude > 0) ...{
            'source': source,
            'amplitude': amplitude,
          },
          'frequency': tran['frequency'] ?? 1000,
          // Three mains cycles at least, or the hum could not be seen.
          'seconds': ((tran['stop'] as num?) ?? 0).clamp(.06, .2),
        },
      },
    });
    if (result?['part'] != 'real') return;
    setState(() => result = named(l, result!));
  }

  /// The two traces of real conditions carry the words of the window.
  Json named(AppLocalizations l, Json d) => d['part'] != 'real'
      ? d
      : {
          ...d,
          'part': l.realConditions,
          'series': [
            l.realIdeal,
            l.realReal,
            if ((d['series'] as List).length > 2) l.anNoise,
          ],
        };

  /// What real conditions add to the options of an analysis that only takes
  /// the supply from them. Null when the person gave no settings.
  Future<Json?> realOptions() async {
    if (!realConditions) return {};
    if (options['hum'] == null) {
      await openHum();
      if (!mounted || options['hum'] == null) return null;
    }
    return {
      'hum': Json.from(options['hum']!)
        ..remove('signal')
        ..remove('trace'),
    };
  }

  /// The signal of the last place that describes one; another source drops
  /// the size meant for the previous one.
  Json disturbedSignal(String kind) {
    var signal = <String, dynamic>{};
    for (final layer in [
      if (realConditions) options['hum_window'],
      options['tran'],
      options['spectrum'],
      options[kind],
    ].nonNulls) {
      final source = layer['source'];
      if (source is String && source != signal['source']) {
        signal = {...signal, 'source': source}..remove('amplitude');
      }
      for (final k in const ['amplitude', 'frequency']) {
        if (layer[k] case final num v when v > 0) signal[k] = v;
      }
    }
    return {...?options[kind], ...signal};
  }

  /// The source that carries the signal when [chosen] leaves it automatic.
  String? signalSource(Object? chosen) =>
      chosen as String? ??
      parts
              .where((p) => RegExp('^[VIG]').hasMatch('${p['id']}'))
              .fold<Map?>(
                null,
                (a, p) =>
                    a == null ||
                        '${p['id']}'[0] == 'G' && '${a['id']}'[0] != 'G'
                    ? p
                    : a,
              )?['id']
          as String?;

  /// Whether [source] has no level of its own, so an amplitude must be given.
  bool silent(String? source) {
    if (source == null) return false;
    final size = parts.where((p) => p['id'] == source).firstOrNull?['value'];
    return size is! num || size == 0;
  }

  /// Signal, harmonics and noise; with real conditions also the hum, which on
  /// the frequency response is drawn below the curve.
  Future<void> analyzeDisturbed(String kind, [Json? given]) async {
    if (realConditions && options['hum'] == null) {
      await openHum();
      if (!mounted || options['hum'] == null) return;
    }
    final signal = given ?? disturbedSignal(kind);
    // Without a size there is no signal to compare the disturbances with.
    if (kind != 'noise' &&
        signal['amplitude'] == null &&
        silent(signalSource(signal['source']))) {
      return openAnalysis('spectrum');
    }
    await run('simulate', {
      'mode': kind,
      'probe': probe,
      'options': {
        ...signal,
        if (realConditions)
          'hum': Json.from(options['hum']!)
            ..remove('signal')
            ..remove('trace'),
      },
    });
  }

  /// The window of one analysis: its options, and Run for that analysis only.
  Future<void> openAnalysis(String kind) async {
    if (kind == 'dynamic_transfer') return runDynamicTransfer();
    if (busy || probe.isEmpty) return;
    final l = AppLocalizations.of(context);
    final mode = kind == 'op_details' ? 'op' : kind;
    final disturbed =
        kind == 'spectrum' ||
        realConditions && const {'ac', 'noise'}.contains(kind);
    final saved = Json.from(options[mode] ?? const <String, dynamic>{});
    final initial = disturbed ? disturbedSignal(kind) : Json.from(saved);
    // A signal is needed and nothing gives its size: propose one, and say so.
    final proposed =
        kind == 'spectrum' &&
        initial['amplitude'] == null &&
        silent(signalSource(initial['source']));
    if (proposed) initial['amplitude'] = 1;
    final revision = rev;
    var edited = proposed;
    final configured = await showDialog<Json>(
      context: context,
      builder: (_) => AnalysisOptionsDialog(
        title: l.askOptions(analysisName(l, kind)),
        mode: mode,
        initial: initial,
        parts: parts,
        selected: selected,
        runs: true,
        // The window of the analysis closes, and comes back after the settings.
        onRealSettings: realConditions
            ? () => unawaited(openHum().then((_) => openAnalysis(kind)))
            : null,
        onEdited: () => edited = true,
        notes: {if (proposed) 'amplitude': l.optAmplitudeProposed},
        needs: (key, now) =>
            kind == 'spectrum' &&
                key == 'amplitude' &&
                silent(signalSource(now['source']))
            ? l.optAmplitudeNeeded
            : null,
      ),
    );
    if (!mounted || configured == null || rev != revision) return;
    // Only what the person changed is written into the project.
    if (edited && jsonEncode(configured) != jsonEncode(saved)) {
      await run('replace', {
        'circuit': {
          ...circuit,
          'analysis_settings': {...options, mode: configured},
        },
      });
      // A refused change leaves the revision as it was: the error says why.
      if (!mounted || rev == revision) return;
    }
    await analyze(kind, configured);
  }

  Future<void> runDynamicTransfer() async {
    if (busy) return;
    final revision = rev;
    final selection = await showDialog<Json>(
      context: context,
      builder: (_) => DynamicTransferDialog(
        parts: parts.cast<Json>(),
        nodes: ['0', ...nodes.where((node) => node != '0')],
        probe: probe,
        previous: transferOptions,
      ),
    );
    if (!mounted || selection == null || rev != revision) return;
    transferOptions = selection;
    final real = await realOptions();
    if (!mounted || real == null || rev != revision) return;
    await run('simulate', {
      'mode': 'dynamic_transfer',
      'probe': selection['probe'],
      'options': {...selection, ...real}..remove('probe'),
    });
  }

  /// [given] are the options just chosen in the window of the analysis.
  Future<void> analyze(String kind, [Json? given]) async {
    if (kind == 'dynamic_transfer') return runDynamicTransfer();
    if (probe.isEmpty) return;
    if (kind == 'tran' && realConditions) return analyzeReal(given);
    if (kind == 'spectrum' ||
        realConditions && const {'ac', 'noise'}.contains(kind)) {
      return analyzeDisturbed(kind, given);
    }
    final actualKind = kind == 'op_details' ? 'op' : kind;
    if (given == null &&
        const {'family', 'curves'}.contains(kind) &&
        options[kind] == null) {
      // These need a component before they can run.
      await configure(kind);
      if (!mounted || options[kind] == null) return;
    }
    // Transistor regions are written on the schematic, so ask for them too.
    final detailed =
        kind == 'op_details' ||
        kind == 'op' && parts.any((p) => '${p['id']}'.startsWith('Q'));
    final real = await realOptions();
    if (!mounted || real == null) return;
    final params = {
      ...?(given ?? options[actualKind]),
      if (detailed) 'details': true,
      ...real,
    };
    await run('simulate', {
      'mode': actualKind,
      'probe': probe,
      'options': params,
    });
  }

  /// Saves the options of an analysis without running it.
  Future<void> configure(String mode) async {
    try {
      final configured = await showDialog<Json>(
        context: context,
        builder: (_) => AnalysisOptionsDialog(
          title: AppLocalizations.of(
            context,
          ).askOptions(analysisName(AppLocalizations.of(context), mode)),
          mode: mode,
          initial: Json.from(options[mode] ?? const <String, dynamic>{}),
          parts: parts,
          selected: selected,
        ),
      );
      if (configured != null && mounted) {
        await run('replace', {
          'circuit': {
            ...circuit,
            'analysis_settings': {...options, mode: configured},
          },
        });
      }
    } catch (e) {
      error(e);
    }
  }

  /// [flat] leaves the top bar with plain words, like its menus.
  Widget button(
    String s,
    VoidCallback? f, {
    IconData? icon,
    bool strong = false,
    bool danger = false,
    bool flat = false,
  }) {
    final l = AppLocalizations.of(context);
    final action = busy || rev < 0 ? null : f;
    final button = flat
        ? TextButton(onPressed: action, child: Text(uiLabel(l, s)))
        : SideButton(
            label: uiLabel(l, s),
            onPressed: action,
            icon: icon,
            strong: strong,
            danger: danger,
          );
    final guide = uiGuide(l, s);
    return guide == null ? button : Tooltip(message: guide, child: button);
  }

  Future<void> change(Json p, String k) async {
    final l = AppLocalizations.of(context);
    final s = await ask(
      numericFields.contains(k) && !const ['value', 'position'].contains(k)
          ? fieldName(l, k)
          : switch (k) {
              'value' when chipValueName(l, p['model']) != null =>
                chipValueName(l, p['model'])!,
              'value' =>
                countsDevices('${p['id']}') ? l.fieldParallel : l.askValue,
              'position' => l.askPosition,
              'model' => l.askModel,
              'provenance' => l.askProvenance,
              _ => l.askNet,
            },
      '${p[k] ?? ""}',
    );
    if (s == null) return;
    final i = parts.indexOf(p);
    if (i < 0) return;
    edit((l) {
      l[i][k] = numericFields.contains(k) ? double.tryParse(s) ?? s : s;
      if (p['id'].startsWith('H') &&
          p['model'] == 'pentode' &&
          ['d', 'e'].contains(k)) {
        l[i][k == 'd' ? 'e' : 'd'] = s;
      }
    });
  }

  static const modelFiles = [
    'lib', 'mod', 'cir', 'spice', 'sub', 'model', 'spi', 'sp', 'inc', 'txt', //
  ];

  /// Adds the name and hash of a datasheet to the source of an imported model.
  /// The file stays where it is.
  Future<void> addDatasheet(Json p) async {
    final revision = rev;
    try {
      final file = await native('openNamed', ['pdf']);
      if (!mounted || file == null || rev != revision) return;
      await run('transaction', {
        'edits': [
          {
            'op': 'update',
            'id': p['id'],
            'fields': {
              'provenance':
                  '${p['provenance']}; datasheet ${file['name']}, SHA-256 ${file['sha256']}',
            },
          },
        ],
      });
    } catch (e) {
      error(e);
    }
  }

  Future<void> importModel(Json p) async {
    final revision = rev;
    final l = AppLocalizations.of(context);
    try {
      final file = await native('openNamed', modelFiles);
      if (!mounted || file == null || rev != revision) return;
      if ((file['bytes'] as List).length > 1000000) {
        return error(l.errModelSize);
      }
      // Old model files are often Latin-1: a comment must not block the import.
      final request = <String, dynamic>{
        'name': file['name'],
        'text': utf8.decode(file['bytes'], allowMalformed: true),
      };
      final files = <String, String>{};
      var found = await send('read_models', request);
      // Included files are chosen one by one: none is read from its path.
      while (mounted && ((found['missing'] as List?)?.isNotEmpty ?? false)) {
        final wanted = '${(found['missing'] as List).first}';
        if (await ask(l.modelFileInclude, wanted) == null) break;
        final more = await native('openNamed', modelFiles);
        if (more == null || rev != revision) break;
        files[wanted] = utf8.decode(more['bytes'], allowMalformed: true);
        request['files'] = files;
        found = await send('read_models', request);
      }
      if (!mounted || rev != revision) return;
      final kind = '${p['id']}'[0];
      final same = [
        for (final m in found['models'] as List)
          if (m['kind'] == kind) m as Map,
      ];
      final usable = [
        for (final m in same)
          if (m['problem'] == '') m,
      ];
      if (usable.isEmpty) {
        return error(same.isEmpty ? l.modelFileNone : same.first['problem']);
      }
      final chosen = usable.length == 1 && same.length == 1
          ? usable.single
          : await chooseFrom<Map>(
              context,
              same.length == usable.length
                  ? l.modelFileChoose
                  : l.modelFileChooseSome('${same.length - usable.length}'),
              usable,
              (m) => '${m['name']}',
            );
      if (chosen == null || !mounted) return;
      var row = chosen;
      final fields = <String, dynamic>{};
      if (kind == 'X') {
        final name = '${chosen['name']}';
        final order = await ask(
          l.askPinOrder,
          (chosen['pins'] as List).join(' '),
        );
        if (order == null || rev != revision) return;
        // Tried again in this order: a large library is only checked here.
        final checked = await send('read_models', {
          ...request,
          'model': name,
          'pins': {name: order.split(RegExp(r'[\s,]+'))},
        });
        if (!mounted || rev != revision) return;
        row = (checked['models'] as List).cast<Map>().firstWhere(
          (m) => m['kind'] == 'X' && m['name'] == name,
        );
        if (row['problem'] != '') return error(row['problem']);
        final count = (row['pins'] as List).length;
        for (var i = 0; i < 18; i++) {
          final key = 'abcdefghijklmnopqr'[i];
          final net = i < count
              ? p[key] ?? 'n${'${p['id']}'.toLowerCase()}${i + 1}'
              : null;
          if (net != p[key]) fields[key] = net;
        }
      }
      final model = '${row['model']}';
      final source = await ask(l.askModelSource, '${found['provenance']}');
      if (source == null || rev != revision) return;
      if (source.isEmpty) {
        return error(l.errModelSource);
      }
      await run('transaction', {
        'edits': [
          {
            'op': 'update',
            'id': p['id'],
            'fields': {...fields, 'model': model, 'provenance': source},
          },
        ],
      });
    } catch (e) {
      error(e);
    }
  }

  Map? audioEntry(String model) =>
      library?['audio']?['speakers']?[model] ??
      library?['audio']?['microphones']?[model];

  /// Types offered by the inspector. Named devices come from the backend.
  List<String> _types(String kind, [Object? model]) => switch (kind) {
    'S' => switchTypes,
    // Another count of amplifiers is another part, with other pins.
    'A' => switch (amplifiers(model)) {
      1 => const ['single-opamp'],
      4 => const ['quad-opamp'],
      _ => const ['dual-opamp', 'tl072'],
    },
    'K' => connectorTypes,
    'N' => [...meterTypes.keys],
    'W' => [
      for (final family in chipFamilies)
        if (family.contains('$model')) ...family,
    ],
    'D' => [...?(library?['generic']?['D'] as Map?)?.keys.cast<String>()],
    'Y' => [...?(library?['audio']?['speakers'] as Map?)?.keys.cast<String>()],
    'G' => [
      ...?(library?['audio']?['microphones'] as Map?)?.keys.cast<String>(),
    ],
    _ => const [],
  };

  Future<dynamic> libraryPost(String op, Json data) async =>
      (await ref.read(api).post(op, data: data)).data;

  Future<void> chooseLibrary(
    Json part, {
    Map? record,
    bool manage = false,
  }) async {
    final openedRevision = rev;
    LibrarySelection? selection;
    if (manage || (record?['missing_values'] as List?)?.isNotEmpty == true) {
      selection = await showDialog<LibrarySelection>(
        context: context,
        builder: (_) => LibraryDialog(
          part: part,
          post: libraryPost,
          error: (e) => backendText(
            AppLocalizations.of(context).localeName,
            errorText(e),
          ),
          manageOnly: manage,
          initialRecord: record,
        ),
      );
      if (selection == null) return;
    }
    if (!mounted) return;
    await run('use_library_component', {
      'revision': openedRevision,
      'id': part['id'],
      'component': selection?.id ?? record?['id'],
      if (selection != null && selection.values.isNotEmpty)
        'values': selection.values,
    });
  }

  Widget inspector(Json p) {
    final l = AppLocalizations.of(context);
    final t = TapeTokens.of(context);
    final kind = p['id'][0] as String;
    final names = terminalLabels(p);
    final guide = componentGuide(l, kind);
    final label =
        guide?.split('\n').first ??
        components[kind]?.$1.split(' •').first ??
        kind;
    Widget value(String k, String name) => SideValue(
      key: ValueKey('field-$k'),
      label: name,
      value: fieldText(p, k),
      onPressed: busy ? null : () => change(p, k),
    );
    final types = _types(kind, p['model']);
    final properties = [
      if (kind == 'P') 'position',
      if (kind == 'F') ...[
        'turns_ratio',
        'coupling',
        'primary_ohms',
        'secondary_ohms',
      ],
      if (kind == 'H') 'heater_ohms',
      if ('DQJMX'.contains(kind)) ...['provenance', 'model'],
      if ('YG'.contains(kind)) 'model',
    ];
    final live = [
      for (final (i, k) in pins(p).indexed)
        if (p[k] != '0') (names[i], k),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ComponentGuide(
          message: guide ?? label,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('${p['id']}', style: t.partTitle.copyWith(color: t.warning)),
              const SizedBox(width: TapeSpace.sm),
              Expanded(child: Text(label, style: t.panelTitle)),
            ],
          ),
        ),
        // Sources, connectors, meters and switches have no device model to grade.
        if (library != null && !'VIKNS'.contains(kind))
          Text(
            ModelCatalogDialog.level(
              l,
              library!,
              '${p['model'] ?? ''}',
              '${p['provenance'] ?? ''}',
            ),
            key: const ValueKey('model-level'),
            style: t.description,
          ),
        const SizedBox(height: TapeSpace.md),
        // The value of a circuit means something only for a cable or a sensor.
        if (!'KY'.contains(kind) &&
            (kind != 'W' || chipValueName(l, p['model']) != null)) ...[
          value(
            'value',
            chipValueName(l, p['model']) ?? fieldName(l, 'value', '${p['id']}'),
          ),
          const SizedBox(height: TapeSpace.xs),
        ],
        Tooltip(
          message: l.infoButtonHelp,
          child: SideButton(
            key: const ValueKey('component-info'),
            label: l.infoButton,
            icon: Icons.menu_book_outlined,
            strong: true,
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => ComponentInfoDialog(part: Map.of(p)),
            ),
          ),
        ),
        if (properties.isNotEmpty || types.isNotEmpty || kind == 'C')
          SideGroup(
            prominent: true,
            caption: l.sideProperties,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: TapeSpace.sm,
              children: [
                for (final k in properties)
                  value(k, fieldName(l, k, '${p['id']}')),
                if (types.isNotEmpty)
                  menu('Type', types, (model) {
                    run('transaction', {
                      'edits': [
                        {
                          'op': 'update',
                          'id': p['id'],
                          'fields': retype(
                            p,
                            model,
                            nodes,
                            entry: audioEntry(model),
                          ),
                        },
                      ],
                    });
                  }, boxed: true),
                if (kind == 'H')
                  menu('Tube type (virtual)', ['dual-triode', 'pentode'], (
                    model,
                  ) async {
                    // A card of the library already is one of the two types.
                    if (isPentode(p['model']) == (model == 'pentode')) return;
                    final openedRevision = rev;
                    final l = AppLocalizations.of(context);
                    final confirm = await tapeConfirm(
                      context,
                      title: l.changeTubeTerminalMap,
                      text: l.tubeTerminalMapWarning,
                      confirm: l.changeType,
                    );
                    if (!confirm || !mounted) return;
                    final fields = <String, dynamic>{
                      'model': model,
                      'heater_ohms': null,
                      'device': null,
                      'device_name': null,
                      'pinout': null,
                      'footprint': null,
                      'provenance': '',
                    };
                    final count = model == 'pentode' ? 7 : 9;
                    for (final (i, key) in terminalKeys.indexed) {
                      var net = 'n${p['id'].toLowerCase()}new$key';
                      while (nodes.contains(net)) {
                        net = '${net}x';
                      }
                      fields[key] = i < count ? net : null;
                    }
                    if (model == 'pentode') fields['d'] = fields['e'];
                    await run('transaction', {
                      'revision': openedRevision,
                      'edits': [
                        {'op': 'update', 'id': p['id'], 'fields': fields},
                      ],
                    });
                  }, boxed: true),
                if (kind == 'S')
                  button(
                    l.uiSwitch(switchPosition(p).$1),
                    () => run('transaction', {
                      'edits': [
                        {
                          'op': 'update',
                          'id': p['id'],
                          'fields': {'position': switchPosition(p).$2},
                        },
                      ],
                    }),
                  ),
                if (kind == 'C') ...[
                  button(
                    p['polarized'] == true
                        ? l.capacitorPolarized
                        : l.capacitorNonPolar,
                    () => run('transaction', {
                      'edits': [
                        {
                          'op': 'update',
                          'id': p['id'],
                          'fields': {'polarized': p['polarized'] != true},
                        },
                      ],
                    }),
                  ),
                  if (p['polarized'] == true)
                    button(
                      l.capacitorSwap,
                      () => run('transaction', {
                        'edits': [
                          {
                            'op': 'update',
                            'id': p['id'],
                            'fields': {'a': p['b'], 'b': p['a']},
                          },
                        ],
                      }),
                    ),
                ],
                if ('DQJMX'.contains(kind))
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: SideActions(
                      children: [
                        button(
                          'Import model',
                          () => importModel(p),
                          icon: Icons.file_open_outlined,
                        ),
                        if ('${p['model']}'.trimLeft().startsWith('.'))
                          button('Add datasheet', () => addDatasheet(p)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        if ('RCLDQJMFAWTHY'.contains(kind))
          LibraryInspector(
            key: ValueKey(('library-inspector', p['id'])),
            part: p,
            revision: rev,
            disabled: busy,
            post: libraryPost,
            choose: (record) => chooseLibrary(p, record: record),
            error: (e) => backendText(l.localeName, errorText(e)),
            manage: ownFields.containsKey(kind)
                ? () => chooseLibrary(p, manage: true)
                : null,
          ),
        SideGroup(
          caption: l.sideEdit,
          child: SideActions(
            children: [
              KeyedSubtree(
                key: const ValueKey('tut-rotate'),
                child: button(
                  'Rotate',
                  canRotate(p) ? rotate : null,
                  icon: Icons.rotate_right,
                ),
              ),
              button(
                'Duplicate',
                () => place(kind, center(p) + const Offset(80, 100), p),
                icon: Icons.copy_outlined,
              ),
              button(
                'Delete',
                remove,
                icon: Icons.delete_outline,
                danger: true,
              ),
            ],
          ),
        ),
        SideGroup(
          caption: l.sideTerminals,
          child: Column(
            children: [
              for (final (i, k) in pins(p).indexed) value(k, names[i]),
            ],
          ),
        ),
        if (live.isNotEmpty)
          SideGroup(
            caption: l.sideMeasure,
            child: SideActions(
              children: [
                for (final (name, k) in live)
                  KeyedSubtree(
                    key: ValueKey('tut-sonda-$k'),
                    child: button(l.probeAction(name), () {
                      if (probes.add(p['id'] as String, k) == null) {
                        setState(() => status = l.probeFull);
                      }
                    }),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget menu(
    String title,
    List<String> items,
    ValueChanged<String> action, {
    bool boxed = false,
  }) => PopupMenuButton<String>(
    key: ValueKey('tut-menu-$title'),
    enabled: !busy && rev >= 0,
    onSelected: action,
    itemBuilder: (_) => [
      for (final s in items)
        PopupMenuItem(
          height: 30,
          value: s,
          child: Text(
            '${audioEntry(s)?['label'] ?? (chipPins.containsKey(s) ? s.toUpperCase() : uiLabel(AppLocalizations.of(context), s))}',
          ),
        ),
    ],
    child: boxed
        ? Builder(
            builder: (context) {
              final t = TapeTokens.of(context);
              return Container(
                constraints: const BoxConstraints(minHeight: TapeSize.compact),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: t.hover,
                  borderRadius: BorderRadius.circular(TapeRadius.control),
                  border: Border.all(color: t.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        uiLabel(AppLocalizations.of(context), title),
                        style: t.control,
                      ),
                    ),
                    Icon(
                      Icons.expand_more,
                      size: TapeSize.icon,
                      color: t.secondary,
                    ),
                  ],
                ),
              );
            },
          )
        : Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                '${uiLabel(AppLocalizations.of(context), title)} ▾',
                style: TapeTokens.of(context).control,
              ),
            ),
          ),
  );
  Widget languageMenu() {
    final l = AppLocalizations.of(context);
    return PopupMenuButton<String>(
      tooltip: l.language,
      onSelected: widget.onLanguageChanged,
      itemBuilder: (_) => [
        for (final (value, label) in [
          ('system', l.systemDefault),
          ('it', l.italian),
          ('en', l.english),
        ])
          CheckedPopupMenuItem(
            height: 30,
            value: value,
            checked: widget.language == value,
            child: Text(label),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Text('${l.language} ▾', style: TapeTokens.of(context).control),
      ),
    );
  }

  Widget themeMenu() {
    final l = AppLocalizations.of(context);
    return PopupMenuButton<String>(
      tooltip: l.theme,
      onSelected: widget.onThemeChanged,
      itemBuilder: (_) => [
        for (final (value, label) in [
          ('system', l.systemDefault),
          ('light', l.themeLight),
          ('dark', l.themeDark),
        ])
          CheckedPopupMenuItem(
            height: 30,
            value: value,
            checked: widget.themeChoice == value,
            child: Text(label),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Text('${l.theme} ▾', style: TapeTokens.of(context).control),
      ),
    );
  }

  Widget tools() {
    final l = AppLocalizations.of(context);
    final t = TapeTokens.of(context);
    Widget tile(String s) {
      final guide = componentGuide(l, s);
      final key = toolKeys[s];
      final item = Semantics(
        selected: s == tool,
        button: true,
        child: InkWell(
          onTap: () => pick(s),
          child: Container(
            color: s == tool ? t.selected : null,
            constraints: const BoxConstraints(minHeight: 32),
            padding: const EdgeInsets.fromLTRB(
              TapeSpace.md,
              6,
              TapeSpace.sm,
              6,
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 22,
                  child: Text(
                    key ?? '',
                    style: t.control.copyWith(
                      color: t.warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    toolName(l, s),
                    style: t.control.copyWith(
                      color: s == tool ? t.accent : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      final variant = variants[s];
      if (!components.containsKey(s) && variant == null) {
        final tip = uiGuide(l, s);
        return KeyedSubtree(
          key: ValueKey('tut-tile-$s'),
          child: tip == null ? item : Tooltip(message: tip, child: item),
        );
      }
      return ComponentGuide(
        key: ValueKey('tut-tile-$s'),
        message: variant == null
            ? guide ?? components[s]!.$1
            : [
                componentGuide(l, variant.$1),
                if ('DQA'.contains(variant.$1)) l.variantGuide,
              ].join('\n'),
        child: Draggable<String>(
          data: s,
          // A click with a slightly moving hand still takes the tool.
          onDraggableCanceled: (_, _) => pick(s),
          dragAnchorStrategy: pointerDragAnchorStrategy,
          feedback: Material(
            color: TapeTheme.surfaceOf(context),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                variant != null
                    ? variantName(l, s)
                    : guide?.split('\n').first ?? components[s]!.$1,
              ),
            ),
          ),
          child: item,
        ),
      );
    }

    Widget folder(String id, String title, List<String> items) {
      final open = openGroups.contains(id), holds = items.contains(tool);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: open,
            child: InkWell(
              key: ValueKey('palette-$id'),
              onTap: () => setState(
                () => open ? openGroups.remove(id) : openGroups.add(id),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: TapeSpace.sm,
                  vertical: TapeSpace.sm,
                ),
                child: Row(
                  children: [
                    Icon(
                      open ? Icons.expand_more : Icons.chevron_right,
                      size: 18,
                      color: t.secondary,
                    ),
                    const SizedBox(width: TapeSpace.xs),
                    Expanded(
                      child: Text(
                        title,
                        style: t.sectionTitle.copyWith(
                          color: holds ? t.accent : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (open) ...[
            for (final s in items) tile(s),
            const SizedBox(height: TapeSpace.xs),
          ],
          Divider(height: 1, color: t.border),
        ],
      );
    }

    return SizedBox(
      key: const ValueKey('schematic-library'),
      width: 184,
      child: Material(
        color: t.surface,
        child: LayoutBuilder(
          builder: (context, box) {
            final drawing = [
              const SizedBox(height: TapeSpace.xs),
              for (final s in [
                'Select',
                'Wire',
                'GND',
                'VCC',
                'TP',
                'Text',
                'Area',
              ])
                tile(s),
              const SizedBox(height: TapeSpace.xs),
              Divider(height: 1, color: t.border),
            ];
            // In a low window the drawing tools scroll with the parts.
            final low = box.maxHeight < 320;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!low) ...drawing,
                Expanded(
                  // Built in full, so that the tutorial can scroll to any entry.
                  child: SingleChildScrollView(
                    primary: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (low) ...drawing,
                        for (final (id, title, items) in paletteGroups(l))
                          folder(id, title, items),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Keys of the drawing tools: the letter of the reference, as on the sheet.
  static final toolKeys = {
    // W draws wires: the integrated circuits of that kind have no letter.
    for (final k in components.keys)
      if (k != 'W') k: k,
    'Wire': 'W',
    'GND': '0',
  };

  /// Letters take a tool while the schematic is in view. Text fields keep them.
  KeyEventResult onKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent || rev < 0 || area == 'home') {
      return KeyEventResult.ignored;
    }
    if (_editingText) {
      return KeyEventResult.ignored;
    }
    final keyboard = HardwareKeyboard.instance;
    final letter = e.logicalKey.keyLabel.toUpperCase();
    if (keyboard.isMetaPressed && boardInView == null) {
      final step = switch (letter) {
        '+' || '=' || 'NUMPAD ADD' => 1.25,
        '-' || 'NUMPAD SUBTRACT' => 1 / 1.25,
        _ => null,
      };
      final size = viewKey.currentContext?.size;
      if (step != null && size != null) {
        view.value = zoomedSheet(view.value, size.center(Offset.zero), step);
        return KeyEventResult.handled;
      }
      if (letter == '0') {
        fitView();
        return KeyEventResult.handled;
      }
    }
    if (keyboard.isMetaPressed ||
        keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        presenting) {
      return KeyEventResult.ignored;
    }
    if (e.logicalKey == LogicalKeyboardKey.space && node.hasPrimaryFocus) {
      turn();
      return KeyEventResult.handled;
    }
    if (boardInView != null) {
      if (letter != 'R') return KeyEventResult.ignored;
      turn();
      return KeyEventResult.handled;
    }
    final next = toolKeys.entries.where((k) => k.value == letter).firstOrNull;
    if (next == null) return KeyEventResult.ignored;
    pick(next.key);
    return KeyEventResult.handled;
  }

  /// The left button: a part under the pointer moves, with its group; from an
  /// empty spot a rectangle selects. Shift adds to the selection.
  void startDrag(PointerDownEvent e, Offset at) {
    if (e.buttons != kPrimaryButton) return;
    pressedAt = e.position;
    pressTime = e.timeStamp;
    pressMoved = false;
    origin = at;
  }

  void moveDrag(PointerMoveEvent e, Offset at) {
    pointer.value = at;
    if (pressedAt == null || busy) return;
    if (!pressMoved) {
      if ((e.position - pressedAt!).distance < 5) return;
      pressMoved = true;
      if (tool == 'Wire' && wire == null) connectAt(origin!);
      if (tool == 'Select') beginMove();
      if (tool == 'Area') boxStart = boxNow = origin;
    }
    if (areaHold != null) {
      final d = at - origin!;
      setState(
        () => areaBy = Offset(snap(d.dx).toDouble(), snap(d.dy).toDouble()),
      );
      return;
    }
    if (boxStart != null) {
      setState(() => boxNow = at);
      return;
    }
    if (dragging == null) return;
    final d = at - origin!;
    final o = center(parts[dragging!]) + d;
    setState(
      () => preview = Offset(snap(o.dx).toDouble(), snap(o.dy).toDouble()),
    );
  }

  void beginMove() {
    final at = origin!, shift = HardwareKeyboard.instance.isShiftPressed;
    final i = shift ? -1 : parts.lastIndexWhere((p) => onPart(p, at));
    setState(() {
      picked = null;
      if (i < 0) {
        areaHold = shift ? null : areaAt(areas, at, textScale);
        if (areaHold case (final held, _)) {
          pickedArea = held;
          areaBy = Offset.zero;
          group = {};
          selected = null;
        } else {
          boxStart = boxNow = at;
        }
        return;
      }
      pickedArea = null;
      dragging = i;
      selected = parts[i]['id'];
      if (!group.contains(selected)) group = {};
    });
  }

  /// Parts that move together, and by how much.
  (Set<String>, Offset) get moving {
    // An area carries what stands inside it; Option moves the frame alone.
    if (areaHold case (
      final held,
      false,
    ) when !HardwareKeyboard.instance.isAltPressed) {
      final rect = areaRect(areas[held]);
      return (
        {
          for (final p in parts)
            if (rect.contains(center(p))) p['id'] as String,
        },
        _areaStep,
      );
    }
    final i = dragging, at = preview;
    if (i == null || at == null || i >= parts.length) {
      return (const {}, Offset.zero);
    }
    final id = parts[i]['id'] as String;
    final ids = group.length > 1 && group.contains(id) ? group : {id};
    final d = at - center(parts[i]);
    return (ids, Offset(snap(d.dx).toDouble(), snap(d.dy).toDouble()));
  }

  /// How far the held area goes: never off the sheet, never smaller than a part.
  Offset get _areaStep {
    final (held, resize) = areaHold!;
    final rect = areaRect(areas[held]);
    return resize
        ? Offset(
            math.max(areaBy.dx, 60 - rect.width),
            math.max(areaBy.dy, 60 - rect.height),
          )
        : Offset(
            math.max(areaBy.dx, -rect.left),
            math.max(areaBy.dy, -rect.top),
          );
  }

  /// The areas as they look while one of them is in the hand.
  List get shownAreas {
    if (areaHold case (final held, final resize)) {
      final by = _areaStep;
      return [
        for (final (i, a) in areas.indexed)
          i != held
              ? a
              : {
                  ...Json.from(a),
                  if (resize) ...{
                    'width': a['width'] + by.dx.round(),
                    'height': a['height'] + by.dy.round(),
                  } else ...{
                    'x': a['x'] + by.dx.round(),
                    'y': a['y'] + by.dy.round(),
                  },
                },
      ];
    }
    return areas;
  }

  /// Stores the area where it was left, in one step that Undo takes back.
  void _dropArea() {
    final (held, resize) = areaHold!;
    final (ids, _) = moving;
    final by = _areaStep;
    final rect = areaRect(areas[held]);
    final next = shownAreas;
    final alone = HardwareKeyboard.instance.isAltPressed;
    setState(() => areaHold = null);
    if (by == Offset.zero) return;
    final d = copy();
    d['areas'] = [for (final a in next) Json.from(a)];
    if (!resize) {
      for (final q in d['parts']) {
        if (!ids.contains(q['id'])) continue;
        q['x'] = snap((q['x'] as num) + by.dx);
        q['y'] = snap((q['y'] as num) + by.dy);
      }
      if (!alone) {
        for (final a in d['annotations'] as List? ?? const []) {
          if (!rect.contains(annotationRect(a, textScale).center)) continue;
          a['x'] += by.dx.round();
          a['y'] += by.dy.round();
        }
      }
    }
    final room = makeRoom(d['parts']);
    for (final a in [...?d['annotations'] as List?, ...d['areas'] as List]) {
      a['x'] += room.dx.round();
      a['y'] += room.dy.round();
    }
    unawaited(applyEdit(d, room));
  }

  void endDrag([bool commit = true]) {
    if (pressedAt == null) return;
    final clicked = commit && !pressMoved;
    pressedAt = null;
    if (clicked) {
      tap(origin!);
      return;
    }
    if (areaHold != null) {
      commit ? _dropArea() : setState(() => areaHold = null);
      return;
    }
    if (boxStart != null) {
      final box = Rect.fromPoints(boxStart!, boxNow ?? boxStart!);
      final drawn = tool == 'Area';
      setState(() {
        if (commit && !drawn) {
          group = {
            if (HardwareKeyboard.instance.isShiftPressed) ...{
              ...group,
              ?selected,
            },
            for (final p in parts)
              if (box.contains(center(p))) p['id'] as String,
          };
          selected = group.length == 1 ? group.first : null;
        }
        boxStart = null;
        boxNow = null;
      });
      if (drawn && commit && box.width >= 40 && box.height >= 40) {
        pick('Select');
        unawaited(editArea(null, box));
      }
      return;
    }
    final (ids, d) = moving;
    setState(() {
      dragging = null;
      preview = null;
    });
    // A wire can also be drawn by dragging from one terminal to another.
    if (commit && tool == 'Wire' && wire != null) {
      if (pointer.value case final at?) connectAt(at);
      return;
    }
    if (ids.isEmpty || !commit || d == Offset.zero) return;
    edit((l) {
      for (final q in l) {
        if (!ids.contains(q['id'])) continue;
        q['x'] = snap((q['x'] as num) + d.dx);
        q['y'] = snap((q['y'] as num) + d.dy);
      }
    });
  }

  /// Hum marks and the revision they were computed for.
  (int, HumMarks)? humMarks;
  // A dedicated window starts on its board: before the project is read there is
  // no revision to ask with, and the package list would be refused.
  Widget physical(String kind) => rev < 0
      ? const SizedBox.expand()
      : PhysicalEditor(
          hum: switch (humMarks) {
            (final made, final marks) when made == rev && marks.board == kind =>
              marks,
            _ => null,
          },
          onHumClosed: () => setState(() => humMarks = null),
          key: ValueKey('physical-$kind'),
          kind: kind,
          circuit: circuit,
          selected: selected,
          select: (id) => setState(() => selected = id),
          command: (op, args) => physicalCommand(op, args, propagate: true),
          presenting: presenting,
          result: result,
          assembly: area == 'assembly',
          viewerShare: viewerShare,
          onViewerShare: (share) => setState(() => viewerShare = share),
        );
  Widget canvas() {
    if (workspace != 'schematic' && !split) return physical(workspace);
    if (workspace != 'schematic' && split) {
      return Row(
        children: [
          Expanded(child: probedCanvas()),
          Expanded(child: physical(workspace)),
        ],
      );
    }
    return probedCanvas();
  }

  Widget probedCanvas() => TapeTheme.instrument(
    ProbeLayer(
      board: probes,
      view: view,
      picking: pickingReference,
      onPick: (id) => setState(() => pickingReference = id),
      title: (entry) {
        final part = parts.where((p) => p['id'] == entry.component).firstOrNull;
        final at = part == null ? -1 : pins(part).indexOf(entry.terminal);
        return at < 0
            ? entry.title
            : '${entry.component} · ${terminalLabels(part!)[at]}';
      },
      anchor: (component, terminal) {
        final found = parts.where((p) => p['id'] == component).firstOrNull;
        return found == null ? null : pin(found, terminal);
      },
      child: LayoutBuilder(
        builder: (context, box) {
          refitAfterResize(box.biggest);
          return schematicCanvas();
        },
      ),
    ),
  );

  /// Whether every terminal is inside the canvas at the current zoom.
  bool get allInSight {
    final render = viewKey.currentContext?.findRenderObject();
    if (render is! RenderBox || !render.hasSize) return true;
    // The margin keeps names and values next to the outer terminals readable.
    final area = (Offset.zero & render.size).deflate(40);
    return parts.every(
      (p) => pins(p).every(
        (k) => area.contains(MatrixUtils.transformPoint(view.value, pin(p, k))),
      ),
    );
  }

  /// Opening the results panel or resizing the window keeps the whole circuit
  /// in sight, unless the user has moved or zoomed the view.
  void refitAfterResize(Size size) {
    if (fitted == null || fittedSize == size || view.value != fitted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && fitted != null && view.value == fitted) fitView();
    });
  }

  /// The project note as written on the sheet, in the language of the interface.
  String get shownNote => exampleNote(
    AppLocalizations.of(context).localeName,
    circuit['notes'] ?? '',
  );

  /// Scales and centres the view on every part, so a wide circuit fits.
  void fitView() {
    final parts = (circuit['parts'] as List?) ?? const [];
    final box = drawingBounds(parts, shownNote, annotations, textScale, areas);
    if (box == null) {
      fitted = view.value = Matrix4.identity();
      return;
    }
    final size = MediaQuery.sizeOf(context);
    final render = viewKey.currentContext?.findRenderObject();
    final view0 = render is RenderBox && render.hasSize
        ? render.size
        : Size(
            size.width - (presenting ? 40 : 480),
            size.height - (result == null ? 140 : 380),
          );
    final k = math
        .min(view0.width / box.width, view0.height / box.height)
        .clamp(minSheetZoom, 1.5)
        .toDouble();
    fittedSize = view0;
    fitted = view.value = Matrix4.identity()
      ..translateByDouble(
        (view0.width - box.width * k) / 2 - box.left * k,
        (view0.height - box.height * k) / 2 - box.top * k,
        0,
        1,
      )
      ..scaleByDouble(k, k, 1, 1);
  }

  /// The drawing surface grows with the circuit: at least 2000 x 1400, and 400 beyond the
  /// farthest part.
  Size get canvasSize {
    var w = 2000.0, h = 1400.0;
    for (final p in parts) {
      w = math.max(w, ((p['x'] ?? 0) as num).toDouble() + 400);
      h = math.max(h, ((p['y'] ?? 0) as num).toDouble() + 400);
    }
    return Size(w, h);
  }

  String regionName(String region) {
    final l = AppLocalizations.of(context);
    return switch (region) {
      'active' => l.regionActive,
      'saturation' => l.regionSaturation,
      'cutoff' => l.regionCutoff,
      _ => l.regionReverse,
    };
  }

  /// Says what gets slower, so that a pause is not taken for a fault.
  Widget schematicCanvas() {
    final sheet = _sheet();
    if (parts.length <= largeCircuit) return sheet;
    final t = TapeTokens.of(context);
    return Stack(
      children: [
        Positioned.fill(child: sheet),
        Positioned(
          left: TapeSpace.sm,
          bottom: TapeSpace.sm,
          right: 280,
          child: IgnorePointer(
            child: Text(
              Localizations.localeOf(context).languageCode == 'it'
                  ? 'Circuito grande: ${parts.length} componenti. Dopo uno spostamento o un nuovo collegamento i fili si ridisegnano con un breve ritardo; le schede automatiche possono richiedere fino a circa un minuto.'
                  : 'Large circuit: ${parts.length} components. After a move or a new connection the wires redraw after a short delay; automatic boards can take up to about a minute.',
              key: const ValueKey('large-circuit-note'),
              style: t.description,
            ),
          ),
        ),
      ],
    );
  }

  Widget _sheet() {
    final (ids, by) = moving;
    final shown = ids.isEmpty
        ? parts
        : [
            for (final p in parts)
              if (!ids.contains(p['id']))
                p
              else
                <String, dynamic>{
                  ...p,
                  'x': p['x'] + by.dx,
                  'y': p['y'] + by.dy,
                },
          ];
    return DragTarget<String>(
      onAcceptWithDetails: (d) {
        final box = canvasKey.currentContext!.findRenderObject() as RenderBox;
        pick('Select');
        place(d.data, box.globalToLocal(d.offset));
      },
      builder: (_, _, _) => SheetView(
        key: viewKey,
        view: view,
        sheet: canvasSize,
        sheetKey: canvasKey,
        onFit: fitView,
        onSelectAll: selectAll,
        onDone: done,
        tools: !presenting,
        pointer: pointer,
        cursor: switch (tool) {
          'Select' => MouseCursor.defer,
          'Wire' || 'VCC' || 'TP' => SystemMouseCursors.precise,
          'Text' => SystemMouseCursors.text,
          'Area' => SystemMouseCursors.precise,
          _ => SystemMouseCursors.none,
        },
        onDown: (e, at) {
          keys.requestFocus();
          startDrag(e, at);
        },
        onMove: moveDrag,
        onUp: endDrag,
        onCancel: () => endDrag(false),
        child: SizedBox.fromSize(
          key: canvasKey,
          size: canvasSize,
          child: Stack(
            children: [
              RepaintBoundary(
                key: boardKey,
                child: CustomPaint(
                  size: canvasSize,
                  painter:
                      Board(
                          shown,
                          selected,
                          wire ?? litNet ?? (presenting ? probe : null),
                          shownNote,
                          presenting ||
                                  (result?['mode'] == 'op' &&
                                      result?['revision'] == rev)
                              ? result
                              : null,
                          progress,
                        )
                        ..emphasise = presenting
                        ..regionName = regionName
                        ..lit = lit
                        ..wireWidth = wireWidth
                        ..textScale = textScale
                        ..annotations = annotations
                        ..areas = shownAreas
                        ..pickedArea = pickedArea
                        ..group = group
                        ..picked = ids.isEmpty ? picked : null
                        ..dragging = ids.isNotEmpty
                        ..box = boxStart == null
                            ? null
                            : Rect.fromPoints(boxStart!, boxNow ?? boxStart!),
                ),
              ),
              // Guides stay out of the way while something is in hand.
              if (tool == 'Select' && ids.isEmpty && boxStart == null)
                for (final p in shown)
                  if (p['id'] is String &&
                      (p['id'] as String).isNotEmpty &&
                      componentGuide(
                            AppLocalizations.of(context),
                            p['id'][0],
                          ) !=
                          null)
                    Positioned(
                      left: center(p).dx - 24,
                      top: center(p).dy - 24,
                      width: 48,
                      height: 48,
                      child: ComponentGuide(
                        message:
                            '${p['id']}\n${componentGuide(AppLocalizations.of(context), p['id'][0])!}',
                        child: const SizedBox.expand(),
                      ),
                    ),
              if (tool != 'Select')
                Positioned.fill(
                  child: IgnorePointer(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        key: const ValueKey('tool-ghost'),
                        painter: ToolGhost(
                          tool: tool,
                          pointer: pointer,
                          pins: netPins(parts),
                          part: (at) => newPart(tool, at),
                          from: wireFrom,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget side() {
    final l = AppLocalizations.of(context);
    final t = TapeTokens.of(context);
    final showPart = part != null && group.length < 2;
    return Container(
      width: inspectorWidth,
      // A short inspector starts at the top and fills the height.
      alignment: Alignment.topCenter,
      color: t.surface,
      child: SingleChildScrollView(
        primary: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SideSection(
              title: l.analysisHeading,
              first: true,
              children: [
                TapeSelect<String>(
                  key: const ValueKey('tut-probe'),
                  label: l.sideProbe,
                  value: probe.isEmpty ? null : probe,
                  items: [for (final n in nodes) (n, 'V($n)')],
                  onChanged: (n) => setState(() => measure(n!)),
                ),
                const SizedBox(height: TapeSpace.sm),
                Row(
                  children: [
                    Expanded(
                      child: TapeToggle(
                        switchKey: const ValueKey('real-conditions'),
                        label: l.realConditions,
                        tooltip: l.realConditionsHelp,
                        value: realConditions,
                        onChanged: (on) => setState(() => realConditions = on),
                      ),
                    ),
                    RealSettingsButton(
                      key: const ValueKey('real-settings'),
                      onPressed: busy || rev < 0 || probe.isEmpty
                          ? null
                          : openHum,
                    ),
                  ],
                ),
                const SizedBox(height: TapeSpace.sm),
                KeyedSubtree(
                  key: const ValueKey('tut-scope'),
                  child: SideButton(
                    key: const ValueKey('open-scope'),
                    label: l.scopeOpen,
                    icon: Icons.monitor_heart_outlined,
                    strong: true,
                    onPressed: rev < 0 || probe.isEmpty || scopeOpen
                        ? null
                        : openScope,
                  ),
                ),
                if (!beginner) ...[
                  const SizedBox(height: TapeSpace.lg),
                  AnalysisGrid(
                    tiles: [
                      for (final (id, name) in analysisTiles)
                        KeyedSubtree(
                          key: ValueKey('tut-run-$id'),
                          child: Tooltip(
                            message: analysisTip(l, id),
                            child: AnalysisTile(
                              key: ValueKey('analysis-$id'),
                              name: name,
                              onPressed:
                                  busy ||
                                      rev < 0 ||
                                      probe.isEmpty && id != 'dynamic_transfer'
                                  ? null
                                  : () => openAnalysis(id),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                if (job != null) ...[
                  if (transferProgress case {
                    'completed': final int done,
                    'total': final int total,
                  }) ...[
                    // A long run: its progress and Stop must be in sight.
                    const _Reveal(),
                    LinearProgressIndicator(value: done / total),
                    Text('$done / $total'),
                  ],
                  const SizedBox(height: TapeSpace.sm),
                  SideButton(
                    label: l.uiStop,
                    icon: Icons.stop,
                    danger: true,
                    onPressed: () async {
                      try {
                        await send('cancel', {'job': job});
                      } catch (e) {
                        error(e);
                      }
                    },
                  ),
                ],
              ],
            ),
            if (beginner)
              SideSection(
                title: l.sideExplore,
                children: [
                  BeginnerPanel(
                    part: group.length < 2 ? part : null,
                    terminals: showPart
                        ? {
                            for (final (index, key) in pins(part!).indexed)
                              key: terminalLabels(part!)[index],
                          }
                        : const {},
                    parts: parts,
                    canRun: probe.isNotEmpty,
                    onRun: analyze,
                    onOpenLab: openSignalLab,
                  ),
                ],
              ),
            if (picked != null) wirePanel(picked!),
            if (group.length > 1) groupPanel(),
            if (showPart)
              SideSection(
                title: l.sideComponent,
                children: [
                  inspector(part!),
                  KeyedSubtree(
                    key: const ValueKey('tut-slider'),
                    child: controls(part!),
                  ),
                ],
              )
            else if (!beginner && picked == null && group.length < 2)
              SideSection(
                title: l.sideComponent,
                children: [Text(l.inspectorHint, style: t.description)],
              ),
            areaPanel(),
            SideSection(
              title: l.sideResults,
              children: [
                livePanel(),
                if (!beginner && result != null)
                  SideGroup(
                    caption: l.sideCopy,
                    child: SideActions(
                      children: [
                        for (final k in ['netlist', 'rows', 'log'])
                          if (result![k] != null)
                            button(
                              'Copy $k',
                              () => Clipboard.setData(
                                ClipboardData(
                                  text: k == 'rows'
                                      ? result![k]
                                            .map((r) => r.join(','))
                                            .join('\n')
                                      : result![k],
                                ),
                              ),
                            ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String workspace = 'schematic';

  /// Tube circuits are built on turrets; the others on a perfboard.
  String get usualBoard =>
      (circuit['parts'] as List? ?? const []).any(
        (p) => RegExp('^[TH]').hasMatch('${p['id']}'),
      )
      ? 'turretboard'
      : 'perfboard';
  bool split = false;
  static const views = [
    'schematic',
    'breadboard',
    'perfboard',
    'stripboard',
    'turretboard',
  ];
  Timer? debounce;
  String? pendingJob;
  int generation = 0;
  final cache = <String, Json>{}, dashboard = <String, Json>{};
  final failures = <String, String>{};
  final frozen = <String, Json>{};
  String? lastHighlight;
  Future<dynamic> physicalCommand(
    String op,
    Json args, {
    bool propagate = false,
  }) async {
    try {
      final d = await send(op, args);
      if (!mounted) return null;
      if (d['circuit'] != null && d['revision'] > rev) {
        setState(() => accept(d));
      }
      if (op == 'simulate_physical' && d['revision'] == rev) {
        setState(() {
          result = {...d, 'physical': args['kind']};
          status = 'Extracted ${args['kind']} • ${d['rows'].length} samples';
        });
      }
      return d;
    } catch (e) {
      if (propagate) rethrow;
      error(e);
      return null;
    }
  }

  void scheduleLive() => schedule();
  void cancelLive() {
    debounce?.cancel();
    ++generation;
    final old = pendingJob;
    if (old != null) {
      unawaited(
        send('cancel', {'job': old}).catchError((_) {
          return null;
        }),
      );
    }
    pendingJob = null;
  }

  void schedule() {
    cancelLive();
    agentResult = false;
    result = null;
    dashboard.clear();
    failures.clear();
    final token = generation;
    final requestedRevision = rev;
    final requestedProbe = probe;
    final active = List<String>.from(circuit['live'] ?? []);
    if (active.isEmpty || probe.isEmpty) return;
    debounce = Timer(Duration(milliseconds: circuit['debounce'] ?? 300), () async {
      bool current() =>
          mounted &&
          token == generation &&
          requestedRevision == rev &&
          requestedProbe == probe;
      for (final name in [
        'op',
        'ac',
        'dc',
        'impedance',
        'zout',
        'power',
        'energy',
        'headroom',
        'tran',
        'fft',
        'audio',
      ]) {
        if (!active.contains(name) || !current()) continue;
        final params = {
          ...?options[name] ??
              (name == 'headroom' ? {'low': -1, 'high': 1} : null),
          // Live results follow real conditions once the hum window has them.
          if (realConditions && options['hum'] != null)
            'hum': Json.from(options['hum']!)
              ..remove('signal')
              ..remove('trace'),
        };
        // Only electrical inputs, analysis settings and the durable media
        // digest participate. Geometry and revision alone do not change a solve.
        final key = jsonEncode([
          electrical(circuit),
          requestedProbe,
          name,
          params,
          if (name == 'audio') circuit['audio'],
        ]);
        final elapsed = Stopwatch()..start();
        try {
          if (name == 'audio' &&
              circuit['audio'] == null &&
              !params.containsKey('wav')) {
            throw AppLocalizations.of(context).errLabNoWav;
          }
          Json? answer = cache.remove(key);
          final cacheHit = answer != null;
          if (answer != null) cache[key] = answer;
          if (answer == null) {
            setState(() => status = 'Live • $name running');
            final start = await send('start', {
              'revision': requestedRevision,
              'mode': name,
              'probe': requestedProbe,
              'options': params,
            });
            final id = start['job'];
            if (!current()) {
              await send('cancel', {'job': id});
              return;
            }
            pendingJob = id;
            while (current()) {
              await Future<void>.delayed(const Duration(milliseconds: 90));
              if (!current()) return;
              final job = await send('job', {'job': id});
              if (!current()) return;
              if (job['status'] == 'running') continue;
              if (pendingJob == id) pendingJob = null;
              if (job['status'] != 'done') {
                throw StateError(job['error'] ?? job['status']);
              }
              answer = job['result'];
              if (answer?['revision'] != requestedRevision) {
                throw StateError('Unexpected job revision');
              }
              break;
            }
            if (!current() || answer == null) return;
            if (cache.length >= 6) cache.remove(cache.keys.first);
            cache[key] = answer;
          }
          final latest = await send('state');
          if (!current()) return;
          if (latest['revision'] != rev) {
            await refresh();
            return;
          }
          final fresh = answer;
          setState(() {
            final live = {
              ...fresh,
              'computed_revision': fresh['revision'],
              'revision': requestedRevision,
              'cache_hit': cacheHit,
              'elapsed_ms': elapsed.elapsedMilliseconds,
            };
            failures.remove(name);
            dashboard[name] = live;
            if (agentResult) return;
            result = live;
            status =
                'Live • $name • ${result!['rows'].length} samples'
                ' • ${cacheHit ? 'cached' : '${elapsed.elapsedMilliseconds} ms'}';
          });
        } catch (e) {
          if (current()) {
            setState(() {
              failures[name] = e.toString();
              status = 'Live • $name failed';
            });
          }
        }
      }
    });
  }

  Future<void> openHum() async {
    final revision = rev;
    setState(() => humOpened++);
    try {
      final (:settings, :board, :marks) = await showHum(
        context,
        ref.read(api),
        revision: revision,
        probe: probe,
        circuit: circuit,
        guided: tutorial,
      );
      if (!mounted) return;
      if (settings == null && board == null && marks == null) return;
      if (rev != revision && (board != null || marks != null)) {
        error(humText(AppLocalizations.of(context).localeName, 'stale'));
        return;
      }
      if (board != null) {
        await run('apply_layout', {'job': board});
        // A refused board has shown its reason and changed nothing.
        if (!mounted || rev == revision) return;
      }
      if (settings != null) await storeHum(settings, revision, board != null);
      if (!mounted || marks == null) return;
      // Storing the settings makes a new revision of the same board.
      setState(() {
        humMarks = (rev, marks);
        workspace = marks.board;
      });
    } catch (e) {
      error(e);
    }
  }

  /// Keeps the settings of the hum window with the project.
  Future<void> storeHum(Json settings, int revision, bool applied) async {
    try {
      final stored = circuit['analysis_settings'] as Map? ?? const {};
      if (settings.entries.every(
        (e) => jsonEncode(stored[e.key]) == jsonEncode(e.value),
      )) {
        return;
      }
      if (!applied && rev != revision) {
        error(humText(AppLocalizations.of(context).localeName, 'stale'));
        return;
      }
      await run('replace', {
        'circuit': {
          ...circuit,
          'analysis_settings': {...options, ...settings},
        },
      });
    } catch (e) {
      error(e);
    }
  }

  Future<void> openSignalLab({String? mode}) async {
    final revision = rev;
    if (!mounted) return;
    setState(() => labOpened++);
    try {
      Json? saved;
      if (circuit['audio'] != null) {
        final response = await send('get_audio', {'revision': revision});
        saved = Map<String, dynamic>.from(response['options']);
      }
      if (!mounted || revision != rev) return;
      Json? pending, heard;
      final solved = electrical(circuit);
      await showLab(
        context,
        ref.read(api),
        revision,
        probe,
        circuit,
        result,
        boardKey,
        plotKey,
        (parts, notes) => schematicSvg(
          parts,
          exampleNote(AppLocalizations.of(context).localeName, notes),
          annotations,
          wireWidth,
          textScale,
          areas,
        ),
        (d) {
          if (d['mode'] == 'audio') heard = d;
          if (mounted && d['revision'] == rev && revision == rev) {
            setState(() {
              failedRun = null;
              result = d;
              status = 'ngspice  •  ${d['rows'].length} samples';
            });
          }
        },
        drawing: drawingBounds(
          circuit['parts'] as List? ?? const [],
          shownNote,
          annotations,
          textScale,
          areas,
        ),
        audioOptions: saved,
        onAudioOptions: (params) => pending = Map<String, dynamic>.from(params),
        initialMode: mode,
        onError: (text) {
          if (mounted && revision == rev) setState(() => noteFailedRun(text));
        },
      );
      if (!mounted || pending == null) return;
      if (rev != revision) {
        error(AppLocalizations.of(context).errLabStale);
        return;
      }
      if (saved != null &&
          pending!.length == saved.length &&
          pending!.entries.every((e) => saved![e.key] == e.value)) {
        return;
      }
      final upload = {...pending!};
      final wav = upload.remove('wav');
      await run('attach_audio', {'wav': wav, 'options': upload});
      if (mounted &&
          circuit['audio'] != null &&
          circuit['live']?.contains('audio') != true) {
        // Storing the source adds a revision but no electrical change: the
        // result just computed with these settings still holds.
        final last = heard;
        if (last != null &&
            rev == revision + 1 &&
            electrical(circuit) == solved) {
          setState(() {
            result = {...last, 'computed_revision': revision, 'revision': rev};
            status = 'ngspice  •  ${last['rows'].length} samples';
          });
        } else {
          await analyze('audio');
        }
      }
    } catch (e) {
      error(e);
    }
  }

  Future<void> liveSettings() async {
    final chosen = await showDialog<(List<String>, int)>(
      context: context,
      builder: (_) => LiveSettingsDialog(
        enabled: Set<String>.from(circuit['live'] ?? []),
        delay: (circuit['debounce'] ?? 300).toDouble(),
        name: analysisName,
      ),
    );
    if (chosen != null && mounted) {
      await physicalCommand('enable_live_simulation', {
        'modes': chosen.$1,
        'debounce': chosen.$2,
      });
    }
  }

  /// Revision, tool in use, last operation and simulator, each with its name.
  Widget statusItems(double width) {
    final l = AppLocalizations.of(context);
    final t = TapeTokens.of(context);
    final hint = wire == null ? toolHint(l) : l.statusNet(wire!);
    Widget line() => Container(
      width: 1,
      height: 16,
      margin: const EdgeInsets.symmetric(horizontal: TapeSpace.md),
      color: t.border,
    );
    return Row(
      children: [
        StatusItem(
          icon: Icons.history,
          value: l.barRevision('$rev'),
          tooltip: l.barRevisionHelp,
        ),
        // The hint gives way first: the status must stay readable.
        if (width > 1100 && !presenting) ...[
          line(),
          Flexible(
            flex: 3,
            child: StatusItem(
              label: l.barTool,
              value: hint,
              tooltip: '${l.barToolHelp}\n$hint',
            ),
          ),
        ],
        line(),
        Flexible(
          flex: 2,
          child: StatusItem(
            label: width > 700 ? l.barStatus : null,
            icon: busy ? Icons.hourglass_top : Icons.circle,
            iconColor: busy ? t.warning : t.accent,
            value: uiStatus(l, status),
            tooltip: '${l.barStatusHelp}\n${uiStatus(l, status)}',
          ),
        ),
        if (engine != null && width > 940) ...[
          line(),
          StatusItem(
            label: l.barEngine,
            value: engine!,
            color: engine!.contains('unavailable') ? t.warning : null,
            tooltip: l.barEngineHelp,
          ),
        ],
      ],
    );
  }

  Widget livePanel() {
    final d = result;
    final base =
        frozen[d?['mode']] ??
        (reference?['mode'] == d?['mode'] ? reference : null);
    final original = metricsOf(base);
    final l = AppLocalizations.of(context);
    final t = TapeTokens.of(context);
    String fmt(num x) => x.toStringAsPrecision(5);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (dashboard.isEmpty && d == null && failures.isEmpty)
          Text(l.sideNoResult, style: t.description),
        if (dashboard.isNotEmpty) ...[
          Text(l.sideOpen, style: t.caption),
          const SizedBox(height: TapeSpace.sm),
          SideActions(
            children: [
              for (final e in dashboard.entries)
                button(
                  '${analysisName(l, e.key)} •',
                  () => setState(() {
                    if (e.value['revision'] != rev) return;
                    result = e.value;
                    reference = frozen[e.key];
                  }),
                ),
            ],
          ),
          const SizedBox(height: TapeSpace.md),
        ],
        for (final e in failures.entries)
          Text(
            '${analysisName(l, e.key)}: ${backendText(l.localeName, errorText(e.value))}',
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: TapeTheme.warningOf(context)),
          ),
        if (d != null) ...[
          Text(
            '${analysisName(l, '${d['mode']}')} · Rev ${d['revision']}',
            style: t.sectionTitle,
          ),
          if (optionLines(l, d['options']) case final lines
              when lines.isNotEmpty)
            Text(lines.join(' · '), style: t.description),
          if (base != null)
            Text('A rev ${base['revision']}   →   B rev ${d['revision']}'),
          for (final e in metricsOf(d).entries) ...[
            if (measuredFigure(backendText(l.localeName, e.key), e.value) case (
              final label,
              final value,
            ))
              TapeFigure(label, value),
            if (original[e.key] case final num a)
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'A ${fmt(a)}  Δ ${fmt(e.value - a)} ${a == 0 ? "" : "(${fmt(100 * (e.value - a) / a.abs())} %)"}',
                  style: t.description,
                ),
              ),
          ],
          if (d['noise_report'] case final Map report) noiseSources(report),
          if (conditionLines(l, d) case final lines when lines.isNotEmpty)
            Text(
              lines.join('\n'),
              key: const ValueKey('conditions'),
              style: t.description,
            ),
          const SizedBox(height: TapeSpace.sm),
          button(
            'Freeze A',
            () => setState(() {
              frozen.addAll(dashboard);
              frozen[d['mode']] = d;
              reference = d;
            }),
          ),
          for (final msg in d['warnings'] ?? [])
            Text(
              backendText(AppLocalizations.of(context).localeName, '$msg'),
              style: TextStyle(color: TapeTheme.warningOf(context)),
            ),
        ],
      ],
    );
  }

  /// Which parts make the noise, the loudest first.
  Widget noiseSources(Map report) {
    final l = AppLocalizations.of(context);
    final t = TapeTokens.of(context);
    final shares = [
      for (final p in (report['parts'] as List? ?? const []).take(5))
        if ((p['percent'] as num) >= .1) p as Map,
    ];
    final silent = report['silent'] as List? ?? const [];
    return Column(
      key: const ValueKey('noise-sources'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: TapeSpace.md),
        if (shares.isNotEmpty) Text(l.noiseWho, style: t.caption),
        for (final p in shares)
          Padding(
            padding: const EdgeInsets.only(top: TapeSpace.xs),
            child: MergeSemantics(
              child: Row(
                children: [
                  SizedBox(
                    width: 36,
                    child: Text('${p['part']}', style: t.label),
                  ),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: ((p['percent'] as num) / 100)
                            .clamp(.01, 1)
                            .toDouble(),
                        child: Container(height: 6, color: t.accent),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 48,
                    child: Text(
                      '${(p['percent'] as num).toStringAsFixed(1)} %',
                      textAlign: TextAlign.end,
                      style: t.label,
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (silent.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: TapeSpace.sm),
            child: Text(l.noiseSilent(silent.join(', ')), style: t.description),
          ),
        if (report['hum_V'] == null)
          Padding(
            padding: const EdgeInsets.only(top: TapeSpace.sm),
            child: Text(l.noiseNoHum, style: t.description),
          ),
      ],
    );
  }

  Widget controls(Json p) {
    final id = p['id'] as String;
    final b = circuit['layouts']?[workspace];
    final placement = b?['placements']?[id];
    final measured = dashboard['power'] ?? dashboard['energy'];
    final Map? measuredParts = measured?['revision'] == rev
        ? measured!['components']
        : null;
    final power = measuredParts?[id];
    dynamic op;
    if (result?['mode'] == 'op') {
      op = result?['operating_point_details']?['components']?[id];
    }
    dynamic shownReading;
    if (result?['mode'] == 'op' && result?['revision'] == rev) {
      shownReading = result?['meter_readings']?[id];
    }
    final value = (p['value'] as num).toDouble();
    void update(Json fields) => run('transaction', {
      'edits': [
        {'op': 'update', 'id': id, 'fields': fields},
      ],
    });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (shownReading case final Map shown)
          for (final (label, value) in meterFigures(
            shown,
            AppLocalizations.of(context),
          ))
            TapeFigure(label, value),
        if (op is Map && op['available'] == true) ...[
          const SizedBox(height: TapeSpace.lg),
          Text(
            AppLocalizations.of(context).uiOpTitle,
            style: TapeTokens.of(context).sectionTitle,
          ),
          for (final entry in (op['terminal_A'] as Map).entries)
            TapeFigure(
              '${op['terminal_names']?[entry.key] ?? entry.key}',
              siValue(entry.value, 'A', digits: 5),
            ),
          TapeFigure(
            AppLocalizations.of(context).uiAbsorbed,
            siValue(op['absorbed_W'], 'W', digits: 5),
          ),
          if (op['region'] != null)
            Text(
              AppLocalizations.of(context).opRegion(regionName(op['region'])),
            ),
          if (op['vbe_V'] != null)
            TapeFigure('VBE', siValue(op['vbe_V'], 'V', digits: 5)),
          if (op['vce_V'] != null)
            TapeFigure('VCE', siValue(op['vce_V'], 'V', digits: 5)),
          if (op['small_signal_S'] is Map)
            for (final entry in (op['small_signal_S'] as Map).entries)
              TapeFigure('${entry.key}', siValue(entry.value, 'S', digits: 5)),
          if (op['note'] != null)
            Text(
              backendText(
                AppLocalizations.of(context).localeName,
                '${op['note']}',
              ),
            ),
        ] else if (op is Map && op['reason'] != null)
          Text(
            backendText(
              AppLocalizations.of(context).localeName,
              '${op['reason']}',
            ),
          ),
        if (placement != null)
          SideGroup(
            caption: AppLocalizations.of(context).sideHoles,
            child: Text(
              (placement['pins'] as Map).entries
                  .map((e) {
                    final at = pins(p).indexOf('${e.key}');
                    return '${at < 0 ? e.key : terminalLabels(p)[at]} → ${e.value}';
                  })
                  .join('   '),
              style: TapeTokens.of(context).control,
            ),
          ),
        if (id.startsWith('P')) ...[
          const SizedBox(height: TapeSpace.lg),
          Text(
            AppLocalizations.of(context).sideKnob,
            style: TapeTokens.of(context).caption,
          ),
          const SizedBox(height: TapeSpace.sm),
          DialControl(
            (p['position'] ?? .5).toDouble(),
            (v) => run('set_potentiometer_position', {'id': id, 'position': v}),
            knob: true,
          ),
          menu(
            p['law'] ?? 'linear',
            ['linear', 'log', 'reverse-log'],
            (v) => update({'law': v}),
            boxed: true,
          ),
          const SizedBox(height: TapeSpace.sm),
          button('Gang', () async {
            final v = await ask(
              AppLocalizations.of(context).askGang,
              p['gang'] ?? '',
            );
            if (v != null) update({'gang': v});
          }),
        ] else if (value > 0 && 'RLVC'.contains(id[0])) ...[
          const SizedBox(height: TapeSpace.lg),
          Text(
            AppLocalizations.of(context).sideQuick,
            style: TapeTokens.of(context).caption,
          ),
          DialControl(
            .5,
            (v) => update({
              'value': num.parse(
                (value * math.pow(10, 2 * v - 1)).toStringAsPrecision(4),
              ),
            }),
            key: ValueKey('$id$value'),
          ),
          if (id[0] != 'V')
            menu('Preferred', ['E6', 'E12', 'E24', 'E48', 'E96', 'E192'], (
              s,
            ) async {
              final n = int.parse(s.substring(1));
              final v = await showDialog<num>(
                context: context,
                builder: (ctx) => TapeDialog(
                  title: s,
                  size: TapeDialogSize.compact,
                  onClose: () => Navigator.pop(ctx),
                  children: [
                    Wrap(
                      spacing: TapeSpace.sm,
                      runSpacing: TapeSpace.sm,
                      children: [
                        for (final x in preferred(n, value))
                          TapeSecondaryButton(
                            label: '$x',
                            onPressed: () => Navigator.pop(ctx, x),
                          ),
                      ],
                    ),
                  ],
                ),
              );
              if (v != null) update({'value': v});
            }, boxed: true),
        ],
        SideGroup(
          caption: AppLocalizations.of(context).sideRealPart,
          child: SideActions(
            children: [
              button('Package & pinout', () async {
                final d = await physicalCommand('get_component_pinout', {
                  'id': id,
                  'kind': workspace,
                });
                if (d == null || !mounted) return;
                await showDialog<void>(
                  context: context,
                  builder: (ctx) => PackageDialog(
                    title:
                        '$id · ${packageName(AppLocalizations.of(ctx), d, '${d["package_id"] ?? id}')}',
                    package: d,
                  ),
                );
              }),
              button('Tolerance & ratings', () async {
                final revision = rev;
                final fields = await askRatings(context, p);
                if (!mounted || fields == null) return;
                if (rev != revision) return error('Circuit changed. Retry.');
                update(fields);
              }),
            ],
          ),
        ),
        if (power is Map) ...[
          const SizedBox(height: TapeSpace.md),
          Text(
            AppLocalizations.of(context).powerHeading('$rev'),
            style: TapeTokens.of(context).sectionTitle,
          ),
          for (final (label, value) in powerFigures(
            AppLocalizations.of(context),
            power,
            terminalLabels(p),
          ))
            TapeFigure(label, value),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    scheduleLayoutSave();
    // Another circuit starts with its schematic in view.
    if (result == null) plotFull = false;
    return _EditorShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyZ, meta: true): () =>
            run('undo'),
        const SingleActivator(
          LogicalKeyboardKey.keyZ,
          meta: true,
          shift: true,
        ): () =>
            run('redo'),
        const SingleActivator(LogicalKeyboardKey.keyS, meta: true): () =>
            project('save'),
        const SingleActivator(LogicalKeyboardKey.keyA, meta: true): selectAll,
        const SingleActivator(LogicalKeyboardKey.keyC, meta: true): copyParts,
        const SingleActivator(LogicalKeyboardKey.keyV, meta: true): pasteParts,
        const SingleActivator(LogicalKeyboardKey.keyR, meta: true): turn,
        const SingleActivator(LogicalKeyboardKey.delete): remove,
        const SingleActivator(LogicalKeyboardKey.backspace): remove,
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (plotExpanded) {
            setState(() => plotFull = false);
            return;
          }
          if (presenting) {
            presentation();
          } else {
            done();
          }
        },
      },
      child: Focus(
        focusNode: keys,
        autofocus: true,
        onKeyEvent: onKey,
        child: Scaffold(
          body: Stack(
            children: [
              SafeArea(
                key: screenKey,
                child: LayoutBuilder(
                  builder: (_, box) => Column(
                    children: [
                      Container(
                        color: TapeTheme.surfaceOf(context),
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Padding(
                              padding: EdgeInsets.fromLTRB(14, 0, 16, 0),
                              child: TapeBrand(),
                            ),
                            if (!presenting) ...[
                              menu(
                                'File',
                                [
                                  'New',
                                  'Open',
                                  'Save',
                                  'Save as…',
                                  'Annotate',
                                  'Validate',
                                  'Import ZIP',
                                  'Export ZIP',
                                  'Export ZIP + results',
                                  'Export folder…',
                                  'Ask where to save',
                                  'Import JSON',
                                  'Import netlist',
                                  'Copy JSON',
                                  'Recover',
                                  if (circuit['audio'] != null)
                                    'Clear stored WAV',
                                ],
                                (action) {
                                  switch (action) {
                                    case 'New':
                                      newProject();
                                    case 'Open' || 'Save':
                                      project(action.toLowerCase());
                                    case 'Save as…':
                                      project('save as');
                                    case 'Annotate':
                                      file('Note / equation');
                                    case 'Import netlist':
                                      importNetlist();
                                    default:
                                      file(action);
                                  }
                                },
                              ),
                              KeyedSubtree(
                                key: const ValueKey('tut-save'),
                                child: button(
                                  'Save',
                                  () => project('save'),
                                  flat: true,
                                ),
                              ),
                              KeyedSubtree(
                                key: const ValueKey('tut-undo'),
                                child: button(
                                  'Undo',
                                  () => run('undo'),
                                  flat: true,
                                ),
                              ),
                              button('Redo', () => run('redo'), flat: true),
                              if (library != null)
                                KeyedSubtree(
                                  key: const ValueKey('tut-examples'),
                                  child: ExampleMenu(
                                    examples: List<String>.from(
                                      library!['examples'],
                                    ),
                                    enabled: !busy && rev >= 0,
                                    onSelected: openExample,
                                  ),
                                ),
                            ],
                            if (presenting) ...[
                              button('Lab / Export', openSignalLab, flat: true),
                              button(
                                'Annotate',
                                () => file('Note / equation'),
                                flat: true,
                              ),
                            ],
                            menu(
                              'View',
                              [
                                'Reset zoom',
                                'Fit to window',
                                if (!presenting) 'Toggle library',
                                if (!presenting) 'split on/off',
                                if (!presenting &&
                                    Platform.isMacOS &&
                                    Platform.environment['TAPE_DETACHED_WINDOW'] !=
                                        '1')
                                  'Open dedicated window',
                                'Toggle inspector',
                                if (!presenting) 'Arrange schematic',
                                'Sheet settings',
                                'Open guide',
                                'layout:design',
                                'layout:analysis',
                                'layout:audio',
                                'layout:assembly',
                                'layout:presentation',
                                'layout:reset',
                                'workflow:toggle',
                              ],
                              (action) {
                                if (action == 'Open guide') {
                                  showGuide();
                                  return;
                                }
                                if (action == 'Arrange schematic') {
                                  go('schematic');
                                  unawaited(run('auto_layout'));
                                  return;
                                }
                                if (action == 'Sheet settings') {
                                  unawaited(sheetSettings());
                                  return;
                                }
                                if (action == 'split on/off') {
                                  setState(() => split = !split);
                                  return;
                                }
                                if (action == 'Open dedicated window') {
                                  native('detach', workspace).catchError((e) {
                                    error(e);
                                    return null;
                                  });
                                  return;
                                }
                                if (action == 'workflow:toggle') {
                                  setState(
                                    () => workflowGuide = !workflowGuide,
                                  );
                                  return;
                                }
                                if (action.startsWith('layout:')) {
                                  final name = action.substring(7);
                                  unawaited(
                                    chooseLayout(
                                      name == 'reset' ? 'design' : name,
                                    ),
                                  );
                                  return;
                                }
                                setState(() {
                                  if (action == 'Reset zoom') {
                                    view.value = Matrix4.identity();
                                  }
                                  if (action == 'Fit to window') {
                                    fitView();
                                  }
                                  if (action == 'Toggle library') {
                                    libraryVisible = !libraryVisible;
                                  }
                                  if (action == 'Toggle inspector') {
                                    inspectorVisible = !inspectorVisible;
                                  }
                                });
                              },
                            ),
                            menu(
                              'Simulation',
                              [
                                'AC range',
                                'Transient source',
                                'Live settings',
                                'Hum and grounding',
                                'Console',
                                if (library != null) 'Models',
                              ],
                              (v) => switch (v) {
                                'Live settings' => liveSettings(),
                                'Hum and grounding' => openHum(),
                                'Console' => showSimulationConsole(
                                  context,
                                  result,
                                  failure: failedRun?.revision == rev
                                      ? failedRun
                                      : null,
                                ),
                                'Models' => showLibrary(),
                                _ => configure(v == 'AC range' ? 'ac' : 'tran'),
                              },
                            ),
                            Row(
                              key: const ValueKey('tut-settings'),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                languageMenu(),
                                themeMenu(),
                                modeMenu(),
                              ],
                            ),
                            button(
                              presenting ? 'Exit' : 'Present',
                              presentation,
                            ),
                            if (!presenting)
                              TextButton.icon(
                                key: const ValueKey('tutorial-start'),
                                onPressed: rev < 0 ? null : startTutorial,
                                icon: const Icon(
                                  Icons.school_outlined,
                                  size: 18,
                                ),
                                label: Text(
                                  AppLocalizations.of(context).tutStart,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (!presenting && workflowGuide)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: WorkflowGuide(
                            current: workflowStep,
                            onSelect: chooseWorkflowStep,
                          ),
                        ),
                      if (!presenting)
                        WorkspaceNavigation(
                          current: area ?? workspace,
                          enabled: !busy && rev >= 0,
                          onSelect: go,
                          onLab: openSignalLab,
                          onAssistant: showExternalAccess,
                          assistantWorking: assistantWorking,
                          assistantStep: assistantStep,
                        ),
                      if (area != 'home' || presenting)
                        HazardBanner(
                          hazards: hazardsOf(circuit),
                          maxHeight: box.maxHeight < 760 ? 88 : 210,
                        ),
                      if (area == 'home' && !presenting)
                        Expanded(
                          child: HomePage(
                            projects: savedProjects,
                            examples: List<String>.from(
                              library?['examples'] ?? const [],
                            ),
                            enabled: !busy && rev >= 0,
                            settings: [languageMenu(), themeMenu(), modeMenu()],
                            onNew: newProject,
                            onOpen: openProject,
                            onExample: openExample,
                            onRecover: () => file('Recover'),
                            onImport: () => file('Import ZIP'),
                            onGuide: showGuide,
                            onTutorial: startTutorial,
                            onContinue: () => go('schematic'),
                          ),
                        )
                      else
                        Expanded(
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: ExcludeFocus(
                                  excluding: plotExpanded,
                                  child: ExcludeSemantics(
                                    excluding: plotExpanded,
                                    child: Row(
                                      children: [
                                        if (!presenting &&
                                            libraryVisible &&
                                            (workspace == 'schematic' || split))
                                          tools(),
                                        Expanded(
                                          key: const ValueKey('tut-canvas'),
                                          child: Builder(
                                            builder: (_) => canvas(),
                                          ),
                                        ),
                                        if (inspectorVisible) ...[
                                          MouseRegion(
                                            cursor:
                                                SystemMouseCursors.resizeColumn,
                                            child: GestureDetector(
                                              onHorizontalDragUpdate: (d) =>
                                                  setState(
                                                    () => inspectorWidth =
                                                        (inspectorWidth -
                                                                d.delta.dx)
                                                            .clamp(210, 400),
                                                  ),
                                              child: Container(
                                                width: 5,
                                                color: TapeTokens.of(
                                                  context,
                                                ).border,
                                              ),
                                            ),
                                          ),
                                          SizedBox(
                                            width: math.min(
                                              inspectorWidth,
                                              box.maxWidth * .31,
                                            ),
                                            child: KeyedSubtree(
                                              key: const ValueKey(
                                                'tut-inspector',
                                              ),
                                              child: Builder(
                                                builder: (_) => side(),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              if (plotExpanded)
                                Positioned.fill(
                                  child: Builder(builder: (_) => resultsPlot()),
                                ),
                            ],
                          ),
                        ),
                      if (presenting && result?['mode'] == 'tran')
                        Row(
                          children: [
                            TextButton(
                              onPressed: () {
                                if (playback?.isActive == true) {
                                  setState(() => playback?.cancel());
                                  return;
                                }
                                if (progress >= 1) progress = 0;
                                playback = Timer.periodic(
                                  const Duration(milliseconds: 50),
                                  (t) {
                                    if (!mounted ||
                                        !presenting ||
                                        result?['mode'] != 'tran') {
                                      t.cancel();
                                      return;
                                    }
                                    setState(() {
                                      progress = math.min(1, progress + .005);
                                      if (progress >= 1) t.cancel();
                                    });
                                  },
                                );
                              },
                              child: Text(
                                playback?.isActive == true
                                    ? AppLocalizations.of(context).uiPause
                                    : AppLocalizations.of(
                                        context,
                                      ).uiPlayTransient,
                              ),
                            ),
                            Expanded(
                              child: Slider(
                                value: progress,
                                onChanged: (v) => setState(() => progress = v),
                              ),
                            ),
                            Text(
                              '  ${(progress * 100).toStringAsFixed(1)}%   ',
                            ),
                          ],
                        ),
                      // Home lists projects and examples; results wait in the workspaces.
                      if ((result != null || scopeOpen) &&
                          !plotExpanded &&
                          area != 'home') ...[
                        MouseRegion(
                          cursor: SystemMouseCursors.resizeRow,
                          child: GestureDetector(
                            onVerticalDragUpdate: (d) => setState(
                              () => plotHeight = (plotHeight - d.delta.dy)
                                  .clamp(180, 580),
                            ),
                            child: Container(
                              height: 5,
                              color: TapeTokens.of(context).border,
                            ),
                          ),
                        ),
                        SizedBox(
                          key: const ValueKey('tut-plot'),
                          height: math.min(
                            plotHeight,
                            // The alert takes its room from the results.
                            box.maxHeight *
                                (hazardsOf(circuit).isEmpty
                                    ? .47
                                    : box.maxHeight < 760
                                    ? .28
                                    : .4),
                          ),
                          width: double.infinity,
                          child: Builder(
                            builder: (_) =>
                                scopeOpen ? scopePanel() : resultsPlot(),
                          ),
                        ),
                      ],
                      if (externalAnalysis case final report?
                          when report['revision'] == rev)
                        _ExternalAnalysisPanel(
                          key: ValueKey(report['id']),
                          report: report,
                          height: math.min(340, box.maxHeight * .35),
                          onDismiss: () =>
                              setState(() => externalAnalysis = null),
                        ),
                      Container(
                        constraints: const BoxConstraints(minHeight: 40),
                        decoration: BoxDecoration(
                          color: TapeTheme.surfaceOf(context),
                          border: Border(
                            top: BorderSide(
                              color: TapeTokens.of(context).border,
                            ),
                          ),
                        ),
                        // Clear of the rounded corner on every line.
                        padding: const EdgeInsets.symmetric(
                          horizontal: TapeSpace.md,
                          vertical: TapeSpace.xs,
                        ),
                        child: Row(
                          spacing: TapeSpace.sm,
                          children: [
                            Expanded(child: statusItems(box.maxWidth)),
                            if (externalOn)
                              SideButton(
                                onPressed: showExternalAccess,
                                icon: Icons.link,
                                label: externalEdit
                                    ? AppLocalizations.of(
                                        context,
                                      ).accessStatusEdit
                                    : AppLocalizations.of(
                                        context,
                                      ).accessStatusRead,
                              ),
                            if (reference != null)
                              button(
                                'Clear ref',
                                () => setState(() => reference = null),
                              ),
                            if (result != null && area != 'home') ...[
                              KeyedSubtree(
                                key: const ValueKey('tut-pin'),
                                child: button(
                                  'Pin trace',
                                  () => setState(() => reference = result),
                                ),
                              ),
                              button(
                                plotExpanded
                                    ? 'Restore results'
                                    : 'Enlarge results',
                                () {
                                  setState(() => plotFull = !plotExpanded);
                                  keys.requestFocus();
                                },
                              ),
                              button(
                                'Hide',
                                () => setState(() {
                                  result = null;
                                  plotFull = false;
                                }),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (tutorial)
                Positioned.fill(
                  child: TutorialOverlay(
                    steps: tutorialSteps,
                    facts: tutorialFacts,
                    root: screenKey,
                    point: tutorialPoint,
                    onChapter: chooseChapter,
                    onClose: () => setState(() => tutorial = false),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Scrolls its column, once, until what follows it can be seen.
class _Reveal extends StatefulWidget {
  const _Reveal();

  @override
  State<_Reveal> createState() => _RevealState();
}

class _RevealState extends State<_Reveal> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Scrollable.ensureVisible(context, alignment: .2);
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
