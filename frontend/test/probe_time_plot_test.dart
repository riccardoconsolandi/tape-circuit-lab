import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/interactive_lab/probe_time_plot.dart';

Map<String, dynamic> reply({
  List<String> probes = const ['vin', 'out'],
  List<List<num>>? rows,
}) => {
  'mode': 'tran',
  'revision': 5,
  'probes': probes,
  'options': {'waveform': 'sine', 'frequency': 1000, 'amplitude': 1},
  'rows':
      rows ??
      [
        [0.0, 0.0, 0.0],
        [0.00025, 1.0, -0.5],
        [0.0005, 0.0, 0.0],
        [0.00075, -1.0, 0.5],
        [0.001, 0.0, 0.0],
      ],
};

Widget host(Map<String, dynamic>? result) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: SizedBox(
        width: 280,
        height: 170,
        child: ProbeTimePlot(result: result),
      ),
    ),
  ),
);

final plot = find.byKey(const ValueKey('probe-time-plot'));

List<Rect> traces(WidgetTester tester) {
  final bounds = <Rect>[];
  expect(
    plot,
    paints..everything((method, args) {
      if (method == #drawPath) bounds.add((args[0] as Path).getBounds());
      return true;
    }),
  );
  return bounds;
}

void main() {
  test('reads time and one voltage column per probe', () {
    final s = ProbeTimeSeries.fromResult(reply());
    expect(s.nodes, ['vin', 'out']);
    expect(s.time, [0.0, 0.00025, 0.0005, 0.00075, 0.001]);
    expect(s.voltages, hasLength(2));
    expect(s.voltages[1], [0.0, -0.5, 0.0, 0.5, 0.0]);
  });

  test('rejects foreign or malformed results', () {
    for (final bad in <Map<String, dynamic>>[
      {...reply(), 'mode': 'ac'},
      reply(rows: []),
      reply(
        rows: [
          [0, 1],
        ],
      ),
      reply(probes: const []),
      {
        'mode': 'tran',
        'probes': ['out'],
      },
      reply(
        rows: [
          [0, double.nan, 0],
        ],
      ),
    ]) {
      expect(() => ProbeTimeSeries.fromResult(bad), throwsFormatException);
    }
  });

  testWidgets('names the nodes, the stimulus and the revision', (tester) async {
    await tester.pumpWidget(host(reply()));
    expect(find.text('vin'), findsOneWidget);
    expect(find.text('out'), findsOneWidget);
    expect(find.text('sine 1 kHz · 1 V · rev 5'), findsOneWidget);
    expect(plot, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('both traces share one voltage scale and fill the width', (
    tester,
  ) async {
    await tester.pumpWidget(host(reply()));
    final b = traces(tester);
    final width = tester.getSize(plot).width;
    expect(b, hasLength(2));
    // Output swings half as much as the input, so its trace is half as tall.
    expect(b[1].height / b[0].height, closeTo(0.5, 0.02));
    expect(b[1].center.dy, closeTo(b[0].center.dy, 0.5));
    for (final r in b) {
      // Margins follow the labels, and the test font is far wider than the real one.
      expect(r.width, greaterThan(width * 0.6));
      expect(r.left, greaterThanOrEqualTo(20));
      expect(r.right, lessThanOrEqualTo(width));
    }
  });

  testWidgets('a single probe and a flat signal are drawn safely', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        reply(
          probes: const ['vin'],
          rows: [
            [0, 2],
            [0.001, 2],
          ],
        ),
      ),
    );
    expect(traces(tester), hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('one time sample does not produce NaN coordinates', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        reply(
          rows: [
            [0, 1, 2],
          ],
        ),
      ),
    );
    for (final r in traces(tester)) {
      expect(r.left.isFinite && r.right.isFinite, isTrue);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('no data is never plotted', (tester) async {
    await tester.pumpWidget(host(null));
    expect(find.text('No measurement'), findsOneWidget);
    expect(plot, findsNothing);
    await tester.pumpWidget(host({'mode': 'ac_transfer'}));
    expect(find.text('No measurement'), findsOneWidget);
  });
}
