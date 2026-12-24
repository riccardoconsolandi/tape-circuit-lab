import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'dialog.dart';
import 'si.dart';

/// Reads one rating. An empty field is an unknown limit; [ok] is false when the
/// text is not an accepted number. Tolerance is typed as a percentage.
({num? value, bool ok}) readRating(String key, String text) {
  if (text.trim().isEmpty) return (value: null, ok: key != 'tolerance');
  final value = siNumber(text);
  if (value == null) return (value: null, ok: false);
  if (key == 'tolerance') {
    return (value: value / 100, ok: value >= 0 && value <= 100);
  }
  return (value: value, ok: value > 0);
}

/// Asks for the tolerance and nominal limits of [part]. Null when cancelled.
Future<Map<String, num?>?> askRatings(
  BuildContext context,
  Map<String, dynamic> part,
) => showDialog<Map<String, num?>>(
  context: context,
  builder: (_) => _RatingsDialog(part: part),
);

class _RatingsDialog extends StatefulWidget {
  const _RatingsDialog({required this.part});
  final Map<String, dynamic> part;

  @override
  State<_RatingsDialog> createState() => _RatingsDialogState();
}

class _RatingsDialogState extends State<_RatingsDialog> {
  static const keys = ['tolerance', 'watts', 'volts', 'amps'];
  late final fields = {
    for (final key in keys) key: TextEditingController(text: initial(key)),
  };
  bool checked = false;

  String initial(String key) {
    final value = widget.part[key];
    if (value is! num) return '';
    final shown = key == 'tolerance' ? value * 100 : value;
    return shown
        .toStringAsPrecision(10)
        .replaceFirst(RegExp(r'(?<=\.\d*)0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  @override
  void dispose() {
    for (final field in fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  void apply() {
    final read = {
      for (final key in keys) key: readRating(key, fields[key]!.text),
    };
    if (read.values.any((r) => !r.ok)) {
      setState(() => checked = true);
      return;
    }
    Navigator.pop(context, {
      for (final entry in read.entries) entry.key: entry.value.value,
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return TapeDialog(
      title: '${widget.part['id']} · ${l.ratingsTitle}',
      description: l.ratingsHelp,
      autofocus: false,
      onClose: () => Navigator.pop(context),
      actions: [
        TapeSecondaryButton(
          label: l.uiCancel,
          onPressed: () => Navigator.pop(context),
        ),
        TapePrimaryButton(label: l.uiApply, onPressed: apply),
      ],
      children: [
        TapeSection(
          child: TapeGrid(
            columns: 2,
            children: [
              for (final (key, label, unit) in [
                ('tolerance', l.ratingsTolerance, '%'),
                ('watts', l.ratingsPower, 'W'),
                ('volts', l.ratingsVoltage, 'V'),
                ('amps', l.ratingsCurrent, 'A'),
              ])
                TapeNumericField(
                  fieldKey: ValueKey('rating-$key'),
                  controller: fields[key],
                  autofocus: key == 'tolerance',
                  label: label,
                  unit: unit,
                  error: checked && !readRating(key, fields[key]!.text).ok
                      ? l.ratingsInvalid
                      : null,
                  onChanged: checked ? (_) => setState(() {}) : null,
                  onSubmitted: apply,
                ),
            ],
          ),
        ),
      ],
    );
  }
}
