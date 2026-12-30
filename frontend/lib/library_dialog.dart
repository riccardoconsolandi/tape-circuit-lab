import 'package:material_ui/material_ui.dart';

import 'design_system/backend_messages.dart';
import 'design_system/dialog.dart';
import 'l10n/app_localizations.dart';
import 'part_types.dart';

/// The values one can give for a component of one's own, by kind of part.
const ownFields = <String, List<(String, String)>>{
  'R': [('resistance', 'ohm'), ('power', 'W')],
  'C': [('capacitance', 'F'), ('voltage_max', 'V')],
  'L': [('inductance', 'H'), ('dcr', 'ohm')],
  'F': [
    ('turns_ratio', '1'),
    ('inductance_primary', 'H'),
    ('dcr_primary', 'ohm'),
    ('dcr_secondary', 'ohm'),
  ],
  'D': [('vf', 'V'), ('vr_max', 'V'), ('if_max', 'A')],
  'Q': [('hfe', '1'), ('vceo_max', 'V'), ('ic_max', 'A')],
  'J': [('idss', 'A'), ('vgs_off', 'V')],
  'M': [('vgs_th', 'V'), ('rds_on', 'ohm')],
};

/// The body shapes one can give measurements for, by kind of part.
const ownShapes = <String, List<String>>{
  'R': ['axial'],
  'C': ['ceramic', 'film', 'electrolytic'],
  'L': ['inductor', 'axial'],
  'D': ['diode'],
  'Q': ['to-92', 'to-18', 'to-220'],
  'J': ['to-92', 'to-18', 'to-220'],
  'M': ['to-92', 'to-18', 'to-220'],
  'F': ['transformer'],
};

/// Which letters the terminals a, b, c of a transistor stand for.
const _leadLetters = {
  'Q': {'C': 'a', 'B': 'b', 'E': 'c'},
  'J': {'D': 'a', 'G': 'b', 'S': 'c'},
  'M': {'D': 'a', 'G': 'b', 'S': 'c'},
};

/// The orders of pins 1, 2, 3 a transistor can have, as printed: EBC and so on.
List<String> pinOrders(String kind) {
  final letters = _leadLetters[kind]?.keys.toList();
  if (letters == null) return const [];
  return [
    for (final x in letters)
      for (final y in letters)
        for (final z in letters)
          if (x != y && y != z && x != z) '$x$y$z',
  ];
}

/// The body of a component of one's own, when all three measurements are given.
Map<String, dynamic>? ownBody(
  String kind, {
  required String shape,
  required List<double?> size,
  double? pitch,
  bool wire = false,
  String? pins,
}) {
  if (size.length != 3 || size.any((v) => v == null || v <= 0)) return null;
  return {
    'id': 'body',
    'shape': shape,
    'mounting': wire || kind == 'F' ? 'wire' : 'THT',
    'body_mm': size,
    if (pitch != null && pitch > 0) 'pin_pitch_mm': pitch,
    if (pins != null) ...{
      'terminal_map': {
        for (final (i, letter) in pins.split('').indexed)
          _leadLetters[kind]![letter]!: i + 1,
      },
      'pinout_status': 'documented',
    },
  };
}

/// The record of a component the person describes. Numbers not given stay
/// unknown; the ones marked as estimates say so.
Map<String, dynamic> ownRecord(
  Map part,
  String name,
  Map<String, double> values, {
  required bool estimated,
  Map<String, dynamic>? body,
}) {
  final kind = part['id'][0] as String;
  final slug = name
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  final model = '${part['model'] ?? ''}'.toLowerCase();
  return {
    'id': 'user-${slug.length > 70 ? slug.substring(0, 70) : slug}',
    'record_type': 'device',
    'kind': kind,
    'category': 'DQJM'.contains(kind)
        ? 'semiconductors'
        : kind == 'F'
        ? 'magnetics'
        : 'passive',
    'name': name,
    'origin': 'user',
    if (body != null) 'packages': [body],
    if (kind == 'C') 'polarized': part['polarized'] == true,
    if (kind == 'Q') 'subtype': model.contains('pnp') ? 'pnp' : 'npn',
    if (kind == 'J') 'subtype': model.contains('pjf') ? 'pjf' : 'njf',
    if (kind == 'M') 'subtype': model.contains('pmos') ? 'pmos' : 'nmos',
    'electrical_characteristics': {
      for (final (key, unit) in ownFields[kind] ?? const <(String, String)>[])
        if (values[key] case final value?)
          key: {
            'typ': value,
            'unit': unit,
            'provenance': estimated ? 'ESTIMATED' : 'USER_MEASURED',
            if (estimated) 'method': 'Entered by the user as an estimate',
          },
    },
  };
}

/// Finds a library component for [part], or saves one the person describes.
/// Pops with the record and any missing transformer values entered for the link.
typedef LibrarySelection = ({String id, Map<String, double> values});

class LibraryDialog extends StatefulWidget {
  const LibraryDialog({
    super.key,
    required this.part,
    required this.post,
    required this.error,
    this.manageOnly = false,
    this.initialRecord,
  });
  final Map part;
  final bool manageOnly;
  final Map? initialRecord;

  /// One operation of the service, without the revision of the project.
  final Future<dynamic> Function(String op, Map<String, dynamic> data) post;

  /// The words for a failed request.
  final String Function(Object) error;

  @override
  State<LibraryDialog> createState() => _LibraryDialogState();
}

class _LibraryDialogState extends State<LibraryDialog> {
  final query = TextEditingController(), name = TextEditingController();
  late final values = {
    for (final (key, _) in ownFields[kind] ?? const <(String, String)>[])
      key: TextEditingController(),
  };
  final size = [for (var i = 0; i < 3; i++) TextEditingController()];
  final pitch = TextEditingController();
  final linkValues = <String, TextEditingController>{};
  String? selectedId, selectedName;
  Map linkConditions = const {};
  late String shape = ownShapes[kind]?.first ?? '';
  String? pins;
  bool wire = false;
  List found = const [];
  int total = 0, offset = 0, request = 0;
  String tab = 'search', message = '';
  bool estimated = false;

  String get kind => widget.part['id'][0] as String;

  @override
  void initState() {
    super.initState();
    final record = widget.initialRecord;
    if (record == null) {
      search();
    } else {
      prepareLink(record, record['name'] as String);
    }
  }

  @override
  void dispose() {
    query.dispose();
    name.dispose();
    pitch.dispose();
    for (final c in [...values.values, ...size, ...linkValues.values]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> attempt(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (mounted) setState(() => message = widget.error(e));
    }
  }

  Future<void> search() => attempt(() async {
    final token = ++request;
    final d = await widget.post('search_library', {
      'query': query.text,
      if (!widget.manageOnly) 'kind': kind,
      'limit': widget.manageOnly ? 10 : ('AW'.contains(kind) ? 50 : 30),
      'offset': offset,
      if (widget.manageOnly) 'own_only': true,
    });
    // A later search may have answered first.
    if (!mounted || token != request) return;
    setState(() {
      final all = d['components'] as List;
      // An op amp fits only a part with as many amplifiers.
      // An integrated circuit record stands for one built-in model.
      found = widget.manageOnly
          ? all
          : kind == 'W'
          ? [
              for (final c in all)
                if (c['chip'] == widget.part['model']) c,
            ]
          : kind != 'A'
          ? all
          : [
              for (final c in all)
                if (c['amplifiers'] == amplifiers(widget.part['model'])) c,
            ];
      total = d['total'] - (all.length - found.length);
      message = '';
    });
  });

  Future<void> save() => attempt(() async {
    final l = AppLocalizations.of(context);
    final given = <String, double>{};
    final typed = {
      ...values,
      for (final (i, c) in size.indexed) _sides(l)[i]: c,
      l.libraryPitch: pitch,
    };
    for (final entry in typed.entries) {
      final text = entry.value.text.trim().replaceAll(',', '.');
      if (text.isEmpty) continue;
      final number = double.tryParse(text);
      if (number == null || !number.isFinite) {
        setState(() => message = l.libraryNotNumber(entry.key));
        return;
      }
      given[entry.key] = number;
    }
    final measured = [for (final side in _sides(l)) given[side]];
    // Half a body is not a body: say so instead of dropping the numbers.
    if (measured.any((v) => v != null) && measured.any((v) => v == null)) {
      setState(() => message = l.libraryThreeSides);
      return;
    }
    final record = ownRecord(
      widget.part,
      name.text.trim(),
      given,
      estimated: estimated,
      body: ownBody(
        kind,
        shape: shape,
        size: measured,
        pitch: given[l.libraryPitch],
        wire: wire,
        pins: pins,
      ),
    );
    final saved = await widget.post('save_library_component', {
      'record': record,
    });
    if (mounted) choose(saved, name.text.trim());
  });

  void choose(Map record, String name) {
    final id = record['id'] as String;
    final missing = (record['missing_values'] as List?)?.cast<String>() ?? [];
    if (missing.isEmpty) {
      Navigator.pop(context, (id: id, values: <String, double>{}));
      return;
    }
    setState(() => prepareLink(record, name));
  }

  void prepareLink(Map record, String name) {
    selectedId = record['id'] as String;
    selectedName = name;
    linkConditions = record['value_conditions'] as Map? ?? const {};
    message = '';
    for (final key in record['missing_values'] as List) {
      linkValues[key as String] = TextEditingController();
    }
  }

  void link() {
    final l = AppLocalizations.of(context);
    final given = <String, double>{};
    for (final entry in linkValues.entries) {
      final number = double.tryParse(
        entry.value.text.trim().replaceAll(',', '.'),
      );
      if (number == null ||
          !number.isFinite ||
          number < 0 ||
          (number == 0 && !entry.key.startsWith('output_headroom_'))) {
        setState(
          () => message = l.libraryPositiveNumber(_linkLabel(l, entry.key)),
        );
        return;
      }
      given[entry.key] = number;
    }
    Navigator.pop(context, (id: selectedId!, values: given));
  }

  String _linkLabel(AppLocalizations l, String key) => switch (key) {
    'value' => l.libraryPrimaryInductance,
    'turns_ratio' => l.libraryTurnsRatio,
    'primary_ohms' => l.libraryPrimaryResistance,
    'secondary_ohms' => l.librarySecondaryResistance,
    _ => libraryValueText(l.localeName, key),
  };

  List<String> _sides(AppLocalizations l) => [
    l.libraryLength,
    l.libraryWidth,
    l.libraryHeight,
  ];

  Future<void> remove(String id) => attempt(() async {
    await widget.post('remove_library_component', {'component': id});
    if (found.length == 1 && offset > 0) offset -= 10;
    await search();
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final canCreate = ownFields.containsKey(kind);
    final filling = selectedId != null;
    return TapeDialog(
      title: selectedName ?? l.libraryTitle,
      description: kind == 'F'
          ? (filling
                ? l.libraryTransformerLimits
                : '${l.libraryHelp}\n${l.libraryTransformerLimits}')
          : l.libraryHelp,
      onClose: () => Navigator.pop(context),
      tabs: filling
          ? const []
          : [
              TapeTab(
                'search',
                widget.manageOnly ? l.libraryManage : l.librarySearchTab,
              ),
              if (canCreate) TapeTab('own', l.libraryOwnTab),
            ],
      tab: tab,
      onTab: (value) => setState(() {
        tab = value;
        message = '';
      }),
      actions: [
        TapeSecondaryButton(
          label: l.uiClose,
          onPressed: () => Navigator.pop(context),
        ),
        if (filling)
          TapePrimaryButton(label: l.libraryLink, onPressed: link)
        else if (tab == 'own')
          TapePrimaryButton(
            label: l.librarySave,
            onPressed: name.text.trim().isEmpty ? null : save,
          ),
      ],
      children: [
        if (message.isNotEmpty) TapeNote(message, tone: TapeTone.error),
        if (filling) ...[
          TapeNote(
            widget.part['id'].toString().startsWith('F')
                ? l.libraryTransformerValuesHelp
                : backendText(
                    l.localeName,
                    'Enter known values at the documented test conditions.',
                  ),
          ),
          for (final entry in linkValues.entries)
            TextField(
              key: ValueKey('library-link-${entry.key}'),
              controller: entry.value,
              decoration: InputDecoration(
                labelText: _linkLabel(l, entry.key),
                helperText: (linkConditions[entry.key] as Map?)?.entries
                    .map(
                      (bias) =>
                          '${_linkLabel(l, bias.key as String)} = ${bias.value}',
                    )
                    .join(' · '),
              ),
            ),
        ] else if (tab == 'search') ...[
          TextField(
            key: const ValueKey('library-query'),
            controller: query,
            autofocus: true,
            decoration: InputDecoration(labelText: l.libraryQuery),
            onChanged: (_) {
              offset = 0;
              search();
            },
          ),
          TapeNote(l.libraryCount(found.length, total)),
          for (final c in found)
            ListTile(
              key: ValueKey('library-${c['id']}'),
              dense: true,
              title: Text(
                [
                  c['name'],
                  c['manufacturer'],
                ].where((v) => v != '').join(' · '),
              ),
              subtitle: Text(
                [
                  if (c['origin'] != 'catalog') l.libraryOwn,
                  (c['missing_values'] as List?)?.isNotEmpty == true
                      ? l.libraryNeedsValues
                      : c['consult_only'] != null
                      ? '${l.libraryConsultOnly} · ${backendText(l.localeName, c['consult_only'] as String)}'
                      : c['has_card'] == true
                      ? l.libraryWithModel
                      : l.libraryWithoutModel,
                  if (c['estimated'] > 0) l.libraryEstimates,
                ].join(' · '),
              ),
              trailing: c['origin'] == 'catalog'
                  ? null
                  : IconButton(
                      tooltip: l.libraryRemove,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => remove(c['id']),
                    ),
              onTap:
                  widget.manageOnly ||
                      (c['consult_only'] != null &&
                          (c['missing_values'] as List?)?.isNotEmpty != true)
                  ? null
                  : () => choose(c, c['name'] as String),
            ),
          if (widget.manageOnly)
            Wrap(
              children: [
                if (offset > 0)
                  TapeSecondaryButton(
                    label: l.libraryPrevious,
                    onPressed: () {
                      offset -= 10;
                      search();
                    },
                  ),
                if (offset + found.length < total)
                  TapeSecondaryButton(
                    label: l.libraryNext,
                    onPressed: () {
                      offset += 10;
                      search();
                    },
                  ),
              ],
            ),
        ] else ...[
          TextField(
            key: const ValueKey('library-name'),
            controller: name,
            decoration: InputDecoration(labelText: l.libraryName),
            onChanged: (_) => setState(() {}),
          ),
          for (final (key, unit) in ownFields[kind]!)
            TextField(
              key: ValueKey('library-field-$key'),
              controller: values[key],
              decoration: InputDecoration(
                labelText: unit == '1' ? key : '$key ($unit)',
              ),
            ),
          TapeNote(l.libraryBodyHelp),
          DropdownButtonFormField<String>(
            key: const ValueKey('library-shape'),
            initialValue: shape,
            decoration: InputDecoration(labelText: l.libraryShape),
            items: [
              for (final s in ownShapes[kind]!)
                DropdownMenuItem(value: s, child: Text(s)),
            ],
            onChanged: (s) => setState(() => shape = s ?? shape),
          ),
          for (final (i, side) in _sides(l).indexed)
            TextField(
              key: ValueKey('library-size-$i'),
              controller: size[i],
              decoration: InputDecoration(labelText: side),
            ),
          if (!'QJMF'.contains(kind))
            TextField(
              controller: pitch,
              decoration: InputDecoration(labelText: l.libraryPitch),
            ),
          if (pinOrders(kind).isNotEmpty)
            DropdownButtonFormField<String>(
              key: const ValueKey('library-pins'),
              initialValue: pins,
              decoration: InputDecoration(labelText: l.libraryPins),
              items: [
                for (final order in pinOrders(kind))
                  DropdownMenuItem(value: order, child: Text(order)),
              ],
              onChanged: (order) => setState(() => pins = order),
            ),
          if (kind != 'F')
            CheckboxListTile(
              value: wire,
              title: Text(l.libraryWire),
              onChanged: (v) => setState(() => wire = v == true),
            ),
          CheckboxListTile(
            value: estimated,
            title: Text(l.libraryEstimated),
            onChanged: (v) => setState(() => estimated = v == true),
          ),
          TapeNote(l.libraryOwnHelp),
        ],
      ],
    );
  }
}
