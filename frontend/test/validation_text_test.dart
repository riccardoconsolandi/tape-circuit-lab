import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/design_system/backend_messages.dart';
import 'package:tape_circuit_lab/l10n/app_localizations_it.dart';
import 'package:tape_circuit_lab/physical_editor/validation_text.dart';

void main() {
  final l = AppLocalizationsIt();
  String tr(String s) => backendText('it', s);
  test('board check is readable, grouped and keeps computed numbers', () {
    final text = validationReport(
      l,
      {
        'errors': [],
        'warnings': [
          'V1: template dimensions and polarity require bench verification',
          'R1: template dimensions and polarity require bench verification',
          'Verify the actual specimen, transient stress, insulation and thermal derating before assembly',
        ],
        'rating_screen': {
          'node_span_V': 9.0,
          'components': {
            'Q1': {
              'V_ab': 3.4327,
              'V_ac': 4.0933,
              'V_bc': .66058,
              'peak_terminal_A': .00086605,
              'mean_W': .0035232,
            },
          },
        },
      },
      'ok',
      tr,
    );
    expect(text, contains('Q1: fino a 4.093 V'));
    expect(text, contains('866.1 µA'));
    expect(text, contains('3.523 mW'));
    expect(text, contains('V1, R1: dimensioni'));
    expect(text, isNot(contains('{')));
    expect(text, isNot(contains('template')));
    expect(text, isNot(contains('Verify')));
  });
  test('problems come first and are translated', () {
    final text = validationReport(
      l,
      {
        'errors': ['Short between base, out at A1, A2'],
        'warnings': [],
      },
      'x',
      tr,
    );
    expect(text, contains('Problemi da correggere\n• Corto tra'));
  });
  test('every warning and problem of the board check has Italian text', () {
    for (final message in [
      'Unnecessary jumper A1–B1',
      'Unknown terminal X1.a',
      'Short between base, out at A1, A2',
      'Missing connection on out between A1 / B2',
      'Disconnected terminal R1.a',
      'Hazard: nominal node voltage span 30 V exceeds 24 V',
      'Hazard: the source magnitudes add up to 254 V, above 24 V',
      'Hazard: tube circuit. Anode supplies are usually high enough to kill',
      'Hazard: mains-powered circuit. Use a certified isolated supply, a fuse and protective earth',
      'Hazard: solder only, on a board rated for these voltages and currents. Common perfboard and stripboard are not rated: the layout shown is for study',
      'Breadboard excluded for dangerous voltages. Solder on a board rated for the voltage and current of the circuit',
      'T1: socket pinout and dimensions unverified, check the datasheet',
      'J1: connector current and dissipation unmodelled; cannot verify entered or catalog ratings',
      'A1: supply polarity reversed or zero',
      'A1: nominal supply voltage 3 V below documented operating minimum 7 V',
      'A1: generic powered amplifier model lacks vendor electrical fidelity',
      'C1: nominal peak terminal current screened; transient stresses require review',
      'Empty schematic',
      'Hazard: F1 winding-ratio voltage estimate exceeds 24 V',
      'R1: no corresponding schematic part',
      'Q1: pinout, polarity or orientation inconsistent',
      'F1: verify both winding AC and transient voltages, insulation and real isolation independently',
      'R1: template dimensions and polarity require bench verification',
      'R1 overlaps R2',
      'Occupied or excluded hole A1',
    ]) {
      expect(tr(message), isNot(message));
      expect(tr(message), isNot(contains(' between ')));
    }
  });

  test('terminals carry the letters of the schematic symbol', () {
    expect(terminalNames('out: Q1.a / R3.b, P2.c'), 'out: Q1.C / R3.b, P2.W');
    expect(
      terminalNames(tr('Missing connection on out between Q1.a / R3.b')),
      'Collegamento mancante su out tra Q1.C / R3.b',
    );
  });
}
