import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/workflow_guide.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';

Future<List<String>> pump(
  WidgetTester t, {
  String? current,
  double width = 900,
}) async {
  t.view.physicalSize = Size(width, 400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final chosen = <String>[];
  await t.pumpWidget(
    MaterialApp(
      locale: const Locale('it'),
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: WorkflowGuide(current: current, onSelect: chosen.add),
      ),
    ),
  );
  await t.pumpAndSettle();
  return chosen;
}

const labels = [
  'Progetta',
  'Simula',
  'Ascolta',
  'Prototipa',
  'Valida',
  'Costruisci',
];
const keys = ['design', 'simulate', 'listen', 'prototype', 'validate', 'build'];

FontWeight? weight(WidgetTester t, String label) =>
    t.widget<Text>(find.text(label)).style?.fontWeight;

void main() {
  testWidgets('the six steps appear in order', (t) async {
    await pump(t);
    final xs = [for (final l in labels) t.getTopLeft(find.text(l)).dx];
    for (var i = 1; i < xs.length; i++) {
      expect(xs[i], greaterThan(xs[i - 1]), reason: labels[i]);
    }
  });

  testWidgets('tapping a step reports its key and nothing else', (t) async {
    final chosen = await pump(t);
    for (final l in labels) {
      await t.tap(find.text(l));
    }
    expect(chosen, keys);
  });

  testWidgets('each step has a key for tests', (t) async {
    await pump(t);
    for (final k in keys) {
      expect(find.byKey(ValueKey('workflow-$k')), findsOneWidget, reason: k);
    }
  });

  testWidgets('the current step is bold and the others are not', (t) async {
    await pump(t, current: 'prototype');
    expect(weight(t, 'Prototipa'), FontWeight.bold);
    for (final l in labels.where((l) => l != 'Prototipa')) {
      expect(weight(t, l), isNot(FontWeight.bold), reason: l);
    }
  });

  testWidgets('without a current step none is bold', (t) async {
    await pump(t);
    for (final l in labels) {
      expect(weight(t, l), isNot(FontWeight.bold), reason: l);
    }
  });

  testWidgets('every step stays reachable, whatever the current one is', (
    t,
  ) async {
    final chosen = await pump(t, current: 'design');
    await t.tap(find.text('Costruisci'));
    expect(chosen, ['build']);
  });

  testWidgets('a narrow window wraps instead of overflowing', (t) async {
    await pump(t, width: 260);
    expect(t.takeException(), isNull);
    for (final l in labels) {
      expect(find.text(l), findsOneWidget);
    }
  });
}
