import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/dialog.dart';
import 'package:tape_circuit_lab/design_system/themes.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';
import 'package:tape_circuit_lab/physical_editor/board_options.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (x > y ? x + .05 : y + .05) / (x > y ? y + .05 : x + .05);
}

Widget app(Widget home, {bool dark = true}) => MaterialApp(
  theme: dark ? TapeTheme.dark : TapeTheme.light,
  localizationsDelegates: [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: home),
);

void main() {
  test('every text colour is readable on every surface that holds it', () {
    for (final t in [TapeTokens.dark, TapeTokens.light]) {
      for (final on in [
        t.background,
        t.window,
        t.panel,
        t.surface,
        t.field,
        Color.alphaBlend(t.selected, t.window),
      ]) {
        for (final text in [
          t.text,
          t.secondary,
          t.faint,
          t.accent,
          t.warning,
          t.error,
        ]) {
          expect(contrast(text, on), greaterThan(4.5), reason: '$text on $on');
        }
      }
      expect(contrast(t.onAccent, t.accent), greaterThan(4.5));
    }
  });

  testWidgets('a pressable shows focus, answers keys and can be disabled', (
    t,
  ) async {
    var pressed = 0;
    Widget card(VoidCallback? action) => app(
      TapeAnalysisCard(
        icon: Icons.graphic_eq,
        name: 'name',
        description: 'about',
        selected: false,
        onPressed: action,
      ),
    );
    await t.pumpWidget(card(() => pressed++));
    BoxDecoration look() =>
        t.widget<AnimatedContainer>(find.byType(AnimatedContainer)).decoration!
            as BoxDecoration;
    expect(look().boxShadow, isNull);
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.pumpAndSettle();
    expect(look().boxShadow, isNotNull, reason: 'visible focus');
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.sendKeyEvent(LogicalKeyboardKey.space);
    expect(pressed, 2);
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(t.getCenter(find.text('name')));
    await t.pumpAndSettle();
    expect(look().color, TapeTokens.dark.hover);
    await mouse.removePointer();
    await t.pumpWidget(card(null));
    await t.tap(find.text('name'));
    expect(pressed, 2);
  });

  testWidgets('the footer stays in view while the content scrolls', (t) async {
    t.view.physicalSize = const Size(500, 400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    var closed = 0;
    await t.pumpWidget(
      app(
        TapeDialog(
          title: 'title',
          onClose: () => closed++,
          actions: [TapePrimaryButton(label: 'go', onPressed: () {})],
          children: [
            for (var i = 0; i < 20; i++)
              TapeSection(title: 'part $i', child: const SizedBox(height: 60)),
          ],
        ),
      ),
    );
    final before = t.getRect(find.text('go'));
    expect(before.bottom, lessThan(400));
    await t.drag(find.text('part 1'), const Offset(0, -300));
    await t.pumpAndSettle();
    expect(t.getRect(find.text('go')), before);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(closed, 1);
  });

  testWidgets('a prompt returns the edited text or nothing', (t) async {
    final answers = <String?>[];
    await t.pumpWidget(
      app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => answers.add(
              await tapePrompt(context, title: 'Value', initial: '1k'),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(EditableText), '2k');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(answers, ['2k', null]);
  });

  testWidgets('board options are checked and keep unknown entries', (t) async {
    Object? chosen;
    Future<void> open(String kind, Map<String, dynamic> initial) async {
      await t.pumpWidget(
        app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async => chosen = await showDialog<Object>(
                context: context,
                builder: (_) =>
                    BoardOptionsDialog(kind: kind, initial: initial),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
    }

    await open('stripboard', {
      'unused': ['A1'],
    });
    await t.enterText(find.byKey(const ValueKey('board-rows')), '101');
    await t.pump();
    await t.tap(find.text('Apply'));
    await t.pumpAndSettle();
    expect(find.byType(BoardOptionsDialog), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('board-rows')), '30');
    await t.tap(find.text('Vertical'));
    await t.pumpAndSettle();
    await t.tap(find.text('Apply'));
    await t.pumpAndSettle();
    expect(chosen, {
      'unused': ['A1'],
      'rows': 30,
      'pitch_mm': 2.54,
      'direction': 'vertical',
    });
    await open('breadboard', {});
    await t.tap(find.text('830'));
    await t.pumpAndSettle();
    await t.tap(find.text('Apply'));
    await t.pumpAndSettle();
    // An empty number of boards is left to the program.
    expect(chosen, {'size': 830, 'segmented': false});
    await open('breadboard', {'copies': 3});
    await t.enterText(find.byKey(const ValueKey('board-copies')), '');
    await t.pump();
    await t.tap(find.text('Apply'));
    await t.pumpAndSettle();
    expect((chosen as Map).containsKey('copies'), isFalse);
  });

  testWidgets('fields, selects and choices share one height on macOS', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        theme: TapeTheme.dark,
        home: Scaffold(
          body: TapeGrid(
            children: [
              const TapeNumericField(label: 'a', value: '1', unit: 'V'),
              const TapeNumericField(label: 'b', value: '1'),
              TapeSelect<int>(
                label: 'c',
                value: 1,
                items: const [(1, 'one')],
                onChanged: (_) {},
              ),
            ],
          ),
        ),
      ),
    );
    final heights = {
      for (final e in find.byType(InputDecorator).evaluate()) e.size!.height,
    };
    expect(heights, {TapeSize.control});
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
}
