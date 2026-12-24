import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../design_system/backend_messages.dart';
import '../design_system/dialog.dart';
import '../design_system/error_text.dart';
import '../l10n/app_localizations.dart';
import 'board_text.dart';

typedef CutCommand = Future<dynamic> Function(String, Map<String, dynamic>);

/// Warnings carry stable codes, so they read in the language of the interface.
String cutWarning(AppLocalizations l, Map warning) {
  final items = List<String>.from(warning['items'] ?? const []);
  String sides() => items.map((s) => cutSide(l, s)).join(', ');
  final text = switch (warning['code']) {
    'missing_dimensions' => l.cutMissingDimensions,
    'external_parts' => l.cutExternalParts,
    'undefined_wire_paths' => l.cutWirePaths,
    'indicative_dimensions' => l.cutIndicative,
    'overlapping_bodies' => l.cutOverlap,
    'jumper_crosses_body' => l.cutJumperCrosses,
    'margin_limited_by_board' => l.cutMarginLimited,
    'body_beyond_edge' => l.cutBeyondEdge,
    'layout_not_valid' => l.cutNotValid,
    final other => '$other',
  };
  final list =
      const {
        'margin_limited_by_board',
        'body_beyond_edge',
      }.contains(warning['code'])
      ? sides()
      : items.join(', ');
  return list.isEmpty ? text : '$text: $list';
}

String cutSide(AppLocalizations l, String side) => switch (side) {
  'left' => l.cutLeft,
  'right' => l.cutRight,
  'top' => l.cutTop,
  'bottom' => l.cutBottom,
  _ => side,
};

/// Read-only proposal; the board changes only through the confirmed crop.
/// Pops the outline to draw, or `true` after the board was cropped.
class BoardCutDialog extends StatefulWidget {
  final String kind;
  final CutCommand command;
  final Future<void> Function(Map<String, dynamic>) export;
  const BoardCutDialog({
    super.key,
    required this.kind,
    required this.command,
    required this.export,
  });

  @override
  State<BoardCutDialog> createState() => _BoardCutDialogState();
}

class _BoardCutDialogState extends State<BoardCutDialog> {
  final margin = TextEditingController(text: '2.54');
  final tolerance = TextEditingController(text: '1');
  Map? plan;
  Map<String, dynamic> asked = const {};
  String? problem;
  bool busy = false, confirming = false;
  int request = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (request == 0) propose();
  }

  @override
  void dispose() {
    margin.dispose();
    tolerance.dispose();
    super.dispose();
  }

  double? number(TextEditingController field, double high) {
    final value = double.tryParse(field.text.trim().replaceAll(',', '.'));
    return value != null && value.isFinite && value >= 0 && value <= high
        ? value
        : null;
  }

  Future<void> propose() async {
    final l = boardStrings(context);
    final m = number(margin, 50), t = number(tolerance, 10);
    final generation = ++request;
    if (m == null || t == null) {
      setState(() {
        plan = null;
        confirming = false;
        problem = l.cutInvalidNumber;
      });
      return;
    }
    final options = {'margin_mm': m, 'tolerance_mm': t};
    setState(() {
      busy = true;
      plan = null;
      confirming = false;
      problem = null;
    });
    try {
      final reply = await widget.command('propose_board_cut', {
        'kind': widget.kind,
        ...options,
      });
      if (!mounted || generation != request) return;
      setState(() {
        plan = reply as Map?;
        asked = options;
      });
    } catch (e) {
      if (mounted && generation == request) {
        setState(() => problem = errorText(e));
      }
    } finally {
      if (mounted && generation == request) setState(() => busy = false);
    }
  }

  Future<void> crop() async {
    setState(() => busy = true);
    try {
      await widget.command('apply_board_cut', {
        'kind': widget.kind,
        ...asked,
        'keep': plan!['keep'],
        'confirm': true,
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      // The project may have changed meanwhile: an old proposal is useless.
      if (!mounted) return;
      setState(() {
        plan = null;
        confirming = false;
        busy = false;
        problem = errorText(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = boardStrings(context);
    final format = NumberFormat.decimalPatternDigits(
      locale: Localizations.localeOf(context).toString(),
      decimalDigits: 2,
    );
    String size(dynamic pair) =>
        '${format.format(pair[0])} × ${format.format(pair[1])} mm';
    final p = plan;
    final ready = p != null && p['empty'] != true && p['cuttable'] == true;
    final t = TapeTokens.of(context);
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: TapeSpace.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: t.label)),
          const SizedBox(width: TapeSpace.md),
          SelectableText(value, textAlign: TextAlign.end, style: t.value),
        ],
      ),
    );
    Widget field(TextEditingController controller, String label, String key) =>
        TapeNumericField(
          fieldKey: ValueKey(key),
          controller: controller,
          label: label,
          unit: 'mm',
          onChanged: (_) => propose(),
        );
    final TapeStatusIndicator? status = problem != null
        ? TapeStatusIndicator(
            backendText(l.localeName, problem!),
            tone: TapeTone.error,
          )
        : busy
        ? TapeStatusIndicator(l.cutWorking, tone: TapeTone.busy)
        : confirming
        ? TapeStatusIndicator(l.cutConfirm, tone: TapeTone.warning)
        : null;
    return TapeDialog(
      title: l.cutTitle,
      description: l.cutHelp,
      size: widget.kind == 'breadboard'
          ? TapeDialogSize.standard
          : TapeDialogSize.workspace,
      height: widget.kind == 'breadboard' ? null : 600,
      onClose: () => Navigator.pop(context),
      side: !ready
          ? null
          : TapeSection(
              title: l.cutWarnings,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final w in p['warnings'] as List)
                    Padding(
                      padding: const EdgeInsets.only(bottom: TapeSpace.sm),
                      child: TapeNote(
                        cutWarning(l, w as Map),
                        tone: TapeTone.warning,
                        toneLabel: l.ercWarning,
                      ),
                    ),
                  Text(l.cutDisclaimer, style: t.description),
                ],
              ),
            ),
      status: status,
      actions: [
        TapeSecondaryButton(
          label: l.boardClose,
          onPressed: () => Navigator.pop(context),
        ),
        if (ready) ...[
          TapeMenuButton<String>(
            label: l.boardExport,
            items: [
              for (final f in ['pdf', 'svg', 'png', 'csv', 'json'])
                (f, f.toUpperCase()),
            ],
            onSelected: busy
                ? null
                : (f) => widget.export({...asked, 'layer': 'cut', 'format': f}),
          ),
          TapeSecondaryButton(
            label: l.cutShow,
            onPressed: busy
                ? null
                : () => Navigator.pop(
                    context,
                    List<num>.from(p['outline_grid'] as List),
                  ),
          ),
          if (p['cut_needed'] == true)
            TapePrimaryButton(
              label: confirming ? l.cutConfirmAction : l.cutApply,
              onPressed: busy
                  ? null
                  : confirming
                  ? crop
                  : () => setState(() => confirming = true),
            ),
        ],
      ],
      children: [
        if (widget.kind != 'breadboard')
          TapeSection(
            title: l.cutParameters,
            child: TapeGrid(
              children: [
                field(margin, l.cutMargin, 'cut-margin'),
                field(tolerance, l.cutTolerance, 'cut-tolerance'),
              ],
            ),
          ),
        if (p?['empty'] == true) TapeNote(l.boardAreaEmpty),
        if (p != null && p['empty'] != true && p['cuttable'] == false)
          TapeSection(
            title: l.cutSizes,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                row(l.cutOccupiedRows, '${p['occupied_rows']}'),
                row(
                  l.cutCompatible,
                  (p['compatible_presets'] as List).isEmpty
                      ? l.cutNoPreset
                      : (p['compatible_presets'] as List).join(', '),
                ),
                const SizedBox(height: TapeSpace.sm),
                Text(l.cutBreadboardNote, style: t.description),
              ],
            ),
          ),
        if (ready) ...[
          TapeSection(
            title: l.cutSizes,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                row(
                  l.boardAreaHoles,
                  '${p['hole_columns']} × ${p['hole_rows']}',
                ),
                row(l.boardAreaCentres, size(p['centre_span_mm'])),
                row(l.boardAreaEnvelope, size(p['envelope_mm'])),
                row(
                  l.cutFinished,
                  '${size(p['finished_mm'])}\n'
                  '${p['finished_columns']} × ${p['finished_rows']} ${l.cutHoles}',
                ),
                row(l.cutRough, size(p['rough_cut_mm'])),
                row(
                  l.cutEdgeDistance,
                  [
                    for (final e in (p['hole_to_edge_mm'] as Map).entries)
                      '${cutSide(l, '${e.key}')} ${format.format(e.value)} mm',
                  ].join('\n'),
                ),
                row(
                  l.cutSides,
                  (p['cut_sides'] as List).isEmpty
                      ? l.cutNone
                      : (p['cut_sides'] as List)
                            .map((s) => cutSide(l, '$s'))
                            .join(', '),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
