"""Comparators, the LM13700, the timers and the regulators against their datasheet figures."""
import math

import pytest

from app import chips, library
from app.core import Circuit, Part
from app.physical import execute
from app.physical.connectivity import compare_electrical_and_physical_topology as compare
from app.spice import simulate

LETTERS = 'abcdefghijklmnop'


def part(id, value, *nets, **fields):
    return Part(id=id, value=value, **dict(zip(LETTERS, nets)), **fields)


def chip(model, *nets):
    return part('W1', 1, *nets, model=model)


def voltages(*parts):
    circuit = Circuit(parts=list(parts))
    op = simulate(circuit, 'op', circuit.nodes()[-1])
    return dict(zip(op['nodes'], op['rows'][0][1:]))


@pytest.mark.parametrize('model, supply, expected', [
    ('7805', 9, 5), ('7812', 18, 12), ('7815', 20, 15), ('7824', 30, 24), ('78l05', 9, 5), ('7805', 6, 4),
    ('7905', -9, -5), ('7912', -18, -12), ('7915', -20, -15)])
def test_fixed_regulators(model, supply, expected):
    nets = {'78l05': ('out', '0', 'in')}.get(model) or (('0', 'in', 'out') if model[1] == '9' else ('in', '0', 'out'))
    load = abs(expected) / .05
    found = voltages(part('V1', supply, 'in', '0'), chip(model, *nets), part('R1', load, 'out', '0'))
    assert found['out'] == pytest.approx(expected, abs=.03)


def test_adjustable_regulators_and_shunt_reference():
    found = voltages(part('V1', 15, 'in', '0'), chip('lm317', 'adj', 'out', 'in'),
                     part('R1', 240, 'out', 'adj'), part('R2', 720, 'adj', '0'), part('R3', 1000, 'out', '0'))
    assert found['out'] == pytest.approx(1.25 * (1 + 720 / 240) + 50e-6 * 720, abs=.02)
    found = voltages(part('V1', 15, '0', 'in'), chip('lm337', 'adj', 'in', 'out'),
                     part('R1', 240, 'out', 'adj'), part('R2', 720, 'adj', '0'), part('R3', 1000, 'out', '0'))
    assert found['out'] == pytest.approx(-1.25 * 4 - 65e-6 * 720, abs=.02)
    found = voltages(part('V1', 12, 'in', '0'), part('R1', 1000, 'in', 'k'), chip('tl431', 'k', '0', 'k'))
    assert found['k'] == pytest.approx(2.495, abs=.005)
    found = voltages(part('V1', 12, 'in', '0'), part('R1', 1000, 'in', 'k'), chip('tl431', 'k', '0', 'ref'),
                     part('R2', 1e4, 'k', 'ref'), part('R3', 1e4, 'ref', '0'))
    assert found['k'] == pytest.approx(4.99, abs=.04)


@pytest.mark.parametrize('plus, minus, high', [(3, 2, True), (2, 3, False)])
def test_comparators_have_open_collectors(plus, minus, high):
    found = voltages(part('V1', 5, 'vcc', '0'), part('V2', plus, 'p', '0'), part('V3', minus, 'm', '0'),
                     part('R1', 1e4, 'vcc', 'out'), chip('lm393', 'out', 'm', 'p', '0', '0', 'p', 'o2', 'vcc'))
    assert found['out'] == pytest.approx(5 if high else 0, abs=.05)
    found = voltages(part('V1', 12, 'vcc', '0'), part('V2', plus, 'p', '0'), part('V3', minus, 'm', '0'),
                     part('R1', 1e4, 'vcc', 'out'), chip('lm311', '0', 'p', 'm', '0', 'b', 's', 'out', 'vcc'))
    assert found['out'] == pytest.approx(12 if high else 0, abs=.05)


@pytest.mark.parametrize('volts, current', [(.2, 500e-6), (.01, 500e-6 * math.tanh(.01 / .0517))])
def test_lm13700_output_current(volts, current):
    # The bias pin rests 1.2 V above V-: the resistor sets 500 uA.
    nets = ['ia', 'd1', 'p', '0', 'out', 'vn', '0', 'b1', 'b2', '0', 'vp', 'o2', '0', '0', 'd2', 'ib']
    found = voltages(part('V1', 9, 'vp', '0'), part('V2', 9, '0', 'vn'), part('V3', volts, 'p', '0'),
                     part('R1', (9 - (-9 + 1.205)) / 500e-6, 'vp', 'ia'), part('R2', 1e6, 'vp', 'ib'),
                     part('R3', 1000, 'out', '0'), chip('lm13700', *nets))
    assert found['out'] == pytest.approx(current * 1000, rel=.03)


def astable(model, supply):
    ra, rb, c = 1e4, 1e5, 10e-9
    return (ra, rb, c, Circuit(parts=[
        part('V1', supply, 'vcc', '0'), part('R1', ra, 'vcc', 'd'), part('R2', rb, 'd', 't'),
        part('C1', c, 't', '0'), part('R3', 1e4, 'out', '0'),
        chip(model, '0', 't', 'out', 'vcc', 'cv', 't', 'd', 'vcc')]))


@pytest.mark.parametrize('model, supply', [('ne555', 9), ('tlc555', 5)])
def test_555_astable_frequency(model, supply):
    ra, rb, c, circuit = astable(model, supply)
    period = math.log(2) * (ra + 2 * rb) * c
    rows = simulate(circuit, 'tran', 'out', {'source': 'V1', 'stop': 4 * period, 'maxstep': period / 400,
                                             'waveform': 'step', 'amplitude': supply, 'offset': 0})['rows']
    # A rising edge counts once the output has been low: not every wiggle of the solver.
    edges, low = [], True
    for time, value, *_ in rows:
        if low and value > .7 * supply:
            edges.append(time)
            low = False
        elif value < .2 * supply:
            low = True
    measured = (edges[-1] - edges[1]) / (len(edges) - 2)
    assert measured == pytest.approx(period, rel=.05)


def test_555_reset_holds_the_output_low():
    found = voltages(part('V1', 9, 'vcc', '0'), part('R3', 1e4, 'out', '0'), part('V2', 1, 't', '0'),
                     chip('ne555', '0', 't', 'out', '0', 'cv', 't', 'd', 'vcc'))
    assert found['out'] == pytest.approx(0, abs=.01)


def test_records_are_linked_to_their_model():
    records = library.shipped()
    linked = {library.chip(r) for r in records.values()} - {None}
    assert linked == set(library.CHIP_RECORDS.values()) | {'cable'}
    found = library.search(None, '', 'W', 200)['components']
    assert {c['chip'] for c in found} == linked
    regulator = chip('7805', 'in', '0', 'out')
    fields, account = library.link(regulator, records['ti-ua7805'])
    assert fields['device'] == 'ti-ua7805' and account['assumed']
    with pytest.raises(ValueError):
        library.link(regulator, records['ti-lm317'])


@pytest.mark.parametrize('kind', ['breadboard', 'stripboard', 'perfboard'])
def test_every_chip_is_mounted(kind):
    for name, found in chips.CATALOG.items():
        nets = [f'n{i}' for i in range(len(found['terminals']))]
        nets[found['ground']] = '0'
        circuit = Circuit(parts=[part('V1', 9, nets[-1] if nets[-1] != '0' else nets[0], '0'), chip(name, *nets),
                                 *(part(f'R{i}', 1000, n, '0') for i, n in enumerate(nets, 1) if n != '0')])
        layout = execute(circuit, None, f'generate_{kind}_layout', {})
        assert layout['validation']['valid'] and compare(circuit, layout)['equivalent'], name
        assert layout['placements']['W1']['package'] == f'chip-{name}'
