import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/analysis_options.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';

void main() {
  testWidgets('the window of an analysis leads to the real settings', (t) async {
    var opened = 0;
    await t.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDialog(
              context: context,
              builder: (_) => AnalysisOptionsDialog(
                title: 'FFT',
                mode: 'spectrum',
                initial: const {},
                parts: const [],
                runs: true,
                onRealSettings: () => opened++,
              ),
            ),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    final button = find.byKey(const ValueKey('option-real-settings'));
    await t.ensureVisible(button);
    await t.tap(button);
    await t.pumpAndSettle();
    expect(opened, 1);
    expect(find.byKey(const ValueKey('analysis-run')), findsNothing);
  });
}
