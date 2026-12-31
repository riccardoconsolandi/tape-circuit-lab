import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/dynamic_transfer.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';

Widget app(Widget child, {String language = 'en'}) => MaterialApp(
  locale: Locale(language),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ],
  home: Scaffold(body: child),
);

Map<String, dynamic> fixture() {
  final points = [
    for (final (x, y) in [
      (-40, -41),
      (-30, -31),
      (-20, null),
      (-10, -15),
      (0, -13),
    ])
      {
        'input_dbv': x,
        'input_rms_v': 0.1,
        'output_dbv': y,
        'output_rms_v': y == null ? null : .1,
        'status': y == null ? 'unsettled' : 'settled',
      },
  ];
  return {
    'source': 'V1',
    'probe': 'out',
    'settling': {'periods': 8, 'limit_s': 2},
    'curves': [
      {'frequency_hz': 1000, 'status': 'not_determinable', 'points': points},
    ],
  };
}

void main() {
  testWidgets('empty source list is explicit in Italian', (tester) async {
    await tester.pumpWidget(
      app(
        const DynamicTransferDialog(parts: [], nodes: ['0'], probe: '0'),
        language: 'it',
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Nessuna sorgente di tensione collegata.'),
      findsOneWidget,
    );
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
  });

  testWidgets('filters unused sources and applies an editable guitar preset', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        const DynamicTransferDialog(
          parts: [
            {'id': 'V1', 'a': 'in', 'b': '0'},
            {'id': 'R1', 'a': 'in', 'b': '0'},
            {'id': 'V2', 'a': 'unused', 'b': '0'},
          ],
          nodes: ['0', 'in'],
          probe: 'in',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('V1'), findsOneWidget);
    expect(find.text('V2'), findsNothing);
    await tester.tap(find.text('Custom').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Electric guitar').last);
    await tester.pumpAndSettle();
    final min = find.byKey(const ValueKey('min_dbv'));
    await tester.ensureVisible(min);
    expect(tester.widget<TextField>(min).controller!.text, '-35');
    await tester.enterText(min, '-32');
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(min).controller!.text, '-32');
  });

  testWidgets(
    'overlays individual frequency curves and reports every frequency',
    (tester) async {
      final result = fixture();
      final curve = (result['curves'] as List).single as Map<String, dynamic>;
      result['view'] = 'overlay';
      result['curves'] = [
        curve,
        {...curve, 'frequency_hz': 4000, 'ratio': 2.0},
      ];
      await tester.pumpWidget(app(DynamicTransferResult(result: result)));
      await tester.pumpAndSettle();
      // Once in the legend and once on its result card.
      expect(find.text('1000 Hz'), findsNWidgets(2));
      expect(find.text('4000 Hz'), findsNWidgets(2));
      expect(find.textContaining('2.00 :1'), findsOneWidget);
    },
  );

  testWidgets('3D frequency plot responds to orbit and reset', (tester) async {
    final result = fixture();
    final curve = (result['curves'] as List).single as Map<String, dynamic>;
    result['view'] = '3d';
    result['curves'] = [
      curve,
      {...curve, 'frequency_hz': 4000},
    ];
    await tester.pumpWidget(app(DynamicTransferResult(result: result)));
    await tester.pumpAndSettle();
    final plot = find.byKey(const ValueKey('dynamic-transfer-plot'));
    final initial = tester.widget<CustomPaint>(plot).painter!;
    await tester.drag(plot, const Offset(70, 30));
    await tester.pumpAndSettle();
    final rotated = tester.widget<CustomPaint>(plot).painter!;
    expect(rotated.shouldRepaint(initial), isTrue);
    await tester.tap(find.text('Reset view'));
    await tester.pumpAndSettle();
    final reset = tester.widget<CustomPaint>(plot).painter!;
    expect(reset.shouldRepaint(rotated), isTrue);
  });

  testWidgets('renders compression plot with an unsettled point as a gap', (
    tester,
  ) async {
    const key = ValueKey('transfer-capture');
    final capture = Platform.environment['TAPE_TRANSFER_SCREENSHOT'];
    final file = Platform.environment['TAPE_TRANSFER_FIXTURE'];
    final result = file == null
        ? fixture()
        : jsonDecode(File(file).readAsStringSync()) as Map<String, dynamic>;
    await tester.pumpWidget(
      app(
        RepaintBoundary(
          key: key,
          child: DynamicTransferResult(result: result),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('dynamic-transfer-plot')), findsOneWidget);
    expect(find.text('1:1 reference (no compression)'), findsOneWidget);
    if (capture != null) {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(key),
      );
      final Uint8List? bytes = await tester.runAsync(() async {
        final image = await boundary.toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        return data!.buffer.asUint8List();
      });
      File(capture).writeAsBytesSync(bytes!);
    }
    final points = find.byType(ExpansionTile).first;
    await tester.scrollUntilVisible(
      points,
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(points);
    await tester.pumpAndSettle();
    if (file == null) {
      await tester.drag(find.byType(ListView), const Offset(0, -180));
      await tester.pumpAndSettle();
      expect(find.textContaining('Did not settle'), findsOneWidget);
    }
  });
}
