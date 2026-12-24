import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/ui_text.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';
import 'package:tape_circuit_lab/main.dart';

const report = {
  'signal_V': .7,
  'noise_V': 1e-5,
  'hum_V': 1e-3,
  'snr_db': 96.9,
  'snr_hum_db': 56.9,
  'lines': [
    [1000, .7, 'signal'],
    [2000, .01, 'harmonic'],
    [50, .001, 'hum'],
  ],
};
final spectrum = <String, dynamic>{
  'mode': 'spectrum',
  'probe': 'out',
  'revision': 3,
  'frequency_scale': 'log',
  'rows': [
    for (var f = 10.0; f <= 1e5; f *= 1.1) [f, 1e-7],
  ],
  'noise_report': report,
};

void main() {
  test('the figures name the ratios with their unit', () {
    final m = metricsOf(spectrum);
    expect(m['Signal to noise dB'], 96.9);
    expect(m['Signal to noise and hum dB'], 56.9);
    expect(measuredFigure('Signal to noise dB', 96.94), (
      'Signal to noise',
      '96.9 dB',
    ));
  });

  test('a response has the disturbances, not the signal, as lines', () {
    expect(plotLines(spectrum), hasLength(3));
    expect(
      plotLines({
        'mode': 'ac',
        'noise_report': report,
        'disturbance': {
          'rows': [],
          'lines': [
            [50, .01, 'hum'],
          ],
        },
      }),
      [(50.0, .01, 'hum')],
    );
    expect(plotLines({'mode': 'ac'}), isEmpty);
  });

  testWidgets('the pointer names the line it is on', (t) async {
    t.view.physicalSize = const Size(900, 400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: PlotPanel(data: spectrum)),
      ),
    );
    await t.pumpAndSettle();
    final painter = t
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((w) => w.painter)
        .whereType<Plot>()
        .single;
    expect(painter.read!(1000), contains('Signal · 1 kHz'));
    expect(painter.read!(50), contains('Hum · 50 Hz: -60.0 dBV'));
    expect(painter.read!(300), contains('-140.0 dBV'));
    expect(t.takeException(), isNull);
  });
}
