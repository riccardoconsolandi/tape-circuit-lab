"""Part positions and hum: the quick method against ngspice with every wire written out."""
import itertools
import json
import math
import os
from pathlib import Path
import secrets
import tempfile
import time
from types import SimpleNamespace

import numpy as np
import pytest
from starlette.testclient import TestClient

tmp = tempfile.TemporaryDirectory()
os.environ.setdefault('TAPE_DATA', tmp.name)
os.environ.setdefault('TAPE_TOKEN', secrets.token_hex())
from app.board_fields import EPS0, Copper
from app.core import Circuit
from app.hum import HARMONICS, SOLVERS, lines_of, rms
from app.hum_board import Response, analyze, request
from app.main import access, app, token
from app.physical import execute
from app.physical.boards import KINDS
from app.physical.connectivity import intended
from app.physical.placement import validate
from app.spice import run_deck

FIXTURE = Path(__file__).resolve().parents[2]/'frontend/test/fixtures/hum_circuit.json'
MAINS = {'V2': {'rms': 200}, 'V3': {'rms': 200, 'phase': 180}}


def linear():
    """A 12 V, 1.2 A mains load beside a high impedance node with gain-free followers."""
    def part(ident, a, b, value):
        return dict(id=ident, a=a, b=b, value=value)
    return Circuit.model_validate(dict(parts=[
        part('V2', 'ac', '0', 0), part('R1', 'ac', '0', 10), part('V1', 'src', '0', 0), part('R2', 'src', 'in', 1e5),
        part('C1', 'in', '0', 1e-10), part('R3', 'in', 'x', 1e4), part('R4', 'x', 'out', 2.2e5),
        part('R5', 'x', '0', 1e4), part('R6', 'out', '0', 1e4), part('C2', 'ac', 'flt', 1e-6),
        part('R7', 'flt', '0', 1e3)]))


def amplifier():
    """The two-valve amplifier of the hum window, fed from 47 kohm."""
    data = json.loads(FIXTURE.read_text())
    data['layouts'] = {}
    next(p for p in data['parts'] if p['id'] == 'V1')['a'] = 'src'
    data['parts'].append(dict(id='R90', a='src', b='vin', value=47e3))
    return Circuit.model_validate(data)


def complete(response, layout, what, way=None):
    """One AC run with each wire, strip and body as resistors, inductors, couplings and capacitors."""
    copper, f = Copper(response.circuit, layout), response.setup.frequency
    lines = response.parts(lambda n, a, b: f'V{n} {a} {b} DC 0 AC {response.setup.mains[n].rms}')
    holes, coils = {h: f'_h{i}' for h, i in copper.nodes.items()}, []

    def chain(name, segments, start, end, ohms, volts=0j):
        lines.append(f'R{name} {start} _{name}_0 {ohms}' if ohms else f'Vs{name} {start} _{name}_0 0')
        for i, s in enumerate(segments):
            lines.append(f'Lz{s} _{name}_{i} _{name}_{i+1} {copper.inductance[s, s]}')
            coils.append(s)
        # A source that raises the end of the chain by the voltage the field gives.
        lines.append(f'V{name} _{name}_{len(segments)} {end} DC 0 AC {abs(volts)} {math.degrees(np.angle(-volts))}')

    coil = 'L' in what
    for i, (_, _, ohms, segments, a, b) in enumerate(copper.edges):
        chain(f'e{i}', segments if coil else [], holes[a], holes[b], ohms if 'R' in what else 0,
              way(copper.ways[i]) if way else 0j)
    for t, segments in copper.parts.items():
        chain('p'+response.node(t), segments if coil else [], holes[copper.pins[t]], response.node(t), 0,
              way(copper.leads[t]) if way else 0j)
    for n, i in enumerate(coils):
        for j in coils[:n]:
            k = copper.inductance[i, j]/math.sqrt(copper.inductance[i, i]*copper.inductance[j, j])
            if abs(k) > 1e-9:
                lines.append(f'K{i}_{j} Lz{i} Lz{j} {k}')
    nets, where = [*response.nets, '0'], {}
    for t, n in intended(response.circuit).items():
        where.setdefault(n, holes[copper.pins[t]])
    if 'C' in what:
        farads = copper.capacitance(nets)
        lines += [f'Cs{i}_{j} {where[nets[i]]} {where[nets[j]]} {farads[i, j]}'
                  for i in range(len(nets)) for j in range(i)]
    lines.append(f"Vref {where['0']} 0 0")
    a, b = response.seen[2:-1].split(',')
    row = run_deck(response.wrap([*lines, '.options reltol=1e-8 abstol=1e-18 vntol=1e-15'],
                                 [f'ac lin 1 {f} {f}', f'wrdata data v({a})-v({b})']))[0][0]
    return abs(complex(*row[1:3]))


@pytest.mark.parametrize('kind', KINDS)
def test_each_board_matches_a_complete_simulation(kind):
    circuit = linear()
    response = Response(circuit, 'out', request(dict(kind=kind, mains={'V2': {'rms': 12}})))
    layout = execute(circuit, None, f'generate_{kind}_layout', {'timeout': 10})
    found = response.hum(layout)
    capacitance, copper, induction = (found[k][0] for k in ('capacitance', 'copper', 'induction'))
    assert abs(capacitance) == pytest.approx(complete(response, layout, 'C'), rel=.002)
    assert abs(copper) == pytest.approx(complete(response, layout, 'R'), rel=.002)
    assert abs(copper+induction) == pytest.approx(complete(response, layout, 'RL'), rel=.002)
    assert abs(capacitance+copper+induction) == pytest.approx(complete(response, layout, 'CRL'), rel=.005)


def test_a_rectified_tube_amplifier_matches_the_time_simulation():
    circuit = amplifier()
    response = Response(circuit, 'out', request(dict(kind='perfboard', mains=MAINS)))
    layout = execute(circuit, None, 'generate_perfboard_layout', {'timeout': 10})
    found = response.hum(layout)
    farads, names, f = found['farads'], found['names'], 50
    nets = intended(circuit)

    def supply(name, a, b):
        m = MAINS[name]
        return (f"B{name} {a} {b} V={m['rms']*math.sqrt(2)}*min(time/0.1,1)"
                f"*sin({2*math.pi*f}*time+{math.radians(m.get('phase', 0))})")

    lines = [*response.parts(supply), *(f'Vt{i} {nets[t]} {response.node(t)} 0'
                                       for i, t in enumerate(response.terminals)),
             *(f'Cs{i}_{j} {names[i]} {names[j]} {farads[i, j]}' for i in range(len(names)) for j in range(i)
               if farads[i, j] > 1e-18)]
    start = response.start
    rows = np.array(run_deck(response.wrap(
        [*lines, '.options '+SOLVERS[0]],
        [f'tran {1/400/f} {start+.4} {start} {1/400/f}', 'wrdata data '+response.seen]))[0]).T
    last = rows[0] >= start+.2*(1-1e-9)
    whole = lines_of(rows[0][last], rows[1][last], f, np.arange(1, HARMONICS+1))-response.ripple
    assert rms(whole-found['capacitance']) < .03*rms(whole)


def test_two_jumpers_match_the_two_wire_formula():
    circuit = Circuit.model_validate(dict(parts=[
        dict(id='V1', a='a', b='0', value=0), dict(id='R1', a='a', b='0', value=1)]))
    layout = execute(circuit, None, 'generate_perfboard_layout', {})
    copper = Copper(circuit, layout)
    copper.a = np.array([[x, y, 0.] for x in (0, 10.16) for y in range(0, 1000, 5)])
    copper.b = copper.a+[0, 5., 0]
    copper.radius, copper.net = np.full(400, .4), ['a']*200+['0']*200
    copper.fields()
    # Charges +1 and -1: the balanced capacitance of the pair, ends included in the 2 % margin.
    potential = copper.inverse/(4*math.pi*EPS0)
    charge = np.linalg.solve(potential, np.r_[np.full(200, .5), np.full(200, -.5)])
    assert charge[:200].sum() == pytest.approx(math.pi*EPS0/math.acosh(10.16/.8), rel=.02)


@pytest.mark.parametrize('kind', ['perfboard', 'stripboard', 'turretboard'])
def test_the_search_lowers_the_hum_and_keeps_the_circuit(kind, monkeypatch):
    # A clock that counts steps: the same search on a fast, slow or busy computer.
    ticks = itertools.count(0, 60/900)
    monkeypatch.setattr('app.hum_board.time', SimpleNamespace(monotonic=lambda: next(ticks)))
    circuit = amplifier()
    result = analyze(circuit, 'out', dict(kind=kind, mains=MAINS, search=True, seconds=60, grow=True))
    assert result['best']['worst_V'] < result['now']['worst_V']/2
    # Not hum_V: it also holds the supply ripple, which no position removes.
    assert result['best']['added_V'] < result['now']['added_V']
    assert validate(circuit, result['layout'])['valid'] and result['moved']


def test_a_locked_part_stays_where_it_is():
    circuit = amplifier()
    layout = execute(circuit, None, 'generate_perfboard_layout', {'timeout': 10})
    layout = execute(circuit, layout, 'lock_component_position', {'id': 'R1'})
    circuit = Circuit.model_validate(dict(circuit.model_dump(), layouts={'perfboard': layout}))
    result = analyze(circuit, 'out', dict(kind='perfboard', mains=MAINS, search=True, seconds=2))
    assert result['layout']['placements']['R1'] == layout['placements']['R1']


def test_requests_without_mains_or_with_a_wrong_supply_are_refused():
    with pytest.raises(ValueError, match='Choose which sources are the mains supply first'):
        analyze(linear(), 'out', dict(kind='perfboard'))
    with pytest.raises(ValueError, match='must be a voltage source'):
        analyze(linear(), 'out', dict(kind='perfboard', mains={'R1': {'rms': 1}}))


def test_an_ai_client_searches_and_applies_only_with_edit_access():
    with TestClient(app) as client:
        own = {'Authorization': f'Bearer {token}'}

        def ask(op, headers=own, **data):
            return client.post('/api/v1/'+op, json=data, headers=headers)

        rev = ask('state').json()['revision']
        circuit = dict(amplifier().model_dump(), layouts={
            'perfboard': execute(amplifier(), None, 'generate_perfboard_layout', {'timeout': 10})})
        rev = ask('replace', revision=rev, circuit=circuit).json()['revision']
        answers = {}
        for mode in ('read', 'edit'):
            ask('external_access', action='enable', mode=mode)
            outside = {'Authorization': 'Bearer '+access.token}
            job = ask('start', outside, revision=rev, mode='hum_board', probe='out',
                      options=dict(kind='perfboard', mains=MAINS, search=True, seconds=1)).json()['job']
            while ask('job', outside, job=job).json()['status'] == 'running':
                time.sleep(.1)
            found = ask('job', outside, job=job).json()['result']
            answers[mode] = ask('apply_layout', outside, revision=rev, job=job)
        ask('external_access', action='disable')
        assert answers['read'].status_code == 403
        assert answers['edit'].status_code == 200
        applied = answers['edit'].json()['circuit']['layouts']['perfboard']
        assert applied['placements'] == found['layout']['placements']
        # The board belongs to the revision it was found on.
        rev = answers['edit'].json()['revision']
        assert ask('apply_layout', revision=rev, job=job).status_code == 409
        back = ask('undo', revision=rev).json()['circuit']['layouts']['perfboard']
        assert back['placements'] == circuit['layouts']['perfboard']['placements']
        rev = ask('state').json()['revision']
        assert 'no board to apply' in ask('apply_layout', revision=rev, job='x').json()['error']
