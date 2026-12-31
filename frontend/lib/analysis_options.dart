import 'package:material_ui/material_ui.dart';

import 'design_system/dialog.dart';
import 'design_system/si.dart';
import 'l10n/app_localizations.dart';

typedef AnalysisOptions = Map<String, dynamic>;

enum FieldKind { number, integer, choice, part, parts, source, list, points }

/// One option of an analysis. A blank field leaves the backend default in place.
class OptionField {
  const OptionField(
    this.key,
    this.kind,
    this.label, {
    this.unit = '',
    this.initial,
    this.choices = const [],
    this.optional = false,
  });
  final String key, unit;
  final FieldKind kind;
  final String Function(AppLocalizations) label;
  final Object? initial;
  final List<String> choices;
  final bool optional;
}

String optionChoice(AppLocalizations l, String value) => switch (value) {
  'log' => l.optLog,
  'random' => l.optRandom,
  'worst' => l.optWorst,
  'uniform' => l.optUniform,
  'normal' => l.optNormal,
  'gaussian' => l.optGaussian,
  'linear' => l.optLinear,
  'step' => l.optStep,
  'sine' => l.optSine,
  'square' => l.optSquare,
  'triangle' => l.optTriangle,
  'pulse' => l.optPulse,
  'ramp' => l.optRamp,
  'points' => l.optPoints,
  'op' => l.optMetricOp,
  'ac_gain' => l.optMetricGain,
  'cutoff_hz' => l.optMetricCutoff,
  'ac' => l.optFamilyAc,
  'dc' => l.optFamilyDc,
  'tran' => l.optFamilyTran,
  _ => value,
};

/// Fields shown for [mode], given the values chosen so far.
List<OptionField> analysisFields(
  String mode,
  AnalysisOptions now, {
  String? selected,
}) {
  OptionField number(
    String key,
    String Function(AppLocalizations) label, [
    Object? initial,
    String unit = '',
    bool optional = false,
  ]) => OptionField(
    key,
    FieldKind.number,
    label,
    initial: initial,
    unit: unit,
    optional: optional,
  );
  final source = OptionField(
    'source',
    FieldKind.source,
    (l) => l.optSource,
    optional: true,
  );
  final frequency = [
    OptionField(
      'scale',
      FieldKind.choice,
      (l) => l.optScale,
      initial: 'log',
      choices: const ['log', 'linear'],
    ),
    number('start', (l) => l.optStart, mode == 'spectrum' ? 10 : 1, 'Hz'),
    number('stop', (l) => l.optStop, mode == 'spectrum' ? 1e5 : 1e6, 'Hz'),
    if (now['scale'] == 'linear')
      OptionField('points', FieldKind.integer, (l) => l.optCount, initial: 201)
    else
      OptionField(
        'points_per_decade',
        FieldKind.integer,
        (l) => l.optDecade,
        initial: mode == 'spectrum' ? 100 : 200,
      ),
  ];
  List<OptionField> transient() {
    final wave = now['waveform'] ?? 'step';
    return [
      OptionField(
        'waveform',
        FieldKind.choice,
        (l) => l.optWaveform,
        initial: 'step',
        choices: const [
          'step',
          'sine',
          'square',
          'triangle',
          'pulse',
          'ramp',
          'points',
        ],
      ),
      if (wave == 'points')
        OptionField('points', FieldKind.points, (l) => l.optPointList)
      else ...[
        number('amplitude', (l) => l.optAmplitude, null, 'V', true),
        number('offset', (l) => l.optOffset, null, 'V', true),
      ],
      if (const ['sine', 'square', 'triangle'].contains(wave))
        number('frequency', (l) => l.optFrequency, 1000, 'Hz'),
      if (wave == 'pulse' || wave == 'ramp') ...[
        number('delay', (l) => l.optDelay, null, 's', true),
        number('rise', (l) => l.optRise, null, 's', true),
      ],
      if (wave == 'pulse') number('width', (l) => l.optWidth, null, 's', true),
      number('stop', (l) => l.optDuration, .01, 's'),
      number('maxstep', (l) => l.optMaxStep, 2e-6, 's'),
    ];
  }

  OptionField part(List<String> kinds) => OptionField(
    'part',
    FieldKind.part,
    (l) => l.optPart,
    initial: selected,
    choices: kinds,
  );
  const passive = ['R', 'L', 'C', 'P'];
  final metric = [
    OptionField(
      'metric',
      FieldKind.choice,
      (l) => l.optMetric,
      initial: 'op',
      choices: const ['op', 'ac_gain', 'cutoff_hz'],
    ),
    if (now['metric'] == 'ac_gain')
      number('frequency', (l) => l.optFrequency, 1000, 'Hz'),
    if (now['metric'] == 'cutoff_hz') ...[
      number('frequency_start', (l) => l.optStart, 1, 'Hz'),
      number('frequency_stop', (l) => l.optStop, 1e6, 'Hz'),
    ],
  ];
  final steps = OptionField(
    'steps',
    FieldKind.integer,
    (l) => l.optCount,
    initial: 11,
  );
  return switch (mode) {
    'noise' || 'spectrum' => [
      number('amplitude', (l) => l.optSignalPeak, null, 'V', true),
      number('frequency', (l) => l.optSignalFrequency, 1000, 'Hz'),
      ...frequency,
      source,
    ],
    'ac' || 'impedance' || 'group_delay' || 'zout' => [...frequency, source],
    'tran' || 'current' || 'power' || 'energy' => [...transient(), source],
    'headroom' => [
      number('low', (l) => l.optLow, -1, 'V'),
      number('high', (l) => l.optHigh, 1, 'V'),
      ...transient(),
      source,
    ],
    'dc' => [
      number('start', (l) => l.optStart, -2, 'V'),
      number('stop', (l) => l.optStop, 2, 'V'),
      OptionField('steps', FieldKind.integer, (l) => l.optCount, initial: 401),
      source,
    ],
    'temperature' => [
      number('start', (l) => l.optStart, -40, '°C'),
      number('stop', (l) => l.optStop, 125, '°C'),
      OptionField('steps', FieldKind.integer, (l) => l.optCount, initial: 34),
      source,
    ],
    'parameter' => [
      part(passive),
      number('start', (l) => l.optFrom, null, '', true),
      number('stop', (l) => l.optTo, null, '', true),
      steps,
      ...metric,
    ],
    'monte' => [
      part(passive),
      number('tolerance', (l) => l.optTolerance, .05),
      OptionField(
        'method',
        FieldKind.choice,
        (l) => l.optMethod,
        initial: 'random',
        choices: const ['random', 'worst'],
      ),
      // The worst case tries the two bounds: nothing is drawn.
      if (now['method'] != 'worst') ...[
        OptionField(
          'distribution',
          FieldKind.choice,
          (l) => l.optDistribution,
          initial: 'uniform',
          choices: const ['uniform', 'normal', 'gaussian'],
        ),
        steps,
        OptionField('seed', FieldKind.integer, (l) => l.optSeed, initial: 42),
      ],
      ...metric,
    ],
    'sensitivity' => [
      OptionField(
        'parts',
        FieldKind.parts,
        (l) => l.optParts,
        initial: selected == null ? null : [selected],
        choices: passive,
        optional: true,
      ),
      number('delta', (l) => l.optDelta, .001),
      ...metric,
    ],
    'family' => [
      part(const ['R', 'L', 'C', 'P', 'V', 'I', 'D', 'Q', 'J', 'M', 'U', 'A']),
      OptionField('values', FieldKind.list, (l) => l.optValues),
      OptionField(
        'analysis',
        FieldKind.choice,
        (l) => l.optFamilyAnalysis,
        initial: 'ac',
        choices: const ['ac', 'dc', 'tran'],
      ),
      ...switch (now['analysis']) {
        'tran' => transient(),
        'dc' => [
          number('start', (l) => l.optStart, -2, 'V'),
          number('stop', (l) => l.optStop, 2, 'V'),
          OptionField(
            'steps',
            FieldKind.integer,
            (l) => l.optCount,
            initial: 401,
          ),
        ],
        _ => frequency,
      },
      source,
    ],
    'curves' => [
      part(const ['D', 'Q', 'J', 'M', 'T']),
      if ('${now['part'] ?? selected ?? ''}'.startsWith('D'))
        number('start', (l) => l.optFrom, null, 'V', true),
      number('stop', (l) => l.optTo, null, 'V', true),
      if (!'${now['part'] ?? selected ?? ''}'.startsWith('D'))
        OptionField(
          'control',
          FieldKind.list,
          (l) => l.optControl,
          optional: true,
        ),
    ],
    _ => const [],
  };
}

/// The SPICE analysis behind [mode], for those who know it by name.
String? spiceCommand(String mode) => switch (mode) {
  'op' || 'op_details' => '.op',
  'ac' || 'impedance' || 'group_delay' || 'zout' => '.ac',
  'tran' || 'current' || 'power' || 'energy' || 'headroom' => '.tran',
  'dc' || 'temperature' => '.dc',
  'noise' => '.noise',
  _ => null,
};

/// Typed form for the options of one analysis. Returns the new options, or null.
class AnalysisOptionsDialog extends StatefulWidget {
  const AnalysisOptionsDialog({
    super.key,
    required this.title,
    required this.mode,
    required this.initial,
    required this.parts,
    this.selected,
    this.runs = false,
    this.notes = const {},
    this.needs,
    this.onEdited,
    this.onRealSettings,
  });
  final String title, mode;

  /// Set when real conditions are on: opens their settings.
  final VoidCallback? onRealSettings;

  /// The main button runs the analysis instead of only saving its options.
  final bool runs;

  /// A sentence under a field, by its key.
  final Map<String, String> notes;

  /// Why a blank field cannot stay blank, given the choices made.
  final String? Function(String key, AnalysisOptions now)? needs;
  final VoidCallback? onEdited;
  final AnalysisOptions initial;
  final List parts;
  final String? selected;

  @override
  State<AnalysisOptionsDialog> createState() => _AnalysisOptionsDialogState();
}

class _AnalysisOptionsDialogState extends State<AnalysisOptionsDialog> {
  final fields = <String, TextEditingController>{};
  late final AnalysisOptions now = Map.of(widget.initial);
  final errors = <String>{};

  /// Saved advanced values are in view from the start.
  late bool open = form.any(
    (f) =>
        special(f) &&
        now[f.key] != null &&
        write(now[f.key]) != write(f.initial),
  );

  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> refs(List<String> kinds) => [
    for (final p in widget.parts)
      if (kinds.contains('${p['id']}'[0])) p['id'] as String,
  ];

  String? get selected {
    final id = widget.selected;
    if (id == null) return null;
    final kinds = switch (widget.mode) {
      'curves' => 'DQJMT',
      'family' => 'RLCPVIDQJMUA',
      _ => 'RLCP',
    };
    return kinds.contains(id[0]) ? id : null;
  }

  List<OptionField> get form =>
      analysisFields(widget.mode, now, selected: selected);

  static String write(Object? value) => switch (value) {
    null => '',
    double() when value == value.roundToDouble() && value.abs() < 1e15 =>
      '${value.round()}',
    // Pairs are lists; a flat list holds values or model names.
    List() => [
      for (final v in value) v is List ? v.join(' ') : '$v',
    ].join(value.isNotEmpty && value.first is List ? '; ' : ', '),
    _ => '$value',
  };

  // Two fields may share a key with different meanings ("points", "stop").
  String slot(OptionField f) => '${f.key}/${f.kind.name}/${f.unit}';

  TextEditingController text(OptionField f) => fields.putIfAbsent(slot(f), () {
    var value = now[f.key];
    if (f.kind == FieldKind.points && value is! List ||
        f.kind == FieldKind.integer && value is! num) {
      value = null;
    }
    return TextEditingController(text: write(value ?? f.initial));
  });

  /// Reads a field. Returns (valid, value); a null value is left out.
  (bool, Object?) read(OptionField f) {
    if (f.kind == FieldKind.choice) return (true, now[f.key] ?? f.initial);
    if (f.kind == FieldKind.source) return (true, now[f.key]);
    if (f.kind == FieldKind.part) {
      final found = refs(f.choices);
      final value = now[f.key] ?? f.initial ?? found.firstOrNull;
      return (found.contains(value), value);
    }
    if (f.kind == FieldKind.parts) {
      final chosen = now[f.key] ?? f.initial;
      return (true, chosen is List && chosen.isNotEmpty ? chosen : null);
    }
    final raw = text(f).text.trim();
    if (raw.isEmpty) {
      return (f.optional && widget.needs?.call(f.key, now) == null, null);
    }
    switch (f.kind) {
      case FieldKind.integer:
        final v = int.tryParse(raw);
        return (v != null, v);
      case FieldKind.points:
        final pairs = [
          for (final pair in raw.split(RegExp(r'[;\n]')))
            if (pair.trim().isNotEmpty)
              [for (final n in pair.trim().split(RegExp(r'\s+'))) siNumber(n)],
        ];
        final fine =
            pairs.length >= 2 &&
            pairs.every((p) => p.length == 2 && !p.contains(null));
        return (fine, pairs);
      case FieldKind.list:
        final items = [
          for (final v in raw.split(RegExp(r'[,;\n]')))
            if (v.trim().isNotEmpty) v.trim(),
        ];
        final numbers = [for (final v in items) siNumber(v)];
        if (!numbers.contains(null)) return (items.isNotEmpty, numbers);
        return (f.key == 'values' && numbers.every((n) => n == null), items);
      default:
        final v = siNumber(raw);
        return (v != null, v);
    }
  }

  void apply() {
    // Options this form does not know are kept as they are.
    final known = {
      for (final f in analysisFields(widget.mode, now, selected: selected))
        f.key,
      for (final wave in const ['sine', 'pulse', 'points'])
        for (final kind in const ['ac', 'dc', 'tran'])
          for (final f in analysisFields(widget.mode, {
            'waveform': wave,
            'analysis': kind,
            'metric': wave == 'sine' ? 'ac_gain' : 'cutoff_hz',
            'scale': wave == 'sine' ? 'linear' : 'log',
          }))
            f.key,
    };
    final result = {
      for (final e in widget.initial.entries)
        if (!known.contains(e.key)) e.key: e.value,
    };
    final wrong = <String>{};
    for (final f in form) {
      final (valid, value) = read(f);
      if (!valid) wrong.add(slot(f));
      if (value != null) result[f.key] = value;
    }
    if (wrong.isEmpty) {
      Navigator.pop(context, result);
    } else {
      setState(
        () => errors
          ..clear()
          ..addAll(wrong),
      );
    }
  }

  Widget row(OptionField f, AppLocalizations l) {
    final label = f.label(l);
    final bad = !errors.contains(slot(f))
        ? null
        : f.kind.index <= FieldKind.integer.index && text(f).text.trim().isEmpty
        ? widget.needs?.call(f.key, now) ?? l.optMissing
        : l.optInvalid;
    Widget menu(Object? value, List<(String?, String)> items) =>
        TapeSelect<String?>(
          label: label,
          error: bad,
          fieldKey: ValueKey('option-${f.key}'),
          value: items.any((i) => i.$1 == value) ? value as String? : null,
          items: items,
          onChanged: (v) => setState(() {
            widget.onEdited?.call();
            now[f.key] = v;
          }),
        );
    switch (f.kind) {
      case FieldKind.choice:
        return menu(now[f.key] ?? f.initial, [
          for (final c in f.choices) (c, optionChoice(l, c)),
        ]);
      case FieldKind.source:
        return menu(now[f.key], [
          (null, l.optAutomatic),
          for (final id in refs(const ['V', 'I', 'G'])) (id, id),
        ]);
      case FieldKind.part:
        final found = refs(f.choices);
        if (found.isEmpty) {
          return TapeNote(l.optNoPart, tone: TapeTone.warning);
        }
        return menu(now[f.key] ?? f.initial ?? found.first, [
          for (final id in found) (id, id),
        ]);
      case FieldKind.parts:
        final chosen = {
          for (final v in (now[f.key] ?? f.initial ?? const []) as List) '$v',
        };
        return TapeLabeled(
          label: label,
          child: Wrap(
            spacing: TapeSpace.lg,
            runSpacing: TapeSpace.sm,
            children: [
              for (final id in refs(f.choices))
                IntrinsicWidth(
                  child: TapeToggle(
                    label: id,
                    value: chosen.contains(id),
                    onChanged: (on) => setState(() {
                      widget.onEdited?.call();
                      now[f.key] = [
                        for (final r in refs(f.choices))
                          if (r == id ? on : chosen.contains(r)) r,
                      ];
                    }),
                  ),
                ),
            ],
          ),
        );
      default:
        return TapeNumericField(
          numeric: !wide(f),
          // Its controller changes with the meaning of the field.
          key: ValueKey(slot(f)),
          fieldKey: ValueKey('option-${f.key}'),
          controller: text(f),
          label: label,
          unit: f.unit,
          maxLines: f.kind == FieldKind.points ? 4 : 1,
          hint: f.optional ? l.optDefault : null,
          onChanged: (_) => widget.onEdited?.call(),
          helper:
              widget.notes[f.key] ??
              switch (f.kind) {
                FieldKind.points => l.optPointsHelp,
                FieldKind.list when f.key == 'values' => l.optValuesHelp,
                _ => null,
              },
          error: bad,
          onSubmitted: apply,
        );
    }
  }

  /// Settings the automatic values cover, unless this project changed them.
  static bool special(OptionField f) => const {
    'maxstep',
    'source',
    'delay',
    'rise',
    'seed',
    'delta',
  }.contains(f.key);

  static int group(OptionField f) {
    if (f.key == 'metric' || f.key.startsWith('frequency_')) return 2;
    if (const {
          'waveform',
          'amplitude',
          'offset',
          'delay',
          'rise',
          'width',
          'source',
        }.contains(f.key) ||
        f.kind == FieldKind.points) {
      return 1;
    }
    return 0;
  }

  static bool wide(OptionField f) => const {
    FieldKind.points,
    FieldKind.parts,
    FieldKind.list,
  }.contains(f.kind);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final shown = form;
    final measured = shown.any((f) => f.key == 'metric');
    int place(OptionField f) =>
        f.key == 'frequency' ? (measured ? 2 : 1) : group(f);
    Widget grid(List<OptionField> fields) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (fields.any((f) => !wide(f)))
          TapeGrid(
            columns: 1,
            children: [
              for (final f in fields)
                if (!wide(f)) row(f, l),
            ],
          ),
        for (final (i, f) in fields.where(wide).indexed) ...[
          if (i > 0 || fields.any((f) => !wide(f)))
            const SizedBox(height: TapeSpace.md),
          row(f, l),
        ],
      ],
    );
    final advanced = [
      for (final f in shown)
        if (special(f)) f,
    ];
    final sections = [
      for (final (id, title) in [
        (1, l.optGroupSignal),
        (0, l.optGroupRange),
        (2, l.optGroupMeasure),
      ])
        if ([
              for (final f in shown)
                if (place(f) == id && !special(f)) f,
            ]
            case final fields when fields.isNotEmpty)
          TapeSection(title: title, child: grid(fields)),
      if (advanced.isNotEmpty)
        TapeDisclosure(
          key: const ValueKey('option-advanced'),
          title: l.optAdvanced,
          description: l.optAdvancedHelp,
          open: open || advanced.any((f) => errors.contains(slot(f))),
          onToggle: (v) => setState(() => open = v),
          child: grid(advanced),
        ),
    ];
    return TapeDialog(
      title: widget.title,
      size: TapeDialogSize.compact,
      description: [
        if (spiceCommand(widget.mode) case final command?) l.optSpice(command),
        if (shown.isNotEmpty) widget.runs ? l.optHelpRun : l.optHelp,
      ].join('  ·  '),
      onClose: () => Navigator.pop(context),
      onSubmit: shown.isEmpty && !widget.runs ? null : apply,
      status: shown.isEmpty
          ? null
          : errors.isEmpty
          ? TapeStatusIndicator(l.optSuffixHelp)
          : TapeStatusIndicator(l.optSuffixHelp, tone: TapeTone.error),
      actions: [
        TapeSecondaryButton(
          label: l.uiCancel,
          onPressed: () => Navigator.pop(context),
        ),
        TapePrimaryButton(
          key: const ValueKey('analysis-run'),
          label: widget.runs ? l.runAction : l.uiApply,
          onPressed: shown.isEmpty && !widget.runs ? null : apply,
        ),
      ],
      children: [
        if (shown.isEmpty) TapeNote(l.optNone),
        ...sections,
        if (widget.onRealSettings case final open?)
          TapeSecondaryButton(
            key: const ValueKey('option-real-settings'),
            label: l.realSettings,
            onPressed: () {
              Navigator.pop(context);
              open();
            },
          ),
      ],
    );
  }
}
