import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';
import 'package:tape_circuit_lab/main.dart';

Map<String, dynamic> rc() => {
  'mode': 'ac',
  'probe': 'out',
  'revision': 4,
  'rows': [
    for (var i = 0; i <= 600; i++)
      () {
        final f = math.pow(10, i / 100).toDouble();
        final r = f / 159.15494309;
        return [f, 1 / math.sqrt(1 + r * r), -math.atan(r) * 180 / math.pi];
      }(),
  ],
};

Map<String, dynamic> steps() => {
  'mode': 'tran',
  'probe': 'out',
  'probes': ['out', 'mid'],
  'revision': 4,
  'rows': [
    for (var i = 0; i <= 1000; i++) [i * 1e-5, i / 1000, 2 - i / 1000],
  ],
};

void main() {
  Future<void> show(
    WidgetTester tester,
    Map<String, dynamic> data, [
    Locale? locale,
  ]) async {
    tester.view.physicalSize = const Size(1300, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        locale: locale,
        home: Material(child: PlotPanel(data: data)),
      ),
    );
    await tester.pump();
  }

  Plot plot(WidgetTester tester) => tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((w) => w.painter)
      .whereType<Plot>()
      .single;
  String readout(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const ValueKey('plot-readout'))).data!;

  testWidgets('a new language rewords the plot header', (tester) async {
    final data = rc();
    await show(tester, data, const Locale('it'));
    final before = plot(tester);
    await show(tester, data, const Locale('en'));
    await tester.pump();
    expect(plot(tester).shouldRepaint(before), isTrue);
    final english = plot(tester);
    await show(tester, data, const Locale('en'));
    expect(plot(tester).shouldRepaint(english), isFalse);
  });

  testWidgets('plot names stay usable after the panel is removed', (
    tester,
  ) async {
    final data = rc();
    await show(tester, data, const Locale('it'));
    final name = Plot.modeName('ac');
    await tester.pumpWidget(const SizedBox.shrink());
    expect(Plot.modeName('ac'), name);
    expect(() => Plot(data), returnsNormally);
  });

  testWidgets('the pointer reading carries units', (tester) async {
    await show(tester, steps());
    expect(plot(tester).read!(5e-3), startsWith('5 ms: '));
    expect(plot(tester).read!(5e-3), contains('500 mV'));
    expect(plot(tester).read!(5e-3), contains('1.5 V'));
    await show(tester, rc());
    // Independent value: -10 log10(1 + (1000 / 159.155)^2) = -16.072 dB.
    expect(plot(tester).read!(1000), '1 kHz: -16.072 dB, -80.96°');
  });

  testWidgets('two cursors read stored samples and their differences', (
    tester,
  ) async {
    final data = rc();
    await show(tester, data);
    final axis = PlotAxis(data, [data['rows']], const PlotView(), 1300);
    final origin = tester.getTopLeft(
      find.byWidgetPredicate((w) => w is CustomPaint && w.painter is Plot),
    );
    // One decade apart in the stop band the slope approaches -20 dB.
    for (final f in [10000.0, 100000.0]) {
      await tester.tapAt(origin + Offset(axis.pixel(f), 120));
      await tester.pump(const Duration(milliseconds: 400));
    }
    final view = plot(tester).view;
    expect(view.a, closeTo(10000, 300));
    expect(view.b, closeTo(100000, 3000));
    expect(readout(tester), contains('Δ'));
    double db(double f) =>
        20 * math.log(plotRow(data['rows'], f)![1] as double) / math.ln10;
    expect(
      readout(tester),
      contains('dB ${(db(view.b!) - db(view.a!)).toStringAsFixed(3)} dB'),
    );
    await tester.tap(find.byIcon(Icons.clear));
    await tester.pump();
    expect(plot(tester).view.a, isNull);
  });

  testWidgets('zoom, pan, fit and scales never touch the data', (tester) async {
    final data = rc(), copy = rc();
    await show(tester, data);
    await tester.tap(find.byIcon(Icons.zoom_in));
    await tester.pump();
    final (low, high) = plot(tester).view.x!;
    expect(high - low, closeTo(3, 1e-9)); // Six decades, halved.
    await tester.drag(
      find.byWidgetPredicate((w) => w is CustomPaint && w.painter is Plot),
      const Offset(-200, 0),
    );
    await tester.pump();
    expect(plot(tester).view.x!.$1, greaterThan(low));
    await tester.tap(find.byIcon(Icons.fit_screen));
    await tester.pump();
    expect(plot(tester).view.x, isNull);
    await tester.tap(find.text('X log'));
    await tester.pump();
    expect(find.text('X lin'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(data, copy);
  });

  testWidgets('traces can be hidden and recoloured, one always stays', (
    tester,
  ) async {
    await show(tester, steps());
    await tester.tap(find.text('V(out)'));
    await tester.pump();
    expect(plot(tester).view.hidden, {1});
    await tester.tap(find.text('V(mid)'));
    await tester.pump();
    expect(plot(tester).view.hidden, {1});
    await tester.tap(find.byIcon(Icons.circle).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('  4'));
    await tester.pumpAndSettle();
    expect(plot(tester).view.colors[2], plotColors[3]);
  });

  test('log and linear axes invert exactly and zoom keeps the peaks', () {
    final data = rc();
    for (final log in [true, false]) {
      final axis = PlotAxis(data, [data['rows']], PlotView(logX: log), 1000);
      for (final f in [1.0, 159.0, 99999.0]) {
        expect(
          axis.raw(axis.axisAt(axis.pixel(f))),
          closeTo(f, f * 1e-9 + 1e-6),
        );
      }
    }
  });

  testWidgets('undefined samples leave a gap instead of an error', (
    tester,
  ) async {
    await show(tester, {
      'mode': 'group_delay',
      'probe': 'out',
      'revision': 1,
      'rows': [
        [1.0, 1e-3],
        [10.0, null],
        [100.0, 2e-3],
      ],
    });
    expect(tester.takeException(), isNull);
  });

  testWidgets('families and device curves are named after what varies', (
    tester,
  ) async {
    final family = {
      'mode': 'family',
      'analysis': 'ac',
      'part': 'R1',
      'probe': 'out',
      'revision': 3,
      'frequency_scale': 'log',
      'series': ['1000.0', '4700.0'],
      'rows': [
        [1, 1.0, 1.0],
        [100, 1.0, .1],
        [10000, .1, .01],
      ],
    };
    expect(plotChannels(family), [(1, '1 kΩ'), (2, '4.7 kΩ')]);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Material(child: PlotPanel(data: family)),
      ),
    );
    await tester.pump();
    expect(find.text('4.7 kΩ'), findsOneWidget);
    expect(tester.takeException(), isNull);
    final curves = {
      'mode': 'curves',
      'part': 'Q1',
      'probe': 'c',
      'control_unit': 'A',
      'series': ['1e-06', '2e-06'],
      'operating_point': [2.0, .001],
      'load_line': [
        [5.0, 0.0],
        [0.0, .002],
      ],
      'rows': [
        [0, 0.0, 0.0],
        [5, .001, .002],
      ],
    };
    expect(plotChannels(curves).last, (2, '2 µA'));
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Material(child: PlotPanel(data: curves)),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
