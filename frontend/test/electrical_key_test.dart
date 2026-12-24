import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/main.dart';

Map<String, dynamic> circuit(String ratio, {String value = '10000.0'}) =>
    jsonDecode(
      '{"parts": [{"id": "R1", "a": "vin", "b": "out", "value": $value, '
      '"position": 0.5, "turns_ratio": $ratio, "primary_ohms": $ratio, '
      '"secondary_ohms": $ratio, "law": "linear", "heater_ohms": null}]}',
    );

void main() {
  test('1 and 1.0 are the same electrical circuit (RC-B89)', () {
    // The reply to an example writes 1, the stored circuit 1.0.
    expect(electrical(circuit('1')), electrical(circuit('1.0')));
  });

  test('a changed value is a different electrical circuit', () {
    expect(
      electrical(circuit('1')),
      isNot(electrical(circuit('1', value: '4700.0'))),
    );
    expect(electrical(circuit('1')), isNot(electrical(circuit('1.5'))));
  });
}
