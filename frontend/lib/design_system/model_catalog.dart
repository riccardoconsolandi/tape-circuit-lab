import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'dialog.dart';

/// Models of the simulation library. Pops the model to give to [part].
class ModelCatalogDialog extends StatelessWidget {
  final Map data;
  final String? part;
  const ModelCatalogDialog({required this.data, this.part, super.key});

  /// `{is: 1e-14, bf: 100}` reads `IS 1e-14 · BF 100`.
  static String parameters(Object? value) => value is Map
      ? value.entries
            .map((e) => '${'${e.key}'.toUpperCase()} ${e.value}')
            .join('  ·  ')
      : '$value';

  /// Reliability level of the model a part names. The backend grades the named
  /// models; a card pasted or imported by the user is only as good as the source
  /// they typed for it.
  static String level(
    AppLocalizations l,
    Map data,
    String model,
    String provenance,
  ) {
    final name = model.trim().toLowerCase();
    if (RegExp(r'^opamp\d?\(').hasMatch(name)) {
      return provenance.startsWith('Derived from datasheet')
          ? l.levelDocumented
          : l.levelDeclared;
    }
    if (name.startsWith('.')) {
      return provenance.trim().isEmpty ? l.levelIdeal : l.levelDeclared;
    }
    return (data['levels'] as Map?)?[name] == 2
        ? l.levelDocumented
        : l.levelIdeal;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = TapeTokens.of(context);
    Widget row(String kind, MapEntry e, {required bool generic}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 132,
            child: Text(
              generic ? '${e.key}' : '${e.key}'.toUpperCase(),
              style: t.control.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(
              '${parameters(e.value)}\n${level(l, data, '${e.key}', '')}',
              style: t.description.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          if (part?.startsWith(kind) == true) ...[
            const SizedBox(width: TapeSpace.md),
            TapeSecondaryButton(
              label: l.uiApplyTo(part!),
              onPressed: () => Navigator.pop(context, '${e.key}'),
            ),
          ],
        ],
      ),
    );

    /// Loudspeakers and microphones: label, parameters and source.
    Widget audio(String kind, MapEntry e) {
      final entry = e.value as Map;
      const hidden = {'label', 'group', 'status', 'source', 'inches', 'type'};
      return row(
        kind,
        MapEntry(
          e.key,
          [
            '${entry['label']}',
            parameters({
              for (final p in entry.entries)
                if (!hidden.contains(p.key)) p.key: p.value,
            }),
            '${entry['source'] ?? l.genericParameters}',
          ].join('\n'),
        ),
        generic: true,
      );
    }

    final audioLibrary = (data['audio'] ?? const {}) as Map;
    final generic = (data['generic'] ?? const {}) as Map;
    final rows = [
      data['models'],
      audioLibrary['speakers'],
      audioLibrary['microphones'],
      ...generic.values,
    ].whereType<Map>().fold(0, (n, entries) => n + entries.length);
    return TapeDialog(
      title: l.modelCatalog,
      description: l.catalogHelp,
      size: TapeDialogSize.workspace,
      // As tall as its rows, so a short list leaves no empty window.
      height: (300.0 + 44 * rows).clamp(470, 680),
      onClose: () => Navigator.pop(context),
      side: TapeStack(
        children: [
          TapeNote(l.modelCatalogDisclaimer),
          Text(l.levelNone, style: t.description),
          TapeSection(
            title: l.unavailableModels,
            child: Text(
              (data['unavailable'] as List).join('   '),
              style: t.description,
            ),
          ),
          TapeSection(
            title: l.packageSource,
            child: Text('${data['source']}', style: t.description),
          ),
        ],
      ),
      actions: [
        TapeSecondaryButton(
          label: l.uiClose,
          onPressed: () => Navigator.pop(context),
        ),
      ],
      children: [
        TapeSection(
          title: l.reducedDcTeachingSets,
          description: l.catalogParameters,
          child: Column(
            children: [
              for (final e in (data['models'] as Map).entries)
                row('Q', e, generic: false),
            ],
          ),
        ),
        for (final (kind, key, title) in [
          ('Y', 'speakers', l.catalogSpeakers),
          ('G', 'microphones', l.catalogMicrophones),
        ])
          if (audioLibrary[key] case final Map entries)
            TapeSection(
              title: title,
              description: l.catalogParameters,
              child: Column(
                children: [for (final e in entries.entries) audio(kind, e)],
              ),
            ),
        if (generic.isNotEmpty)
          TapeSection(
            title: l.genericParameters,
            description: l.catalogParameters,
            child: Column(
              children: [
                for (final kind in generic.entries)
                  for (final e in (kind.value as Map).entries)
                    row('${kind.key}', e, generic: true),
              ],
            ),
          ),
      ],
    );
  }
}
