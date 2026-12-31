import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/dynamic_transfer.dart';

void main() {
  test('the signal source is offered before the supplies', () {
    final parts = <Map<String, dynamic>>[
      {'id': 'V2', 'value': 9, 'a': '9v', 'b': '0'},
      {'id': 'V3', 'value': 4.5, 'a': 'bias', 'b': '0'},
      {'id': 'V1', 'value': 0, 'a': 'in', 'b': '0'},
      {'id': 'R1', 'value': 1, 'a': '9v', 'b': 'in', 'c': 'bias'},
      {'id': 'R2', 'value': 1, 'a': 'bias', 'b': '0'},
    ];
    expect(dynamicSources(parts), ['V1', 'V3', 'V2']);
  });
}
