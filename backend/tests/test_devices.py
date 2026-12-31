"""Logic, switches, sensors, optocouplers and cables against their datasheet behaviour."""
import itertools
import math
import re
from pathlib import Path

import pytest

from app import devices
from app.core import Circuit, Part
from app.spice import simulate

LETTERS = 'abcdefghijklmnopqr'


def part(id, value, *nets, **fields):
    return Part(id=id, value=value, **dict(zip(LETTERS, nets)), **fields)


def wired(model, nets, value=1, ref='W1'):
    """A chip with the named pins on the given nets and every other pin on its own net."""
    names = devices.CATALOG[model]['terminals']
    assert not set(nets) - set(names), set(nets) - set(names)
    return part(ref, value, *(nets.get(n, f'{ref.lower()}_{i}') for i, n in enumerate(names)), model=model)


def supplied(parts, volts=5):
    return Circuit(parts=[part('V1', volts, 'vcc', '0'), part('R99', 1e5, 'vcc', '0'), *parts])


def op(parts, volts=5):
    found = simulate(supplied(parts, volts), 'op', 'vcc')
    return dict(zip(found['nodes'], found['rows'][0][1:]))


def logic_supply(model):
    names = devices.CATALOG[model]['terminals']
    return ('VCC', 'GND') if 'GND' in names else ('VDD' if 'VDD' in names else 'VCC', 'VSS')


def outputs(model, inputs, outs, volts=5):
    """The logic levels on the outputs for the inputs given as pin=bit."""
    high, low = logic_supply(model)
    nets = {high: 'vcc', low: '0'}
    nets |= {name: 'vcc' if bit else '0' for name, bit in inputs.items()}
    nets |= {name: f'o{i}' for i, name in enumerate(outs)}
    found = op([wired(model, nets), *(part(f'R{i+1}', 1e5, f'o{i}', '0') for i in range(len(outs)))], volts)
    levels = [found[f'o{i}'] / volts for i in range(len(outs))]
    assert all(v < .1 or v > .9 for v in levels), levels
    return [int(v > .5) for v in levels]


GATES = [('cd4011b', 'A B', 'J', lambda a, b: not (a and b)), ('cd4001b', 'C D', 'K', lambda a, b: not (a or b)),
         ('cd4081b', 'E F', 'L', lambda a, b: a and b), ('cd4071b', 'G H', 'M', lambda a, b: a or b),
         ('cd4070b', 'A B', 'J', lambda a, b: a != b), ('cd4077b', 'A B', 'J', lambda a, b: a == b),
         ('sn74hc00', '1A 1B', '1Y', lambda a, b: not (a and b)), ('sn74hc02', '2A 2B', '2Y', lambda a, b: not (a or b)),
         ('sn74hc86', '4A 4B', '4Y', lambda a, b: a != b), ('cd4093b', 'A B', 'J', lambda a, b: not (a and b))]


@pytest.mark.parametrize('model, names, out, function', GATES, ids=[g[0] for g in GATES])
def test_gate_truth_tables(model, names, out, function):
    for bits in itertools.product((0, 1), repeat=2):
        assert outputs(model, dict(zip(names.split(), bits)), [out]) == [int(bool(function(*bits)))], bits


@pytest.mark.parametrize('model, names, out, function', [
    ('cd4023b', ['A', 'B', 'C'], 'J', lambda b: not all(b)), ('cd4025b', ['D', 'E', 'F'], 'K', lambda b: not any(b)),
    ('cd4073b', ['G', 'H', 'I'], 'L', all), ('cd4075b', ['A', 'B', 'C'], 'J', any),
    ('cd4002b', ['A', 'B', 'C', 'D'], 'J', lambda b: not any(b)), ('cd4082b', ['E', 'F', 'G', 'H'], 'K', all),
    ('sn74hc10', ['1A', '1B', '1C'], '1Y', lambda b: not all(b)),
    ('cd4049ub', ['C'], 'I', lambda b: not b[0]), ('cd4050b', ['F'], 'L', lambda b: b[0]),
    ('cd4069ub', ['F'], 'L', lambda b: not b[0]), ('sn74hc14', ['6A'], '6Y', lambda b: not b[0])])
def test_wider_gates(model, names, out, function):
    for bits in (tuple(0 for _ in names), tuple(1 for _ in names), (1, *(0 for _ in names[1:]))):
        assert outputs(model, dict(zip(names, bits)), [out]) == [int(bool(function(bits)))], bits


def test_decoders_and_multiplexer():
    lines = [f'Y{k}' for k in range(8)]
    assert outputs('sn74hc138', dict(A=1, B=0, C=1, G1=1, G2A=0, G2B=0), lines) == [int(k != 5) for k in range(8)]
    assert outputs('sn74hc138', dict(A=1, B=0, C=1, G1=0, G2A=0, G2B=0), lines) == [1] * 8
    assert outputs('sn74hc139', {'1G': 0, '1A': 0, '1B': 1}, [f'1Y{k}' for k in range(4)]) == [1, 1, 0, 1]
    assert outputs('sn74hc157', {'A/B': 1, '1A': 0, '1B': 1, 'G': 0}, ['1Y']) == [1]
    assert outputs('sn74hc157', {'A/B': 0, '1A': 0, '1B': 1, 'G': 0}, ['1Y']) == [0]


def test_tristate_buffer_lets_go_of_its_output():
    for enable, expected in ((0, 5), (1, 2.5)):
        found = op([wired('sn74hc125', {'VCC': 'vcc', 'GND': '0', '1A': 'vcc', '1Y': 'out',
                                        '1OE': 'vcc' if enable else '0'}),
                    part('R1', 1e5, 'vcc', 'out'), part('R2', 1e5, 'out', '0')])
        assert found['out'] == pytest.approx(expected, abs=.05)


def test_schmitt_oscillator_swings_between_its_thresholds():
    circuit = Circuit(parts=[
        part('V1', 5, 'vcc', '0'), part('V2', 0, 'in', '0'), part('R9', 1e4, 'in', '0'),
        wired('sn74hc14', {'VCC': 'vcc', 'GND': '0', '1A': 't', '1Y': 'out'}),
        part('R1', 1e4, 'out', 't'), part('C1', 1e-7, 't', '0')])
    rows = simulate(circuit, 'tran', 't', {'source': 'V2', 'waveform': 'sine', 'amplitude': 0,
                                           'frequency': 1000, 'stop': .01})['rows']
    late = [v for t, v in ((r[0], r[1]) for r in rows) if t > .003]
    # Between the typical thresholds at 4.5 to 5 V.
    assert min(late) == pytest.approx(1.77, abs=.25) and max(late) == pytest.approx(2.77, abs=.3)


def clocked(model, nets, outs, edges, stop, volts=5, extra=()):
    """Output levels of a chip just before each of the given times, with a 1 kHz square clock."""
    high, low = logic_supply(model)
    circuit = Circuit(parts=[
        part('V1', volts, 'vcc', '0'), part('V2', 0, 'clk', '0'), part('R97', 1e4, 'clk', '0'),
        wired(model, {high: 'vcc', low: '0'} | nets), *extra,
        *(part(f'R{i+1}', 1e5, net, '0') for i, net in enumerate(outs))])
    found = []
    for net in outs:
        rows = simulate(circuit, 'tran', net, {'source': 'V2', 'waveform': 'square', 'amplitude': volts,
                                               'offset': 0, 'frequency': 1000, 'stop': stop})['rows']
        found.append([int(min(rows, key=lambda r: abs(r[0] - at))[1] > volts / 2) for at in edges])
    return found


# Instants inside each period, after the rising and after the falling edge have acted.
PERIODS = [(.9 + n) * 1e-3 for n in range(10)]


@pytest.mark.parametrize('model, nets', [
    ('cd4013b', {'CLOCK1': 'clk', 'D1': 'nq', 'NQ1': 'nq', 'Q1': 'q', 'SET1': '0', 'RESET1': '0'}),
    ('sn74hc74', {'1CLK': 'clk', '1D': 'nq', '1NQ': 'nq', '1Q': 'q', '1PRE': 'vcc', '1CLR': 'vcc'})])
def test_flipflop_divides_by_two(model, nets):
    [q] = clocked(model, nets, ['q'], PERIODS[:6], .006)
    assert q in ([1, 0, 1, 0, 1, 0], [0, 1, 0, 1, 0, 1])


def test_binary_counter_counts_after_reset():
    reset = [part('C98', 1e-6, 'vcc', 'rst'), part('R98', 500, 'rst', '0')]
    q = clocked('cd4024b', {'CLOCK': 'clk', 'RESET': 'rst', 'Q1': 'q1', 'Q2': 'q2', 'Q3': 'q3'},
                ['q1', 'q2', 'q3'], PERIODS[:8], .008, extra=reset)
    counts = [a + 2 * b + 4 * c for a, b, c in zip(*q)]
    assert all((b - a) % 8 == 1 for a, b in zip(counts[1:], counts[2:])), counts


def test_decade_counter_walks_its_outputs():
    reset = [part('C98', 1e-6, 'vcc', 'rst'), part('R98', 500, 'rst', '0')]
    nets = {'CLOCK': 'clk', 'CLOCK INHIBIT': '0', 'RESET': 'rst', 'CARRY OUT': 'carry'}
    outs = [f'q{k}' for k in range(10)]
    nets |= {f'Q{k}': f'q{k}' for k in range(10)}
    levels = clocked('cd4017b', nets, [*outs, 'carry'], PERIODS, .01, extra=reset)
    active = [[k for k in range(10) if levels[k][i]] for i in range(10)]
    assert all(len(a) == 1 for a in active), active
    assert all((b[0] - a[0]) % 10 == 1 for a, b in zip(active[1:], active[2:])), active
    assert [levels[10][i] for i in range(10)] == [int(a[0] < 5) for a in active]


def test_shift_register_passes_a_one_along():
    nets = {'CLK': 'clk', 'CLR': 'rst', 'A': 'vcc', 'B': 'vcc', 'QA': 'qa', 'QB': 'qb', 'QC': 'qc'}
    clear = [part('C98', 1e-7, 'rst', '0'), part('R98', 2000, 'vcc', 'rst')]
    a, b, c = clocked('sn74hc164', nets, ['qa', 'qb', 'qc'], PERIODS[:5], .005, extra=clear)
    assert sorted(a) == a and sorted(b) == b and sorted(c) == c and c[-1] == 1
    assert a.index(1) < b.index(1) < c.index(1)


@pytest.mark.parametrize('control, ohms', [('vcc', 470), ('0', 1e10)])
def test_analog_switch_resistance(control, ohms):
    found = op([wired('cd4066b', {'VDD': 'vcc', 'VSS': '0', 'CONTROL A': control, 'A1': 'x', 'A2': 'y'}),
                part('V2', 1, 'x', '0'), part('R1', 1000, 'y', '0')])
    assert found['y'] == pytest.approx(1000 / (1000 + ohms), abs=1e-3)


@pytest.mark.parametrize('model, controls, pin, common', [
    ('cd4051b', {'A': 1, 'B': 1, 'C': 0}, 'CH3', 'COM'), ('cd4052b', {'A': 0, 'B': 1}, 'X2', 'XCOM'),
    ('cd4053b', {'B': 1}, 'BY', 'BCOM'), ('cd4053b', {'C': 0}, 'CX', 'CCOM')])
def test_multiplexers_connect_the_addressed_channel(model, controls, pin, common):
    for inhibit in (0, 1):
        nets = {'VDD': 'vcc', 'VSS': '0', 'VEE': '0', 'INH': 'vcc' if inhibit else '0', pin: 'x', common: 'y'}
        nets |= {name: 'vcc' if bit else '0' for name, bit in controls.items()}
        found = op([wired(model, nets), part('V2', 2, 'x', '0'), part('R1', 1e4, 'y', '0')], 10)
        assert found['y'] == pytest.approx(0 if inhibit else 2 * 1e4 / (1e4 + 180), abs=.01)


@pytest.mark.parametrize('celsius', [0, 25, 100])
def test_temperature_sensors(celsius):
    found = op([wired('lm35', {'+VS': 'vcc', 'VOUT': 'a', 'GND': '0'}, celsius),
                wired('tmp235', {'VDD': 'vcc', 'VOUT': 'b', 'GND': '0'}, celsius, 'W2'),
                wired('lm335', {'+': 'c', '-': '0'}, celsius, 'W3'), part('R3', 4700, 'vcc', 'c')])
    assert found['a'] == pytest.approx(.01 * celsius, abs=2e-3)
    assert found['b'] == pytest.approx(.5 + .01 * celsius, abs=2e-3)
    assert found['c'] == pytest.approx(2.98 + .01 * (celsius - 25), abs=5e-3)


@pytest.mark.parametrize('model, ratio', [('4n25', .5), ('4n35', 1.0)])
def test_optocoupler_current_transfer(model, ratio):
    found = op([wired(model, {'ANODE': 'a', 'CATHODE': '0', 'EMITTER': '0', 'COLLECTOR': 'c'}),
                part('R1', 370, 'vcc', 'a'), part('R2', 100, 'vcc', 'c')])
    current = (5 - found['a']) / 370
    assert found['a'] == pytest.approx(1.3, abs=.05)
    assert (5 - found['c']) / 100 == pytest.approx(ratio * current, rel=.01)


def test_cable_capacitance_makes_a_low_pass():
    metres, source = 10, 1e5
    circuit = Circuit(parts=[part('V1', 0, 'in', '0'), part('R1', source, 'in', 'a'),
                             part('W1', metres, 'a', '0', 'out', '0', model='cable'),
                             part('R2', 1e9, 'out', '0')])
    rows = simulate(circuit, 'ac', 'out', {'source': 'V1', 'start': 100, 'stop': 1e6,
                                           'points_per_decade': 100})['rows']
    corner = 1 / (2 * math.pi * source * 130e-12 * metres)
    near = min(rows, key=lambda r: abs(r[0] - corner))
    assert near[1] == pytest.approx(1 / math.sqrt(1 + (near[0] / corner) ** 2), rel=.01)


def test_cable_figures_are_checked():
    assert devices.cable_numbers('cable(r=0.03 c=1e-10)') == dict(r=.03, c=1e-10)
    for text in ('cable()', 'cable(c=1e-10)', 'cable(r=0.03 x=1)', 'cable(r=nan)', 'cable(r=0.1) .include x'):
        assert devices.cable_numbers(text) is None
    for model, value in (('cable', 0), ('lm35', 200), ('cd4011b', 2)):
        with pytest.raises(ValueError):
            wired(model, {}, value)


def test_the_interface_knows_the_same_pins():
    source = (Path(__file__).resolve().parents[2] / 'frontend/lib/part_types.dart').read_text()
    for name, entry in devices.CATALOG.items():
        found = re.search(rf"^  '{name}': \[(.*?)\],", source, re.M | re.S)
        assert found, name
        assert tuple(t.replace("\\'", "'") for t in re.findall(r"'((?:[^'\\]|\\.)*)'", found[1])) == entry['terminals'], name
