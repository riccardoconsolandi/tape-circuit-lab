import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/sheet_areas.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';
import 'package:tape_circuit_lab/main.dart';

void main() {
  test('an area around parts holds them and reaches the exported drawing', () {
    final box = areaAround(const [Offset(200, 200), Offset(400, 300)]);
    expect(box, {'x': 120, 'y': 120, 'width': 360, 'height': 240});
    final parts = [
      {
        'id': 'R1',
        'a': 'in',
        'b': '0',
        'x': 200,
        'y': 200,
        'vertical': false,
        'value': 1000,
        'model': '',
      },
    ];
    final svg = schematicSvg(parts, '', const [], 1.6, 1, [
      {...box, 'name': 'Alimentazione', 'color': 'blue', 'border': 'dashed'},
    ]);
    expect(svg, contains('Alimentazione'));
    expect(svg, contains('stroke-dasharray'));
  });

  testWidgets('a new area needs a name that is not taken', (t) async {
    Map<String, dynamic>? result;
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
            onPressed: () async => result = await showDialog(
              context: context,
              builder: (_) => const AreaDialog(
                initial: {'x': 0, 'y': 0, 'width': 100, 'height': 100},
                taken: {'Ingresso'},
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    FilledButton save() => t.widget(find.byKey(const ValueKey('area-save')));
    await t.enterText(find.byKey(const ValueKey('area-name')), 'Ingresso');
    await t.pump();
    expect(save().onPressed, isNull);
    await t.enterText(find.byKey(const ValueKey('area-name')), 'Filtro');
    await t.pump();
    await t.tap(find.byType(DropdownButton<String>));
    await t.pumpAndSettle();
    await t.tap(find.text('Tratteggiato').last);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('area-save')));
    await t.pumpAndSettle();
    expect(result?['name'], 'Filtro');
    expect(result?['border'], 'dashed');
  });
}
