import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'design_system/si.dart';
import 'design_system/backend_messages.dart';
import 'design_system/controls.dart';
import 'design_system/library_quantities.dart';
import 'design_system/side_panel.dart';
import 'design_system/tokens.dart';
import 'l10n/app_localizations.dart';

class LibraryInspector extends StatefulWidget {
  const LibraryInspector({
    super.key,
    required this.part,
    required this.revision,
    required this.disabled,
    required this.post,
    required this.choose,
    required this.error,
    this.manage,
  });

  final Map part;
  final int revision;
  final bool disabled;
  final Future<dynamic> Function(String, Map<String, dynamic>) post;
  final Future<void> Function(Map?) choose;
  final String Function(Object) error;
  final Future<void> Function()? manage;

  @override
  State<LibraryInspector> createState() => _LibraryInspectorState();
}

class _LibraryInspectorState extends State<LibraryInspector> {
  static const pageSize = 6;
  String query = '', searchError = '', detailError = '';
  String? maker;
  List<String> manufacturers = [];
  List rows = [];
  int offset = 0, total = 0, available = 0, searchToken = 0, detailToken = 0;
  bool loading = true;
  Map? details;
  Timer? debounce;

  Map<String, dynamic> get partRef => {
    'id': widget.part['id'],
    'revision': widget.revision,
  };

  @override
  void initState() {
    super.initState();
    search();
    loadDetails();
  }

  @override
  void didUpdateWidget(LibraryInspector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.part['model'] != widget.part['model']) {
      maker = null;
      offset = 0;
    }
    if (oldWidget.revision != widget.revision) {
      search();
      loadDetails();
    }
  }

  @override
  void dispose() {
    debounce?.cancel();
    super.dispose();
  }

  Future<void> search({bool typing = false}) async {
    debounce?.cancel();
    final token = ++searchToken;
    setState(() {
      loading = true;
      searchError = '';
    });
    if (typing) {
      debounce = Timer(const Duration(milliseconds: 220), search);
      return;
    }
    try {
      final result = await widget.post('search_library', {
        'part': partRef,
        'query': query,
        'manufacturer': maker,
        'offset': offset,
        'limit': pageSize,
      });
      if (!mounted || token != searchToken) return;
      setState(() {
        rows = (result['components'] as List)
            .where(
              (row) =>
                  row['consult_only'] == null ||
                  (row['missing_values'] as List?)?.isNotEmpty == true,
            )
            .toList();
        total = result['total'] as int;
        available = result['available'] as int;
        manufacturers = (result['manufacturers'] as List).cast<String>();
        loading = false;
      });
      if (offset > 0 && offset >= total) {
        offset = 0;
        unawaited(search());
      }
    } catch (e) {
      if (!mounted || token != searchToken) return;
      setState(() {
        searchError = widget.error(e);
        loading = false;
      });
    }
  }

  Future<void> loadDetails() async {
    final token = ++detailToken;
    setState(() {
      details = null;
      detailError = '';
    });
    final id = widget.part['device'];
    if (id == null) return;
    try {
      final result = await widget.post('get_library_component', {
        'part': partRef,
        'component': id,
      });
      if (mounted && token == detailToken) setState(() => details = result);
    } catch (e) {
      if (mounted && token == detailToken) {
        setState(() => detailError = widget.error(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final linked = widget.part['device'];
    final enabled = !widget.disabled;
    if (available == 0 &&
        linked == null &&
        widget.manage == null &&
        searchError.isEmpty) {
      return const SizedBox.shrink();
    }
    final t = TapeTokens.of(context);
    final record = details?['record'] as Map?;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SideGroup(
          caption: l.libraryTitle,
          prominent: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: TapeSpace.sm,
            children: [
              if (available > 0 || linked != null)
                SideCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: TapeSpace.xs,
                    children: [
                      Text(
                        linked == null
                            ? l.libraryGeneric
                            : l.libraryCurrent(
                                '${widget.part['device_name'] ?? linked}',
                              ),
                        style: t.sectionTitle,
                      ),
                      if (record?['manufacturer'] case final String name
                          when name.isNotEmpty)
                        Text(
                          '${l.libraryManufacturer} · $name',
                          style: t.description,
                        ),
                    ],
                  ),
                ),
              if (available > 0) ...[
                TapeSelect<String>(
                  fieldKey: const ValueKey('inspector-library-maker'),
                  label: l.libraryManufacturer,
                  value: manufacturers.contains(maker) ? maker : '',
                  items: [
                    ('', l.libraryAllManufacturers),
                    for (final name in manufacturers) (name, name),
                  ],
                  onChanged: enabled
                      ? (value) {
                          maker = value == '' ? null : value;
                          offset = 0;
                          search();
                        }
                      : null,
                ),
                TapeLabeled(
                  label: l.librarySearchLabel,
                  tooltip: l.libraryQuery,
                  child: TextField(
                    key: const ValueKey('inspector-library-query'),
                    enabled: enabled,
                    style: t.control,
                    maxLength: 80,
                    decoration: InputDecoration(
                      hintText: l.librarySearchHint,
                      hintStyle: t.description,
                      prefixIcon: const Icon(Icons.search, size: TapeSize.icon),
                      prefixIconConstraints: const BoxConstraints(
                        minWidth: TapeSize.control,
                      ),
                      contentPadding: const EdgeInsets.all(TapeSpace.sm),
                      counterText: '',
                    ),
                    onChanged: (value) {
                      query = value;
                      offset = 0;
                      search(typing: true);
                    },
                  ),
                ),
                if (loading) const LinearProgressIndicator(),
                if (!loading && searchError.isEmpty) ...[
                  if (total == 0) TapeNote(l.libraryNoMatches),
                  if (rows.isNotEmpty)
                    SideCard(
                      padding: const EdgeInsets.all(TapeSpace.xs),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final (index, row) in rows.indexed) ...[
                            if (index > 0) Divider(height: 1, color: t.border),
                            if (_needsValues(row) &&
                                (index == 0 || !_needsValues(rows[index - 1])))
                              Padding(
                                padding: const EdgeInsets.all(TapeSpace.sm),
                                child: Text(
                                  l.libraryIncompleteTitle,
                                  style: t.sectionTitle,
                                ),
                              ),
                            _modelRow(context, row, linked == row['id']),
                          ],
                        ],
                      ),
                    ),
                  if (offset > 0 || offset + pageSize < total)
                    SideActions(
                      children: [
                        SideButton(
                          label: l.libraryPrevious,
                          onPressed: offset > 0
                              ? () {
                                  offset -= pageSize;
                                  search();
                                }
                              : null,
                        ),
                        SideButton(
                          label: l.libraryNext,
                          onPressed: offset + pageSize < total
                              ? () {
                                  offset += pageSize;
                                  search();
                                }
                              : null,
                        ),
                      ],
                    ),
                ],
              ],
              if (searchError.isNotEmpty) ...[
                TapeNote(searchError, tone: TapeTone.error),
                SideButton(label: l.libraryRetry, onPressed: search),
              ],
              if (linked != null)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: SideButton(
                    key: const ValueKey('inspector-library-generic'),
                    label: l.libraryGenericAction,
                    onPressed: enabled ? () => widget.choose(null) : null,
                  ),
                ),
            ],
          ),
        ),
        if (details case final data?) _Specifications(data: data),
        if (detailError.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: TapeSpace.sm),
            child: TapeNote(detailError, tone: TapeTone.error),
          ),
        if (widget.manage case final manage?)
          Padding(
            padding: const EdgeInsets.only(top: TapeSpace.lg),
            child: SideButton(
              label: l.libraryManage,
              icon: Icons.folder_open_outlined,
              onPressed: enabled
                  ? () async {
                      await manage();
                      if (mounted) await search();
                    }
                  : null,
            ),
          ),
      ],
    );
  }

  bool _needsValues(Map row) =>
      (row['missing_values'] as List?)?.isNotEmpty == true;

  Widget _modelRow(BuildContext context, Map row, bool selected) {
    final t = TapeTokens.of(context);
    final l = AppLocalizations.of(context);
    final manufacturer = '${row['manufacturer'] ?? ''}';
    final fullName = '${row['name']}';
    final includesMaker =
        manufacturer.isNotEmpty &&
        fullName.toLowerCase().startsWith('${manufacturer.toLowerCase()} ');
    final name = maker != null && includesMaker
        ? fullName.substring(manufacturer.length + 1)
        : fullName;
    return TapePressable(
      key: ValueKey('inspector-library-${row['id']}'),
      selected: selected,
      exclusive: true,
      outlined: false,
      padding: const EdgeInsets.symmetric(
        horizontal: TapeSpace.sm,
        vertical: TapeSpace.xs,
      ),
      onPressed: widget.disabled
          ? null
          : () {
              if (!selected || details?['relink_required'] == true) {
                unawaited(widget.choose(row));
              }
            },
      builder: (_, color) => Row(
        children: [
          Icon(
            selected ? Icons.check : Icons.circle_outlined,
            size: TapeSize.icon,
            color: selected ? t.accent : t.faint,
          ),
          const SizedBox(width: TapeSpace.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  maker == null && manufacturer.isNotEmpty && !includesMaker
                      ? '$name · $manufacturer'
                      : name,
                  style: t.control.copyWith(color: color),
                ),
                if (_needsValues(row))
                  Text(
                    l.libraryMissing(
                      (row['missing_values'] as List)
                          .map((field) => libraryMissingName(l, '$field'))
                          .join(', '),
                    ),
                    style: t.description,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Specifications extends StatelessWidget {
  const _Specifications({required this.data});
  final Map data;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final record = data['record'] as Map;
    final account = data['library'] as Map?;
    final t = TapeTokens.of(context);
    final groups = [
      for (final (key, title) in [
        ('electrical_characteristics', l.libraryCharacteristics),
        ('recommended_operating_conditions', l.libraryOperatingConditions),
        ('absolute_maximum_ratings', l.libraryRatings),
      ])
        if (record[key] case final Map group when group.isNotEmpty)
          (title, group),
    ];
    final sources = [
      for (final source in (record['sources'] as List? ?? const []))
        if (source['url'] case final String url when url.isNotEmpty)
          (source['title']?.toString(), url),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (groups.isNotEmpty)
          SideGroup(
            caption: l.librarySpecifications,
            prominent: true,
            child: SideCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final (index, (title, group)) in groups.indexed) ...[
                    if (index > 0) Divider(height: 1, color: t.border),
                    ExpansionTile(
                      tilePadding: const EdgeInsets.symmetric(
                        horizontal: TapeSpace.sm,
                      ),
                      childrenPadding: const EdgeInsets.all(TapeSpace.sm),
                      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                      shape: const Border(),
                      dense: true,
                      minTileHeight: TapeSize.control,
                      title: Text(title, style: t.sectionTitle),
                      children: [
                        for (final entry in group.entries)
                          if (entry.value case final Map q)
                            if (['min', 'typ', 'max'].any(q.containsKey))
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: TapeSpace.xs,
                                ),
                                child: Text(
                                  [
                                    libraryQuantityText(
                                      l.localeName,
                                      '${entry.key}',
                                    ),
                                    for (final (key, label) in [
                                      ('min', l.libraryMinimum),
                                      ('typ', l.libraryTypical),
                                      ('max', l.libraryMaximum),
                                    ])
                                      if (q[key] case final num value)
                                        '$label ${_shown(value, q['unit'])}',
                                    if (q['note'] case final String note
                                        when note.isNotEmpty)
                                      note,
                                  ].join(' · '),
                                  style: t.control,
                                ),
                              ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        if (sources.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: TapeSpace.sm),
            child: SideActions(
              children: [
                for (final (index, (title, url)) in sources.indexed)
                  Tooltip(
                    message: [
                      l.libraryCopyDatasheet,
                      if (title != null && title.isNotEmpty) title,
                    ].join('\n'),
                    child: TextButton.icon(
                      style: TextButton.styleFrom(foregroundColor: t.accent),
                      icon: const Icon(Icons.link, size: TapeSize.icon),
                      label: Text(
                        sources.length == 1
                            ? l.libraryDatasheet
                            : '${l.libraryDatasheet} ${index + 1}',
                      ),
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: url));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(l.accessCopied)),
                          );
                        }
                      },
                    ),
                  ),
              ],
            ),
          )
        else
          const SizedBox(height: TapeSpace.sm),
        if (data['relink_required'] == true)
          _recordNote(
            t,
            backendText(
              l.localeName,
              'This part uses its saved model. Link the record again to use its values.',
            ),
          ),
        if (data['consult_only'] case final String reason when account == null)
          _recordNote(
            t,
            [
              l.libraryConsultOnly,
              ...reason
                  .split(', ')
                  .map((field) => libraryValueText(l.localeName, field)),
            ].join(' · '),
          ),
        if (account != null)
          _recordNote(
            t,
            [
              l.libraryHelp,
              if (account['simulation'] case final String text)
                backendText(l.localeName, text),
              for (final assumption
                  in (account['assumed'] as List? ?? const []))
                if (assumption is String && assumption.isNotEmpty)
                  backendText(l.localeName, assumption),
              if (account['not_modelled'] case final List fields
                  when fields.isNotEmpty)
                backendText(l.localeName, 'Not modelled: ${fields.join("; ")}'),
              if ((account['estimated'] as List?)?.isNotEmpty == true)
                '${l.libraryEstimates} · ${(account['estimated'] as List).map((field) => libraryQuantityText(l.localeName, '$field')).join(', ')}',
            ].join('\n'),
          ),
      ],
    );
  }

  Widget _recordNote(TapeTokens t, String text) => Padding(
    padding: const EdgeInsets.only(bottom: TapeSpace.xs),
    child: TapeNote(text, style: t.description),
  );
}

/// A base unit takes an engineering prefix; anything else is printed as read.
String _shown(num value, Object? unit) => switch (unit) {
  null || '1' => '$value',
  'ohm' => siValue(value, 'Ω'),
  'F' || 'H' || 'V' || 'A' || 'Hz' || 'W' || 's' => siValue(value, '$unit'),
  _ => '$value $unit',
};

/// How a value the record still asks for is called.
String libraryMissingName(AppLocalizations l, String key) => switch (key) {
  'value' => l.libraryPrimaryInductance,
  'turns_ratio' => l.libraryTurnsRatio,
  'primary_ohms' => l.libraryPrimaryResistance,
  'secondary_ohms' => l.librarySecondaryResistance,
  _ => libraryValueText(l.localeName, key),
};
