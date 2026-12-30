import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/themes.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';
import 'package:tape_circuit_lab/library_dialog.dart';

void main() {
  dialogTests();

  test('measurements make a body, with the pin order as printed', () {
    expect(ownBody('Q', shape: 'to-92', size: [5, null, 5]), isNull);
    expect(pinOrders('Q'), hasLength(6));
    final body = ownBody('Q', shape: 'to-92', size: [5, 4, 5], pins: 'EBC')!;
    expect(body['terminal_map'], {'c': 1, 'b': 2, 'a': 3});
    expect(
      ownBody('F', shape: 'transformer', size: [1, 1, 1])!['mounting'],
      'wire',
    );
  });

  test('a component of your own keeps unknown numbers out', () {
    final record = ownRecord(
      {'id': 'F1'},
      'Caricatore 20:1!',
      {'turns_ratio': .05},
      estimated: true,
    );
    expect(record['id'], 'user-caricatore-20-1');
    expect(record['category'], 'magnetics');
    final values = record['electrical_characteristics'] as Map;
    expect(values.keys, ['turns_ratio']);
    expect(values['turns_ratio']['provenance'], 'ESTIMATED');
    expect(values['turns_ratio']['method'], isNotEmpty);
    expect(
      ownRecord(
        {'id': 'Q1', 'model': 'germanium-pnp'},
        'x y',
        {},
        estimated: false,
      )['subtype'],
      'pnp',
    );
  });
}

void dialogTests() {
  testWidgets('the library window lists, searches and saves', (t) async {
    final sent = <String>[];
    LibrarySelection? chosen;
    await t.pumpWidget(
      MaterialApp(
        theme: TapeTheme.dark,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => chosen = await showDialog<LibrarySelection>(
              context: context,
              builder: (_) => LibraryDialog(
                part: const {'id': 'F1'},
                error: (e) => '$e',
                post: (op, data) async {
                  sent.add(op);
                  if (op == 'save_library_component') {
                    return {'id': data['record']['id']};
                  }
                  return {
                    'total': 1,
                    'components': [
                      {
                        'id': 'x-1',
                        'name': 'X 1',
                        'manufacturer': '',
                        'origin': 'catalog',
                        'has_card': false,
                        'estimated': 0,
                      },
                    ],
                  };
                },
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(find.text('X 1'), findsOneWidget);
    await t.tap(find.text('New, my own'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('library-name')), 'mio');
    await t.enterText(
      find.byKey(const ValueKey('library-field-turns_ratio')),
      '0,05',
    );
    for (var i = 0; i < 3; i++) {
      final field = find.byKey(ValueKey('library-size-$i'));
      await t.ensureVisible(field);
      await t.enterText(field, '40');
    }
    await t.pumpAndSettle();
    await t.tap(find.text('Save and use'));
    await t.pumpAndSettle();
    expect(sent, ['search_library', 'save_library_component']);
    expect(chosen?.id, 'user-mio');
    expect(t.takeException(), isNull);
  });

  testWidgets('a transformer asks only for its missing values', (t) async {
    LibrarySelection? chosen;
    await t.pumpWidget(
      MaterialApp(
        theme: TapeTheme.dark,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => chosen = await showDialog<LibrarySelection>(
              context: context,
              builder: (_) => LibraryDialog(
                part: const {'id': 'F1'},
                error: (e) => '$e',
                post: (op, data) async => {
                  'total': 1,
                  'components': [
                    {
                      'id': 'lundahl-ll1620',
                      'name': 'LL1620',
                      'manufacturer': 'Lundahl',
                      'origin': 'catalog',
                      'has_card': false,
                      'estimated': 0,
                      'missing_values': ['value', 'secondary_ohms'],
                    },
                  ],
                },
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.tap(find.text('LL1620 · Lundahl'));
    await t.pumpAndSettle();
    expect(
      find.text(
        'Core saturation, hysteresis and core losses are not simulated.',
      ),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.text('Primary inductance (H)'), findsOneWidget);
    expect(find.text('Secondary winding resistance (Ω)'), findsOneWidget);
    await t.tap(find.text('Link transformer'));
    await t.pumpAndSettle();
    expect(chosen, isNull);
    await t.enterText(find.byKey(const ValueKey('library-link-value')), '12,5');
    await t.enterText(
      find.byKey(const ValueKey('library-link-secondary_ohms')),
      '0.1',
    );
    await t.tap(find.text('Link transformer'));
    await t.pumpAndSettle();
    expect(chosen?.id, 'lundahl-ll1620');
    expect(chosen?.values, {'value': 12.5, 'secondary_ohms': .1});
  });
}
