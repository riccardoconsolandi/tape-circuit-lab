import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';

void main() {
  test(
    'English and Italian provide the navigation and component guides',
    () async {
      final en = await AppLocalizations.delegate.load(const Locale('en'));
      final it = await AppLocalizations.delegate.load(const Locale('it'));
      expect(en.schematic, 'Schematic');
      expect(it.schematic, 'Schema');
      for (final l in [en, it]) {
        final guides = [
          l.guideR,
          l.guideC,
          l.guideL,
          l.guideV,
          l.guideI,
          l.guideD,
          l.guideQ,
          l.guideJ,
          l.guideM,
          l.guideP,
          l.guideU,
          l.guideA,
          l.guideS,
          l.guideK,
          l.guideF,
          l.guideT,
          l.guideH,
          l.guideX,
        ];
        expect(guides, hasLength(18));
        expect(guides.every((s) => s.contains('\n')), isTrue);
        expect(l.groupPassive, isNotEmpty);
      }
    },
  );
}
