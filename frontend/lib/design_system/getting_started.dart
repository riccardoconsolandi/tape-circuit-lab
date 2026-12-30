import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'dialog.dart';

/// Local, read-only help. Opening it never changes the circuit or runs a job.
class GettingStarted extends StatefulWidget {
  const GettingStarted({super.key});

  @override
  State<GettingStarted> createState() => _GettingStartedState();
}

class _GettingStartedState extends State<GettingStarted> {
  String query = '';
  String? chosen;

  /// Every word must occur, in any order.
  bool matches(String text) {
    final haystack = text.toLowerCase();
    return query
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .every((word) => haystack.contains(word));
  }

  /// Topics on the left, the chosen one on the right.
  Widget reader(List<(String, String)> topics) {
    final t = TapeTokens.of(context);
    final open = topics.firstWhere(
      (e) => e.$1 == chosen,
      orElse: () => topics.first,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 320,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              TapeSpace.md,
              TapeSpace.xs,
              TapeSpace.md,
              TapeSpace.md,
            ),
            children: [
              for (final (title, _) in topics)
                TapePressable(
                  key: ValueKey('help-$title'),
                  outlined: false,
                  exclusive: true,
                  selected: title == open.$1,
                  padding: const EdgeInsets.symmetric(
                    horizontal: TapeSpace.md,
                    vertical: 7,
                  ),
                  onPressed: () => setState(() => chosen = title),
                  builder: (_, color) =>
                      Text(title, style: t.control.copyWith(color: color)),
                ),
            ],
          ),
        ),
        VerticalDivider(width: 1, color: t.border),
        Expanded(
          child: SingleChildScrollView(
            key: ValueKey(open.$1),
            padding: const EdgeInsets.all(TapeSpace.xl),
            child: SelectableText(
              open.$2,
              style: t.control.copyWith(fontSize: 13, height: 1.6),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final chapters = [
      (l.helpStartTitle, l.helpStartBody),
      (l.helpRecoverTitle, l.helpRecoverBody),
      (l.helpFindTitle, l.helpFindBody),
      (l.helpEditTitle, l.helpEditBody),
      (l.helpNodesTitle, l.helpNodesBody),
      (l.helpValuesTitle, '${l.helpValuesBody}\n${l.helpLibraryModels}'),
      (l.helpSimulationTitle, l.helpSimulationBody),
      (l.helpFrequencyTitle, l.helpFrequencyBody),
      (l.helpWavesTitle, l.helpWavesBody),
      (l.helpPlotTitle, l.helpPlotBody),
      (l.helpPowerTitle, l.helpPowerBody),
      (l.helpAudioTitle, l.helpAudioBody),
      (l.helpLiveTitle, l.helpLiveBody),
      (l.helpProbeTitle, l.helpProbeBody),
      (l.helpPhysicalTitle, l.helpPhysicalBody),
      (l.helpCutTitle, l.helpCutBody),
      (l.helpAssemblyTitle, l.helpAssemblyBody),
      (l.helpAiTitle, l.helpAiBody),
      (l.helpTruthTitle, l.helpTruthBody),
    ];
    final filtered = chapters
        .where((entry) => matches('${entry.$1} ${entry.$2}'))
        .toList();
    final t = TapeTokens.of(context);
    final wide = TapeDialog.twoColumns(context);
    return TapeDialog(
      title: l.helpTitle,
      description: l.helpIntro,
      size: TapeDialogSize.workspace,
      height: 720,
      autofocus: false,
      onClose: () => Navigator.pop(context),
      actions: [
        TapeSecondaryButton(
          label: l.boardClose,
          onPressed: () => Navigator.pop(context),
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              TapeSpace.xl,
              TapeSpace.lg,
              TapeSpace.xl,
              TapeSpace.sm,
            ),
            child: Semantics(
              label: l.helpSearch,
              child: TextField(
                key: const ValueKey('help-search'),
                autofocus: true,
                style: t.control,
                decoration: InputDecoration(
                  hintText: l.helpSearch,
                  prefixIconConstraints: const BoxConstraints(
                    minWidth: TapeSize.control,
                    minHeight: TapeSize.control - 2,
                  ),
                  prefixIcon: Icon(Icons.search, size: 18, color: t.faint),
                ),
                onChanged: (value) => setState(() => query = value.trim()),
              ),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(child: Text(l.helpNoResults, style: t.description))
                : wide
                ? reader(filtered)
                : ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: TapeSpace.md,
                    ),
                    children: [
                      for (final (title, body) in filtered)
                        ExpansionTile(
                          key: PageStorageKey('$title/${query.isEmpty}'),
                          initiallyExpanded:
                              query.isNotEmpty && filtered.length <= 3,
                          dense: true,
                          shape: const Border(),
                          tilePadding: const EdgeInsets.symmetric(
                            horizontal: TapeSpace.md,
                          ),
                          title: Text(title, style: t.sectionTitle),
                          childrenPadding: const EdgeInsets.fromLTRB(
                            TapeSpace.md,
                            0,
                            TapeSpace.xl,
                            TapeSpace.lg,
                          ),
                          children: [
                            // Its own key: otherwise its scroll position is read
                            // from the open flag stored by the tile.
                            SelectableText(
                              body,
                              key: const PageStorageKey('body'),
                              style: t.control.copyWith(
                                color: t.secondary,
                                height: 1.55,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
