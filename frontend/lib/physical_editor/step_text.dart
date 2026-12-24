import '../design_system/backend_messages.dart';
import '../design_system/si.dart';
import '../l10n/app_localizations.dart';
import 'package_text.dart';

/// "100 nF" as on the schematic; a device count only when it is not one.
String _amount(num value, Object? units) => switch (units) {
  'x' => value == 1 ? '' : '×$value',
  'ohm' => siValue(value, 'Ω'),
  _ => siValue(value, '${units ?? ''}'),
};

/// "120" for 120.0.
String siNumberText(Object? value) =>
    value is num && value == value.roundToDouble()
    ? '${value.round()}'
    : '$value';

/// Ends a non-empty catalog sentence with a full stop.
String _sentence(String text) =>
    text.isEmpty || text.endsWith('.') ? text : '$text.';

String _holes(Object? holes) => (holes as List? ?? const []).join(', ');

/// Builds an assembly instruction in the interface language from the
/// structured step. Steps without a known kind keep the backend's English text.
/// Catalog wording and board warnings are translated too; numbers and labels stay.
String stepText(AppLocalizations l, Map step) {
  final holes = step['holes'] as List? ?? const [];
  switch (step['kind']) {
    case 'prepare':
      final board = switch (step['board']) {
        'breadboard' => l.breadboard,
        'perfboard' => l.perfboard,
        'stripboard' => l.stripboard,
        'turretboard' => l.turretboard,
        final other => '$other',
      };
      return l.stepPrepare(board.toLowerCase(), '${step['pitch']}');
    case 'turrets':
      return l.stepTurrets(
        '${step['count']}',
        siNumberText(step['width']),
        siNumberText(step['height']),
      );
    case 'under':
      if (holes.length != 2) break;
      return l.stepUnder('${holes[0]}', '${holes[1]}');
    case 'chassis':
      return l.stepChassis;
    case 'warning':
      return l.stepWarning(backendText(l.localeName, '${step['detail']}'));
    case 'cut':
      if (holes.length != 2) break;
      return l.stepCut('${holes[0]}', '${holes[1]}');
    case 'insert':
      final terminals = [
        for (final t in step['terminals'] as List? ?? const [])
          l.stepTerminal(
            '${t['number']}',
            // A part whose pins are only numbered needs the number once.
            '${t['label']}' == '${t['number']}'
                ? ''
                : pinText(l, '${t['label']}'),
            '${t['symbol'] ?? t['terminal']}',
            '${t['hole']}',
          ),
      ];
      final text = l.stepInsert(
        step['external'] == true ? l.stepActionWire : l.stepActionInsert,
        '${step['id']}',
        _amount(step['value'] as num, step['units']),
        '',
        packageText(l, '${step['name']}'),
        '${step['rotation']}',
        packageText(
          l,
          '${step['orientation']}',
        ).replaceFirst(RegExp(r'\.$'), ''),
        terminals.join(', '),
        _sentence(packageText(l, '${step['polarity'] ?? ''}')),
      );
      return text.replaceAll(RegExp(' {2,}'), ' ');
    case 'solder':
      return l.stepSolder('${step['id']}', _holes(holes));
    case 'join':
      if (holes.length != 2) break;
      return l.stepJoin(
        step['via'] == 'solder' ? l.stepJoinSolder : l.stepJoinJumper,
        '${holes[0]}',
        '${holes[1]}',
        step['soldered'] == true ? l.stepSolderEndpoints : '',
      );
    case 'continuity':
      return l.stepContinuity(_holes(holes));
    case 'bridges':
      return l.stepBridges(_holes(holes));
  }
  return '${step['text']}';
}
