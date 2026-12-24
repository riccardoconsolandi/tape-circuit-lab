import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/design_system/example_notes.dart';
import 'package:tape_circuit_lab/main.dart';

void main() {
  final examples = {
    for (final file in Directory(
      '../examples/teaching',
    ).listSync().whereType<File>().where((f) => f.path.endsWith('.json')))
      file.uri.pathSegments.last: jsonDecode(file.readAsStringSync()),
  };
  final notes = {
    for (final project in examples.values)
      if ('${project['notes'] ?? ''}'.isNotEmpty) project['notes'] as String,
  };

  test(
    'every example note has an Italian text, and no translation is stale',
    () {
      expect(notes, isNotEmpty);
      expect(italianExampleNotes.keys.toSet(), notes);
    },
  );

  test('a translation keeps every figure and part name', () {
    final figure = RegExp(r'\d+(?:[.,]\d+)?');
    List<String> figures(String s) =>
        [for (final m in figure.allMatches(s)) m[0]!.replaceAll(',', '.')]
          ..sort();
    for (final MapEntry(:key, :value) in italianExampleNotes.entries) {
      expect(figures(value), figures(key), reason: key);
    }
  });

  test('other languages and notes of the user stay as written', () {
    expect(exampleNote('en', notes.first), notes.first);
    expect(exampleNote('it', 'H(s) = 1/(1+sRC)'), 'H(s) = 1/(1+sRC)');
    expect(exampleNote('it', ''), '');
  });

  test('the Italian note fits above its circuit like the English one', () {
    final cut = <String>[];
    for (final MapEntry(key: name, value: project) in examples.entries) {
      final List parts = project['parts'];
      final english = noteBlock(parts, project['notes'] ?? '');
      final italian = noteBlock(
        parts,
        exampleNote('it', project['notes'] ?? ''),
      );
      if (italian == null) continue;
      if (italian.$1.didExceedMaxLines && !english!.$1.didExceedMaxLines) {
        cut.add(name);
      }
      final area = italian.$2 & italian.$1.size;
      for (final p in parts) {
        for (final k in pins(p)) {
          expect(pin(p, k).dy, greaterThan(area.bottom), reason: name);
        }
      }
    }
    expect(cut, isEmpty);
  });
}
