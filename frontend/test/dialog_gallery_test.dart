import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/ui_text.dart';
import 'package:tape_circuit_lab/analysis_options.dart';
import 'package:tape_circuit_lab/design_system/external_access.dart';
import 'package:tape_circuit_lab/design_system/dialog.dart';
import 'package:tape_circuit_lab/dynamic_transfer.dart';
import 'package:tape_circuit_lab/design_system/getting_started.dart';
import 'package:tape_circuit_lab/design_system/home_page.dart';
import 'package:tape_circuit_lab/design_system/live_settings.dart';
import 'package:tape_circuit_lab/design_system/component_info.dart';
import 'package:tape_circuit_lab/design_system/model_catalog.dart';
import 'package:tape_circuit_lab/design_system/ratings_dialog.dart';
import 'package:tape_circuit_lab/design_system/sheet_areas.dart';
import 'package:tape_circuit_lab/design_system/themes.dart';
import 'package:tape_circuit_lab/electrical_check.dart';
import 'package:tape_circuit_lab/hum_dialog.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';
import 'package:tape_circuit_lab/lab.dart';
import 'package:tape_circuit_lab/physical_editor/board_cut.dart';
import 'package:tape_circuit_lab/physical_editor/board_options.dart';
import 'package:tape_circuit_lab/physical_editor/package_catalog.dart';
import 'package:tape_circuit_lab/physical_editor/package_dialog.dart';

import 'hum_dialog_test.dart' show adviceAnswer, boardAnswer, humAnswer;
import 'visual_tool.dart';

/// Which answer the hum window gets.
var humMode = 'hum';

final parts = [
  for (final id in ['V1', 'V2', 'R1', 'C1', 'Q1'])
    {'id': id, 'a': 'in', 'b': '0', 'c': 'x'},
];

/// Opens a window that exists only as a function.
Widget opener(Future<Object?> Function(BuildContext) show) => Builder(
  builder: (context) => TextButton(
    key: const ValueKey('opener'),
    onPressed: () => show(context),
    child: const SizedBox(),
  ),
);

final wav = base64Encode(File('../examples/calibration.wav').readAsBytesSync());

final windows = <String, Widget Function()>{
  'area': () => const AreaDialog(
    initial: {'name': 'Ingresso', 'color': 'green', 'border': 'thick'},
    taken: {},
  ),
  'sweep': () => const DynamicTransferDialog(
    parts: [
      {'id': 'V1', 'a': 'in', 'b': '0'},
      {'id': 'R1', 'a': 'in', 'b': '0'},
    ],
    nodes: ['in', 'out'],
    probe: 'out',
    previous: {'view': 'overlay'},
  ),
  'lab': () => SignalLabDialog(
    post: (op, data) async => {},
    revision: 14,
    probe: 'out',
    circuit: {'parts': parts},
    result: null,
    boardKey: GlobalKey(),
    plotKey: GlobalKey(),
    schematicSvg: (_, _) => '',
    onResult: (_) {},
    audioOptions: {'wav': wav},
  ),
  for (final mode in ['ac', 'tran', 'monte', 'family', 'sensitivity'])
    'options-$mode': () => Builder(
      builder: (context) {
        final l = AppLocalizations.of(context);
        return AnalysisOptionsDialog(
          title: l.askOptions(analysisName(l, mode)),
          mode: mode,
          initial: const {'waveform': 'pulse'},
          parts: parts,
          selected: 'R1',
        );
      },
    ),
  'check': () => ElectricalCheckDialog(
    findings: const [
      {
        'code': 'no_dc_path',
        'severity': 'error',
        'parts': ['Q1', 'C1'],
        'nets': ['x'],
      },
      {'code': 'no_ground', 'severity': 'warning', 'parts': [], 'nets': []},
    ],
  ),
  'access': () => ExternalAccessDialog(
    send: (_) async => {
      'enabled': true,
      'mode': 'read',
      'address': '127.0.0.1:50000',
      'adapter': 'exec "\$HOME/adapter"',
      'calls': 1,
      'recent': [
        {'operation': 'state', 'status': 200, 'revision': 3},
      ],
    },
    onChanged: (_) {},
  ),
  'cut': () => BoardCutDialog(
    kind: 'stripboard',
    export: (_) async {},
    command: (_, _) async => {
      'cuttable': true,
      'cut_needed': true,
      'hole_columns': 10,
      'hole_rows': 12,
      'centre_span_mm': [22.86, 27.94],
      'envelope_mm': [25.4, 30.48],
      'finished_mm': [30.48, 35.56],
      'finished_columns': 12,
      'finished_rows': 14,
      'rough_cut_mm': [32.48, 37.56],
      'hole_to_edge_mm': {'left': 3.81, 'top': 1.27},
      'cut_sides': ['right', 'bottom'],
      'warnings': [
        {
          'code': 'external_parts',
          'items': ['P1'],
        },
      ],
      'outline_grid': [0, 0, 1, 1],
      'keep': [0, 0, 1, 1],
    },
  ),
  'board-options': () =>
      const BoardOptionsDialog(kind: 'stripboard', initial: {}),
  'guide': () => const GettingStarted(),
  'info-zener': () =>
      const ComponentInfoDialog(part: {'id': 'D1', 'model': 'zener-5v1'}),
  'info-transistor': () => const ComponentInfoDialog(part: {'id': 'Q1'}),
  'live': () => const LiveSettingsDialog(
    enabled: {'ac', 'fft'},
    delay: 300,
    name: analysisName,
  ),
  'catalog': () => const ModelCatalogDialog(
    part: 'Q1',
    data: {
      'models': {
        'bc547': {'type': 'npn', 'is': 1.8e-14, 'bf': 400},
      },
      'generic': {
        'D': {
          'zener5v1': {'is': 1e-14, 'bv': 5.1},
        },
      },
      'unavailable': ['TL071', 'NE5532'],
      'source': 'Reduced DC teaching sets',
    },
  ),
  'package-catalog': () => PackageCatalogDialog(
    catalog: const {
      'a': {
        'name': 'onsemi 2N3055 TO-3',
        'body_mm': [39.37, 26.67, 8.51],
        'ratings': {'VCEO_V': 60, 'IC_A': 15, 'PD_W_at_TC25': 115},
      },
      'b': {'name': 'Axial resistor envelope', 'body_mm': [], 'ratings': {}},
    },
    keys: const ['a', 'b'],
    part: 'Q1',
    current: 'b',
    note: '3',
    onDetails: (_) {},
  ),
  'package': () => const PackageDialog(
    title: 'R1 · Resistor',
    package: {
      'verification_status': 'documented',
      'body_mm': [6.3, 2.5],
      'pins': [
        {'number': 1, 'label': 'End'},
        {'number': 2, 'label': 'End'},
      ],
      'ratings': {'PD_W': .25},
    },
  ),
  'ratings': () => opener((c) => askRatings(c, {'id': 'R1', 'watts': .25})),
  'prompt': () =>
      opener((c) => tapePrompt(c, title: 'R1 · Ω', initial: '4.7k')),
  'hum': () => HumDialog(
    post: (op, data) async => switch (op) {
      'start' => {'job': 'x'},
      'job' => {
        'status': 'done',
        'result': switch (humMode) {
          'hum' => humAnswer,
          'hum_advice' => adviceAnswer(),
          _ => boardAnswer(),
        },
      },
      _ => {'revision': 1},
    },
    revision: 1,
    probe: 'out',
    circuit: jsonDecode(
      File('test/fixtures/hum_circuit.json').readAsStringSync(),
    ),
    saved: const {
      'mains': {
        'V2': {'rms': 200, 'opposite': false},
      },
      'enclosure': 'earth',
      'quality': 'poor',
      'transformers': [
        {
          'x': 20,
          'y': -90,
          'z': 20,
          'measured': 100,
          'radius': 25,
          'field': 20,
          'axis': 'z',
        },
      ],
      'loops': [
        {
          'end': 'T1.b',
          'normal': 'z',
          'x': 0,
          'y': 0,
          'z': 0,
          'length': 50,
          'width': 10,
          'turns': 1,
        },
      ],
      'join': 'network',
      'otherDevice': true,
      'wiring': 'chain',
      'cables': [
        {
          'end': 'T1.b',
          'beside': 'heater',
          'length': 100,
          'distance': 10,
          'back': 10,
          'besideBack': 10,
          'shielded': false,
        },
      ],
      'twisted': true,
      'source': 'V1',
    },
  ),
  'confirm': () => opener((c) {
    final l = AppLocalizations.of(c);
    return tapeConfirm(
      c,
      title: l.newConfirm,
      text: l.newConfirmText,
      confirm: l.newAction,
    );
  }),
  'choose': () => opener(
    (c) => chooseFrom<String>(c, AppLocalizations.of(c).openChoose, [
      'fuzz',
      'rc_filter',
    ], (n) => n),
  ),
};

/// Every window, in both languages and themes, on a large, a 13-inch and a
/// small window. TAPE_GALLERY names a folder that receives the pictures.
void main() {
  final folder = Platform.environment['TAPE_GALLERY'];
  setUpAll(loadSystemFonts);
  for (final MapEntry(key: name, value: build) in windows.entries) {
    for (final locale in ['it', 'en']) {
      for (final dark in [true, false]) {
        for (final size in const [
          Size(1280, 832),
          Size(1440, 900),
          Size(1024, 640),
          Size(480, 420),
        ]) {
          final id =
              '$name-$locale-${dark ? 'dark' : 'light'}-${size.width.toInt()}';
          testWidgets('$id fits its window', (t) async {
            t.view.physicalSize = size;
            t.view.devicePixelRatio = 1;
            addTearDown(t.view.reset);
            final key = GlobalKey();
            await t.pumpWidget(
              RepaintBoundary(
                key: key,
                child: MaterialApp(
                  debugShowCheckedModeBanner: false,
                  theme: dark ? TapeTheme.dark : TapeTheme.light,
                  locale: Locale(locale),
                  localizationsDelegates: [
                    AppLocalizations.delegate,
                    ...GlobalMaterialLocalizations.delegates,
                  ],
                  supportedLocales: AppLocalizations.supportedLocales,
                  home: Scaffold(body: build()),
                ),
              ),
            );
            await t.pumpAndSettle();
            if (find.byKey(const ValueKey('opener')).evaluate().isNotEmpty) {
              await t.tap(find.byKey(const ValueKey('opener')));
              await t.pumpAndSettle();
            }
            Future<void> picture(String suffix) async {
              expect(t.takeException(), isNull);
              if (folder == null) return;
              final view =
                  key.currentContext!.findRenderObject()!
                      as RenderRepaintBoundary;
              await t.runAsync(() async {
                final image = await view.toImage(pixelRatio: 2);
                final data = await image.toByteData(
                  format: ui.ImageByteFormat.png,
                );
                File(
                  '$folder/$id$suffix.png',
                ).writeAsBytesSync(data!.buffer.asUint8List());
              });
            }

            await picture('');
            if (name == 'lab') {
              for (final tab in ['audio', 'export']) {
                await t.tap(find.byKey(ValueKey('lab-section-$tab')));
                await t.pumpAndSettle();
                await picture('-$tab');
              }
              await t.tap(find.byKey(const ValueKey('lab-section-analysis')));
              await t.pumpAndSettle();
              await t.tap(find.byKey(const ValueKey('lab-mode-imd')));
              await t.pumpAndSettle();
              await picture('-imd');
              await t.tap(find.byKey(const ValueKey('lab-mode-symbolic')));
              await t.pumpAndSettle();
              await picture('-symbolic');
            }
            if (name == 'hum') {
              await t.tap(find.byType(TapePrimaryButton));
              await t.pumpAndSettle();
              await picture('-result');
              humMode = 'hum_advice';
              final advise = find.byKey(const ValueKey('hum-advise'));
              await t.ensureVisible(advise);
              await t.pumpAndSettle();
              await t.tap(advise);
              await t.pumpAndSettle();
              await t.ensureVisible(
                find.text(
                  locale == 'it' ? 'Che cosa cambiare' : 'What to change',
                ),
              );
              await t.pumpAndSettle();
              await picture('-advice');
              humMode = 'hum_board';
              final search = find.byKey(const ValueKey('hum-search'));
              await t.ensureVisible(search);
              await t.pumpAndSettle();
              await t.tap(search);
              await t.pumpAndSettle();
              await t.ensureVisible(find.byKey(const ValueKey('hum-apply')));
              await t.pumpAndSettle();
              await picture('-positions');
              humMode = 'hum';
            }
            await t.pumpWidget(const SizedBox());
          }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
        }
      }
    }
  }
}
