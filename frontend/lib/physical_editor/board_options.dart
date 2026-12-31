import 'package:material_ui/material_ui.dart';

import '../design_system/dialog.dart';
import '../design_system/si.dart';
import '../l10n/app_localizations.dart';
import 'board_text.dart';

/// Shape of the next board. Pops the options, or null when cancelled.
class BoardOptionsDialog extends StatefulWidget {
  final String kind;
  final Map<String, dynamic> initial;
  const BoardOptionsDialog({
    required this.kind,
    required this.initial,
    super.key,
  });

  @override
  State<BoardOptionsDialog> createState() => _BoardOptionsDialogState();
}

class _BoardOptionsDialogState extends State<BoardOptionsDialog> {
  late final bread = widget.kind == 'breadboard';
  late final turrets = widget.kind == 'turretboard';
  late int size = widget.initial['size'] as int? ?? 400;
  late bool segmented = widget.initial['segmented'] as bool? ?? size == 830;
  late String direction =
      widget.initial['direction'] as String? ?? 'horizontal';

  /// Each limit is the one the backend accepts.
  late final numbers = <String, (num, num, String)>{
    if (bread)
      'copies': (1, 20, '${widget.initial['copies'] ?? ''}')
    else if (turrets) ...{
      'clearance_mm': (.1, 100, '${widget.initial['clearance_mm'] ?? ''}'),
      'pitch_mm': (5, 30, '${widget.initial['pitch_mm'] ?? 10}'),
      'turret_mm': (1, 10, '${widget.initial['turret_mm'] ?? 4}'),
      'gap': (1, 10, '${widget.initial['gap'] ?? ''}'),
      'rows': (1, 80, '${widget.initial['rows'] ?? ''}'),
      'cols': (2, 26, '${widget.initial['cols'] ?? ''}'),
    } else ...{
      'rows': (1, 100, '${widget.initial['rows'] ?? ''}'),
      'cols': (2, 26, '${widget.initial['cols'] ?? ''}'),
      'pitch_mm': (.5, 10, '${widget.initial['pitch_mm'] ?? 2.54}'),
    },
  };
  late final text = {
    for (final e in numbers.entries)
      e.key: TextEditingController(text: e.value.$3),
  };

  @override
  void dispose() {
    for (final field in text.values) {
      field.dispose();
    }
    super.dispose();
  }

  /// The program can choose these: it takes a larger board, or more boards,
  /// when the parts do not fit.
  late final optional = turrets
      ? const {'clearance_mm', 'gap', 'rows', 'cols'}
      : const {'rows', 'cols', 'copies'};

  String? problem(AppLocalizations l, String key) {
    final (low, high, _) = numbers[key]!;
    if (optional.contains(key) && text[key]!.text.trim().isEmpty) return null;
    final value = siNumber(text[key]!.text);
    if (value == null) return l.optInvalid;
    if (!key.endsWith('_mm') && value is! int) return l.labInteger;
    return value < low || value > high ? l.labRange('$low', '$high') : null;
  }

  void apply() {
    final l = boardStrings(context);
    if (numbers.keys.any((key) => problem(l, key) != null)) return;
    Navigator.pop(context, <String, dynamic>{
      if (!turrets)
        for (final e in widget.initial.entries)
          if (!optional.contains(e.key)) e.key: e.value,
      if (bread) ...{'size': size, 'segmented': segmented},
      if (!bread && !turrets) 'direction': direction,
      for (final key in numbers.keys)
        if (text[key]!.text.trim().isEmpty)
        // Null clears the check; an omitted size is chosen by the program.
        ...{
          if (key == 'clearance_mm') key: null,
        } else
          key: key.endsWith('_mm')
              ? siNumber(text[key]!.text)!.toDouble()
              : siNumber(text[key]!.text),
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = boardStrings(context);
    Widget field(
      String key,
      String label, [
      String? unit,
      String? hint,
      String? helper,
    ]) => TapeNumericField(
      hint: hint,
      helper: helper,
      fieldKey: ValueKey('board-$key'),
      controller: text[key],
      label: label,
      unit: unit,
      error: problem(l, key),
      onChanged: (_) => setState(() {}),
      onSubmitted: apply,
    );
    return TapeDialog(
      title: l.boardOptionsTitle,
      description: turrets ? l.boardTurretOptionsHelp : l.boardOptionsHelp,
      onClose: () => Navigator.pop(context),
      onSubmit: apply,
      actions: [
        TapeSecondaryButton(
          label: l.uiCancel,
          onPressed: () => Navigator.pop(context),
        ),
        TapePrimaryButton(
          label: l.uiApply,
          onPressed: numbers.keys.any((key) => problem(l, key) != null)
              ? null
              : apply,
        ),
      ],
      children: [
        TapeSection(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (turrets) ...[
                field(
                  'clearance_mm',
                  l.boardOptClearance,
                  'mm',
                  l.boardOptNotChecked,
                  l.boardOptClearanceHelp,
                ),
                const SizedBox(height: TapeSpace.lg),
              ],
              TapeGrid(
                children: [
                  if (bread) ...[
                    TapeSegmentedControl<int>(
                      label: l.boardOptSize,
                      value: size,
                      items: const [(170, '170'), (400, '400'), (830, '830')],
                      onChanged: (v) => setState(() => size = v),
                    ),
                    field(
                      'copies',
                      l.boardOptCopies,
                      null,
                      l.boardOptAutomatic,
                    ),
                  ] else if (turrets) ...[
                    field('pitch_mm', l.boardOptTurretPitch, 'mm'),
                    field('turret_mm', l.boardOptTurretSize, 'mm'),
                    field(
                      'rows',
                      l.boardOptTurretRows,
                      null,
                      l.boardOptAutomatic,
                    ),
                    field(
                      'cols',
                      l.boardOptTurretCols,
                      null,
                      l.boardOptAutomatic,
                    ),
                    field(
                      'gap',
                      l.boardOptTurretGap,
                      null,
                      l.boardOptAutomatic,
                    ),
                  ] else ...[
                    field('rows', l.boardOptRows, null, l.boardOptAutomatic),
                    field('cols', l.boardOptCols, null, l.boardOptAutomatic),
                    field('pitch_mm', l.boardOptPitch, 'mm'),
                    if (widget.kind == 'stripboard')
                      TapeSegmentedControl<String>(
                        label: l.boardOptDirection,
                        value: direction,
                        items: [
                          ('horizontal', l.boardOptHorizontal),
                          ('vertical', l.boardOptVertical),
                        ],
                        onChanged: (v) => setState(() => direction = v),
                      ),
                  ],
                ],
              ),
              if (bread && size != 170) ...[
                const SizedBox(height: TapeSpace.lg),
                TapeToggle(
                  label: l.boardOptSplit,
                  description: l.boardOptSplitHelp,
                  value: segmented,
                  onChanged: (v) => setState(() => segmented = v),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
