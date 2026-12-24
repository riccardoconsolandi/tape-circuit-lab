import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/external_access.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';

void main() {
  testWidgets('access starts off, defaults to reading and can be revoked', (
    t,
  ) async {
    final calls = <Map>[];
    var state = <String, dynamic>{
      'enabled': false,
      'mode': 'read',
      'address': '127.0.0.1:8765',
      'calls': 0,
      'recent': [],
      'adapter':
          'exec "\$HOME/Library/Application Support/TAPE Circuit Lab/mcp"',
    };
    final seen = <bool>[];
    await t.pumpWidget(
      MaterialApp(
        locale: const Locale('it'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: ExternalAccessDialog(
          onChanged: (s) => seen.add(s['enabled'] == true),
          send: (data) async {
            calls.add(data);
            if (data['action'] == 'enable') {
              state = {...state, 'enabled': true, 'mode': data['mode']};
            } else if (data['action'] == 'disable') {
              state = {...state, 'enabled': false};
            }
            return state;
          },
        ),
      ),
    );
    await t.pump();
    expect(find.text('Accesso esterno disattivato'), findsOneWidget);
    // The path contains spaces: both snippets must keep it quoted.
    expect(
      find.textContaining(
        r'exec \"$HOME/Library/Application Support/TAPE Circuit Lab/mcp\"',
      ),
      findsNWidgets(2),
    );
    await t.tap(find.byKey(const ValueKey('access-switch')));
    await t.pump();
    await t.pump();
    expect(calls.last, {'action': 'enable', 'mode': 'read'});
    expect(find.text('Accesso esterno attivo'), findsOneWidget);
    await t.tap(find.text('Anche modificare il progetto'));
    await t.pump();
    await t.pump();
    expect(calls.last, {'action': 'enable', 'mode': 'edit'});
    await t.tap(find.byKey(const ValueKey('access-switch')));
    await t.pump();
    await t.pump();
    expect(calls.last, {'action': 'disable'});
    expect(seen.last, false);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('the activity list shows twenty requests with time and detail', (
    t,
  ) async {
    final at = DateTime(2026, 12, 23, 9, 5, 7).millisecondsSinceEpoch ~/ 1000;
    final rows = [
      {
        'operation': 'add_component',
        'status': 200,
        'revision': 24,
        'detail': '+R2',
        'time': at,
      },
      for (var i = 0; i < 18; i++)
        {
          'operation': 'job',
          'status': 200,
          'revision': 24,
          'detail': 'done',
          'time': at,
        },
      {
        'operation': 'value',
        'status': 403,
        'revision': 3,
        'detail': 'External access is read-only',
        'time': at,
      },
    ];
    await t.pumpWidget(
      MaterialApp(
        locale: const Locale('it'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: ExternalAccessDialog(
          onChanged: (_) {},
          send: (_) async => {
            'enabled': true,
            'mode': 'read',
            'address': '127.0.0.1:8765',
            'calls': 20,
            'recent': rows,
            'adapter': 'exec tape',
          },
        ),
      ),
    );
    await t.pump();
    expect(find.text('09:05:07  add_component  200  REV 24'), findsOneWidget);
    expect(find.text('+R2'), findsOneWidget);
    expect(find.text('09:05:07  job  200  REV 24'), findsNWidgets(18));
    final last = find.text('09:05:07  value  403  REV 3');
    await t.scrollUntilVisible(
      last,
      200,
      scrollable: find
          .ancestor(of: last, matching: find.byType(Scrollable))
          .first,
    );
    expect(t.getRect(last).bottom, lessThan(t.view.physicalSize.height));
    await t.pumpWidget(const SizedBox());
  });
}
