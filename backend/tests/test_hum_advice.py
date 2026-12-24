"""Corrections proposed for the hum, checked against changes made by hand."""
import copy
import json
import os
import pathlib
import time

import pytest
from starlette.testclient import TestClient

from app.core import Circuit
from app.hum import Network, analyze as hum
from app.hum_advice import analyze, change, ideas
from app.main import app, token

FIXTURES = pathlib.Path(__file__).resolve().parents[2]/'frontend/test/fixtures'
OPTIONS = json.loads((FIXTURES/'hum_options.json').read_text())
CIRCUIT = json.loads((FIXTURES/'hum_circuit.json').read_text())
STATIC = FIXTURES/'hum_changes.json'


@pytest.fixture(scope='module')
def tube():
    return Circuit.model_validate(CIRCUIT)


def ripple(**parts):
    """A rectifier, a reservoir and a load: small enough to change by hand."""
    return Circuit.model_validate(dict(parts=[
        dict(id='V1', a='ac', b='0', value=0), dict(id='D1', a='ac', b='dc', value=1),
        dict(id='C1', a='dc', b='0', value=parts.get('c', 1e-4)), dict(id='R1', a='dc', b='out', value=1e4),
        dict(id='R2', a='out', b='0', value=1e4),
        dict(id='R3', a='dc', b='0', value=1e5)]))


CHAIN = dict(mains={'V1': dict(rms=10)}, terminals={'V1.b': 'v', 'C1.b': 'c', 'R2.b': 'r', 'R3.b': 'q'}, reference='r',
             wires=[dict(a='r', b='v', length_mm=200), dict(a='v', b='c', length_mm=200),
                    dict(a='c', b='q', length_mm=200)])


def test_the_window_makes_the_same_changes(tube):
    """The Flutter test reads this file and applies the same ideas to its own settings."""
    made = {}
    for name, options in OPTIONS.items():
        found = [i for i in ideas(tube, 'out', options) if i['kind'] != 'larger_capacitor']
        steps = []
        for idea in found:
            new = change(tube, options, idea)
            Network(tube, new, 'out')  # every idea can be built
            steps.append(dict(idea={k: v for k, v in idea.items() if k != 'probe'}, options=new))
        made[name] = steps
    text = json.dumps(made, indent=1, sort_keys=True)+'\n'
    if os.getenv('UPDATE_HUM'):
        STATIC.write_text(text)
    assert STATIC.read_text() == text
    assert {i['idea']['kind'] for steps in made.values() for i in steps} >= {
        'star', 'thicker_wires', 'join_resistor', 'twist_heater', 'cable_apart', 'cable_shield',
        'turn_transformer', 'move_transformer'}


def test_no_idea_touches_the_protective_earth(tube):
    for options in OPTIONS.values():
        for idea in ideas(tube, 'out', options):
            if idea['kind'] != 'larger_capacitor':
                assert change(tube, options, idea).get('chassis') == options.get('chassis')


def test_each_size_is_what_the_change_gives_by_hand():
    circuit = ripple()
    found = analyze(circuit, 'out', CHAIN)
    sizes = {i['kind']: i['hum_V'] for i in found['ideas']}
    by_hand = {
        'star': (circuit, dict(CHAIN, wires=[dict(a=p, b='star', length_mm=200) for p in 'rvcq'])),
        'thicker_wires': (circuit, dict(CHAIN, wires=[dict(w, area_mm2=2.5) for w in CHAIN['wires']])),
        'larger_capacitor': (ripple(c=2e-4), CHAIN)}
    assert set(sizes) == set(by_hand)
    for kind, (c, options) in by_hand.items():
        assert sizes[kind] == pytest.approx(hum(c, 'out', options)['hum_V'], rel=1e-3), kind
    # Half the ripple with twice the capacitance, as the discharge of a reservoir says.
    assert sizes['larger_capacitor'] == pytest.approx(found['now']['hum_V']/2, rel=.06)
    assert [i['hum_V'] for i in found['ideas']] == sorted(sizes.values())


def test_the_best_ones_together_and_the_options_to_repeat_them(tube):
    found = analyze(tube, 'out', OPTIONS['cables'])
    both = found['together']
    assert [c['kind'] for c in both['changes']] == ['cable_shield'] and not both['lucky']
    again = hum(tube, 'out', both['options'])
    assert again['hum_V'] == pytest.approx(both['result']['hum_V'], rel=1e-3)
    assert again['hum_V'] < .8*found['now']['hum_V']
    assert all(both['result']['hum_V'] <= i['hum_V']*1.001 for i in found['ideas'] if i['helps'] and not i['schematic'])


def test_a_ten_ohm_link_opens_the_loop_through_earth(tube):
    found = analyze(tube, 'out', OPTIONS['star'])
    assert found['ideas'][0]['kind'] == 'join_resistor'
    after = found['together']
    assert after['options']['joins'][0]['ohms'] == 10
    assert after['options']['chassis'] == OPTIONS['star']['chassis']
    loop = {k: next(c['rms_V'] for c in r['causes'] if c['cause'] == 'earth_loop')
            for k, r in (('now', found['now']), ('after', after['result']))}
    # Hand divider: the same earth voltage now falls on 10 ohms in place of wire and shield.
    shield = next(w['ohms'] for w in OPTIONS['star']['wires'] if w.get('ohms'))
    boxes = sum(c.get('earth_ohms', .1) for c in OPTIONS['star']['chassis'].values())
    short = shield+boxes+2*1.72e-8*.05/5e-7
    assert loop['after']/loop['now'] == pytest.approx(short/(short+10), rel=.1)


def test_ground_wires_as_they_should_be_leave_nothing_to_say():
    options = dict(CHAIN, wires=[dict(a=p, b='star', length_mm=50, area_mm2=2.5) for p in 'rvcq'])
    found = analyze(ripple(), 'out', options)
    assert [i['kind'] for i in found['ideas']] == ['larger_capacitor'] and found['together'] is None
    quiet = dict(options, mains={})
    assert ideas(ripple(), 'out', quiet) == []


def test_effects_switched_off_are_not_corrected(tube):
    options = dict(OPTIONS['cables'], without=['ground_wiring', 'cables', 'earth_loop'])
    assert {i['kind'] for i in ideas(tube, 'out', options)} == {'larger_capacitor'}


def test_a_client_asks_for_advice():
    with TestClient(app) as client:
        client.headers['Authorization'] = f'Bearer {token}'

        def ask(op, **data):
            return client.post('/api/v1/'+op, json=data).json()

        rev = ask('replace', revision=ask('state')['revision'], circuit=ripple().model_dump())['revision']
        before = copy.deepcopy(ask('state')['circuit'])
        job = ask('start', revision=rev, mode='hum_advice', probe='out', options=CHAIN)['job']
        while (seen := ask('job', job=job))['status'] == 'running':
            time.sleep(.05)
        assert seen['status'] == 'done', seen
        assert seen['result']['mode'] == 'hum_advice' and len(seen['result']['ideas']) == 3
        assert ask('state')['circuit'] == before and ask('state')['revision'] == rev
