"""Real conditions: the noise of the parts in time, and what every analysis takes from them."""
import math

import numpy as np
import pytest

from app import conditions
from app.core import Circuit
from app.engine import simulator
from app.hum import picture
from app.noise import analyze as noise_report
from app.spice import simulate

pytestmark = pytest.mark.skipif(simulator() is None, reason='ngspice unavailable')

KT = 1.380649e-23*300.15
HUM = {'frequency': 50, 'mains': {}, 'terminals': {'V1.b': 'star', 'R2.b': 'star'}, 'reference': 'star'}


def divider(source=0):
    return Circuit.model_validate({'parts': [
        {'id': 'V1', 'a': 'in', 'b': '0', 'value': source},
        {'id': 'R1', 'a': 'in', 'b': 'out', 'value': 100000},
        {'id': 'R2', 'a': 'out', 'b': '0', 'value': 100000}]})


def test_the_trace_in_time_carries_the_thermal_noise_of_the_parts():
    found = picture(divider(), 'out', {**HUM, 'trace': {'seconds': .2}})
    assert found['series'] == ['ideal', 'real', 'noise']
    # Two 100 kohm in parallel: sqrt(4kTR B) over the audio band.
    assert found['noise_V'] == pytest.approx(math.sqrt(4*KT*50000*19980), rel=.01)
    _, ideal, real, noise = np.asarray(found['rows']).T
    # The trace itself reaches half of 96 kHz.
    assert noise.std() == pytest.approx(math.sqrt(4*KT*50000*47999), rel=.05)
    assert np.allclose(real-ideal, noise, atol=1e-9)


def test_an_open_switch_contact_makes_no_noise():
    circuit = Circuit.model_validate({'parts': [
        {'id': 'V1', 'a': 'in', 'b': '0', 'value': 0},
        {'id': 'S1', 'a': 'in', 'b': 'used', 'c': 'spare', 'model': 'spdt', 'value': .01, 'position': 0},
        {'id': 'R1', 'a': 'used', 'b': '0', 'value': 10000}]})
    spare = next(n for n in ('used', 'spare') if conditions.floating(circuit, n))
    found = noise_report(circuit, 'noise', spare, {'source': 'V1'})
    assert found['noise_report']['noise_V'] < 1e-7
    assert conditions.report(circuit, 'op', spare, {}, {})['warnings']


def test_a_static_analysis_takes_the_real_supply_and_says_what_it_leaves_out():
    circuit = divider()
    settings = {'mains': {'V1': {'rms': 10}}, 'grid': {'region': 'europe', 'quality': 'poor'}}
    fed, options = conditions.prepare(circuit, 'op', {'hum': settings})
    assert options == {}
    found = conditions.report(circuit, 'op', 'out', {'hum': settings}, simulate(fed, 'op', 'out', options))
    # Peak of the winding, 10 % high as in the poor European mains, halved by the divider.
    assert found['rows'][0][1+circuit.nodes().index('out')] == pytest.approx(1.1*10*math.sqrt(2)/2)
    assert found['conditions'] == {'applied': ['supply'], 'ignored': ['hum', 'noise']}


def test_without_real_conditions_nothing_changes():
    circuit = divider(2)
    assert conditions.prepare(circuit, 'dc', {}) == (circuit, {})
    assert conditions.report(circuit, 'dc', 'out', {}, {}) == {}
