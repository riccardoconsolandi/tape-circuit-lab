import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/interactive_lab/probe_panel.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';

Map<String, dynamic> reply({List<List<num?>>? rows}) => {
  'mode': 'ac_transfer',
  'revision': 7,
  'input_node': 'vin',
  'output_node': 'out',
  'rows':
      rows ??
      [
        [10, 1, 0, 1, 0, 1.0, 0.0, 0.0],
        [100, 1, 0, 0.9, -0.3, 0.95, -0.45, -18.0],
        [1000, 1, 0, 0.2, -0.4, 0.45, -7.0, -63],
      ],
};

Widget host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

ProbePanel panel({
  ProbeStatus status = ProbeStatus.ready,
  Map<String, dynamic>? result,
  String? error,
  VoidCallback? onClose,
  ValueChanged<Offset>? onMove,
  ValueChanged<Offset>? onResize,
  Size size = const Size(280, 200),
}) => ProbePanel(
  title: 'R1 · b',
  status: status,
  result: result,
  error: error,
  size: size,
  onClose: onClose ?? () {},
  onMove: onMove ?? (_) {},
  onResize: onResize ?? (_) {},
);

final plot = find.byKey(const ValueKey('probe-plot'));

void main() {
  group('ProbeSeries', () {
    test('reads frequency, gain dB and phase columns', () {
      final s = ProbeSeries.fromResult(reply());
      expect(s.frequency, [10, 100, 1000]);
      expect(s.gainDb, [0.0, -0.45, -7.0]);
      expect(s.phaseDeg, [0.0, -18.0, -63.0]);
      expect(s.measured, 3);
    });

    test('keeps undefined gain as null instead of zero', () {
      final s = ProbeSeries.fromResult(
        reply(
          rows: [
            [10, 0, 0, 0, 0, null, null, null],
            [100, 1, 0, 1, 0, 1, 0, 0],
          ],
        ),
      );
      expect(s.gainDb, [null, 0.0]);
      expect(s.phaseDeg, [null, 0.0]);
      expect(s.measured, 1);
    });

    test('rejects foreign or malformed results', () {
      expect(
        () => ProbeSeries.fromResult({...reply(), 'mode': 'ac'}),
        throwsFormatException,
      );
      expect(
        () => ProbeSeries.fromResult(reply(rows: [])),
        throwsFormatException,
      );
      expect(
        () => ProbeSeries.fromResult(
          reply(
            rows: [
              [10, 1, 0],
            ],
          ),
        ),
        throwsFormatException,
      );
      expect(
        () => ProbeSeries.fromResult({'mode': 'ac_transfer'}),
        throwsFormatException,
      );
    });
  });

  testWidgets('ready panel names nodes and revision and draws a plot', (
    tester,
  ) async {
    await tester.pumpWidget(host(panel(result: reply())));
    expect(find.text('R1 · b'), findsOneWidget);
    expect(find.text('vin → out · rev 7'), findsOneWidget);
    expect(plot, findsOneWidget);
    expect(tester.getSize(find.byType(ProbePanel)), const Size(280, 200));
    expect(tester.takeException(), isNull);
  });

  testWidgets('pending hides the old trace', (tester) async {
    await tester.pumpWidget(
      host(panel(status: ProbeStatus.pending, result: reply())),
    );
    expect(find.text('Measuring…'), findsOneWidget);
    expect(plot, findsNothing);
  });

  testWidgets('failure shows the error and no plot', (tester) async {
    await tester.pumpWidget(
      host(
        panel(
          status: ProbeStatus.failed,
          error: 'Unknown input node',
          result: reply(),
        ),
      ),
    );
    expect(find.text('Unknown input node'), findsOneWidget);
    expect(plot, findsNothing);
  });

  testWidgets('missing, invalid or unobserved data is never plotted', (
    tester,
  ) async {
    await tester.pumpWidget(host(panel()));
    expect(find.text('No measurement'), findsOneWidget);
    await tester.pumpWidget(host(panel(result: {'mode': 'ac'})));
    expect(find.text('No measurement'), findsOneWidget);
    await tester.pumpWidget(
      host(
        panel(
          result: reply(
            rows: [
              [10, 0, 0, 0, 0, null, null, null],
            ],
          ),
        ),
      ),
    );
    expect(find.text('Gain unavailable: input not observed'), findsOneWidget);
    expect(plot, findsNothing);
  });

  testWidgets('close, drag and resize report to the owner', (tester) async {
    var closed = 0;
    var moved = Offset.zero;
    var resized = Offset.zero;
    await tester.pumpWidget(
      host(
        panel(
          result: reply(),
          onClose: () => closed++,
          onMove: (d) => moved += d,
          onResize: (d) => resized += d,
        ),
      ),
    );
    await tester.drag(find.text('R1 · b'), const Offset(60, 40));
    expect(moved.dx, greaterThan(0));
    expect(moved.dy, greaterThan(0));
    await tester.drag(
      find.byKey(const ValueKey('probe-resize')),
      const Offset(50, 30),
    );
    expect(resized.dx, greaterThan(0));
    expect(resized.dy, greaterThan(0));
    await tester.tap(find.byKey(const ValueKey('probe-close')));
    expect(closed, 1);
  });

  testWidgets('a small panel does not overflow', (tester) async {
    await tester.pumpWidget(
      host(panel(result: reply(), size: const Size(160, 110))),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('both traces span the plot width, not a single pixel', (
    tester,
  ) async {
    await tester.pumpWidget(host(panel(result: reply())));
    final bounds = <Rect>[];
    expect(
      find.descendant(of: plot, matching: find.byType(SizedBox)),
      findsOneWidget,
    );
    expect(
      plot,
      paints..everything((method, args) {
        if (method == #drawPath) bounds.add((args[0] as Path).getBounds());
        return true;
      }),
    );
    final width = tester.getSize(plot).width;
    expect(bounds, hasLength(2));
    for (final b in bounds) {
      expect(b.left, greaterThanOrEqualTo(30));
      // Margins follow the labels, and the test font is far wider than the real one.
      expect(b.width, greaterThan(width * 0.6));
      expect(b.right, lessThanOrEqualTo(width));
    }
  });

  testWidgets('the panel can be resized in every state', (tester) async {
    for (final status in ProbeStatus.values) {
      await tester.pumpWidget(host(panel(status: status)));
      expect(find.byKey(const ValueKey('probe-resize')), findsOneWidget);
    }
  });

  testWidgets('a phase wrap is not drawn as a vertical jump', (tester) async {
    await tester.pumpWidget(
      host(
        panel(
          result: reply(
            rows: [
              [10, 1, 0, 1, 0, 1, 0, 170],
              [100, 1, 0, 1, 0, 1, -1, 179],
              [1000, 1, 0, 1, 0, 1, -2, -179],
              [10000, 1, 0, 1, 0, 1, -3, -170],
            ],
          ),
        ),
      ),
    );
    var moves = 0;
    expect(
      plot,
      paints..everything((method, args) {
        if (method == #drawPath) {
          moves += (args[0] as Path).computeMetrics().length;
        }
        return true;
      }),
    );
    expect(moves, 3, reason: 'one gain segment and two phase segments');
  });

  testWidgets('follows the app language and shows a candidate block', (
    tester,
  ) async {
    Widget italian(Widget child) => MaterialApp(
      locale: const Locale('it'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: Center(child: child)),
    );
    await tester.pumpWidget(
      italian(
        panel(status: ProbeStatus.failed, error: 'Ground cannot be measured'),
      ),
    );
    await tester.pump();
    expect(find.text('La massa non può essere misurata'), findsOneWidget);
    await tester.pumpWidget(
      italian(
        panel(
          result: {
            ...reply(),
            'topology': {
              'status': 'candidate',
              'kind': 'rc_lowpass',
              'witnesses': ['R1', 'C1'],
            },
          },
        ),
      ),
    );
    expect(find.text('Possibile passa-basso RC (R1, C1)'), findsOneWidget);
    await tester.pumpWidget(
      italian(
        panel(
          result: {
            ...reply(),
            'topology': {'status': 'ambiguous', 'kind': null, 'witnesses': []},
          },
        ),
      ),
    );
    expect(find.textContaining('passa-basso'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('axis labels are readable', () {
    expect(probeLabel(-0.00001, 'dB'), '0 dB');
    expect(probeLabel(-75.964, 'dB'), '-76 dB');
    expect(probeLabel(-0.36, '°'), '-0.4°');
    expect(probeLabel(1, 'Hz'), '1 Hz');
    expect(probeLabel(1000000, 'Hz'), '1 MHz');
    expect(probeLabel(1591.5, 'Hz'), '1.6 kHz');
    expect(probeLabel(.01, 'V'), '10 mV');
    expect(probeLabel(-.0000125, 'V'), '-12.5 µV');
    expect(probeLabel(.99, 'V'), '990 mV');
    expect(probeLabel(.99999, 'V'), '1 V');
    expect(probeLabel(1e-12, 'V'), '0 V');
    expect(probeLabel(4.95, 'V'), '5 V');
  });

  test('a node without signal is told from an input without signal', () {
    Map<String, dynamic> answer(Object? gain) => {
      'mode': 'ac_transfer',
      'rows': [
        [10.0, 1.0, 0.0, 0.0, 0.0, gain, null, null],
        [100.0, 1.0, 0.0, 0.0, 0.0, gain, null, null],
      ],
    };
    expect(ProbeSeries.fromResult(answer(0.0)).silent, isTrue);
    expect(ProbeSeries.fromResult(answer(null)).silent, isFalse);
  });
}
