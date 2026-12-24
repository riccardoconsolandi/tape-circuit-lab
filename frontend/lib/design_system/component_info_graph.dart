import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'component_info_text.dart';
import 'math_text.dart';
import 'si.dart';
import 'tokens.dart';

/// One curve of a lesson, drawn from its formula.
class InfoCurve {
  final Both name;
  final double Function(double x) y;
  const InfoCurve(this.name, this.y);
}

/// A graph of a lesson. Every point comes from [formula] with the values
/// written in [example]: nothing is measured or simulated.
class InfoGraph {
  final Both title, example;
  final String formula, xUnit, yUnit;
  final Both x, y;
  final double x0, x1, y0, y1;
  final bool logX;
  final List<InfoCurve> curves;
  const InfoGraph({
    required this.title,
    required this.example,
    required this.formula,
    required this.x,
    required this.y,
    required this.x0,
    required this.x1,
    required this.y0,
    required this.y1,
    required this.curves,
    this.xUnit = '',
    this.yUnit = '',
    this.logX = false,
  });

  double xAt(double f) =>
      logX ? x0 * math.pow(x1 / x0, f).toDouble() : x0 + (x1 - x0) * f;
}

/// Thermal voltage at 27 °C, the reference temperature of ngspice.
const _vt = .025865;
const _same = ('', '');

double _diode(double v, double i, double n) =>
    i * (math.exp(math.min(v / (n * _vt), 200)) - 1);

InfoCurve _junction(Both name, double i, double n, [double breakdown = 0]) =>
    InfoCurve(
      name,
      (v) =>
          _diode(v, i, n) -
          (breakdown == 0
              ? 0
              : 5e-3 * math.exp(math.min(-(v + breakdown) / _vt, 200))),
    );

InfoGraph _diodes(String? type) {
  const silicon = ('Silicon', 'Silicio');
  if (type == 'zener') {
    return InfoGraph(
      title: ('Current against voltage', 'Corrente in funzione della tensione'),
      example: (
        'Example: breakdown at 5.1 V. On the left the Zener holds its voltage.',
        'Esempio: rottura a 5,1 V. A sinistra lo Zener mantiene la sua tensione.',
      ),
      formula:
          r'I = I_s \left( e^{V / V_T} - 1 \right) - I_{BV} \cdot e^{-\left(V + V_Z\right) / V_T}',
      x: ('Voltage', 'Tensione'),
      y: ('Current', 'Corrente'),
      xUnit: 'V',
      yUnit: 'A',
      x0: -6,
      x1: 2,
      y0: -.02,
      y1: .02,
      curves: [_junction(_same, 1e-14, 1, 5.1)],
    );
  }
  final other = switch (type) {
    'led' => _junction(('Red LED', 'LED rosso'), 1e-20, 1.8),
    'germanium' => _junction(('Germanium', 'Germanio'), 2e-7, 1.3),
    'schottky' => _junction(('Schottky', 'Schottky'), 1e-7, 1.05),
    _ => null,
  };
  return InfoGraph(
    title: ('Current against voltage', 'Corrente in funzione della tensione'),
    example: (
      'With the illustrative parameters of the models of this program, without series resistance.',
      'Con i parametri indicativi dei modelli di questo programma, senza resistenza in serie.',
    ),
    formula: r'I = I_s \left( e^{V / \left(n V_T\right)} - 1 \right)',
    x: ('Voltage', 'Tensione'),
    y: ('Current', 'Corrente'),
    xUnit: 'V',
    yUnit: 'A',
    x0: 0,
    x1: type == 'led' ? 2.4 : 1,
    y0: 0,
    y1: .02,
    curves: [_junction(silicon, 2.5e-9, 1.75), ?other],
  );
}

double _mag(double re, double im) => math.sqrt(re * re + im * im);

/// The graph of a family, or null when a drawing would add nothing.
InfoGraph? infoGraph(String kind, [String? type]) => switch (kind) {
  'R' => InfoGraph(
    title: ('Current against voltage', 'Corrente in funzione della tensione'),
    example: (
      'A straight line: twice the voltage, twice the current.',
      'Una retta: con il doppio della tensione passa il doppio della corrente.',
    ),
    formula: r'I = \frac{V}{R}',
    x: ('Voltage', 'Tensione'),
    y: ('Current', 'Corrente'),
    xUnit: 'V',
    yUnit: 'A',
    x0: 0,
    x1: 10,
    y0: 0,
    y1: .01,
    curves: [
      InfoCurve(('1 kΩ', '1 kΩ'), (v) => v / 1000),
      InfoCurve(('2 kΩ', '2 kΩ'), (v) => v / 2000),
    ],
  ),
  'C' => InfoGraph(
    title: ('Charging through a resistor', 'Carica attraverso un resistore'),
    example: (
      r'Supply of 1 V. Time is counted in time constants, $\tau = R C$.',
      r'Alimentazione di 1 V. Il tempo è contato in costanti di tempo, $\tau = R C$.',
    ),
    formula: r'v = 1 - e^{-t / \tau} \quad i \cdot R = e^{-t / \tau}',
    x: ('Time in units of τ', 'Tempo in unità di τ'),
    y: ('Voltage', 'Tensione'),
    yUnit: 'V',
    x0: 0,
    x1: 5,
    y0: 0,
    y1: 1,
    curves: [
      InfoCurve(('Capacitor', 'Condensatore'), (t) => 1 - math.exp(-t)),
      InfoCurve(('Resistor', 'Resistore'), (t) => math.exp(-t)),
    ],
  ),
  'L' => InfoGraph(
    title: ('Current after switching on', 'Corrente dopo l’accensione'),
    example: (
      r'The current grows little by little up to $V / R$. Time constant $\tau = L / R$.',
      r'La corrente cresce poco alla volta fino a $V / R$. Costante di tempo $\tau = L / R$.',
    ),
    formula:
        r'\frac{i \cdot R}{V} = 1 - e^{-t / \tau} \quad \frac{v_L}{V} = e^{-t / \tau}',
    x: ('Time in units of τ', 'Tempo in unità di τ'),
    y: ('Fraction of the final value', 'Frazione del valore finale'),
    x0: 0,
    x1: 5,
    y0: 0,
    y1: 1,
    curves: [
      InfoCurve(('Current', 'Corrente'), (t) => 1 - math.exp(-t)),
      InfoCurve(('Coil voltage', 'Tensione sulla bobina'), (t) => math.exp(-t)),
    ],
  ),
  'V' => InfoGraph(
    title: ('Voltage under load', 'Tensione sotto carico'),
    example: ('Example: 9 V battery.', 'Esempio: batteria da 9 V.'),
    formula: r'V = E - R_i \cdot I',
    x: ('Current', 'Corrente'),
    y: ('Voltage', 'Tensione'),
    xUnit: 'A',
    yUnit: 'V',
    x0: 0,
    x1: 1,
    y0: 0,
    y1: 10,
    curves: [
      InfoCurve(('Ideal', 'Ideale'), (_) => 9),
      InfoCurve((r'$R_i$ = 2 Ω', r'$R_i$ = 2 Ω'), (i) => 9 - 2 * i),
    ],
  ),
  'I' => InfoGraph(
    title: ('Current under load', 'Corrente sotto carico'),
    example: ('Example: 1 mA source.', 'Esempio: generatore da 1 mA.'),
    formula: r'I = I_s - \frac{V}{R_o}',
    x: ('Voltage', 'Tensione'),
    y: ('Current', 'Corrente'),
    xUnit: 'V',
    yUnit: 'A',
    x0: 0,
    x1: 10,
    y0: 0,
    y1: .0012,
    curves: [
      InfoCurve(('Ideal', 'Ideale'), (_) => .001),
      InfoCurve((r'$R_o$ = 50 kΩ', r'$R_o$ = 50 kΩ'), (v) => .001 - v / 50000),
    ],
  ),
  'D' when type == 'varicap' => InfoGraph(
    title: (
      'Capacitance against voltage',
      'Capacità in funzione della tensione',
    ),
    example: (
      'With 45 pF at rest: more reverse voltage, less capacitance.',
      'Con 45 pF a riposo: più tensione inversa, meno capacità.',
    ),
    formula: r'C = \frac{C_0}{\sqrt{1 + V / 0.75}}',
    x: ('Reverse voltage', 'Tensione inversa'),
    y: ('Capacitance', 'Capacità'),
    xUnit: 'V',
    yUnit: 'F',
    x0: 0,
    x1: 10,
    y0: 0,
    y1: 50e-12,
    curves: [InfoCurve(_same, (v) => 45e-12 / math.sqrt(1 + v / .75))],
  ),
  'D' => _diodes(type),
  'Q' => InfoGraph(
    title: (
      'Collector current against base voltage',
      'Corrente di collettore e tensione di base',
    ),
    example: (
      r'NPN with $I_s$ = 10 fA; germanium with $I_s$ = 10 nA. For a PNP the signs are reversed.',
      r'NPN con $I_s$ = 10 fA; germanio con $I_s$ = 10 nA. Per un PNP i segni sono invertiti.',
    ),
    formula: r'I_C = I_s \cdot e^{V_{BE} / V_T}',
    x: ('Base-emitter voltage', 'Tensione base-emettitore'),
    y: ('Collector current', 'Corrente di collettore'),
    xUnit: 'V',
    yUnit: 'A',
    x0: 0,
    x1: .8,
    y0: 0,
    y1: .01,
    curves: [
      InfoCurve(('Silicon', 'Silicio'), (v) => _diode(v, 1e-14, 1)),
      if (type == 'germanium')
        InfoCurve(('Germanium', 'Germanio'), (v) => _diode(v, 1e-8, 1)),
    ],
  ),
  'J' => InfoGraph(
    title: (
      'Drain current against gate voltage',
      'Corrente di drain e tensione di gate',
    ),
    example: (
      r'N channel with $I_{DSS}$ = 5 mA and $V_P$ = −2 V. For a P channel the signs are reversed.',
      r'Canale N con $I_{DSS}$ = 5 mA e $V_P$ = −2 V. Per un canale P i segni sono invertiti.',
    ),
    formula: r'I_D = I_{DSS} \left( 1 - \frac{V_{GS}}{V_P} \right)^2',
    x: ('Gate-source voltage', 'Tensione gate-source'),
    y: ('Drain current', 'Corrente di drain'),
    xUnit: 'V',
    yUnit: 'A',
    x0: -3,
    x1: 0,
    y0: 0,
    y1: .005,
    curves: [
      InfoCurve(_same, (v) => v < -2 ? 0 : .005 * math.pow(1 + v / 2, 2)),
    ],
  ),
  'M' => InfoGraph(
    title: (
      'Drain current against gate voltage',
      'Corrente di drain e tensione di gate',
    ),
    example: (
      r'N channel with $V_{th}$ = 2 V and K = 10 mA/V². For a P channel the signs are reversed.',
      r'Canale N con $V_{th}$ = 2 V e K = 10 mA/V². Per un canale P i segni sono invertiti.',
    ),
    formula: r'I_D = \frac{1}{2} K \left( V_{GS} - V_{th} \right)^2',
    x: ('Gate-source voltage', 'Tensione gate-source'),
    y: ('Drain current', 'Corrente di drain'),
    xUnit: 'V',
    yUnit: 'A',
    x0: 0,
    x1: 5,
    y0: 0,
    y1: .05,
    curves: [InfoCurve(_same, (v) => v < 2 ? 0 : .005 * (v - 2) * (v - 2))],
  ),
  'P' => InfoGraph(
    title: ('Output against position', 'Uscita in funzione della posizione'),
    example: (
      'Linear track with 1 V across it.',
      'Pista lineare con 1 V ai capi.',
    ),
    formula: r'V_{out} = \frac{x}{1 + x \left(1 - x\right) \frac{R}{R_L}}',
    x: ('Position x', 'Posizione x'),
    y: ('Output', 'Uscita'),
    yUnit: 'V',
    x0: 0,
    x1: 1,
    y0: 0,
    y1: 1,
    curves: [
      InfoCurve(('No load', 'Senza carico'), (x) => x),
      InfoCurve((
        r'Load $R_L = R / 5$',
        r'Carico $R_L = R / 5$',
      ), (x) => x / (1 + 5 * x * (1 - x))),
    ],
  ),
  'U' || 'A' => InfoGraph(
    title: ('Gain against frequency', 'Guadagno in funzione della frequenza'),
    example: (
      'Example of a real op amp: gain-bandwidth product of 1 MHz. More gain, less bandwidth.',
      'Esempio di operazionale reale: prodotto guadagno-banda di 1 MHz. Più guadagno, meno banda.',
    ),
    formula:
        r'G\left(f\right) = \frac{G}{\sqrt{1 + \left( f G / \text{GBW} \right)^2}}',
    x: ('Frequency', 'Frequenza'),
    y: ('Gain in dB', 'Guadagno in dB'),
    xUnit: 'Hz',
    x0: 10,
    x1: 1e6,
    y0: 0,
    y1: 50,
    logX: true,
    curves: [
      for (final g in [100.0, 10.0])
        InfoCurve((
          'G = ${g.toInt()}',
          'G = ${g.toInt()}',
        ), (f) => 20 * math.log(g / _mag(1, f * g / 1e6)) / math.ln10),
    ],
  ),
  'F' => InfoGraph(
    title: ('Primary and secondary', 'Primario e secondario'),
    example: (
      'Example: twice the turns on the primary. The secondary has half the voltage.',
      'Esempio: il doppio delle spire al primario. Il secondario ha metà tensione.',
    ),
    formula: r'v_2 = v_1 \cdot \frac{N_2}{N_1}',
    x: ('Periods', 'Periodi'),
    y: ('Voltage', 'Tensione'),
    yUnit: 'V',
    x0: 0,
    x1: 2,
    y0: -1,
    y1: 1,
    curves: [
      InfoCurve(('Primary', 'Primario'), (t) => math.sin(2 * math.pi * t)),
      InfoCurve((
        'Secondary',
        'Secondario',
      ), (t) => .5 * math.sin(2 * math.pi * t)),
    ],
  ),
  'T' || 'H' => InfoGraph(
    title: (
      'Plate current against plate voltage',
      'Corrente e tensione di placca',
    ),
    example: (
      r'Ideal triode with $\mu$ = 100 and G = 2 $\text{mA/V}^{3/2}$. The more negative the grid, the less current.',
      r'Triodo ideale con $\mu$ = 100 e G = 2 $\text{mA/V}^{3/2}$. Più la griglia è negativa, meno corrente passa.',
    ),
    formula: r'I_a = G \left( V_g + \frac{V_a}{\mu} \right)^{3/2}',
    x: ('Plate voltage', 'Tensione di placca'),
    y: ('Plate current', 'Corrente di placca'),
    xUnit: 'V',
    yUnit: 'A',
    x0: 0,
    x1: 300,
    y0: 0,
    y1: .006,
    curves: [
      for (final g in [0, -1, -2])
        InfoCurve((
          '\$V_g = $g\$ V',
          '\$V_g = $g\$ V',
        ), (v) => .002 * math.pow(math.max(0, g + v / 100), 1.5)),
    ],
  ),
  'Y' => InfoGraph(
    title: (
      'Impedance against frequency',
      'Impedenza in funzione della frequenza',
    ),
    example: (
      'Example: coil of 6.5 Ω and 0.3 mH, resonance at 100 Hz with Q = 3 and a peak of 30 Ω more.',
      'Esempio: bobina da 6,5 Ω e 0,3 mH, risonanza a 100 Hz con Q = 3 e un picco di altri 30 Ω.',
    ),
    formula:
        r'Z = R_e + j \omega L_e + \frac{R_m}{1 + j Q \left( \frac{f}{f_s} - \frac{f_s}{f} \right)}',
    x: ('Frequency', 'Frequenza'),
    y: ('Impedance', 'Impedenza'),
    xUnit: 'Hz',
    yUnit: 'Ω',
    x0: 20,
    x1: 20000,
    y0: 0,
    y1: 40,
    logX: true,
    curves: [
      InfoCurve(_same, (f) {
        final d = 3 * (f / 100 - 100 / f), m = 30 / (1 + d * d);
        return _mag(6.5 + m, 2 * math.pi * f * .3e-3 - m * d);
      }),
    ],
  ),
  'G' => InfoGraph(
    title: ('Pressure and level', 'Pressione e livello'),
    example: (
      'Ten times the pressure adds 20 dB.',
      'Una pressione dieci volte maggiore aggiunge 20 dB.',
    ),
    formula: r'L = 20 \log_{10} \left( \frac{p}{20\,\text{µPa}} \right)',
    x: ('Sound pressure', 'Pressione sonora'),
    y: ('Level in dB SPL', 'Livello in dB SPL'),
    xUnit: 'Pa',
    x0: 1e-4,
    x1: 10,
    y0: 0,
    y1: 120,
    logX: true,
    curves: [InfoCurve(_same, (p) => 20 * math.log(p / 20e-6) / math.ln10)],
  ),
  'N' when type != 'ammeter' => InfoGraph(
    title: ('How much is read', 'Quanto viene letto'),
    example: (
      'The higher the resistance of the source, the more a voltmeter lowers it.',
      'Più è alta la resistenza della sorgente, più il voltmetro ne abbassa la tensione.',
    ),
    formula: r'\frac{V_m}{V} = \frac{R_m}{R_m + R_s}',
    x: ('Source resistance', 'Resistenza della sorgente'),
    y: ('Reading in %', 'Lettura in %'),
    xUnit: 'Ω',
    x0: 1e3,
    x1: 1e8,
    y0: 0,
    y1: 100,
    logX: true,
    curves: [
      InfoCurve((
        r'$R_m$ = 10 MΩ',
        r'$R_m$ = 10 MΩ',
      ), (r) => 100 * 1e7 / (1e7 + r)),
      InfoCurve((
        r'$R_m$ = 100 kΩ',
        r'$R_m$ = 100 kΩ',
      ), (r) => 100 * 1e5 / (1e5 + r)),
    ],
  ),
  _ => null,
};

class InfoGraphView extends StatelessWidget {
  final InfoGraph graph;
  final String locale;
  const InfoGraphView(this.graph, this.locale, {super.key});

  static List<Color> colors(TapeTokens t) => [t.accent, t.warning, t.error];

  @override
  Widget build(BuildContext context) {
    final t = TapeTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          image: true,
          label:
              '${graph.title.of(locale)}. ${plainProse(graph.example.of(locale))} '
              '${plainMath(graph.formula)}',
          child: SizedBox(
            height: 220,
            child: CustomPaint(painter: InfoGraphPainter(graph, locale, t)),
          ),
        ),
        const SizedBox(height: TapeSpace.sm),
        Wrap(
          spacing: TapeSpace.lg,
          runSpacing: TapeSpace.xs,
          children: [
            for (final (i, c) in graph.curves.indexed)
              if (c.name.$1.isNotEmpty)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 14, height: 3, color: colors(t)[i]),
                    const SizedBox(width: TapeSpace.sm),
                    MathProse(c.name.of(locale), style: t.label),
                  ],
                ),
          ],
        ),
      ],
    );
  }
}

class InfoGraphPainter extends CustomPainter {
  final InfoGraph graph;
  final String locale;
  final TapeTokens t;
  const InfoGraphPainter(this.graph, this.locale, this.t);

  void _text(
    Canvas canvas,
    String s,
    Offset at, {
    double ax = 0,
    double ay = 0,
    double max = 400,
  }) {
    final p = TextPainter(
      text: TextSpan(text: s, style: t.description.copyWith(fontSize: 11)),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: math.max(0, max));
    p.paint(canvas, at - Offset(p.width * ax, p.height * ay));
    p.dispose();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final area = Rect.fromLTRB(56, 22, size.width - 14, size.height - 36);
    if (area.width < 20 || area.height < 20) return;
    canvas.drawRect(area, Paint()..color = t.field);
    final grid = Paint()
      ..color = t.border
      ..strokeWidth = 1;
    double down(double y) =>
        area.bottom - (y - graph.y0) / (graph.y1 - graph.y0) * area.height;
    final decades = graph.logX
        ? (math.log(graph.x1 / graph.x0) / math.ln10).round()
        : 0;
    // One line per decade keeps the frequencies round.
    final columns = graph.logX
        ? decades
        : area.width < 300
        ? 2
        : graph.x1 == 5 || graph.x1 == 1
        ? 5
        : 4;
    for (var i = 0; i <= columns; i++) {
      final x = area.left + area.width * i / columns;
      canvas.drawLine(Offset(x, area.top), Offset(x, area.bottom), grid);
      if (graph.logX && area.width / columns < 48 && i.isOdd) continue;
      final value = graph.logX
          ? graph.xAt(i / columns)
          : graph.x0 + (graph.x1 - graph.x0) * i / columns;
      _text(
        canvas,
        siValue(value, graph.xUnit, digits: 3),
        Offset(x, area.bottom + 4),
        ax: i == columns ? 1 : .5,
      );
    }
    for (var i = 0; i <= 4; i++) {
      final v = graph.y0 + (graph.y1 - graph.y0) * i / 4;
      canvas.drawLine(
        Offset(area.left, down(v)),
        Offset(area.right, down(v)),
        grid,
      );
      _text(
        canvas,
        siValue(v, graph.yUnit, digits: 3),
        Offset(area.left - 6, down(v)),
        ax: 1,
        ay: .5,
      );
    }
    _text(canvas, graph.y.of(locale), Offset(area.left, 2), max: area.width);
    _text(
      canvas,
      graph.x.of(locale),
      Offset(area.right, size.height - 16),
      ax: 1,
      max: area.width,
    );
    if (graph.x0 < 0 && graph.x1 > 0) {
      final x = area.left - graph.x0 / (graph.x1 - graph.x0) * area.width;
      canvas.drawLine(
        Offset(x, area.top),
        Offset(x, area.bottom),
        Paint()..color = t.faint,
      );
    }
    canvas.save();
    canvas.clipRect(area);
    for (final (i, curve) in graph.curves.indexed) {
      final path = Path();
      const steps = 400;
      for (var k = 0; k <= steps; k++) {
        final y = down(curve.y(graph.xAt(k / steps)));
        // Far outside the frame only the direction counts.
        final p = Offset(
          area.left + area.width * k / steps,
          y.clamp(area.top - area.height, area.bottom + area.height),
        );
        k == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = InfoGraphView.colors(t)[i]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(InfoGraphPainter old) =>
      old.graph != graph || old.locale != locale || old.t != t;
}
