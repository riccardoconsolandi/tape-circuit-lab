part of '../main.dart';

String electrical(Json c) => jsonEncode([
  for (final p in c['parts'])
    {
      for (final k in [
        'id',
        'a',
        'b',
        'c',
        'd',
        'e',
        'f',
        'g',
        'h',
        'i',
        'j',
        'k',
        'l',
        'm',
        'n',
        'o',
        'p',
        'q',
        'r',
        'value',
        'position',
        'law',
        'model',
        'polarized',
        'device',
        'device_name',
        'pinout',
        'footprint',
        'watts',
        'volts',
        'amps',
        'turns_ratio',
        'coupling',
        'primary_ohms',
        'secondary_ohms',
        'heater_ohms',
      ])
        // A reply may write 1 where the stored circuit has 1.0.
        k: p[k] is num ? (p[k] as num).toDouble() : p[k],
    },
]);

List<num> preferred(int n, num nominal) {
  const base = [
    10,
    11,
    12,
    13,
    15,
    16,
    18,
    20,
    22,
    24,
    27,
    30,
    33,
    36,
    39,
    43,
    47,
    51,
    56,
    62,
    68,
    75,
    82,
    91,
  ];
  final decade = math.pow(10, (math.log(nominal) / math.ln10 + 1e-10).floor());
  return [
    for (int i = 0; i < n; i++)
      num.parse(
        (decade *
                (n <= 24
                    ? base[i * 24 ~/ n] / 10
                    : (100 * math.pow(10, i / n)).round() / 100))
            .toStringAsPrecision(4),
      ),
  ];
}

class DialControl extends StatefulWidget {
  final double fraction;
  final ValueChanged<double> commit;
  final bool knob;
  const DialControl(this.fraction, this.commit, {super.key, this.knob = false});
  @override
  State<DialControl> createState() => _DialState();
}

class _DialState extends State<DialControl> {
  double? preview;
  void commit(double v) {
    setState(() => preview = null);
    widget.commit(v);
  }

  @override
  Widget build(BuildContext context) {
    final v = preview ?? widget.fraction;
    return Column(
      children: [
        if (widget.knob)
          GestureDetector(
            onVerticalDragUpdate: (d) =>
                setState(() => preview = (v - d.delta.dy / 150).clamp(0, 1)),
            onVerticalDragEnd: (_) => commit(preview ?? v),
            child: Transform.rotate(
              angle: (v - .5) * math.pi * 1.5,
              child: Container(
                width: 50,
                height: 50,
                alignment: Alignment.topCenter,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: ink,
                  border: Border.all(color: mint),
                ),
                child: Container(width: 3, height: 15, color: amber),
              ),
            ),
          ),
        Slider(
          value: v,
          onChanged: (x) => setState(() => preview = x),
          onChangeEnd: commit,
        ),
        if (widget.knob) Text('${(100 * v).toStringAsFixed(1)}%'),
      ],
    );
  }
}

/// Readable names, with the unit last, for the figures the engine returns.
const _figureNames = {
  'thd_percent': 'THD %',
  'thdn_percent': 'THD+N %',
  'cycle_drift': 'Drift between cycles',
  'peak': 'Peak V',
  'dc': 'DC component V',
  'supplied_W': 'Average supplied power W',
  'absorbed_W': 'Average absorbed power W',
  'peak_W': 'Peak supplied power W',
  'energy_J': 'Supplied energy J',
  'balance_W': 'Power balance error W',
  'rms_V': 'Output RMS voltage V',
  'peak_V': 'Output peak voltage V',
  'crest': 'Crest factor',
  'efficiency': 'Efficiency (output / supplied)',
  'ideal_hours': 'Ideal battery life in hours',
  'minimum_margin_V': 'Smallest margin to the limits V',
};

Map<String, num> metricsOf(Json? d) {
  if (d == null) return {};
  final m = <String, num>{
    for (final key in [
      'thd_percent',
      'thdn_percent',
      'cycle_drift',
      'peak',
      'dc',
    ])
      if (d[key] is num) _figureNames[key]!: d[key],
    // The trace in time with real conditions says how large its noise is.
    if (d['noise_V'] case final num v when d['noise_report'] == null)
      'Noise in the audio band V rms': v,
    for (final group in ['metrics', 'source_A'])
      if (d[group] is Map)
        for (final e in (d[group] as Map).entries)
          if (e.value is num)
            group == 'source_A'
                    ? 'Average current from ${e.key} A'
                    : _figureNames[e.key] ?? '${e.key}':
                e.value,
    if (d['noise_report'] case final Map report)
      for (final e in const {
        'signal_V': 'Signal at the output V rms',
        'noise_V': 'Noise in the audio band V rms',
        'hum_V': 'Hum V rms',
        'distortion_V': 'Harmonics V rms',
        'snr_db': 'Signal to noise dB',
        'snr_hum_db': 'Signal to noise and hum dB',
        'sinad_db': 'Signal to everything else dB',
        'thd_percent': 'THD %',
        'input_noise_V': 'Noise referred to the input V rms',
      }.entries)
        if (report[e.key] case final num v) e.value: v,
    if (d['integrated_noise'] case {'rms_V': final num rms})
      if (d['mode'] == 'noise') 'Integrated noise V rms': rms,
    if (d['waveform_features'] case final Map all)
      if (all[d['probe']] case final Map w)
        for (final e in {
          'mean': 'Mean',
          'peak_to_peak': 'Peak to peak',
          'max_rise_per_s': 'Maximum rise rate per s',
          'max_fall_per_s': 'Maximum fall rate per s',
          'transition_10_90_s': 'Transition 10–90 % s',
          'overshoot_percent': 'Overshoot %',
          'time_near_maximum_percent': 'Time within 1 % of the maximum %',
          'time_near_minimum_percent': 'Time within 1 % of the minimum %',
        }.entries)
          if (w[e.key] case final num v) e.value: v,
    if (d['harmonics'] != null)
      for (final (i, h) in (d['harmonics'] as List).indexed) 'H${i + 1} V': h,
    if (d['mode'] == 'op')
      for (final (i, n) in (d['nodes'] as List).indexed)
        '$n V': d['rows'][0][i + 1],
    if (d['frequency_features'] is Map)
      for (final entry in {
        'lower_half_power_hz': 'Lower half-power vs peak Hz',
        'upper_half_power_hz': 'Upper half-power vs peak Hz',
        'bandwidth_hz': 'Half-power bandwidth Hz',
      }.entries)
        if (d['frequency_features'][entry.key] is num)
          entry.value: d['frequency_features'][entry.key],
  };
  if ([
    'tran',
    'current',
    'audio',
    'dc',
    'impedance',
    'zout',
    'ac',
  ].contains(d['mode'])) {
    final rows = List<dynamic>.of(d['rows'] as List);
    final best = rows.reduce((a, b) => a[1].abs() > b[1].abs() ? a : b);
    m['Largest value'] = best[1].abs();
    m['At horizontal position'] = best[0];
    if (['tran', 'audio', 'current'].contains(d['mode']) && rows.length > 1) {
      double sum = 0;
      for (var i = 1; i < rows.length; i++) {
        final a = rows[i - 1], b = rows[i];
        sum += (a[1] * a[1] + b[1] * b[1]) * (b[0] - a[0]) * .5;
      }
      final rms = math.sqrt(sum / (rows.last[0] - rows.first[0]));
      m['RMS ${d['mode'] == 'current' ? 'A' : 'V'}'] = rms;
      if (rms > 0) m['Crest factor'] = best[1].abs() / rms;
    }
  }
  return m;
}
