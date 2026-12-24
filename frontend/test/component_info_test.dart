import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/component_info.dart';
import 'package:tape_circuit_lab/design_system/component_info_graph.dart';
import 'package:tape_circuit_lab/design_system/component_info_text.dart';
import 'package:tape_circuit_lab/design_system/themes.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';

const kinds = 'RCLVIDQJMPUASKFTHXYGN';

Future<void> open(WidgetTester t, Map part, String locale) async {
  await t.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      theme: TapeTheme.dark,
      locale: Locale(locale),
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: ComponentInfoDialog(part: part)),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  test('every family has a complete lesson in both languages', () {
    for (final kind in kinds.split('')) {
      final info = infoFor(kind)!;
      expect(info.uses, isNotEmpty, reason: kind);
      expect(info.cautions, isNotEmpty, reason: kind);
      expect(info.formulas, isNotEmpty, reason: kind);
      for (final text in [
        info.theory,
        info.picture,
        ...info.uses,
        ...info.cautions,
        for (final f in info.formulas) f.$2,
        for (final e in info.types) ...[e.name, e.text],
      ]) {
        expect(text.$1.trim(), isNotEmpty, reason: kind);
        expect(text.$2.trim(), isNotEmpty, reason: kind);
      }
    }
  });

  test('the kind is read from the model of the part', () {
    String? of(String id, [String model = '', Map more = const {}]) =>
        infoTypeOf({'id': id, 'model': model, ...more});
    expect(of('D1', 'zener-5v1'), 'zener');
    expect(of('D1', 'led-blue'), 'led');
    expect(of('D1', 'schottky-power'), 'schottky');
    expect(of('D1'), 'signal');
    // The card of an imported model does not say which kind of diode it is.
    expect(of('D1', '.model x d(is=1e-14 bv=5)'), isNull);
    expect(of('Q1', '.model x pnp(is=1e-14)'), 'pnp');
    expect(of('Q1', '2n3904'), 'npn');
    expect(of('Q1', 'germanium-pnp'), 'germanium');
    expect(of('M1', 'pmos'), 'p');
    expect(of('H1', 'pentode'), 'pentode');
    expect(of('P1', '', {'law': 'log'}), 'log');
    expect(of('K1', 'xlr3'), 'xlr');
  });

  test('the curves follow their formulas', () {
    double at(String kind, double x, [int curve = 0, String? type]) =>
        infoGraph(kind, type)!.curves[curve].y(x);
    expect(at('R', 5), closeTo(.005, 1e-12));
    expect(at('C', 1), closeTo(.6321, 1e-4));
    expect(at('P', .5), .5);
    // R = 1, RL = 1/5: 0.5 against 0.5 || 0.2.
    expect(at('P', .5, 1), closeTo((.1 / .7) / (.5 + .1 / .7), 1e-12));
    expect(at('J', -2), 0);
    expect(at('J', 0), .005);
    expect(at('M', 4), closeTo(.02, 1e-12));
    // Ten times the gain at a tenth of the frequency: both are 3 dB down.
    expect(at('U', 1e4), closeTo(40 - 3.0103, 1e-3));
    expect(at('U', 1e5, 1), closeTo(20 - 3.0103, 1e-3));
    expect(at('T', 100), closeTo(.002, 1e-12));
    expect(at('Y', 100), closeTo(math.sqrt(36.5 * 36.5 + .0355), .01));
    expect(at('G', 1), closeTo(93.98, .01));
    // The Zener carries 5 mA at its breakdown voltage and blocks before it.
    expect(at('D', -5.1, 0, 'zener'), closeTo(-5e-3, 1e-9));
    expect(at('D', -4, 0, 'zener').abs(), lessThan(1e-9));
  });

  test('every curve can be drawn over its whole range', () {
    for (final kind in kinds.split('')) {
      for (final type in [null, for (final e in infoFor(kind)!.types) e.id]) {
        final graph = infoGraph(kind, type);
        if (graph == null) continue;
        for (final curve in graph.curves) {
          var inside = 0;
          for (var i = 0; i <= 100; i++) {
            final y = curve.y(graph.xAt(i / 100));
            expect(y.isFinite, isTrue, reason: '$kind $type $i');
            if (y >= graph.y0 && y <= graph.y1) inside++;
          }
          expect(inside, greaterThan(20), reason: '$kind $type');
        }
      }
    }
  });

  testWidgets('a Zener opens on its own explanation, with four pages', (
    t,
  ) async {
    await open(t, {'id': 'D1', 'model': 'zener-5v1'}, 'it');
    expect(find.text('Diodo Zener'), findsWidgets);
    expect(find.textContaining('lavorare al contrario'), findsOneWidget);
    await t.tap(find.text('Formule'));
    await t.pumpAndSettle();
    expect(find.byType(InfoGraphView), findsOneWidget);
    expect(find.textContaining('Non è una simulazione'), findsOneWidget);
    await t.tap(find.text('Tipi'));
    await t.pumpAndSettle();
    expect(find.text('Quello nel tuo circuito'), findsOneWidget);
    await t.tap(find.text('Uso'));
    await t.pumpAndSettle();
    expect(find.text('A che cosa serve'), findsOneWidget);
  });

  testWidgets('every family shows every page without errors', (t) async {
    for (final locale in ['en', 'it']) {
      for (final kind in kinds.split('')) {
        await open(t, {'id': '${kind}1'}, locale);
        for (final page in ['formulas', 'types', 'use', 'theory']) {
          final tab = find.byKey(ValueKey('info-$page'));
          if (tab.evaluate().isEmpty) continue;
          await t.tap(tab);
          await t.pumpAndSettle();
          expect(t.takeException(), isNull, reason: '$kind $page');
        }
      }
    }
  });
}
