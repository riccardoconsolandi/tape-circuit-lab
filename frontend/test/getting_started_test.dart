import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/getting_started.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';

void main() {
  testWidgets('guide localizes and searches title and body', (tester) async {
    Widget app(Locale locale) => MaterialApp(
      locale: locale,
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: const Scaffold(body: GettingStarted()),
    );
    await tester.pumpWidget(app(const Locale('en')));
    expect(find.text('Getting started'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('help-search')),
      'validate copper',
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Build a breadboard, perfboard, stripboard or turret board'),
      findsOneWidget,
    );
    expect(find.text('Create, open and save a project'), findsNothing);
    await tester.enterText(find.byKey(const ValueKey('help-search')), 'zzzz');
    await tester.pumpAndSettle();
    expect(find.text('No matching topics'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('help-search')), '');
    await tester.pumpWidget(app(const Locale('it')));
    await tester.pumpAndSettle();
    expect(find.text('Guida iniziale'), findsOneWidget);
    expect(find.text('Creare, aprire e salvare un progetto'), findsOneWidget);
  });

  testWidgets('guide remains usable at a narrow window size', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: GettingStarted()),
      ),
    );
    await tester.enterText(
      find.byKey(const ValueKey('help-search')),
      'validate copper',
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.text('Build a breadboard, perfboard, stripboard or turret board'),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('every chapter opens with a click ($locale)', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: GettingStarted()),
        ),
      );
      final l = lookupAppLocalizations(locale);
      final chapters = {
        l.helpStartTitle: l.helpStartBody,
        l.helpFrequencyTitle: l.helpFrequencyBody,
        l.helpProbeTitle: l.helpProbeBody,
        l.helpAssemblyTitle: l.helpAssemblyBody,
        l.helpAiTitle: l.helpAiBody,
        l.helpTruthTitle: l.helpTruthBody,
      };
      for (final MapEntry(key: title, value: body) in chapters.entries) {
        await tester.scrollUntilVisible(
          find.text(title),
          80,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(title));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: title);
        expect(find.text(body), findsOneWidget);
        await tester.tap(find.text(title));
        await tester.pumpAndSettle();
      }
    });
  }
}
