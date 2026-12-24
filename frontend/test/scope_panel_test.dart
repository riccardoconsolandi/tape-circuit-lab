import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/themes.dart';
import 'package:tape_circuit_lab/interactive_lab/scope_panel.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';

Map<String, dynamic> answer(Map<String, dynamic> data) {
  final o = data['options'] as Map;
  if (data['mode'] == 'scope_floor') {
    return {
      'mode': 'scope_floor',
      'rate': 96000,
      'noise': [for (var i = 0; i < 64; i++) (i.isEven ? 1 : -1) * 1e-4],
      'rows': [
        [1, 1e-6],
        [48000, 1e-6],
      ],
      'noise_V': 1e-4,
      'silent': ['U1'],
      'mains_hz': 50,
      'hum': [for (var i = 0; i < 64; i++) .01 * math.sin(math.pi * i / 32)],
      'hum_lines': [
        [50, .007],
      ],
      'hum_V': .007,
      'warnings': [],
    };
  }
  final f = (o['frequency'] as num).toDouble(), a = o['amplitude'] as num;
  return {
    'mode': 'scope',
    'unit': 'V',
    'frequency': f,
    'period_s': 1 / f,
    'settled': true,
    'input': [for (var i = 0; i < 64; i++) a * math.sin(math.pi * i / 32)],
    'output': [for (var i = 0; i < 64; i++) a / 2 * math.sin(math.pi * i / 32)],
    'lines': [
      [f, a / math.sqrt2, a / 2 / math.sqrt2],
    ],
  };
}

void main() {
  final asked = <Map<String, dynamic>>[];
  Completer<void>? hold;
  Object? refuse;

  Widget host({int revision = 3, bool real = false, String locale = 'en'}) =>
      MaterialApp(
        theme: TapeTheme.dark,
        locale: Locale(locale),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ScopePanel(
            send: (op, data) async {
              asked.add({...data, 'revision': revision});
              await hold?.future;
              if (refuse != null) throw refuse!;
              return answer(data);
            },
            revision: revision,
            probe: 'out',
            parts: const [
              {'id': 'V1', 'value': 1},
              {'id': 'R1', 'value': 1000},
            ],
            real: real,
            hum: real
                ? const {
                    'mains': {
                      'V2': {'rms': 9},
                    },
                  }
                : null,
            onReal: (_) {},
            onClose: () {},
          ),
        ),
      );

  Future<void> size(WidgetTester t, Size s) async {
    t.view.physicalSize = s;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
  }

  setUp(() {
    asked.clear();
    hold = null;
    refuse = null;
  });

  test('notes follow the equal temperament', () {
    expect(nearestNote(440).$1, 'A4');
    expect(nearestNote(262).$1, 'C4');
    expect(nearestNote(82).$1, 'E2');
    expect(nearestNote(262).$2, closeTo(261.63, .01));
  });

  testWidgets('the picture shows gain and peaks of one solution', (t) async {
    await size(t, const Size(1000, 340));
    await t.pumpWidget(host());
    await t.pumpAndSettle();
    expect(asked, hasLength(1));
    expect(
      find.textContaining('−6.0 dB').evaluate().isNotEmpty ||
          find.textContaining('-6.0 dB').evaluate().isNotEmpty,
      isTrue,
    );
    expect(find.textContaining('Output peak to peak  1 V'), findsWidgets);
    expect(t.takeException(), isNull);
  });

  testWidgets('while one runs only the last change is asked next', (t) async {
    await size(t, const Size(1000, 340));
    hold = Completer();
    await t.pumpWidget(host());
    await t.pump();
    final slider = t.widget<Slider>(
      find.byKey(const ValueKey('scope-frequency')),
    );
    for (final v in [.1, .3, .6, .9]) {
      slider.onChanged!(v);
      await t.pump();
    }
    expect(asked, hasLength(1));
    expect(find.textContaining('updating'), findsOneWidget);
    hold!.complete();
    hold = null;
    await t.pumpAndSettle();
    expect(asked, hasLength(2));
    expect(asked.last['options']['frequency'], closeTo(10000, 1000));
    expect(find.textContaining('updating'), findsNothing);
  });

  testWidgets('a new revision of the circuit is solved again', (t) async {
    await size(t, const Size(1000, 340));
    await t.pumpWidget(host());
    await t.pumpAndSettle();
    await t.pumpWidget(host(revision: 4));
    await t.pumpAndSettle();
    expect([for (final a in asked) a['revision']], [3, 4]);
    expect(find.textContaining('Rev 4'), findsOneWidget);
  });

  testWidgets('noise and hum are asked once, and move', (t) async {
    await size(t, const Size(1000, 340));
    await t.pumpWidget(host(real: true));
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
    expect(t.hasRunningAnimations, isTrue);
    t.widget<Slider>(find.byKey(const ValueKey('scope-amplitude'))).onChanged!(
      .9,
    );
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
    expect(asked.where((a) => a['mode'] == 'scope_floor'), hasLength(1));
    expect(asked.where((a) => a['mode'] == 'scope'), hasLength(2));
    expect(find.textContaining('Signal to noise and hum'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a refusal is said once and not asked for ever', (t) async {
    await size(t, const Size(1000, 340));
    refuse = StateError('Set the signal amplitude');
    await t.pumpWidget(host(locale: 'it'));
    await t.pumpAndSettle();
    await t.pumpWidget(host(locale: 'it'));
    await t.pumpAndSettle();
    expect(asked, hasLength(1));
    expect(find.textContaining('ampiezza del segnale'), findsOneWidget);
  });

  testWidgets('it fits a small window in both languages', (t) async {
    for (final locale in ['en', 'it']) {
      await size(t, const Size(520, 200));
      await t.pumpWidget(host(locale: locale));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    }
  });
}
