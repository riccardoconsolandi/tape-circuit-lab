import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/l10n/app_localizations_en.dart';
import 'package:tape_circuit_lab/l10n/app_localizations_it.dart';
import 'package:tape_circuit_lab/physical_editor/report_text.dart';

void main() {
  // Real answers of the backend for a tube amplifier, a transistor stage and an LED meter.
  final answer =
      jsonDecode(File('test/fixtures/report_phrases.json').readAsStringSync())
          as Map<String, dynamic>;

  test('an Italian report leaves only names and links as written', () {
    final words = reportWords(AppLocalizationsIt(), answer);
    final same = [
      for (final e in words.entries)
        if (e.key == e.value) e.key,
    ];
    final name = RegExp(
      r'^(https?:|[\w.-]+$|2 Base$|[A-Z][\w-]* \d+$|\d+( [+-])?$|\w+ (V|A)$|JJ Electronic$)',
    );
    expect([
      for (final s in same)
        if (!name.hasMatch(s)) s,
    ], isEmpty);
    expect(words['Hazard warnings'], 'Avvisi di pericolo');
    expect(words['1 Emitter'], '1 Emettitore');
    expect(
      words.keys.where((k) => k.startsWith('Hazard:')).map((k) => words[k]),
      everyElement(startsWith('Pericolo:')),
    );
  });

  test('every value of a sentence is kept', () {
    final slots = RegExp(r'\{\w+\}');
    for (final e in reportWords(AppLocalizationsIt(), answer).entries) {
      expect(
        slots.allMatches(e.value).map((m) => m[0]).toSet(),
        slots.allMatches(e.key).map((m) => m[0]).toSet(),
        reason: e.key,
      );
    }
  });

  test('an English report is not rewritten', () {
    for (final phrase in answer['phrases'].cast<String>()) {
      if ((answer['steps'] as List).any((s) => s['text'] == phrase)) continue;
      expect(reportText(AppLocalizationsEn(), phrase), phrase);
    }
  });
}
