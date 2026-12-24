"""Hum engine against solutions worked out by hand."""
import json
import math
from pathlib import Path
from threading import Event

import pytest

from app.core import Circuit, Part
from app.hum import COPPER_OHM_M, analyze
from app.physical import execute


def part(ident, a, b, value, **fields):
    return Part(id=ident, a=a, b=b, value=value, x=100, y=100, **fields)


def wire(a, b, ohms=None, length=50, area=.5):
    return dict(a=a, b=b, length_mm=length, area_mm2=area, ohms=ohms)


def two_devices(**box):
    """A source in one earthed device, the input of another, one cable between them."""
    circuit = Circuit(parts=[part('V1', 'hot', '0', 0), part('R1', 'hot', 'in', 600), part('R2', 'in', '0', 1e6)])
    return circuit, dict(
        terminals={'V1.b': 'far', 'R2.b': 'near'}, wires=[wire('far', 'near', ohms=.1428, length=3000)],
        chassis={'player': dict(earth_ohms=.1, earth_volts=.05), 'amp': dict(earth_ohms=1e-6, earth_volts=0)},
        joins=[dict(point='far', chassis='player'), dict(point='near', chassis='amp', **box)])


@pytest.mark.parametrize('lift', [0, 10])
def test_earth_loop_matches_the_voltage_divider(lift):
    circuit, options = two_devices(ohms=lift)
    result = analyze(circuit, 'in', options)
    expected = .05*.1428/(.1428+.1+1e-6+lift)*1e6/(1e6+600)
    assert result['rows'][0][1] == pytest.approx(expected, rel=2e-3)
    assert result['hum_V'] == pytest.approx(expected, rel=2e-3)
    assert result['causes'][0]['cause'] == 'earth_loop'
    assert result['steady'] if 'steady' in result else not result['warnings']


def test_unknown_earth_voltage_is_declared_and_not_zero():
    circuit, options = two_devices()
    options['chassis']['player'].pop('earth_volts')
    assert 'player: voltage between earths not entered' in analyze(circuit, 'in', options)['warnings']


def shared(route):
    """A 1 A mains load whose return may cross the ground wire of the signal."""
    circuit = Circuit(parts=[part('V2', 'ac', '0', 0), part('R3', 'ac', '0', 10),
                             part('V1', 'in', '0', 0), part('R1', 'in', '0', 1e6)])
    terminals = {'V1.b': 'jack', 'R1.b': 'stage', 'R3.b': 'stage' if route == 'shared' else 'power', 'V2.b': 'power'}
    wires = [wire('stage', 'jack'), wire('jack', 'power')]
    return circuit, dict(mains={'V2': dict(rms=10)}, terminals=terminals, wires=wires)


def test_shared_wire_is_ohms_law_and_a_separate_return_removes_it():
    circuit, options = shared('shared')
    result = analyze(circuit, 'in', options)
    resistance = COPPER_OHM_M*.05/.5e-6
    # 50 mm of 0.5 mm² wire: partial inductance adds under 1.5 % at 50 Hz in quadrature.
    assert result['hum_V'] == pytest.approx(resistance*1.0, rel=2e-3)
    assert result['rows'][0][0] == 50
    top = result['wires'][0]
    assert {top['a'], top['b']} == {'stage', 'jack'}
    assert top['without_V'] < .01*result['hum_V']
    clean = analyze(*shared('separate')[:1], 'in', shared('separate')[1])
    assert clean['hum_V'] < 1e-3*result['hum_V']


def rectifier(order):
    circuit = Circuit(parts=[
        part('V2', 'a', '0', 0), part('V3', 'b', '0', 0), part('R2', 'a', 'a1', 60), part('R3', 'b', 'b1', 60),
        part('D1', 'a1', 'hv', 1), part('D2', 'b1', 'hv', 1), part('C1', 'hv', '0', 47e-6), part('R4', 'hv', '0', 3400),
        part('V1', 'in', '0', 0), part('R1', 'in', '0', 1e6)])
    terminals = {'V2.b': 'tap', 'V3.b': 'tap', 'C1.b': 'tank', 'R4.b': 'tank', 'V1.b': 'jack', 'R1.b': 'stage'}
    links = dict(bad=[('tap', 'jack'), ('jack', 'stage'), ('stage', 'tank')],
                 good=[('tap', 'tank'), ('tank', 'jack'), ('jack', 'stage')])[order]
    return circuit, dict(mains={'V2': dict(rms=25), 'V3': dict(rms=25, phase=180)}, terminals=terminals,
                         wires=[wire(a, b) for a, b in links],
                         chassis={'amp': dict(earth_volts=0)}, joins=[dict(point='jack', chassis='amp')])


def test_rectifier_pulses_reach_the_input_only_through_shared_ground():
    circuit, options = rectifier('bad')
    bad = analyze(circuit, 'in', options)
    size = dict(bad['rows'])
    assert size[100] > 100*size[50]  # full-wave rectification
    assert size[200] > .1*size[100]
    assert bad['causes'][0]['cause'] == 'ground_wiring'
    circuit, options = rectifier('good')
    good = analyze(circuit, 'in', options)
    assert good['hum_V'] < bad['hum_V']/100


def test_ripple_on_the_supply_matches_an_independent_integration():
    circuit = Circuit(parts=[part('V2', 'ac', '0', 0), part('R2', 'ac', 'hv', 100), part('C1', 'hv', '0', 1e-4)])
    options = dict(mains={'V2': dict(rms=10)}, terminals={'V2.b': 'g', 'C1.b': 'g'}, reference='g', frequency=60)
    result = analyze(circuit, 'hv', options)
    assert result['hum_V'] == pytest.approx(10/math.hypot(1, 2*math.pi*60*100*1e-4), rel=2e-3)
    assert result['causes'][0]['cause'] == 'supply'


def test_signal_gives_a_ratio():
    circuit, options = two_devices()
    quiet = analyze(circuit, 'in', options)['hum_V']
    options['signal'] = dict(source='V1', amplitude=.5*math.sqrt(2))
    result = analyze(circuit, 'in', options)
    assert result['signal_V'] == pytest.approx(.5, rel=2e-3)
    assert result['hum_V'] == pytest.approx(quiet, rel=1e-3)  # a loud tone is not counted as hum
    assert result['hum_dB'] == pytest.approx(20*math.log10(result['hum_V']/result['signal_V']))


def test_metal_chassis_without_earth_is_refused_even_if_quieter():
    circuit, options = two_devices()
    options['chassis']['amp'] = dict(protection='none')
    with pytest.raises(ValueError, match='no protective earth'):
        analyze(circuit, 'in', options)


@pytest.mark.parametrize('change, message', [
    (dict(terminals={'V1.b': 'far'}), 'Choose a ground point for: R2.b'),
    (dict(wires=[], joins=[]), 'No ground wire reaches: far'),
    (dict(terminals={'V1.b': 'far', 'R2.b': 'near', 'R1.a': 'near'}), 'Not a ground terminal: R1.a'),
    (dict(mains={'R1': dict(rms=1)}), 'must be a voltage source'),
    (dict(joins=[dict(point='far', chassis='nobody')]), 'unknown point or chassis'),
    (dict(frequency=400), 'Ground wiring, frequency'),
    (dict(board=dict(kind='turretboard')), 'Generate this board first')])
def test_incomplete_wiring_is_explained(change, message):
    circuit, options = two_devices()
    with pytest.raises(ValueError, match=message):
        analyze(circuit, 'in', dict(options, **change))


def test_cancel():
    stop = Event()
    stop.set()
    circuit, options = two_devices()
    with pytest.raises(ValueError, match='cancelled'):
        analyze(circuit, 'in', options, stop)


@pytest.mark.parametrize('kind', ['turretboard', 'perfboard'])
def test_ground_wires_come_from_the_board(kind):
    circuit = Circuit(parts=[part('V2', 'ac', '0', 0), part('R2', 'ac', 'x', 10), part('R3', 'x', '0', 10),
                             part('C1', 'x', '0', 1e-6), part('R4', 'x', '0', 1e4)])
    circuit.layouts[kind] = execute(circuit, {}, f'generate_{kind}_layout', {'timeout': 10})
    result = analyze(circuit, 'x', dict(mains={'V2': dict(rms=1)}, board=dict(kind=kind, area_mm2=.5)))
    layout = circuit.layouts[kind]
    assert result['wires'] and len(result['points']) >= 2
    for w in result['wires']:
        length = math.dist(layout['holes'][w['a'].upper()], layout['holes'][w['b'].upper()])*layout['pitch_mm']
        assert w['length_mm'] == pytest.approx(length)
        assert w['ohms'] == pytest.approx(COPPER_OHM_M*length*1e-3/.5e-6)
    json.dumps(result, allow_nan=False)


def test_leakage_of_an_insulated_device_crosses_the_shield():
    circuit, options = two_devices()
    options['chassis']['player'] = dict(protection='insulated', leakage_ma=.5)
    assert analyze(circuit, 'in', options)['hum_V'] == pytest.approx(.5e-3*.1428, rel=2e-3)
    options['chassis']['player'].pop('leakage_ma')
    assert 'player: leakage current not entered' in analyze(circuit, 'in', options)['warnings']


def test_causes_keep_their_phase_and_60_hz_is_supported():
    circuit, options = shared('shared')
    options.update(frequency=60, chassis={'amp': dict(earth_volts=0)}, joins=[dict(point='power', chassis='amp')])
    result = analyze(circuit, 'in', options)
    assert result['rows'][0][0] == 60
    assert {c['cause']: c['resolved'] for c in result['causes']} == {
        'ground_wiring': True, 'supply': False, 'earth_loop': False}


def test_ideal_op_amp_output_uses_a_declared_ground_point():
    circuit = Circuit(parts=[part('V1', 'in', '0', 0), part('U1', 'in', '0', 10, c='out'), part('R1', 'out', '0', 1e4)])
    options = dict(terminals={'V1.b': 'g', 'U1.b': 'g', 'R1.b': 'g'}, reference='g')
    result = analyze(circuit, 'out', options)
    assert 'U1.ref: ground point assumed at the output' in result['warnings']
    assert not result['resolved']


def test_a_wire_without_current_is_not_blamed():
    circuit, options = shared('separate')
    options['wires'].append(wire('stage', 'spare'))
    result = analyze(circuit, 'in', options)
    assert not any(w['resolved'] for w in result['wires'])


@pytest.mark.parametrize('wiring', ['turretboard', 'star', 'chain'])
def test_the_window_request_runs_on_a_tube_amplifier(wiring):
    # Both files are checked by frontend/test/hum_dialog_test.dart.
    fixtures = Path(__file__).resolve().parents[2]/'frontend/test/fixtures'
    circuit = Circuit.model_validate(json.loads((fixtures/'hum_circuit.json').read_text()))
    options = json.loads((fixtures/'hum_options.json').read_text())[wiring]
    result = analyze(circuit, 'out', options)
    assert result['resolved'] and not result['warnings']
    assert {c['cause']: c['resolved'] for c in result['causes']}['earth_loop']
    assert result['signal_V'] > 5
    print(wiring, result['hum_V'], result['hum_dB'], result['causes'])


def test_the_window_shows_what_a_bad_chain_does():
    # Charging pulses cross the input ground only in the bad order.
    fixtures = Path(__file__).resolve().parents[2]/'frontend/test/fixtures'
    circuit = Circuit.model_validate(json.loads((fixtures/'hum_circuit.json').read_text()))
    options = json.loads((fixtures/'hum_options.json').read_text())
    good, bad = (analyze(circuit, 'out', options[k]) for k in ('good_chain', 'bad_chain'))
    assert bad['hum_V'] > 3*good['hum_V']
    assert bad['causes'][0]['cause'] == 'ground_wiring'
    assert good['causes'][0]['cause'] == 'supply'
    assert any(w['resolved'] and 'v1_b' in (w['a'], w['b']) for w in bad['wires'])
