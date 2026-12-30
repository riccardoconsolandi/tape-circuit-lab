import 'dart:io';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'dart:math' as math;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';
import 'package:tape_circuit_lab/design_system/ui_text.dart';
import 'package:tape_circuit_lab/main.dart';
import 'package:tape_circuit_lab/physical_editor/editor.dart';

class _LocalBinding extends AutomatedTestWidgetsFlutterBinding {
  @override
  bool get overrideHttpClient => false;
}

void main() {
  if (Platform.environment['TAPE_EDITOR_TEST'] != 'isolated') {
    test(
      'Live editor integration',
      () {},
      skip: 'Use scripts/test-editor.sh to run on isolated data',
    );
    return;
  }
  _LocalBinding();
  testWidgets(
    'Build RC, run ngspice, change R1 via MCP, verify live update and reopen',
    (t) async {
      t.view.physicalSize = const Size(1280, 920);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(const ProviderScope(child: Lab()));
      Future<void> wait(String text, {int attempts = 150}) async {
        for (int i = 0; i < attempts; i++) {
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await t.pump(const Duration(milliseconds: 20));
          if (find.textContaining(text).evaluate().isNotEmpty) return;
        }
        fail(
          'Waiting for $text. ${t.widgetList<Text>(find.textContaining("Revision")).map((e) => e.data)}',
        );
      }

      Future<void> tap(String text) async {
        await t.tap(find.text(text).first);
        await t.pump();
      }

      // Simulated clicks all carry time zero, which reads as a double click.
      var clock = Duration.zero;
      Future<void> clickLater(Offset at) async {
        clock += const Duration(seconds: 1);
        final mouse = await t.createGesture();
        await mouse.down(at, timeStamp: clock);
        await mouse.up(timeStamp: clock + const Duration(milliseconds: 50));
      }

      // The square test font is far wider than the real one: the panel wraps
      // more, and a field can be below the edge of its scroll view.
      Future<void> tapField(String text) async {
        await t.ensureVisible(find.text(text).first);
        await t.pump();
        await tap(text);
      }

      Future<void> apply(String value) async {
        await t.pumpAndSettle();
        await t.enterText(find.byType(EditableText), value);
        await tap('Apply');
        await t.pumpAndSettle();
      }

      int rev = 0;
      Future<void> changed() async {
        await wait('Revision ${++rev}');
        await wait('Ready');
      }

      await wait('Ready');
      await tap('View ▾');
      await t.pumpAndSettle();
      await tap('Getting started');
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const ValueKey('help-search')), 'pinout');
      await t.pumpAndSettle();
      expect(find.textContaining('Always check pinout'), findsOneWidget);
      await tap('Close');
      await t.pumpAndSettle();
      expect(find.textContaining('Revision 0'), findsOneWidget);
      Future<void> fileMenu(String item) async {
        await tap('File ▾');
        await t.pumpAndSettle();
        await t.tap(find.text(item).last);
        await t.pumpAndSettle();
      }

      Future<void> startNew() async {
        await fileMenu('New');
        await t.tap(find.text('New').last);
        await t.pump();
      }

      await startNew();
      await changed();
      final offset = t.getTopLeft(find.byType(InteractiveViewer));
      Future<void> click(double x, double y) async {
        await t.tapAt(offset + Offset(x, y));
        await t.pump();
      }

      await tap('Sources');
      for (final (kind, x) in [('V', 100.0), ('R', 300.0), ('C', 500.0)]) {
        await tap(kind);
        await click(x, 180);
        await changed();
        if (kind != 'R') {
          await tap('Rotate');
          await changed();
        }
        if (kind == 'V') {
          await tapField('nv1a');
          await apply('vin');
          await changed();
        }
        if (kind == 'R') {
          await tapField('1 kΩ');
          await apply('10000');
          await changed();
          await tapField('nr1b');
          await apply('out');
          await changed();
        }
      }
      await tap('GND');
      await click(100, 220);
      await changed();
      await click(500, 220);
      await changed();
      await tap('Wire');
      await click(100, 140);
      await click(260, 180);
      await changed();
      await click(340, 180);
      await click(500, 140);
      await changed();
      await tap('Select');
      await click(500, 140);
      Future<void> measure(double r) async {
        await tap('AC');
        await wait('1201 samples');
        final plot = t
            .widgetList<CustomPaint>(find.byType(CustomPaint))
            .map((w) => w.painter)
            .whereType<Plot>()
            .single;
        final rows = plot.data['rows'] as List;
        expect(plot.data['probe'], 'out');
        final limit = math.sqrt(.5);
        final j = rows.indexWhere((row) => row[1] < limit);
        final a = rows[j - 1], b = rows[j];
        final fc = a[0] + (limit - a[1]) * (b[0] - a[0]) / (b[1] - a[1]);
        debugPrint('Flutter R1=$r fc=$fc Hz');
        expect(fc * 2 * math.pi * r * 1e-7, closeTo(1, 3e-5));
      }

      await measure(10000);
      // The results can take the whole work area and give it back.
      Finder plots() =>
          find.byWidgetPredicate((w) => w is CustomPaint && w.painter is Plot);
      final small = t.getSize(plots()).height;
      await tap('Enlarge');
      await t.pumpAndSettle();
      expect(t.getSize(plots()).height, greaterThan(small * 1.5));
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(t.getSize(plots()).height, small);
      expect(find.text('Enlarge'), findsOneWidget);
      await tap('Language ▾');
      await t.pumpAndSettle();
      await tap('Italiano');
      await t.pumpAndSettle();
      expect(find.text('Schema'), findsOneWidget);
      expect(find.textContaining('1201 campioni'), findsOneWidget);
      await tap('Simulazione ▾');
      await t.pumpAndSettle();
      await tap('Modelli');
      await t.pumpAndSettle();
      expect(find.text('Catalogo dei modelli'), findsOneWidget);
      // The dialog button is localized with the rest of the interface.
      await tap('Chiudi');
      await t.pumpAndSettle();
      expect(find.textContaining('1201 campioni'), findsOneWidget);
      await tap('Lingua ▾');
      await t.pumpAndSettle();
      await tap('English');
      await t.pumpAndSettle();
      expect(find.text('Schematic'), findsOneWidget);
      expect(find.textContaining('1201 samples'), findsOneWidget);
      // Navigate through each real board editor and return to the same trace.
      for (final (id, label) in [
        ('breadboard', 'Breadboard'),
        ('perfboard', 'Perfboard'),
        ('stripboard', 'Stripboard'),
      ]) {
        await t.tap(find.byKey(ValueKey('workspace-$id')));
        await t.pump();
        await wait('Generate $label Layout');
        expect(find.byKey(const ValueKey('schematic-library')), findsNothing);
      }
      await tap('View ▾');
      await t.pumpAndSettle();
      await tap('Split view on or off');
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('schematic-library')), findsOneWidget);
      expect(find.byType(InteractiveViewer), findsOneWidget);
      await tap('View ▾');
      await t.pumpAndSettle();
      await tap('Split view on or off');
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('schematic-library')), findsNothing);
      await t.tap(find.byKey(const ValueKey('workspace-schematic')));
      await t.pump();
      expect(find.byType(InteractiveViewer), findsOneWidget);
      expect(find.byKey(const ValueKey('schematic-library')), findsOneWidget);
      expect(find.textContaining('1201 samples'), findsOneWidget);
      final proc = await t.runAsync(
        () => Process.run('../scripts/test-editor.sh', ['--measure']),
      );
      expect(proc!.exitCode, 0, reason: '${proc.stderr}');
      debugPrint(proc.stdout);
      await changed();
      expect(find.textContaining('1201 samples'), findsNothing);
      await click(300, 180);
      expect(find.text('20 kΩ'), findsOneWidget);
      await measure(20000);
      await tap('Save');
      await apply('rc_live');
      await wait('Saved');
      await startNew();
      await changed();
      await tap('File ▾');
      await t.pumpAndSettle();
      await t.tap(find.text('Open').last);
      await wait('Open a saved project');
      await t.pumpAndSettle();
      await tap('rc_live');
      await changed();
      await measure(20000);
      await t.pumpAndSettle();
      // The results panel took part of the canvas: every terminal is still in
      // sight, because the automatic fit follows the available area.
      final area = find.byType(InteractiveViewer);
      final canvas = t.widget<InteractiveViewer>(area);
      final shown = Offset.zero & t.getSize(area);
      final drawn = t
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((w) => w.painter)
          .whereType<Board>()
          .single
          .parts;
      for (final p in drawn) {
        for (final k in pins(p)) {
          final q = MatrixUtils.transformPoint(
            canvas.transformationController!.value,
            pin(p, k),
          );
          expect(shown.contains(q), isTrue, reason: '${p['id']}.$k at $q');
        }
      }
      // Intercept the OS picker and fullscreen window transition. Capture actual editor export bytes.
      final files = <String, Uint8List>{};
      const channel = MethodChannel('tape/window');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'toggle') return null;
        if (call.method == 'save') {
          files[call.arguments['name']] = call.arguments['bytes'];
          return true;
        }
        throw UnsupportedError(call.method);
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await tap('Signal Lab');
      await t.pumpAndSettle();
      await tap('Export');
      for (final entry in {
        'Circuit JSON': 'circuit.json',
        'Schematic SVG': 'schematic.svg',
        'Plot SVG': 'plot.svg',
        'Data CSV': 'data.csv',
        'Report JSON': 'analysis.json',
        'Netlist': 'simulation.cir',
        'Plot PNG': 'plot.png',
        'Schematic PNG': 'schematic.png',
      }.entries) {
        await t.ensureVisible(find.text(entry.key));
        await t.pumpAndSettle();
        await tap(entry.key);
        await wait('Saved ${entry.value}', attempts: 300);
        final data = files[entry.value]!;
        if (entry.value.endsWith('.png')) {
          expect(
            data.take(8),
            orderedEquals([137, 80, 78, 71, 13, 10, 26, 10]),
          );
          final bytes = ByteData.sublistView(data);
          debugPrint(
            '${entry.value} ${bytes.getUint32(16)} × ${bytes.getUint32(20)}',
          );
          expect(bytes.getUint32(16), greaterThanOrEqualTo(3840));
        }
      }
      String content(String name) => utf8.decode(files[name]!);
      expect(content('schematic.svg'), contains('20 kΩ'));
      expect(content('plot.svg'), contains('polyline'));
      expect(content('simulation.cir'), contains('R1 vin out 20000'));
      expect(content('data.csv').split('\n'), hasLength(1201));
      expect(jsonDecode(content('analysis.json'))['result']['revision'], rev);
      expect(jsonDecode(content('circuit.json'))['parts'], hasLength(3));
      await tap('Close');
      await t.pumpAndSettle();
      Board board() => t
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((w) => w.painter)
          .whereType<Board>()
          .single;
      List parts() => board().parts;
      await tap('Present');
      await t.pumpAndSettle();
      await tap('Annotate');
      await apply('H(s) = 1/(1+sRC)');
      await changed();
      expect(board().notes, 'H(s) = 1/(1+sRC)');
      // The opened circuit is fitted to the window: tap through its transform.
      final viewer = t.widget<InteractiveViewer>(
        find.byType(InteractiveViewer),
      );
      Offset at(Offset scene) =>
          t.getTopLeft(find.byType(InteractiveViewer)) +
          MatrixUtils.transformPoint(
            viewer.transformationController!.value,
            scene,
          );
      final r1 = parts().firstWhere((p) => p['id'] == 'R1');
      await clickLater(at(center(r1)));
      await t.pump();
      expect(board().selected, 'R1');
      await clickLater(at(pin(r1, 'b')));
      await t.pump();
      expect(board().wire, 'out');
      await tap('TRAN');
      await wait('Play transient');
      final initial = board().readings()['out']!;
      await tap('Play transient');
      await t.pump(const Duration(seconds: 2));
      final b = board();
      expect(b.progress, greaterThan(0));
      final rows = b.experiment!['rows'] as List;
      final time = rows.first[0] + b.progress * (rows.last[0] - rows.first[0]);
      final sample = rows.lastWhere((row) => row[0] <= time);
      expect(
        b.readings()['out'],
        startsWith('${sample[1].toStringAsPrecision(5)} V'),
      );
      expect(b.readings()['out'], isNot(initial));
      debugPrint(
        'Present R1 out ${b.notes} $initial -> ${b.readings()["out"]}',
      );
      await tap('Exit');
      await t.pumpAndSettle();
      final client = ProviderScope.containerOf(
        t.element(find.byType(Lab)),
        listen: false,
      ).read(api);
      await t.pumpWidget(const SizedBox());
      client.close(force: true);
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await t.pump(const Duration(seconds: 30));
    },
  );

  testWidgets(
    'Select all, flip, copy and delete a group on the real backend keep the BJT bias',
    (t) async {
      t.view.physicalSize = const Size(1280, 920);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(const ProviderScope(child: Lab()));
      Future<void> wait(String text, {int attempts = 250}) async {
        for (int i = 0; i < attempts; i++) {
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await t.pump(const Duration(milliseconds: 20));
          if (find.textContaining(text).evaluate().isNotEmpty) return;
        }
        fail(
          'Waiting for $text; screen: ${t.widgetList<Text>(find.byType(Text)).map((e) => e.data).whereType<String>().where((x) => x.length < 60).take(80).toList()}',
        );
      }

      Future<void> tap(String text) async {
        await t.tap(find.text(text).first);
        await t.pump();
      }

      await wait('Ready');
      final client = ProviderScope.containerOf(
        t.element(find.byType(Lab)),
      ).read(api);
      final state = (await t.runAsync(
        () => client.post('state', data: {}),
      ))!.data;
      await t.runAsync(
        () => client.post(
          'example',
          data: {'revision': state['revision'], 'name': 'bjt'},
        ),
      );
      await wait('Revision ${state["revision"] + 1}');
      Future<double> collectorVolts() async {
        final now = (await t.runAsync(
          () => client.post('state', data: {}),
        ))!.data;
        final r = (await t.runAsync(
          () => client.post(
            'simulate',
            data: {
              'revision': now['revision'],
              'mode': 'op',
              'probe': 'out',
              'options': {},
            },
          ),
        ))!.data;
        final nodes = List<String>.from(r['nodes']);
        return (r['rows'][0][nodes.indexOf('out') + 1] as num).toDouble();
      }

      final baseline = await collectorVolts();
      expect(baseline, closeTo(4.9594, 5e-4));
      final count =
          ((await t.runAsync(
                    () => client.post('state', data: {}),
                  ))!.data['circuit']['parts']
                  as List)
              .length;

      await t.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.keyA);
      await t.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      await t.pumpAndSettle();
      expect(find.text('$count parts selected'), findsOneWidget);

      await tap('Flip H');
      await wait('Revision ${state["revision"] + 2}');
      expect(await collectorVolts(), closeTo(baseline, 1e-9));
      await tap('Flip V');
      await wait('Revision ${state["revision"] + 3}');
      expect(await collectorVolts(), closeTo(baseline, 1e-9));

      await tap('Duplicate');
      await wait('Revision ${state["revision"] + 4}');
      final doubled =
          ((await t.runAsync(
                    () => client.post('state', data: {}),
                  ))!.data['circuit']['parts']
                  as List)
              .length;
      expect(doubled, count * 2);
      await tap('Delete');
      await wait('Revision ${state["revision"] + 5}');
      expect(await collectorVolts(), closeTo(baseline, 1e-9));

      // Results stay in the workspaces: Home does not share its window.
      await tap('OP');
      await wait('Pin trace');
      await tap('Home');
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('Pin trace'), findsNothing);

      // The inspector rotates the part in view, not the hidden symbol.
      Future<Map> circuitNow() async => (await t.runAsync(
        () => client.post('state', data: {}),
      ))!.data['circuit'];
      await t.runAsync(
        () => client.post(
          'generate_perfboard_layout',
          data: {'revision': state['revision'] + 5, 'kind': 'perfboard'},
        ),
      );
      await wait('Revision ${state["revision"] + 6}');
      await tap('Perfboard');
      await t.pump(const Duration(milliseconds: 400));
      t.widget<PhysicalEditor>(find.byType(PhysicalEditor)).select('R1');
      await t.pump(const Duration(milliseconds: 400));
      final before = await circuitNow();
      final rotate = find.text('Rotate').last;
      await t.ensureVisible(rotate);
      await t.tap(rotate);
      await wait('Revision ${state["revision"] + 7}');
      final after = await circuitNow();
      num angle(Map c) =>
          c['layouts']['perfboard']['placements']['R1']['rotation'];
      expect(angle(after), isNot(angle(before)));
      expect(jsonEncode(after['parts']), jsonEncode(before['parts']));
      await t.pumpWidget(const SizedBox());
      client.close(force: true);
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      // Drain WebSocket close and Dio interceptor timers after disposing.
      await t.pump(const Duration(seconds: 30));
    },
  );
  testWidgets('Live revision changes invalidate dashboard and retain WAV', (
    t,
  ) async {
    t.view.physicalSize = const Size(1280, 920);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(const ProviderScope(child: Lab()));
    Future<void> wait(bool Function() check, String description) async {
      for (int i = 0; i < 500; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await t.pump(const Duration(milliseconds: 20));
        if (check()) return;
      }
      fail('Waiting for $description');
    }

    bool contains(String text) =>
        find.textContaining(text).evaluate().isNotEmpty;
    Future<void> tap(String text) async {
      await t.ensureVisible(find.text(text).first);
      await t.pumpAndSettle();
      await t.tap(find.text(text).first);
      await t.pump();
    }

    await wait(() => contains('Ready'), 'editor ready');
    debugPrint('Live test: ready');
    final client = ProviderScope.containerOf(
      t.element(find.byType(Lab)),
    ).read(api);
    Future<dynamic> post(String operation, Map<String, dynamic> data) async =>
        (await t.runAsync(() => client.post(operation, data: data)))!.data;
    var state = await post('state', {});
    state = await post('example', {
      'revision': state['revision'],
      'name': 'rc',
    });
    int revision = state['revision'];
    await wait(() => contains('Revision $revision'), 'example loaded');
    debugPrint('Live test: example');
    int pickerOpens = 0;
    final bytes = File('../examples/calibration.wav').readAsBytesSync();
    final channel = MethodChannel('tape/window');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'open') {
        pickerOpens++;
        return bytes;
      }
      if (call.method == 'stop') return null;
      throw UnsupportedError(call.method);
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tap('Signal Lab');
    await tap('Audio');
    debugPrint('Live test: opened lab');
    await t.pump(const Duration(milliseconds: 350));
    await tap('Load & simulate');
    debugPrint('Live test: clicked load');
    await wait(() => contains('monitor gain'), 'real WAV render');
    debugPrint('Live test: rendered');
    expect(pickerOpens, 1);
    await tap('Close');
    debugPrint('Live test: closed lab');
    await t.pump(const Duration(milliseconds: 350));
    await wait(
      () => contains('Revision ${revision + 1}') && contains('ngspice •'),
      'persistent WAV committed and rendered',
    );
    state = await post('state', {});
    revision = state['revision'];
    expect(state['circuit']['audio']['digest'], isNotNull);
    // Storing the source is no electrical change: the render heard in the lab
    // is kept under the new revision instead of being solved again.
    final kept = t
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((w) => w.painter)
        .whereType<Plot>()
        .single
        .data;
    expect(kept['mode'], 'audio');
    expect(kept['revision'], revision);
    expect(kept['computed_revision'], revision - 1);
    debugPrint('Live test: enabling live');
    state = await post('enable_live_simulation', {
      'revision': revision,
      'modes': ['ac', 'audio'],
      'debounce': 150,
    });
    revision = state['revision'];
    debugPrint('Live test: enabled at $revision');
    await wait(() => contains('Live • WAV audio •'), 'live audio render');
    expect(pickerOpens, 1);
    debugPrint('Live test: initial Live audio passed');
    await tap('Freeze A');
    expect(contains('A rev $revision'), isTrue);
    for (final value in [11000, 15000, 20000]) {
      state = await post('value', {
        'revision': revision,
        'id': 'R1',
        'value': value,
      });
      revision = state['revision'];
      await t.pump(const Duration(milliseconds: 25));
    }
    await wait(
      () => contains('Revision $revision') && contains('Live • WAV audio •'),
      'latest revision audio',
    );
    expect(pickerOpens, 1);
    final plot = t
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((w) => w.painter)
        .whereType<Plot>()
        .single;
    expect(plot.data['revision'], revision);
    expect(plot.data['mode'], 'audio');
    debugPrint('Live test: latest revision audio passed');
    await tap(
      '${analysisName(lookupAppLocalizations(const Locale('en')), 'ac')} •',
    );
    final ac = t
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((w) => w.painter)
        .whereType<Plot>()
        .single;
    expect(ac.data['revision'], revision);
    final rows = ac.data['rows'] as List;
    final nearest = rows.reduce(
      (a, b) => (a[0] - 1000).abs() < (b[0] - 1000).abs() ? a : b,
    );
    expect(
      nearest[1],
      closeTo(1 / math.sqrt(1 + math.pow(2 * math.pi * 1000 * .002, 2)), .0001),
    );
    // Geometry changes preserve the electrical fingerprint. Both analyses must
    // be available under the new revision while retaining their solve revision.
    final previousRevision = revision;
    final relocated = Map<String, dynamic>.from(state['circuit']);
    final moved = relocated['parts'].firstWhere((p) => p['id'] == 'R1');
    moved['x'] += 20;
    state = await post('replace', {'revision': revision, 'circuit': relocated});
    revision = state['revision'];
    await wait(
      () =>
          contains('Revision $revision') &&
          contains('Live • WAV audio •') &&
          contains('cached'),
      'geometry-only change reuses both analyses',
    );
    final cachedAudio = t
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((w) => w.painter)
        .whereType<Plot>()
        .single
        .data;
    expect(cachedAudio['revision'], revision);
    expect(cachedAudio['computed_revision'], previousRevision);
    expect(cachedAudio['cache_hit'], true);
    await tap(
      '${analysisName(lookupAppLocalizations(const Locale('en')), 'ac')} •',
    );
    final cachedAc = t
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((w) => w.painter)
        .whereType<Plot>()
        .single
        .data;
    expect(cachedAc['revision'], revision);
    expect(cachedAc['computed_revision'], previousRevision);
    expect(cachedAc['cache_hit'], true);
    debugPrint(
      'Live test: geometry revision $revision cached AC and WAV from $previousRevision',
    );
    await tap('Signal Lab');
    await wait(() => find.text('Audio').evaluate().isNotEmpty, 'audio tab');
    await tap('Audio');
    await wait(() => contains('Resimulate WAV'), 'stored audio dialog');
    await tap('Resimulate WAV');
    await wait(
      () => contains('monitor gain'),
      'resimulation with retained WAV',
    );
    expect(pickerOpens, 1);
    // The main window has an "Analysis" heading of its own.
    await t.tap(find.byKey(const ValueKey('lab-section-analysis')));
    await t.pump();
    expect(contains('monitor gain'), false);
    await tap('Audio');
    expect(contains('monitor gain'), true);
    await tap('Close');
    await t.pump(const Duration(milliseconds: 350));
    state = await post('state', {});
    state = await post('enable_live_simulation', {
      'revision': state['revision'],
      'modes': ['power'],
      'debounce': 150,
    });
    await wait(() => contains('Live • Power •'), 'live power');
    // Real power data holds nested values: the inspector must still open.
    for (final id in ['C1', 'R1']) {
      final part = (state['circuit']['parts'] as List).firstWhere(
        (p) => p['id'] == id,
      );
      final canvas = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is Board,
      );
      await t.tapAt(
        (t.renderObject(canvas) as RenderBox).localToGlobal(
          center(Map<String, dynamic>.from(part)),
        ),
      );
      await t.pump(const Duration(milliseconds: 500));
      expect(contains('Power and energy · Rev ${state['revision']}'), isTrue);
      expect(find.text('Average power'), findsOneWidget);
      expect(t.takeException(), isNull);
    }
    state = await post('enable_live_simulation', {
      'revision': state['revision'],
      'modes': [],
      'debounce': 150,
    });
    await wait(
      () => contains('Revision ${state['revision']}'),
      'live disabled',
    );
    await t.pump(const Duration(milliseconds: 500));
    await t.pumpWidget(const SizedBox());
    client.close(force: true);
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    // The socket close timer lasts 5 s; the other live tests wait 30 s too.
    await t.pump(const Duration(seconds: 30));
  });
}
