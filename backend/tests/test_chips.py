"""The TL072, THAT 2180 and LM3914 models against their datasheet figures, and the rotary selector."""
import math

import pytest

from app.core import Circuit, Part
from app.physical import execute
from app.physical.connectivity import compare_electrical_and_physical_topology as compare
from app.spice import simulate

LETTERS = 'abcdefghijklmnopqr'


def part(id, value, *nets, **fields):
    return Part(id=id, value=value, **dict(zip(LETTERS, nets)), **fields)


def voltages(circuit, probe='out'):
    op = simulate(circuit, 'op', probe)
    return dict(zip(op['nodes'], op['rows'][0][1:]))


def amplifier():
    """Non-inverting, gain 11, biased at half of a 9 V supply."""
    return Circuit(parts=[
        part('V1', 9, 'vcc', '0'), part('R1', 1e4, 'vcc', 'vb'), part('R2', 1e4, 'vb', '0'),
        part('C9', 1e-4, 'vb', '0'), part('V2', 0, 'in', '0'), part('C1', 1e-5, 'in', 'p'),
        part('R3', 1e5, 'p', 'vb'), part('R4', 1e4, 'out', 'm'), part('R5', 1e3, 'm', 'm2'),
        part('C2', 1e-4, 'm2', '0'), part('R6', 1e4, 'out', '0'),
        part('A1', 1e5, 'out', 'm', 'p', '0', 'vb', 's', 's', 'vcc', model='tl072')])


def test_tl072_gain_bandwidth_noise_and_rails():
    circuit = amplifier()
    assert voltages(circuit)['out'] == pytest.approx(4.5, abs=.01)
    rows = simulate(circuit, 'ac', 'out', {'source': 'V2', 'start': 1e3, 'stop': 4.773e5,
                                           'points_per_decade': 50})['rows']
    assert rows[0][1] == pytest.approx(11, rel=.01)
    # One pole: -3 dB near GBW / 11 = 477 kHz.
    assert rows[-1][1] == pytest.approx(11/math.sqrt(2), rel=.08)
    noise = simulate(circuit, 'noise', 'out', {'source': 'V2', 'start': 1e3, 'stop': 1e4,
                                               'points_per_decade': 10})
    assert noise['input_noise'][0][1] == pytest.approx(37e-9, rel=.05)
    wave = simulate(circuit, 'tran', 'out', {'source': 'V2', 'waveform': 'sine', 'amplitude': 1,
                                             'frequency': 1000, 'stop': .003})['rows']
    values = [row[1] for row in wave]
    assert 0 < min(values) < .4 and 8.6 < max(values) < 9


@pytest.mark.parametrize('control, decibels', [(0, 0), (.122, -20), (-.061, 10)])
def test_that2180_gain_law(control, decibels):
    """Input 20k, output into an inverting 20k stage, 6.1 mV/dB on EC-."""
    circuit = Circuit(parts=[
        part('V1', 4.5, 'vp', '0'), part('V2', 4.5, '0', 'vn'), part('V3', 0, 'in', '0'),
        part('R1', 2e4, 'in', 'iin'), part('V4', control, 'ec', '0'),
        part('W1', 1, 'iin', '0', 'ec', '0', 'v5', '0', 'vp', 'iout', model='that2180'),
        part('R2', 680, 'v5', 'vn'), part('R3', 2e4, 'iout', 'out'),
        part('A1', 1e5, 'out', 'iout', '0', 'vn', '0', 's', 's', 'vp', model='tl072')])
    row = simulate(circuit, 'ac', 'out', {'source': 'V3', 'start': 1e3, 'stop': 1e4,
                                          'points_per_decade': 5})['rows'][0]
    assert 20*math.log10(row[1]) == pytest.approx(decibels, abs=.1)
    assert abs(row[2]) < 2


def bargraph(signal, bar):
    nets = ['l1', '0', 'vcc', '0', 'sig', 'ref', 'ref', '0', 'vcc' if bar else 'mode']
    nets += [f'l{k}' for k in range(10, 1, -1)]
    return Circuit(parts=[part('V1', 9, 'vcc', '0'), part('V2', signal, 'sig', '0'),
                          part('R1', 1200, 'ref', '0'), part('W1', 1, *nets, model='lm3914'),
                          *(part(f'D{k}', 1, 'vcc', f'l{k}', model='led-red') for k in range(1, 11))])


@pytest.mark.parametrize('signal, bar, lit', [
    (0, True, []), (.2, True, [1]), (.7, True, [1, 2, 3, 4, 5]),
    (1.35, True, list(range(1, 11))), (.7, False, [5])])
def test_lm3914_steps(signal, bar, lit):
    found = voltages(bargraph(signal, bar), 'ref')
    assert found['ref'] == pytest.approx(1.28, abs=.01)
    assert [k for k in range(1, 11) if found[f'l{k}'] < 7.5] == lit


@pytest.mark.parametrize('position, chosen', [(0, 1), (.34, 2), (.67, 3), (1, 4)])
def test_rotary_selector(position, chosen):
    circuit = Circuit(parts=[
        part('V1', 1, 'in', '0'),
        part('S1', .01, 'in', 't1', 't2', 't3', 't4', model='rotary4', position=position),
        *(part(f'R{n}', 1000, f't{n}', '0') for n in range(1, 5))])
    found = voltages(circuit, 't1')
    assert [n for n in range(1, 5) if found[f't{n}'] > .9] == [chosen]


@pytest.mark.parametrize('kind', ['breadboard', 'stripboard', 'perfboard'])
def test_boards_take_the_new_parts(kind):
    circuit = bargraph(.5, True)
    layout = execute(circuit, None, f'generate_{kind}_layout', {})
    assert layout['validation']['valid']
    assert compare(circuit, layout)['equivalent']
    assert layout['placements']['W1']['package'] == 'lm3914-pdip18'


def test_a_bias_point_ngspice_only_approximated_is_not_shown(monkeypatch):
    from app import engine
    fallback = ([[0., 1.]], 'Note: Transient op finished successfully')
    monkeypatch.setattr(engine, '_solve', lambda *a: fallback)
    with pytest.raises(ValueError, match='DC operating point'):
        engine.run_deck('title\n.control\nop\n.endc\n.end\n')
    assert engine.run_deck('title\n.control\ntran 1u 1m\n.endc\n.end\n') == fallback
