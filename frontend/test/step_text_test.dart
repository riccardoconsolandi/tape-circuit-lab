import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/l10n/app_localizations_en.dart';
import 'package:tape_circuit_lab/l10n/app_localizations_it.dart';
import 'package:tape_circuit_lab/physical_editor/step_text.dart';

void main() {
  // Real steps produced by the backend for RC and PNP layouts.
  final fixture =
      jsonDecode(File('test/fixtures/assembly_steps.json').readAsStringSync())
          as Map<String, dynamic>;
  final all = [
    for (final e in fixture.entries)
      for (final s in e.value as List) (e.key, s as Map),
  ];
  final en = AppLocalizationsEn(), it = AppLocalizationsIt();

  test('English is rebuilt exactly as the backend wrote it', () {
    for (final (name, step) in all.where((e) => e.$2['kind'] != 'insert')) {
      expect(
        stepText(en, step),
        step['text'],
        reason: '$name step ${step['index']} (${step['kind']})',
      );
    }
  });

  test('a transistor terminal is printed as on the schematic symbol', () {
    final step = all
        .map((e) => e.$2)
        .firstWhere((s) => s['kind'] == 'insert' && s['id'] == 'Q1');
    expect(stepText(it, step), contains('1 Emettitore (E) a '));
    expect(stepText(it, step), isNot(contains('(c)')));
  });

  test('every kind of step is covered by the fixtures', () {
    expect(
      {for (final (_, s) in all) s['kind']},
      containsAll([
        'prepare',
        'warning',
        'cut',
        'insert',
        'solder',
        'join',
        'continuity',
        'bridges',
      ]),
    );
  });

  test('Italian differs from English in the instruction words', () {
    for (final (name, step) in all) {
      final text = stepText(it, step);
      expect(text, isNot(step['text']), reason: '$name ${step['kind']}');
    }
  });

  test('Italian keeps identifiers, holes and numbers untouched', () {
    final insert = all
        .map((e) => e.$2)
        .firstWhere((s) => s['kind'] == 'insert' && s['id'] == 'R1');
    final text = stepText(it, insert);
    expect(text, startsWith('Inserisci R1 '));
    for (final hole in (insert['holes'] as List)) {
      expect(text, contains('$hole'));
    }
    expect(text, contains('Controlla ogni terminale.'));
  });

  test('a step without a known kind keeps the English text', () {
    expect(
      stepText(it, {'kind': 'mystery', 'text': 'Do the thing.'}),
      'Do the thing.',
    );
    expect(stepText(it, {'text': 'Old step'}), 'Old step');
  });

  test('a placement step reads values and pins like the schematic', () {
    Map part(String id) => all
        .map((e) => e.$2)
        .firstWhere((s) => s['kind'] == 'insert' && s['id'] == id);
    expect(stepText(en, part('C1')), startsWith('Insert C1 100 nF · '));
    expect(stepText(en, part('R1')), startsWith('Insert R1 10 kΩ · '));
    expect(stepText(en, part('Q1')), startsWith('Insert Q1 · onsemi 2N3906'));
    expect(stepText(en, part('C1')), contains('. 1 (a) to C1, 2 (b) to E1.'));
    expect(stepText(en, part('V1')), contains('positive voltage. Check each'));
    for (final (name, step) in all.where((e) => e.$2['kind'] == 'insert')) {
      for (final l in [en, it]) {
        final text = stepText(l, step);
        expect(text, isNot(contains('  ')), reason: name);
        for (final t in step['terminals'] as List) {
          expect(text, contains('${t['hole']}'), reason: name);
        }
      }
    }
  });
}
