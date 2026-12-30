import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/design_system/pin_names.dart';
import 'package:tape_circuit_lab/main.dart';
import 'package:tape_circuit_lab/part_types.dart';

void main() {
  test('an imported subcircuit has the pins of its .subckt line', () {
    const model = '.subckt four p q r s gain=2\nr1 p q 1k\n.ends four';
    expect(subcircuitPins(model), ['p', 'q', 'r', 's']);
    expect(terminalCount('X', model), 4);
    final part = <String, dynamic>{
      'id': 'X1',
      'a': 'n1',
      'b': '0',
      'c': 'n3',
      'd': 'n4',
      'model': model,
    };
    expect(terminalLabels(part), ['P', 'Q', 'R', 'S']);
    expect(multipin(part), isTrue);
    expect(terminalCount('X'), 3);
  });
}
