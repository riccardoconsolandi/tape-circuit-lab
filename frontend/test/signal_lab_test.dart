import 'dart:ui' show ViewFocusDirection, ViewFocusEvent, ViewFocusState;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/dialog.dart';
import 'package:tape_circuit_lab/design_system/themes.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';
import 'package:tape_circuit_lab/lab.dart';

/// Backend stand-in: it records requests and answers with fixed figures.
class Backend {
  final calls = <(String, Map<String, dynamic>)>[];
  Map<String, dynamic> job = {'status': 'running'};
  int revision = 14;

  Future<LabMap> call(String op, LabMap data) async {
    calls.add((op, data));
    return switch (op) {
      'start' => {'job': 'j1'},
      'job' => job,
      'state' => {'revision': revision},
      _ => {},
    };
  }

  Map<String, dynamic> get options =>
      calls.lastWhere((c) => c.$1 == 'start').$2['options'];
}

const fft = {
  'mode': 'fft',
  'thd_percent': 12.5,
  'thdn_percent': 12.6,
  'snr_db': 60.0,
  'harmonics': [1.0, .125],
  'cycle_drift': 0.0,
};

void main() {
  final l = lookupAppLocalizations(const Locale('en'));
  late Backend backend;
  final results = <LabMap>[];
  final errors = <String>[];

  Future<void> open(
    WidgetTester t, {
    LabMap? audio,
    LabMap? result,
    List<String> ids = const ['V1', 'V2', 'R1'],
  }) async {
    t.view.physicalSize = const Size(1200, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    backend = Backend();
    results.clear();
    errors.clear();
    await t.pumpWidget(
      MaterialApp(
        theme: TapeTheme.dark,
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => SignalLabDialog(
                post: backend.call,
                revision: 14,
                probe: 'out',
                circuit: {
                  'parts': [
                    for (final id in ids) {'id': id},
                  ],
                },
                result: result,
                boardKey: GlobalKey(),
                plotKey: GlobalKey(),
                schematicSvg: (_, _) => '<svg/>',
                onResult: results.add,
                onError: errors.add,
                audioOptions: audio,
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
  }

  Finder field(String key) => find.descendant(
    of: find.byKey(ValueKey('lab-$key')),
    matching: find.byType(EditableText),
  );
  Future<void> choose(WidgetTester t, String mode) async {
    await t.ensureVisible(find.byKey(ValueKey('lab-mode-$mode')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(ValueKey('lab-mode-$mode')));
    await t.pumpAndSettle();
  }

  Future<void> run(WidgetTester t, Map<String, dynamic> result) async {
    await t.tap(find.text(l.labRun));
    await t.pump();
    backend.job = {'status': 'done', 'result': result};
    await t.pump(const Duration(milliseconds: 250));
    await t.pumpAndSettle();
  }

  testWidgets('FFT sends every setting with the expected types', (t) async {
    await open(t);
    await t.enterText(field('frequency'), '1k');
    await t.enterText(field('amplitude'), '0,5');
    await t.ensureVisible(find.text(l.labAdvancedGroup));
    await t.pumpAndSettle();
    await t.tap(find.text(l.labAdvancedGroup));
    await t.pumpAndSettle();
    await t.enterText(field('band'), '20k');
    await t.ensureVisible(find.text(l.labScalePower));
    await t.pumpAndSettle();
    await t.tap(find.text(l.labScalePower));
    await t.pumpAndSettle();
    await run(t, fft);
    expect(backend.options, {
      'source': 'V1',
      'amplitude': .5,
      'offset': 0.0,
      'frequency': 1000.0,
      'warmup_cycles': 24,
      'window': 'hann',
      'harmonics': 10,
      'scale': 'power',
      'band_hz': 20000.0,
    });
    expect(backend.options['frequency'], isA<double>());
    expect(find.text('12.50 %'), findsOneWidget);
    expect(find.text(l.labDone), findsOneWidget);
    expect(results.single['mode'], 'fft');
  });

  testWidgets('only the parameters of the chosen analysis are shown', (
    t,
  ) async {
    await open(t, ids: const ['V1', 'Q1']);
    expect(find.text('384'), findsOneWidget);
    expect(field('frequency2'), findsNothing);
    await t.enterText(field('warmup'), '100');
    await t.pump();
    await choose(t, 'imd');
    expect(field('frequency2'), findsOneWidget);
    expect(field('warmup'), findsNothing);
    await run(t, {
      'products': {
        'f2-f1': {'frequency': 100, 'amplitude': .1},
      },
      'imd_percent': 1.0,
    });
    expect(backend.options, {
      'source': 'V1',
      'amplitude': 1.0,
      'offset': 0.0,
      'frequency1': 1000,
      'frequency2': 1100,
    });
    await choose(t, 'symbolic');
    expect(field('amplitude'), findsNothing);
    await choose(t, 'fft');
    expect(find.text('100'), findsOneWidget, reason: 'the value is kept');
  });

  testWidgets('values out of range explain themselves and stop the run', (
    t,
  ) async {
    await open(t);
    bool enabled() =>
        t.widget<TapePrimaryButton>(find.byType(TapePrimaryButton)).onPressed !=
        null;
    expect(enabled(), isTrue);
    await t.enterText(field('amplitude'), 'abc');
    await t.pump();
    expect(find.text(l.optInvalid), findsOneWidget);
    expect(enabled(), isFalse);
    await t.enterText(field('amplitude'), '200');
    await t.pump();
    expect(find.text(l.labRange('> 0', '100')), findsOneWidget);
    await t.enterText(field('amplitude'), '1');
    await choose(t, 'imd');
    await t.enterText(field('frequency2'), '900');
    await t.pump();
    expect(find.text(l.labToneOrder), findsOneWidget);
    expect(enabled(), isFalse);
    // The other analysis does not use that field.
    await choose(t, 'fft');
    expect(enabled(), isTrue);
  });

  testWidgets('a running simulation can be cancelled, not closed', (t) async {
    await open(t);
    await t.tap(find.text(l.labRun));
    await t.pump();
    await t.pump(const Duration(milliseconds: 250));
    expect(find.text(l.labRunning), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.textContaining('%'), findsNothing);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pump(const Duration(milliseconds: 250));
    expect(find.byType(SignalLabDialog), findsOneWidget);
    await t.tap(find.text(l.labCancelJob));
    await t.pump();
    expect(backend.calls.last.$1, anyOf('cancel', 'job'));
    expect(backend.calls.any((c) => c.$1 == 'cancel'), isTrue);
    backend.job = {'status': 'cancelled'};
    await t.pump(const Duration(milliseconds: 250));
    await t.pumpAndSettle();
    expect(find.text(l.labCancelled), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.byType(SignalLabDialog), findsNothing);
  });

  testWidgets('Escape closes the window after an export', (t) async {
    // The save panel of the system takes the keyboard while the pressed
    // button is disabled, so the focus cannot return to it.
    exportSink = (name, bytes) async {
      for (final state in [ViewFocusState.unfocused, ViewFocusState.focused]) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        t.binding.handleViewFocusChanged(
          ViewFocusEvent(
            viewId: t.view.viewId,
            state: state,
            direction: ViewFocusDirection.undefined,
          ),
        );
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
      return name;
    };
    addTearDown(() => exportSink = null);
    await open(t);
    // The field in use disappears with its tab and takes the focus away.
    await t.tap(field('amplitude'));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('lab-section-export')));
    await t.pumpAndSettle();
    await t.tap(find.text('.json').first);
    await t.pumpAndSettle();
    expect(find.text(l.labSaved('circuit.json')), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.byType(SignalLabDialog), findsNothing);
  });

  testWidgets('Escape closes a window that lost the keyboard', (t) async {
    await open(t);
    FocusManager.instance.rootScope.requestScopeFocus();
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.byType(SignalLabDialog), findsNothing);
  });

  testWidgets('a result of an older revision is never shown as current', (
    t,
  ) async {
    await open(t);
    backend.revision = 15;
    await run(t, fft);
    expect(find.text(l.labStale), findsOneWidget);
    expect(find.text('12.50 %'), findsNothing);
    expect(results, isEmpty);
  });

  testWidgets('same loudness changes only the playback volume', (t) async {
    const channel = MethodChannel('tape/window');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final played = <(String, dynamic)>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      played.add((call.method, call.arguments));
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await open(
      t,
      result: {
        'mode': 'audio',
        'revision': 14,
        'dry': 'AAAA',
        'wet': 'AAAA',
        'raw_wav': 'AAAA',
        'rate': 48000,
        'frames': 3,
        'peak': .5,
        'gain': .95,
        'dc': 0.0,
        'level_match': {'dry': .25, 'wet': 1.0},
      },
    );
    await t.tap(find.byKey(const ValueKey('lab-section-audio')));
    await t.pumpAndSettle();
    Future<double> volumeOf(String button) async {
      played.clear();
      await t.ensureVisible(find.text(button));
      await t.tap(find.text(button));
      await t.pumpAndSettle();
      return (played.lastWhere((c) => c.$1 == 'play').$2['volume'] as num)
          .toDouble();
    }

    expect(await volumeOf(l.labDry), closeTo(.35, 1e-9));
    played.clear();
    await t.ensureVisible(find.byKey(const Key('level-match')));
    await t.tap(find.byKey(const Key('level-match')));
    await t.pumpAndSettle();
    expect(played.single.$1, 'volume', reason: 'applies to what is playing');
    expect(played.single.$2, closeTo(.35 * .25, 1e-9));
    expect(await volumeOf(l.labDry), closeTo(.35 * .25, 1e-9));
    expect(await volumeOf(l.labWet), closeTo(.35, 1e-9));
  });

  testWidgets('a saved WAV brings back its settings', (t) async {
    await open(
      t,
      audio: {
        'wav': 'AAAA',
        'amplitude': .25,
        'start_frame': 7,
        'frames': 480,
        'channel': 'left',
        'remove_dc': false,
        'source': 'V2',
        'oversampling': 4,
        'output_rate': 44100,
        'source_ohms': 7500.0,
      },
    );
    await t.tap(find.byKey(const ValueKey('lab-section-audio')));
    await t.pumpAndSettle();
    await t.tap(find.text(l.labResimulate));
    await t.pump();
    expect(backend.options, {
      'source': 'V2',
      'amplitude': .25,
      'offset': 0.0,
      'channel': 'left',
      'start_frame': 7,
      'frames': 480,
      'remove_dc': false,
      'oversampling': 4,
      'output_rate': 44100,
      'source_ohms': 7500.0,
      'wav': 'AAAA',
    });
    backend.job = {'status': 'error', 'error': 'boom'};
    await t.pump(const Duration(milliseconds: 250));
    await t.pumpAndSettle();
    expect(find.text('boom'), findsOneWidget);
    expect(
      t.widget<TapeStatusIndicator>(find.byType(TapeStatusIndicator)).tone,
      TapeTone.error,
    );
  });

  testWidgets('a WAV loaded by the run is part of its settings', (t) async {
    const channel = MethodChannel('tape/window');
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      channel,
      (call) async => call.method == 'open' ? Uint8List.fromList([1, 2]) : null,
    );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await open(t);
    await t.tap(find.byKey(const ValueKey('lab-section-audio')));
    await t.pumpAndSettle();
    await t.tap(find.text(l.labLoad));
    await t.pump();
    backend.job = {
      'status': 'done',
      'result': {
        'mode': 'audio',
        'revision': 14,
        'dry': 'AAAA',
        'wet': 'AAAA',
        'raw_wav': 'AAAA',
        'rate': 48000,
        'frames': 3,
        'peak': .5,
        'gain': .95,
        'dc': 0.0,
      },
    };
    await t.pump(const Duration(milliseconds: 250));
    await t.pumpAndSettle();
    expect(find.text('500 mV'), findsWidgets);
    expect(find.text(l.labResultStale), findsNothing);
    await t.enterText(field('amplitude'), '2');
    await t.pumpAndSettle();
    expect(find.text(l.labResultStale), findsOneWidget);
  });

  testWidgets('export names the file written in the chosen folder', (t) async {
    Object? reply = 'circuit (1).json';
    final messenger = t.binding.defaultBinaryMessenger;
    const channel = MethodChannel('tape/window');
    Uint8List? bytes;
    messenger.setMockMethodCallHandler(channel, (call) async {
      bytes = call.arguments['bytes'];
      return reply;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await open(t);
    await t.tap(find.byKey(const ValueKey('lab-section-export')));
    await t.pumpAndSettle();
    expect(find.text(l.labNoResult), findsOneWidget);
    await t.tap(find.text(l.labCircuitJson));
    await t.pumpAndSettle();
    expect(find.text(l.labSaved('circuit (1).json')), findsOneWidget);
    expect(bytes, isNotEmpty);
    reply = null;
    await t.tap(find.text(l.labCircuitJson));
    await t.pumpAndSettle();
    expect(find.text(l.labCancelled), findsOneWidget);
  });

  testWidgets('the engine ceiling is not shown as a measured ratio', (t) async {
    await open(t);
    await run(t, {...fft, 'snr_db': 400.0});
    expect(find.text(l.labSnrNone), findsOneWidget);
    expect(find.textContaining('400'), findsNothing);
  });

  testWidgets('figures survive other actions and say when they are old', (
    t,
  ) async {
    await open(t);
    await run(t, fft);
    expect(find.text('12.50 %'), findsOneWidget);
    // Another analysis has its own figures.
    await choose(t, 'imd');
    expect(find.text('12.50 %'), findsNothing);
    expect(find.text(l.labResultNone), findsOneWidget);
    await choose(t, 'fft');
    expect(find.text('12.50 %'), findsOneWidget);
    expect(find.text(l.labResultStale), findsNothing);
    await t.enterText(field('amplitude'), '2');
    await t.pumpAndSettle();
    expect(find.text(l.labResultStale), findsOneWidget);
    // A failed run changes the status, not the figures already measured.
    await t.tap(find.text(l.labRun));
    await t.pump();
    backend.job = {'status': 'error', 'error': 'boom'};
    await t.pump(const Duration(milliseconds: 250));
    await t.pumpAndSettle();
    expect(find.text('boom'), findsOneWidget);
    expect(errors, ['boom'], reason: 'the simulation console reports it');
    expect(find.text('12.50 %'), findsOneWidget);
    expect(find.text(l.labResultStale), findsOneWidget);
  });

  testWidgets('the keyboard reaches tabs, cards and the main action', (
    t,
  ) async {
    await open(t);
    bool on(Finder f) => Focus.of(t.element(f)).hasPrimaryFocus;
    final seen = <String>[];
    for (var i = 0; i < 40; i++) {
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pump();
      final focused = FocusManager.instance.primaryFocus!.context!;
      for (final (name, finder) in [
        ('tab', find.byKey(const ValueKey('lab-section-audio'))),
        ('imd', find.byKey(const ValueKey('lab-mode-imd'))),
        ('frequency', find.byKey(const ValueKey('lab-frequency'))),
        ('run', find.byType(TapePrimaryButton)),
      ]) {
        var inside = false;
        focused.visitAncestorElements((e) {
          if (e == t.element(finder)) inside = true;
          return !inside;
        });
        if (inside && !seen.contains(name)) seen.add(name);
      }
      if (seen.lastOrNull == 'imd' && !seen.contains('used')) {
        await t.sendKeyEvent(LogicalKeyboardKey.space);
        await t.pumpAndSettle();
        seen.add('used');
        expect(field('frequency2'), findsOneWidget);
      }
    }
    expect(seen, ['tab', 'imd', 'used', 'frequency', 'run']);
    expect(on(find.text('open')), isFalse, reason: 'focus stays inside');
  });
}
