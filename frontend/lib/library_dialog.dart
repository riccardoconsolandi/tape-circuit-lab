import 'package:material_ui/material_ui.dart';

import 'design_system/dialog.dart';
import 'l10n/app_localizations.dart';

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

/// The record of a component the person describes. Numbers not given stay
/// unknown; the ones marked as estimates say so.
Map<String, dynamic> ownRecord(
  Map part,
  String name,
  Map<String, double> values, {
  required bool estimated,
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
/// Pops with the id of the component to use.
class LibraryDialog extends StatefulWidget {
  const LibraryDialog({
    super.key,
    required this.part,
    required this.post,
    required this.error,
  });
  final Map part;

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
  List found = const [];
  int total = 0;
  String tab = 'search', message = '';
  bool estimated = false;

  String get kind => widget.part['id'][0] as String;

  @override
  void initState() {
    super.initState();
    search();
  }

  @override
  void dispose() {
    query.dispose();
    name.dispose();
    for (final c in values.values) {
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
    final asked = query.text;
    final d = await widget.post('search_library', {
      'query': asked,
      'kind': kind,
      'limit': 30,
    });
    // A later search may have answered first.
    if (!mounted || asked != query.text) return;
    setState(() {
      found = d['components'];
      total = d['total'];
      message = '';
    });
  });

  Future<void> save() => attempt(() async {
    final l = AppLocalizations.of(context);
    final given = <String, double>{};
    for (final entry in values.entries) {
      final text = entry.value.text.trim().replaceAll(',', '.');
      if (text.isEmpty) continue;
      final number = double.tryParse(text);
      if (number == null || !number.isFinite) {
        setState(() => message = l.libraryNotNumber(entry.key));
        return;
      }
      given[entry.key] = number;
    }
    final record = ownRecord(
      widget.part,
      name.text.trim(),
      given,
      estimated: estimated,
    );
    final saved = await widget.post('save_library_component', {
      'record': record,
    });
    if (mounted) Navigator.pop(context, saved['id'] as String);
  });

  Future<void> remove(String id) => attempt(() async {
    await widget.post('remove_library_component', {'component': id});
    await search();
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final canCreate = ownFields.containsKey(kind);
    return TapeDialog(
      title: l.libraryTitle,
      description: l.libraryHelp,
      onClose: () => Navigator.pop(context),
      tabs: [
        TapeTab('search', l.librarySearchTab),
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
        if (tab == 'own')
          TapePrimaryButton(
            label: l.librarySave,
            onPressed: name.text.trim().isEmpty ? null : save,
          ),
      ],
      children: [
        if (message.isNotEmpty) TapeNote(message, tone: TapeTone.error),
        if (tab == 'search') ...[
          TextField(
            key: const ValueKey('library-query'),
            controller: query,
            autofocus: true,
            decoration: InputDecoration(labelText: l.libraryQuery),
            onChanged: (_) => search(),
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
                  c['has_card'] == true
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
              onTap: () => Navigator.pop(context, c['id'] as String),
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
