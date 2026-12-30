import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/design_system/schematic_wires.dart';

void main() {
  bool supply(String net) => net == 'vcc';

  test('each node has one colour, different from the nodes it touches', () {
    final parts = [
      ['vcc', '0'],
      ['vcc', 'base'],
      ['base', '0'],
      ['vcc', 'coll'],
      ['coll', 'base', 'emit'],
      ['emit', '0'],
    ];
    final colours = netColours(parts, isSupply: supply);
    expect(colours['0'], groundColour);
    expect(colours['vcc'], supplyColour);
    expect({colours['base'], colours['coll'], colours['emit']}.length, 3);
  });

  test('nets that share no part differ too, while colours are left', () {
    final colours = netColours([
      for (var i = 0; i < netPalette.length; i++) ['n$i', '0'],
    ]);
    expect(colours.values.toSet().length, netPalette.length + 1);
  });

  test('a colour stays while parts are added elsewhere', () {
    final before = [
      ['in', 'mid'],
      ['mid', 'out'],
    ];
    final first = netColours(before);
    final after = netColours([
      ...before,
      ['out', 'load'],
      ['load', '0'],
    ]);
    for (final net in ['in', 'mid', 'out']) {
      expect(after[net], first[net], reason: net);
    }
  });
}
