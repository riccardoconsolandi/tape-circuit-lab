import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'design_system/backend_messages.dart';
import 'design_system/dialog.dart';
import 'design_system/side_panel.dart';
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
    return SideGroup(
      caption: l.libraryTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (available > 0 || linked != null)
            Text(
              linked == null
                  ? l.libraryGeneric
                  : l.libraryCurrent('${widget.part['device_name'] ?? linked}'),
            ),
          if (linked != null) ...[
            if (details case final data?) _Specifications(data: data),
            if (detailError.isNotEmpty)
              TapeNote(detailError, tone: TapeTone.error),
            SideButton(
              key: const ValueKey('inspector-library-generic'),
              label: l.libraryGenericAction,
              onPressed: enabled ? () => widget.choose(null) : null,
            ),
          ],
          if (available > 0) ...[
            DropdownButtonFormField<String>(
              key: ValueKey((
                'inspector-library-maker',
                maker,
                manufacturers.contains(maker),
              )),
              initialValue: manufacturers.contains(maker) ? maker : '',
              isExpanded: true,
              decoration: InputDecoration(labelText: l.libraryManufacturer),
              items: [
                DropdownMenuItem(
                  value: '',
                  child: Text(
                    l.libraryAllManufacturers,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                for (final name in manufacturers)
                  DropdownMenuItem(
                    value: name,
                    child: Text(name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: enabled
                  ? (value) {
                      maker = value == '' ? null : value;
                      offset = 0;
                      search();
                    }
                  : null,
            ),
            TextField(
              key: const ValueKey('inspector-library-query'),
              maxLength: 80,
              decoration: InputDecoration(
                labelText: l.libraryQuery,
                counterText: '',
              ),
              onChanged: (value) {
                query = value;
                offset = 0;
                search(typing: true);
              },
            ),
            if (loading) const LinearProgressIndicator(),
            if (!loading && searchError.isEmpty) ...[
              if (total == 0) TapeNote(l.libraryNoMatches),
              for (final row in rows)
                SideButton(
                  key: ValueKey('inspector-library-${row['id']}'),
                  label: [
                    row['name'],
                    if (row['manufacturer'] case final String name
                        when name.isNotEmpty)
                      name,
                    if ((row['missing_values'] as List?)?.isNotEmpty == true)
                      l.libraryNeedsValues,
                  ].join(' · '),
                  onPressed:
                      enabled &&
                          (linked != row['id'] ||
                              details?['relink_required'] == true)
                      ? () => widget.choose(row)
                      : null,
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
          if (widget.manage case final manage?)
            SideButton(
              label: l.libraryManage,
              onPressed: enabled
                  ? () async {
                      await manage();
                      if (mounted) await search();
                    }
                  : null,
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (record['manufacturer'] case final String name when name.isNotEmpty)
          Text('${l.libraryManufacturer} · $name'),
        for (final (key, title) in [
          ('electrical_characteristics', l.libraryCharacteristics),
          ('recommended_operating_conditions', l.libraryOperatingConditions),
          ('absolute_maximum_ratings', l.libraryRatings),
        ])
          if (record[key] case final Map group when group.isNotEmpty)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(title),
              children: [
                for (final entry in group.entries)
                  if (entry.value case final Map q)
                    if (['min', 'typ', 'max'].any(q.containsKey))
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          [
                            '${entry.key}'.replaceAll('_', ' '),
                            for (final (key, label) in [
                              ('min', l.libraryMinimum),
                              ('typ', l.libraryTypical),
                              ('max', l.libraryMaximum),
                            ])
                              if (q[key] case final num value)
                                '$label $value${q['unit'] == null || q['unit'] == '1' ? '' : " ${q['unit']}"}',
                            if (q['note'] case final String note
                                when note.isNotEmpty)
                              note,
                          ].join(' · '),
                        ),
                      ),
              ],
            ),
        for (final source in (record['sources'] as List? ?? const []))
          if (source['url'] case final String url when url.isNotEmpty)
            SelectableText('${source['title'] ?? l.libraryDatasheet}\n$url'),
        if (data['relink_required'] == true)
          TapeNote(
            backendText(
              l.localeName,
              'This part uses its saved model. Link the record again to use its values.',
            ),
          ),
        if (data['consult_only'] case final String reason when account == null)
          TapeNote(
            [
              l.libraryConsultOnly,
              ...reason
                  .split(', ')
                  .map((field) => libraryValueText(l.localeName, field)),
            ].join(' · '),
          ),
        if (account != null)
          TapeNote(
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
                '${l.libraryEstimates} · ${(account['estimated'] as List).join(', ')}',
            ].join('\n'),
          ),
      ],
    );
  }
}
