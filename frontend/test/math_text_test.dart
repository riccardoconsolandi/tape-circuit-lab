import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/component_info_graph.dart';
import 'package:tape_circuit_lab/design_system/component_info_text.dart';
import 'package:tape_circuit_lab/design_system/math_text.dart';

void main() {
  test('a formula reads as one line of plain text', () {
    expect(
      plainMath(r'R_p = \frac{R_1 \cdot R_2}{R_1 + R_2}'),
      'Rp = (R1 · R2)/(R1 + R2)',
    );
    expect(plainMath(r'f_c = \frac{1}{2\pi R C}'), 'fc = 1/2πRC');
    expect(
      plainMath(r'I = I_s \left( e^{V / V_T} - 1 \right)'),
      'I = Is(e^(V/VT) − 1)',
    );
    expect(plainProse(r'With $R_i$ = 2'), 'With Ri = 2');
  });

  test('what is not understood is refused', () {
    for (final bad in [
      r'\unknown x',
      r'\frac{1}',
      'x_',
      '{x',
      'x}',
      r'\left( x',
    ]) {
      expect(() => plainMath(bad), throwsFormatException, reason: bad);
    }
  });

  test('every formula of the lessons is understood', () {
    for (final info in componentInfo.values) {
      for (final (formula, _) in info.formulas) {
        expect(plainMath(formula), isNotEmpty, reason: formula);
      }
      for (final both in [
        info.theory,
        info.picture,
        ...info.uses,
        ...info.cautions,
        for (final f in info.formulas) f.$2,
        for (final e in info.types) e.text,
      ]) {
        for (final text in [both.$1, both.$2]) {
          expect(r'$'.allMatches(text).length.isEven, isTrue, reason: text);
          expect(plainProse(text), isNot(contains(r'\')), reason: text);
        }
      }
    }
    for (final kind in componentInfo.keys) {
      for (final type in [null, for (final e in infoFor(kind)!.types) e.id]) {
        final graph = infoGraph(kind, type);
        if (graph != null) expect(plainMath(graph.formula), isNotEmpty);
      }
    }
  });

  testWidgets('a formula shrinks to its place and is read aloud', (t) async {
    Future<Size> at(double width) async {
      await t.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: const Align(
                alignment: Alignment.topLeft,
                heightFactor: 1,
                child: MathView(
                  r'V = \frac{R_m}{R_m + R_s}',
                  size: 20,
                  color: Color(0xff000000),
                ),
              ),
            ),
          ),
        ),
      );
      return t.getSize(find.byType(MathView));
    }

    final full = await at(700), small = await at(60);
    expect(full.height, greaterThan(30));
    expect(small.width, lessThanOrEqualTo(60));
    expect(small.height, lessThan(full.height));
    expect(find.bySemanticsLabel('V = Rm/(Rm + Rs)'), findsOneWidget);
  });
}
