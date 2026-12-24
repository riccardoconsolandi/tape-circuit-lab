import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/main.dart';

bool _on(Offset p, Offset a, Offset b) =>
    (a.dx == b.dx && p.dx == a.dx && (p.dy - a.dy) * (p.dy - b.dy) <= 0) ||
    (a.dy == b.dy && p.dy == a.dy && (p.dx - a.dx) * (p.dx - b.dx) <= 0);

void main() {
  final files =
      Directory('../examples')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.json'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  test('wires never suggest a connection between different nets', () {
    expect(files.length, greaterThan(20));
    final loose = <String>[];
    for (final file in files) {
      final data = jsonDecode(file.readAsStringSync());
      final List parts = (data['circuit'] ?? data)['parts'];
      final routes = schematicWires(parts);
      final segments = [
        for (final (net, points) in routes.wires)
          for (var i = 1; i < points.length; i++)
            (net, points[i - 1], points[i]),
      ];
      for (final p in parts) {
        for (final k in pins(p)) {
          for (final (net, a, b) in segments) {
            expect(
              net != p[k] && _on(pin(p, k), a, b),
              isFalse,
              reason: '${file.path}: $net touches ${p['id']}.$k (${p[k]})',
            );
          }
        }
      }
      for (final (net, a, b) in segments) {
        for (final (other, c, d) in segments) {
          if (net == other) continue;
          // A shared point is allowed only strictly inside both segments.
          for (final end in [a, b]) {
            expect(
              _on(end, c, d),
              isFalse,
              reason: '${file.path}: $net/$other',
            );
          }
        }
      }
      // Every terminal of a net is reached, or reported here.
      for (final p in parts) {
        for (final k in pins(p)) {
          final net = p[k];
          if (net == '0') continue;
          final peers = {
            for (final q in parts)
              for (final j in pins(q))
                if (q[j] == net) pin(q, j),
          };
          if (peers.length < 2) continue;
          if (!segments.any((s) => s.$1 == net && _on(pin(p, k), s.$2, s.$3))) {
            loose.add('${file.path} ${p['id']}.$k $net');
          }
        }
      }
    }
    expect(loose, isEmpty);
  });

  test('example drawings keep terminals of different nets apart', () {
    for (final file in files) {
      final data = jsonDecode(file.readAsStringSync());
      final List parts = (data['circuit'] ?? data)['parts'];
      for (final p in parts) {
        for (final k in pins(p)) {
          for (final q in parts) {
            if (q['id'] == p['id']) continue;
            for (final j in pins(q)) {
              final end = multipin(q)
                  ? pin(q, j)
                  : Offset.lerp(pin(q, j), center(q), .6)!;
              expect(
                p[k] != q[j] && _on(pin(p, k), pin(q, j), end),
                isFalse,
                reason: '${file.path}: ${p['id']}.$k on ${q['id']}.$j',
              );
            }
          }
        }
      }
    }
  });

  test('routing the largest example stays interactive', () {
    Map? largest;
    for (final file in files) {
      final data = jsonDecode(file.readAsStringSync());
      final circuit = data['circuit'] ?? data;
      if (largest == null ||
          circuit['parts'].length > largest['parts'].length) {
        largest = circuit;
      }
    }
    final parts = [...largest!['parts'] as List];
    final clock = Stopwatch()..start();
    for (var i = 0; i < 5; i++) {
      parts[0] = {...parts[0] as Map<String, dynamic>, 'x': 100 + 20 * i};
      schematicWires(parts);
    }
    final each = clock.elapsedMilliseconds / 5;
    // ignore: avoid_print
    print('Wire routing, ${parts.length} parts: $each ms (debug)');
    expect(each, lessThan(1500));
  });
}
