"""Cables near each other: against closed formulas, a direct double integral and hand-solved circuits."""
import json
import math
from pathlib import Path

import numpy as np
import pytest

from app.cables import EPS0, MU0, capacitances, coupling
from app.core import Circuit
from app.hum import analyze

RADII = (.0003, .0003, .0004, .0004)
W = 2*math.pi*50


def test_two_wires_and_a_wire_over_a_plane_match_the_exact_formulas():
    for distance, radius, error in ((.01, .0004, .001), (.0025, .0004, .02)):
        between, plane = capacitances([(0, 0), (distance, 0)], [radius]*2)
        assert between[0, 1] == pytest.approx(math.pi*EPS0/math.acosh(distance/2/radius), rel=error)
        assert not plane.any()
    _, plane = capacitances([(0, 0)], [.0004], .01)
    assert plane[0] == pytest.approx(2*math.pi*EPS0/math.acosh(25), rel=.001)


def neumann(length, distance):
    return MU0/2/math.pi*(length*math.asinh(length/distance)-math.hypot(length, distance)+distance)


def test_mutual_inductance_matches_the_formula_for_finite_parallel_wires():
    length = .1
    *_, found = coupling(length, .005, .01, .0025, RADII)
    expected = neumann(length, .005)-neumann(length, .0075)-neumann(length, .015)+neumann(length, .0175)
    assert found == pytest.approx(expected, rel=1e-5)


def test_a_twisted_pair_matches_the_direct_double_integral():
    length, pitch, n = .1, .03, 1500
    q = (np.arange(n)+.5)*length/n
    total = 0
    for sign, x in ((1, 0), (-1, -.01)):
        for turn in (1, -1):
            across = .00625-turn*.00125*np.cos(2*math.pi*q/pitch)
            up = -turn*.00125*np.sin(2*math.pi*q/pitch)
            total += sign*turn*(1/np.sqrt((q[:, None]-q)**2+((across-x)**2+up**2)[:, None])).sum()
    *_, found = coupling(length, .005, .01, .0025, RADII, pitch=pitch)
    assert found == pytest.approx(MU0/4/math.pi*(length/n)**2*total, rel=.01)
    *_, straight = coupling(length, .005, .01, .0025, RADII)
    assert abs(found) < straight/20


def grid(source_ohms):
    """A source with a series resistor feeding a node loaded by 1 Mohm."""
    return Circuit.model_validate(dict(parts=[
        dict(id='V1', a='in', b='0', value=0), dict(id='R1', a='in', b='g', value=source_ohms),
        dict(id='R2', a='g', b='0', value=1e6)]))


def wiring(cable, **heater):
    return dict(terminals={'V1.b': 'near', 'R2.b': 'near'},
                heater=dict(dict(amps=1.5, point='near', reference='side'), **heater),
                cables=[dict(dict(end='R2.a', beside='heater', length_mm=100, distance_mm=10), **cable)])


def cause(result, name):
    return next(c for c in result['causes'] if c['cause'] == name)


def test_capacitance_into_a_high_impedance_node():
    result = analyze(grid(470e3), 'g', wiring({}))
    between, _, _ = coupling(.1, .01, .01, .0025, [math.sqrt(a/math.pi)*1e-3 for a in (.25, .25, .75, .75)])
    # The far heater wire and the return wire sit at ground: only the first capacitance injects.
    ohms, c = 1/(1/470e3+1/1e6), between[0, 2]
    whole = between[0].sum()
    expected = 6.3*W*c*ohms/math.hypot(1, W*whole*ohms)
    assert cause(result, 'cable_capacitance')['rms_V'] == pytest.approx(expected, rel=.005)
    assert result['causes'][0]['cause'] == 'cable_capacitance'


def test_induced_voltage_in_a_low_impedance_loop():
    # In series with the wire, so it is seen after the disturbed stretch: here through R1.
    result = analyze(grid(1), 'g', wiring(dict(end='R1.a', distance_mm=5)))
    *_, henries = coupling(.1, .005, .01, .0025, RADII)
    assert cause(result, 'cable_induction')['rms_V'] == pytest.approx(W*henries*1.5, rel=.01)
    assert cause(result, 'cable_capacitance')['rms_V'] < W*henries*1.5/50


def test_a_circuit_wire_with_mains_current_induces_the_same_way():
    circuit = Circuit.model_validate(dict(parts=[
        *[p.model_dump(exclude_none=True) for p in grid(1).parts],
        dict(id='V2', a='ac', b='0', value=0), dict(id='R3', a='ac', b='0', value=10)]))
    options = dict(terminals={k: 'near' for k in ('V1.b', 'R2.b', 'V2.b', 'R3.b')}, mains={'V2': {'rms': 20}},
                   cables=[dict(end='R1.a', beside='R3.a', length_mm=100, distance_mm=5, beside_return_mm=2.5)])
    result = analyze(circuit, 'g', options)
    *_, henries = coupling(.1, .005, .01, .0025, [math.sqrt(.25/math.pi)*1e-3]*4)
    assert cause(result, 'cable_induction')['rms_V'] == pytest.approx(W*henries*2, rel=.01)


@pytest.mark.parametrize('better', [
    dict(cable=dict(distance_mm=40)), dict(cable=dict(shield=dict(point='near'))),
    dict(cable=dict(length_mm=20)), dict(heater=dict(reference='centre')), dict(heater=dict(reference='resistors')),
    dict(cable=dict(chassis='box', height_mm=3))])
def test_the_usual_remedies_lower_the_capacitive_hum(better):
    def hum(change):
        options = wiring(change.get('cable', {}), **change.get('heater', {}))
        options |= dict(chassis={'box': dict(earth_volts=0)}, joins=[dict(point='near', chassis='box')])
        return cause(analyze(grid(470e3), 'g', options), 'cable_capacitance')['rms_V']
    assert hum(better) < .7*hum({})


def test_twisting_or_a_shield_that_carries_the_return_removes_induction():
    def hum(cable, **heater):
        return cause(analyze(grid(1), 'g', wiring(dict(end='R1.a', distance_mm=5, **cable), **heater)), 'cable_induction')['rms_V']
    open_pair = hum({})
    assert hum({}, pitch_mm=20) < open_pair/20
    assert hum(dict(shield=dict(point='near'))) < 1e-9
    # A shield connected at one end with a separate return does not stop the magnetic field.
    assert hum(dict(shield=dict(point='near', carries_return=False))) == pytest.approx(open_pair, rel=.01)


def test_causes_add_up_and_each_stretch_is_examined():
    options = wiring({})
    options['cables'].append(dict(end='R2.a', beside='heater', length_mm=20, distance_mm=30))
    result = analyze(grid(470e3), 'g', options)
    assert len(result['cables']) == 2
    long, short = result['cables']
    assert long['rms_V'] > 5*short['rms_V'] and long['without_V'] < short['without_V']


@pytest.mark.parametrize(('cable', 'message'), [
    (dict(end='R2.b'), 'not a terminal with a signal'), (dict(end='R9.a'), 'not a terminal with a signal'),
    (dict(beside='R1.b'), 'same net'), (dict(distance_mm=.5), 'would touch'),
    (dict(height_mm=5), 'both the chassis and the height'), (dict(shield=dict(point='nowhere')), 'unknown ground point'),
    (dict(chassis='box', height_mm=5), 'needs a metal chassis')])
def test_impossible_cables_are_refused(cable, message):
    with pytest.raises(ValueError, match=message):
        analyze(grid(1e3), 'g', wiring(cable))


def test_a_cable_beside_the_heater_needs_the_heater():
    options = wiring({})
    del options['heater']
    with pytest.raises(ValueError, match='describe the heater supply first'):
        analyze(grid(1e3), 'g', options)


def test_the_window_request_with_cables_runs_on_a_tube_amplifier():
    # Both files are checked by frontend/test/hum_dialog_test.dart.
    fixtures = Path(__file__).resolve().parents[2]/'frontend/test/fixtures'
    circuit = Circuit.model_validate(json.loads((fixtures/'hum_circuit.json').read_text()))
    options = json.loads((fixtures/'hum_options.json').read_text())
    quiet, result = (analyze(circuit, 'out', options[k]) for k in ('star', 'cables'))
    assert {c['end'] for c in result['cables']} == {'T1.b', 'T2.b'}
    # The second grid runs beside a 200 V winding wire: that stretch leads.
    assert result['cables'][0]['beside'] == 'V2.a' and result['cables'][0]['resolved']
    assert next(c for c in result['causes'] if c['cause'] == 'cable_capacitance')['resolved']
    assert not [c for c in quiet['causes'] if c['cause'].startswith('cable')]
