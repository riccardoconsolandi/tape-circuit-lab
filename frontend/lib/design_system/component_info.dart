import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import 'component_guides.dart';
import 'component_info_graph.dart';
import 'component_info_text.dart';
import 'dialog.dart';

/// What a component is, in plain words: the idea, the formulas, the kinds of
/// the same family and how it is used.
class ComponentInfoDialog extends StatefulWidget {
  final Map part;
  const ComponentInfoDialog({required this.part, super.key});

  @override
  State<ComponentInfoDialog> createState() => _ComponentInfoDialogState();
}

class _ComponentInfoDialogState extends State<ComponentInfoDialog> {
  String page = 'theory';

  Widget _bullets(List<String> items, IconData icon, Color color) {
    final t = TapeTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, s) in items.indexed)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : TapeSpace.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Icon(icon, size: TapeSize.icon, color: color),
                ),
                const SizedBox(width: TapeSpace.sm),
                Expanded(child: Text(s, style: _reading(t))),
              ],
            ),
          ),
      ],
    );
  }

  /// Text meant to be read, not scanned.
  static TextStyle _reading(TapeTokens t) =>
      t.control.copyWith(fontSize: 14, height: 1.5);

  Widget _type(InfoType type, bool current) {
    final l = AppLocalizations.of(context);
    final t = TapeTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(TapeSpace.md),
      decoration: BoxDecoration(
        color: current ? t.selected : t.panel,
        borderRadius: BorderRadius.circular(TapeRadius.section),
        border: Border.all(color: current ? t.accent : t.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            type.name.of(l.localeName),
            style: t.sectionTitle.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (current) Text(l.infoThisOne, style: t.description),
          const SizedBox(height: TapeSpace.xs),
          Text(type.text.of(l.localeName), style: t.control),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = TapeTokens.of(context);
    final locale = l.localeName;
    final kind = '${widget.part['id']}'[0];
    final info = infoFor(kind)!;
    final typeId = infoTypeOf(widget.part);
    final type = info.types.where((e) => e.id == typeId).firstOrNull;
    final family = componentGuide(l, kind)!.split('\n').first;
    final graph = infoGraph(kind, typeId);
    return TapeDialog(
      title: type?.name.of(locale) ?? family,
      description: l.infoSubtitle('${widget.part['id']}'),
      height: 640,
      onClose: () => Navigator.pop(context),
      tab: page,
      onTab: (id) => setState(() => page = id),
      tabs: [
        TapeTab('theory', l.infoTheory, key: const ValueKey('info-theory')),
        TapeTab(
          'formulas',
          l.infoFormulas,
          key: const ValueKey('info-formulas'),
        ),
        if (info.types.isNotEmpty)
          TapeTab('types', l.infoTypes, key: const ValueKey('info-types')),
        TapeTab('use', l.infoUse, key: const ValueKey('info-use')),
      ],
      scrollKey: ValueKey('info-page-$page'),
      status: TapeStatusIndicator(l.infoLimits),
      children: [
        switch (page) {
          'formulas' => TapeStack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, (formula, meaning)) in info.formulas.indexed)
                    Padding(
                      padding: EdgeInsets.only(top: i == 0 ? 0 : TapeSpace.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            formula,
                            style: t.value.copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: t.accent,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(meaning.of(locale), style: _reading(t)),
                        ],
                      ),
                    ),
                ],
              ),
              if (graph != null)
                TapeSection(
                  title: graph.title.of(locale),
                  description:
                      '${graph.example.of(locale)} ${l.infoGraphNote(graph.formula)}',
                  child: InfoGraphView(graph, locale),
                ),
            ],
          ),
          'types' => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, e) in info.types.indexed) ...[
                if (i > 0) const SizedBox(height: TapeSpace.md),
                _type(e, e == type),
              ],
            ],
          ),
          'use' => TapeStack(
            children: [
              TapeSection(
                title: l.infoUsedFor,
                child: _bullets(
                  [for (final e in info.uses) e.of(locale)],
                  Icons.check,
                  t.accent,
                ),
              ),
              TapeSection(
                title: l.infoCare,
                child: _bullets(
                  [for (final e in info.cautions) e.of(locale)],
                  Icons.warning_amber_rounded,
                  t.warning,
                ),
              ),
            ],
          ),
          _ => TapeStack(
            children: [
              if (type != null)
                TapeSection(
                  title: type.name.of(locale),
                  child: Text(type.text.of(locale), style: _reading(t)),
                ),
              TapeSection(
                title: type == null ? null : l.infoFamily(family),
                child: Text(info.theory.of(locale), style: _reading(t)),
              ),
              TapeSection(
                title: l.infoPicture,
                child: Text(info.picture.of(locale), style: _reading(t)),
              ),
            ],
          ),
        },
      ],
    );
  }
}
