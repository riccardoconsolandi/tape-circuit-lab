import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/side_panel.dart';
import 'package:tape_circuit_lab/interactive_lab/scope_panel.dart';
import 'package:tape_circuit_lab/main.dart';

class _LocalBinding extends AutomatedTestWidgetsFlutterBinding {
  @override
  bool get overrideHttpClient => false;
}

void main() {
  if (Platform.environment['TAPE_EDITOR_TEST'] != 'isolated') {
    test(
      'Live oscilloscope integration',
      () {},
      skip: 'Use scripts/test-editor.sh to run on isolated data',
    );
    return;
  }
  _LocalBinding();
  final port = Platform.environment['TAPE_PORT'];
  final token = Platform.environment['TAPE_TOKEN'];

  testWidgets('the oscilloscope follows its knobs, the circuit and the mains', (
    t,
  ) async {
    t.view.physicalSize = const Size(1440, 920);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final client = HttpClient();
    addTearDown(client.close);

    Future<Map<String, dynamic>> post(
      String op, [
      Map<String, dynamic> body = const {},
    ]) async => (await t.runAsync(() async {
      final request = await client.postUrl(
        Uri.parse('http://127.0.0.1:$port/api/$op'),
      );
      request.headers.contentType = ContentType.json;
      request.headers.set('Authorization', 'Bearer $token');
      request.write(jsonEncode(body));
      final response = await request.close();
      final text = await response.transform(utf8.decoder).join();
      if (response.statusCode != 200) {
        throw StateError('$op: ${response.statusCode} $text');
      }
      return jsonDecode(text) as Map<String, dynamic>;
    }))!;

    Future<void> until(bool Function() done, String what) async {
      for (var i = 0; i < 400; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await t.pump(const Duration(milliseconds: 25));
        if (done()) return;
      }
      fail('Waiting for $what');
    }

    Map? shown() => t
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((p) => p.painter)
        .whereType<ScopeWavePainter>()
        .firstOrNull
        ?.data;
    // The whole gain of the first line, as ngspice solved it.
    double gain() {
      final line = (shown()!['lines'] as List).first as List;
      return (line[2] as num) / (line[1] as num);
    }

    double lowPass(double ohm, double f) =>
        1 / math.sqrt(1 + math.pow(2 * math.pi * f * ohm * 1e-7, 2));
    Finder key(String k) => find.byKey(ValueKey(k));
    bool still() => find.textContaining('updating').evaluate().isEmpty;
    Future<void> edit(String op, Map<String, dynamic> body) async {
      final now = await post('state');
      await post(op, {'revision': now['revision'], ...body});
    }

    await t.pumpWidget(const ProviderScope(child: Lab()));
    await until(() => key('open-scope').evaluate().isNotEmpty, 'the button');
    await until(
      () => t.widget<SideButton>(key('open-scope')).onPressed != null,
      'the circuit',
    );
    final parts = (await post('state'))['circuit']['parts'] as List;
    double value(String id) =>
        (parts.firstWhere((p) => p['id'] == id)['value'] as num).toDouble();
    expect(value('C1'), 1e-7, reason: 'the stored example is the RC filter');

    await t.ensureVisible(key('open-scope'));
    await t.pump();
    await t.tap(key('open-scope'));
    await until(() => shown() != null && still(), 'the first picture');
    expect(gain(), closeTo(lowPass(value('R1'), 440), .01));

    // The knob: the last position wins and its picture is the right one.
    final knob = t.widget<Slider>(key('scope-frequency'));
    for (final v in [.2, .4, .5, .7]) {
      knob.onChanged!(v);
      await t.pump();
    }
    await until(
      () => still() && (shown()!['frequency'] as num) > 2000,
      'the picture at the last frequency',
    );
    final f = (shown()!['frequency'] as num).toDouble();
    expect(f, closeTo(20 * math.pow(1000, .7), 20));
    expect(gain(), closeTo(lowPass(value('R1'), f), .01));

    // A part changed elsewhere reaches the open oscilloscope.
    await edit('value', {'id': 'R1', 'value': 2 * value('R1')});
    final slower = lowPass(2 * value('R1'), f);
    await until(
      () => still() && (gain() - slower).abs() < .01,
      'the new resistor',
    );

    await t.tap(key('scope-wave'));
    await t.pumpAndSettle();
    await t.tap(find.text('Square').last);
    await until(
      () => still() && shown()!['wave'] == 'square',
      'the square wave',
    );
    final lines = shown()!['lines'] as List;
    expect(
      (lines[1][0] as num) / (lines[0][0] as num),
      closeTo(3, .01),
      reason: 'a square wave has odd harmonics',
    );

    // Noise moves the trace and gives the ratio.
    await t.tap(key('scope-real'));
    await until(
      () => find.textContaining('Signal to noise').evaluate().isNotEmpty,
      'the noise',
    );
    expect(t.takeException(), isNull);

    await t.tap(key('scope-close'));
    await t.pump();
    expect(find.byType(ScopePanel), findsNothing);
    await t.tap(key('real-conditions'));
    await t.pump();
    await t.ensureVisible(key('tut-run-spectrum'));
    await t.pump();
    await t.tap(key('tut-run-spectrum'));
    await t.pumpAndSettle();
    await t.tap(key('analysis-run'));
    Plot? plot() => t
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((p) => p.painter)
        .whereType<Plot>()
        .firstOrNull;
    await until(() => plot() != null, 'the spectrum');
    expect(plot()!.data['mode'], 'spectrum');
    await t.pump(const Duration(milliseconds: 300));
    expect(key('noise-sources'), findsOneWidget);
    expect(t.takeException(), isNull);

    await t.pumpWidget(const SizedBox());
    client.close(force: true);
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    // The socket close timer lasts 5 s, as in the other live tests.
    await t.pump(const Duration(seconds: 30));
  });
}
