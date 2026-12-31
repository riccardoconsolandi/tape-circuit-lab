import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/design_system/controls.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/themes.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';
import 'package:tape_circuit_lab/library_inspector.dart';

void main() {
  testWidgets('narrow inspector filters, searches, links and unlinks', (
    t,
  ) async {
    const models = [
      {'id': 'onsemi-2n3904', 'name': '2N3904', 'manufacturer': 'onsemi'},
      {'id': 'nxp-bc547', 'name': 'BC547', 'manufacturer': 'NXP'},
      {
        'id': 'nxp-partial',
        'name': 'Partial',
        'manufacturer': 'NXP',
        'missing_values': ['breakdown_voltage'],
      },
      {
        'id': 'nxp-reference',
        'name': 'Reference only',
        'manufacturer': 'NXP',
        'consult_only': 'no model',
      },
    ];
    final choices = <String?>[];
    final requests = <Map<String, dynamic>>[];
    Map<String, dynamic> part = {'id': 'Q1', 'model': 'npn'};
    var revision = 4;
    await t.pumpWidget(
      MaterialApp(
        theme: TapeTheme.dark,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 190,
              child: SingleChildScrollView(
                child: StatefulBuilder(
                  builder: (context, update) => LibraryInspector(
                    part: part,
                    revision: revision,
                    disabled: false,
                    post: (op, data) async {
                      if (op == 'get_library_component') {
                        return {
                          'record': {
                            'manufacturer': 'NXP',
                            'electrical_characteristics': {
                              'vceo': {'max': 45, 'unit': 'V'},
                            },
                            'sources': [
                              {
                                'title': 'BC547 datasheet',
                                'url': 'https://example.test/BC547.pdf',
                              },
                            ],
                          },
                          'library': {
                            'simulation': 'Simulated with a generic model',
                          },
                        };
                      }
                      requests.add(data);
                      final maker = data['manufacturer'];
                      final query = data['query'] as String;
                      final matches = models
                          .where(
                            (row) =>
                                (maker == null ||
                                    row['manufacturer'] == maker) &&
                                '${row['name']}'.toLowerCase().contains(
                                  query.toLowerCase(),
                                ),
                          )
                          .toList();
                      return {
                        'components': matches,
                        'total': matches.length,
                        'available': models.length,
                        'manufacturers': ['NXP', 'onsemi'],
                      };
                    },
                    choose: (row) async => update(() {
                      choices.add(row?['id'] as String?);
                      part = {
                        ...part,
                        'device': row?['id'],
                        'device_name': row?['name'],
                      };
                      revision++;
                    }),
                    error: (e) => '$e',
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Generic component'), findsOneWidget);
    expect(find.text('Reference only · NXP'), findsNothing);
    expect(find.text('2N3904 · onsemi'), findsOneWidget);
    expect(find.text('Need more values'), findsOneWidget);
    expect(find.textContaining('Missing: '), findsOneWidget);

    await t.tap(find.text('All manufacturers'));
    await t.pumpAndSettle();
    await t.tap(find.text('NXP').last);
    await t.pumpAndSettle();
    expect(requests.last['manufacturer'], 'NXP');
    expect(find.text('2N3904 · onsemi'), findsNothing);

    final search = find.byKey(const ValueKey('inspector-library-query'));
    await t.enterText(search, 'no match');
    await t.pump(const Duration(milliseconds: 250));
    await t.pumpAndSettle();
    expect(find.text('No matching models'), findsOneWidget);
    await t.enterText(search, 'bc54');
    await t.pump(const Duration(milliseconds: 250));
    await t.pumpAndSettle();
    expect(requests.last['query'], 'bc54');
    await t.tap(find.byKey(const ValueKey('inspector-library-nxp-bc547')));
    await t.pumpAndSettle();
    expect(find.text('Current component · BC547'), findsOneWidget);
    const url = 'https://example.test/BC547.pdf';
    expect(find.textContaining(url), findsNothing);
    final selected = t.widget<TapePressable>(
      find.byKey(const ValueKey('inspector-library-nxp-bc547')),
    );
    expect(selected.selected, isTrue);
    expect(selected.onPressed, isNotNull);
    await t.tap(find.byKey(const ValueKey('inspector-library-nxp-bc547')));
    expect(choices, ['nxp-bc547']);
    final clipboard = <Object?>[];
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') clipboard.add(call.arguments);
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });
    final datasheet = find.text('Datasheet');
    await t.ensureVisible(datasheet);
    await t.tap(datasheet);
    await t.pumpAndSettle();
    expect(clipboard, [
      {'text': url},
    ]);
    final characteristics = find.text('Electrical characteristics');
    await t.ensureVisible(characteristics);
    await t.tap(characteristics);
    await t.pumpAndSettle();
    expect(find.text('VCEO · max 45 V'), findsOneWidget);
    final generic = find.byKey(const ValueKey('inspector-library-generic'));
    await t.ensureVisible(generic);
    await t.tap(generic);
    await t.pumpAndSettle();
    expect(choices, ['nxp-bc547', null]);
    expect(find.text('Generic component'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
