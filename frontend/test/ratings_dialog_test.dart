import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/ratings_dialog.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';

void main() {
  testWidgets('ratings form keeps unknown limits empty and refuses bad text', (
    t,
  ) async {
    Map<String, num?>? answer;
    await t.pumpWidget(
      MaterialApp(
        locale: const Locale('it'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => answer = await askRatings(context, {
              'id': 'R1',
              'tolerance': .05,
              'watts': .25,
              'volts': null,
              'amps': null,
            }),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(find.text('5'), findsOneWidget);
    expect(find.text('0.25'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('rating-watts')), 'abc');
    await t.tap(find.text('Applica'));
    await t.pumpAndSettle();
    expect(find.textContaining('numero positivo'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('rating-watts')), '500m');
    await t.enterText(find.byKey(const ValueKey('rating-volts')), '250');
    await t.enterText(find.byKey(const ValueKey('rating-tolerance')), '1');
    await t.tap(find.text('Applica'));
    await t.pumpAndSettle();
    expect(answer, {'tolerance': .01, 'watts': .5, 'volts': 250, 'amps': null});
  });

  test('limits must be positive and tolerance a percentage', () {
    expect(readRating('watts', '0').ok, isFalse);
    expect(readRating('watts', '-1').ok, isFalse);
    expect(readRating('watts', '').ok, isTrue);
    expect(readRating('tolerance', '').ok, isFalse);
    expect(readRating('tolerance', '101').ok, isFalse);
    expect(readRating('tolerance', '0').value, 0);
  });
}
