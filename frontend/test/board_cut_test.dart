import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';
import 'package:tape_circuit_lab/physical_editor/board_cut.dart';

const plan = {
  'empty': false,
  'cuttable': true,
  'hole_columns': 10,
  'hole_rows': 12,
  'centre_span_mm': [22.86, 27.94],
  'envelope_mm': [25.4, 30.48],
  'finished_mm': [30.48, 35.56],
  'finished_columns': 12,
  'finished_rows': 14,
  'rough_cut_mm': [32.48, 37.56],
  'hole_to_edge_mm': {'left': 3.81, 'right': 3.81, 'top': 3.81, 'bottom': 3.81},
  'cut_sides': ['left', 'right'],
  'cut_needed': true,
  'keep': [1, 12, 1, 14],
  'outline_grid': [0.5, 0.5, 12.5, 14.5],
  'warnings': [
    {
      'code': 'external_parts',
      'items': ['P1'],
    },
    {
      'code': 'margin_limited_by_board',
      'items': ['top'],
    },
  ],
};

void main() {
  Future<List<(String, Map)>> open(
    WidgetTester t, {
    String kind = 'stripboard',
    Object reply = plan,
    Object? refusal,
    void Function(Object?)? done,
  }) async {
    final calls = <(String, Map)>[];
    await t.pumpWidget(
      MaterialApp(
        locale: const Locale('it'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              final outcome = await showDialog<Object>(
                context: context,
                builder: (_) => BoardCutDialog(
                  kind: kind,
                  export: (o) async => calls.add(('export', o)),
                  command: (op, data) async {
                    calls.add((op, data));
                    if (op == 'apply_board_cut' && refusal != null) {
                      throw refusal;
                    }
                    return reply;
                  },
                ),
              );
              done?.call(outcome);
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    return calls;
  }

  testWidgets('shows Italian sizes and warnings without editing', (t) async {
    final calls = await open(t);
    expect(find.text('30,48 × 35,56 mm\n12 × 14 fori'), findsOneWidget);
    expect(find.text('22,86 × 27,94 mm'), findsOneWidget);
    expect(find.textContaining('P1'), findsOneWidget);
    expect(
      find.textContaining('Il margine richiesto non c’è sul lato: sopra'),
      findsOneWidget,
    );
    expect(calls.map((c) => c.$1), everyElement('propose_board_cut'));
  });

  testWidgets('resizing needs a second, explicit confirmation', (t) async {
    Object? outcome;
    final calls = await open(t, done: (v) => outcome = v);
    await t.tap(find.text('Ridimensiona la basetta…'));
    await t.pumpAndSettle();
    expect(calls.where((c) => c.$1 == 'apply_board_cut'), isEmpty);
    await t.tap(find.text('Conferma ridimensionamento'));
    await t.pumpAndSettle();
    final applied = calls.singleWhere((c) => c.$1 == 'apply_board_cut').$2;
    expect(applied['keep'], [1, 12, 1, 14]);
    expect(applied['confirm'], true);
    expect(applied['margin_mm'], 2.54);
    expect(outcome, true);
  });

  testWidgets('changing the margin discards a pending confirmation', (t) async {
    final calls = await open(t);
    await t.tap(find.text('Ridimensiona la basetta…'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('cut-margin')), '5,08');
    await t.pumpAndSettle();
    expect(calls.last.$2['margin_mm'], 5.08);
    expect(find.text('Conferma ridimensionamento'), findsNothing);
    await t.enterText(find.byKey(const ValueKey('cut-margin')), '-1');
    await t.pumpAndSettle();
    expect(find.text('Ridimensiona la basetta…'), findsNothing);
  });

  testWidgets('a refused resize removes the obsolete proposal', (t) async {
    await open(t, refusal: StateError('Revision conflict'));
    await t.tap(find.text('Ridimensiona la basetta…'));
    await t.pumpAndSettle();
    await t.tap(find.text('Conferma ridimensionamento'));
    await t.pumpAndSettle();
    expect(find.textContaining('Revision conflict'), findsOneWidget);
    expect(find.textContaining('30,48'), findsNothing);
  });

  testWidgets('a breadboard only gets compatible sizes', (t) async {
    await open(
      t,
      kind: 'breadboard',
      reply: const {
        'empty': false,
        'cuttable': false,
        'occupied_rows': 21,
        'compatible_presets': [400, 830],
      },
    );
    expect(find.text('400, 830'), findsOneWidget);
    expect(find.text('Ridimensiona la basetta…'), findsNothing);
    expect(find.byKey(const ValueKey('cut-margin')), findsNothing);
  });
}
