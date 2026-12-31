"""Mains quality and stray fields: closed formulas, conservation laws and complete simulations."""
import json
import math
import time

import numpy as np
import pytest
from starlette.testclient import TestClient
from test_hum_board import FIXTURE, MAINS, amplifier, complete, linear

from app.board_fields import Copper
from app.core import Circuit
from app.grid import PROFILES, Grid, Wave
from app.hum import analyze, lines_of, picture
from app.hum_board import Response, analyze as analyze_board, request
from app.main import app, token
from app.physical import execute
from app.physical.boards import KINDS
from app.stray import MU0, Pickup, Ring, Transformer, flux

SOURCE = dict(at=[0, 0, 0], axis='z', microtesla=10, measured_mm=100, radius_mm=25)


def shape(wave, count=4000, cycles=10):
    """The wave in time, read back from the text ngspice gets."""
    t = np.arange(count*cycles+1)/(count*wave.frequency)
    return t, eval(wave.volts(1), dict(sin=np.sin, cos=np.cos, time=t))


# Mains

@pytest.mark.parametrize('quality', PROFILES)
@pytest.mark.parametrize('region', ['europe', 'usa'])
def test_profiles_stay_inside_the_published_limits(region, quality):
    grid = Grid(region=region, quality=quality)
    limits = {3: 5, 5: 6, 7: 5, 9: 1.5, 11: 3.5, 13: 3} if region == 'europe' else dict.fromkeys(range(2, 21), 5)
    assert all(h.percent <= limits[n] for n, h in grid.harmonics.items())
    assert math.hypot(*(h.percent for h in grid.harmonics.values())) < 8
    assert abs(grid.level_percent) <= (10 if region == 'europe' else 5)
    assert grid.frequency == (50 if region == 'europe' else 60)


def test_rectifier_loads_flatten_the_crest():
    t, y = shape(Wave(50, Grid(quality='poor', level_percent=0, fluctuation_percent=0)))
    assert y[1000] < .9 and y.max() < 1  # a quarter of a cycle, where a sine reaches 1


def test_the_text_and_the_phasors_are_the_same_wave():
    wave = Wave(60, Grid(region='usa', quality='poor', fluctuation_percent=0))
    t, y = shape(wave)
    orders = range(1, 21)
    assert lines_of(t, y*math.sqrt(2), 60, orders) == pytest.approx(wave.phasors(orders), rel=2e-4, abs=2e-5)
    # The derivative form, by finite differences.
    slope = eval(wave.volts(1, slope=True), dict(sin=np.sin, cos=np.cos, time=t))
    assert np.gradient(y, t)[1:-1]/(2*math.pi*60) == pytest.approx(slope[1:-1], abs=2e-3)


def test_the_opposite_winding_changes_the_sign_of_even_harmonics_too():
    wave = Wave(50, Grid(quality='ideal', harmonics={2: dict(percent=5)}))
    assert wave.phasors([1, 2], 180) == pytest.approx(-wave.phasors([1, 2]))


def test_each_switch_removes_its_effect():
    grid = Grid(quality='poor', tone=dict(frequency=183, percent=2))
    full = Wave(50, grid)
    assert full.level == pytest.approx(1.1) and full.harmonics and full.flutter and full.tone[0] == 3.7
    assert Wave(50, grid, ['level']).level == 1
    assert not Wave(50, grid, ['harmonics']).harmonics
    assert not Wave(50, grid, ['fluctuation']).flutter
    assert not Wave(50, grid, ['tone']).tone
    assert Wave(50, grid, ['level', 'harmonics', 'fluctuation', 'tone']).ideal


# Field

def elliptic(m):
    """Complete elliptic integrals K and E by the arithmetic-geometric mean."""
    a, b, c, total, power = 1., math.sqrt(1-m), math.sqrt(m), m/2, .5
    while c > 1e-15:
        a, b, c = (a+b)/2, math.sqrt(a*b), (a-b)/2
        power *= 2
        total += power*c*c
    k = math.pi/(2*a)
    return k, k*(1-total)


def test_the_field_on_the_axis_is_the_measured_one():
    assert Ring(Transformer(**SOURCE)).field([[0, 0, .1]])[0] == pytest.approx([0, 0, 1e-5], rel=2e-3, abs=1e-12)


@pytest.mark.parametrize('r, z', [(.03, .02), (.06, 0), (.1, .05)])
def test_the_potential_matches_the_elliptic_integrals(r, z):
    ring, a = Ring(Transformer(**SOURCE)), .025
    amps = 1e-5*2*(a*a+.01)**1.5/(MU0*a*a)
    m = 4*a*r/((a+r)**2+z*z)
    k, e = elliptic(m)
    exact = MU0*amps/(math.pi*math.sqrt(m))*math.sqrt(a/r)*((1-m/2)*k-e)
    assert ring.potential([[r, 0, z]])[0] == pytest.approx([0, exact, 0], rel=2e-3, abs=1e-13)


def test_the_line_integral_is_the_flux_of_the_field():
    source = Transformer(**SOURCE)
    loop = Pickup(end='T1.b', at=[70, 20, 15], normal=[1, 2, 2], length_mm=40, width_mm=20)
    ring, n = Ring(source), 60
    from app.stray import across, unit
    u, v = across(unit(loop.normal))
    x, y = np.meshgrid((np.arange(n)+.5)/n-.5, (np.arange(n)+.5)/n-.5)
    points = np.array(loop.at)*1e-3+x.ravel()[:, None]*.04*u+y.ravel()[:, None]*.02*v
    surface = (ring.field(points)@unit(loop.normal)).mean()*.04*.02
    assert flux([source], loop) == pytest.approx(surface, rel=1e-3)


def test_distance_and_rotation():
    source = Transformer(**SOURCE)
    far = [flux([source], Pickup(end='T1.b', at=[0, 0, z], length_mm=10)) for z in (500, 1000)]
    assert far[0]/far[1] == pytest.approx(8, rel=.02)  # third power of the distance
    turned = flux([source], Pickup(end='T1.b', at=[0, 0, 500], length_mm=10), 'x')
    assert abs(turned) < 1e-6*abs(far[0])


def test_a_loop_inside_the_transformer_is_refused():
    with pytest.raises(ValueError, match='inside a transformer'):
        flux([Transformer(**SOURCE)], Pickup(end='T1.b', at=[0, 0, 0]))


# In a circuit

DIVIDER = Circuit.model_validate(dict(parts=[
    dict(id='V1', a='in', b='0', value=0), dict(id='R1', a='in', b='out', value=1000),
    dict(id='R2', a='out', b='0', value=3000)]))
GROUND = dict(terminals={'V1.b': 'g', 'R2.b': 'g'}, wires=[])
LOOP = dict(end='R1.a', at=[0, 0, 150], normal='z', length_mm=50, width_mm=20, turns=100)


def cause(result, name):
    return next(c['rms_V'] for c in result['causes'] if c['cause'] == name)


def test_a_loop_in_a_divider_gives_the_hand_result():
    result = analyze(DIVIDER, 'out', dict(GROUND, transformers=[SOURCE], pickups=[LOOP]))
    volts = 2*math.pi*50*abs(flux([Transformer(**SOURCE)], Pickup(**LOOP)))
    assert result['hum_V'] == pytest.approx(.75*volts, rel=1e-3)
    assert cause(result, 'transformer_field') == pytest.approx(.75*volts, rel=1e-3)
    [field] = result['fields']
    assert field['volts'] == pytest.approx(volts) and field['without_V'] < 1e-3*volts
    assert field['axes']['x'] < 1e-6*volts
    # 60 Hz induces more in the same field; an absent effect leaves nothing.
    usa = analyze(DIVIDER, 'out', dict(GROUND, transformers=[SOURCE], pickups=[LOOP],
                                       grid=dict(region='usa', quality='ideal')))
    assert usa['hum_V'] == pytest.approx(1.2*result['hum_V'], rel=1e-3)
    off = analyze(DIVIDER, 'out', dict(GROUND, transformers=[SOURCE], pickups=[LOOP], without=['transformers']))
    assert off['hum_V'] < 1e-9


def test_an_unknown_field_is_reported_per_microtesla():
    unknown = {k: v for k, v in SOURCE.items() if k != 'microtesla'}
    known = analyze(DIVIDER, 'out', dict(GROUND, transformers=[SOURCE], pickups=[LOOP]))
    result = analyze(DIVIDER, 'out', dict(GROUND, transformers=[unknown], pickups=[LOOP]))
    assert result['hum_V'] == pytest.approx(known['hum_V']/10, rel=1e-3)
    assert any('1 µT' in w for w in result['warnings'])


def test_harmonics_level_and_foreign_tone_reach_the_output():
    mains = dict(GROUND, mains={'V1': dict(rms=10)})
    grid = dict(quality='poor', fluctuation_percent=0, tone=dict(frequency=183, percent=2))
    result = analyze(DIVIDER, 'out', dict(mains, grid=grid))
    lines = {round(f): v for f, v in result['rows']}
    assert lines[50] == pytest.approx(7.5*1.1, rel=1e-3)
    assert lines[250] == pytest.approx(7.5*1.1*.05, rel=2e-3)
    assert result['other_V'] == pytest.approx(7.5*1.1*.02, rel=.01)
    # The difference to a perfect mains: 10 % of the fundamental and all harmonics.
    distortion = math.hypot(*(h.percent/100 for h in Grid(quality='poor').harmonics.values()))
    assert cause(result, 'mains_quality') == pytest.approx(7.5*math.hypot(.1, 1.1*distortion), rel=2e-3)
    plain = analyze(DIVIDER, 'out', dict(mains, grid=grid, without=['level', 'harmonics', 'tone']))
    assert plain['hum_V'] == pytest.approx(7.5, rel=1e-3) and 'mains_quality' not in {c['cause'] for c in plain['causes']}


def test_the_fluctuation_stays_out_of_the_hum_and_does_not_look_unsettled():
    result = analyze(DIVIDER, 'out', dict(GROUND, mains={'V1': dict(rms=10)},
                                          grid=dict(quality='ideal', fluctuation_percent=2)))
    assert result['hum_V'] == pytest.approx(7.5, rel=1e-3) and not result['warnings']
    assert result['other_V'] == pytest.approx(7.5*.02/math.sqrt(2), rel=.01)


def test_the_picture_compares_ideal_and_real():
    result = picture(DIVIDER, 'out', dict(
        GROUND, transformers=[SOURCE], pickups=[LOOP],
        trace=dict(source='V1', amplitude=.001, frequency=500, seconds=.04)))
    t, ideal, real, noise = np.array(result['rows']).T
    assert result['series'] == ['ideal', 'real', 'noise'] and t[0] == 0 and t[-1] == pytest.approx(.04)
    assert ideal.max() == pytest.approx(.00075, rel=.01)
    volts = 2*math.pi*50*abs(flux([Transformer(**SOURCE)], Pickup(**LOOP)))
    assert abs(real-noise-ideal).max() == pytest.approx(.75*volts*math.sqrt(2), rel=.01)


# On a board

NEAR = dict(at=[20, -90, 20], axis=[1, 1, 2], microtesla=20)


@pytest.mark.parametrize('kind', KINDS)
def test_a_board_in_a_field_matches_a_complete_simulation(kind):
    circuit = linear()
    response = Response(circuit, 'out', request(dict(kind=kind, mains={'V2': {'rms': 12}}, transformers=[NEAR])))
    layout = execute(circuit, None, f'generate_{kind}_layout', {'timeout': 10})
    field = response.hum(layout)['field']
    ring, omega = Ring(Transformer(**NEAR)), 2*math.pi*50
    seen, gauge = [], np.array([3e-7, -5e-7, 7e-7])
    for extra in (0, 1):
        # A second potential with the same field: the output must not notice.
        def way(points):
            p = [x*1e-3 for x in points]
            return 1j*omega*(ring.along(p, 2e-3)+extra*(p[-1]-p[0])@gauge)
        for name in response.setup.mains:
            response.setup.mains[name] = response.setup.mains[name].model_copy(update=dict(rms=1e-30))
        seen.append(complete(response, layout, 'R', way))
    assert abs(field[0]) == pytest.approx(seen[0], rel=.005)
    assert seen[1] == pytest.approx(seen[0], rel=1e-3)


def test_the_board_search_knows_the_transformer_and_its_rotation():
    result = analyze_board(amplifier(), 'out', dict(kind='turretboard', mains=MAINS, transformers=[NEAR]))
    assert 'field' in {c['cause'] for c in result['now']['causes']}
    [t] = result['transformers']
    assert t['rms_V'] == pytest.approx(next(c['rms_V'] for c in result['now']['causes'] if c['cause'] == 'field'))
    assert set(t['axes']) == {'x', 'y', 'z'}
    with pytest.raises(ValueError, match='overlaps the board'):
        analyze_board(amplifier(), 'out', dict(kind='turretboard', mains=MAINS, transformers=[dict(NEAR, at=[10, 5, 0])]))


def test_mistakes_are_explained():
    with pytest.raises(ValueError, match='Add the transformer whose field reaches the loop'):
        analyze(DIVIDER, 'out', dict(GROUND, pickups=[LOOP]))
    with pytest.raises(ValueError, match='not a terminal with a signal'):
        analyze(DIVIDER, 'out', dict(GROUND, transformers=[SOURCE], pickups=[dict(LOOP, end='R2.b')]))


def test_the_window_request_runs_with_american_mains_and_a_transformer():
    options = json.loads((FIXTURE.parent/'hum_options.json').read_text())['fields']
    circuit = Circuit.model_validate(json.loads(FIXTURE.read_text()))
    result = analyze(circuit, 'out', options)
    assert result['frequency'] == 60 and result['rows'][1][0] == 120
    assert {'mains_quality', 'transformer_field'} <= {c['cause'] for c in result['causes']}
    assert result['other_V'] > 0


def test_a_client_asks_for_the_real_transient():
    with TestClient(app) as client:
        client.headers['Authorization'] = f'Bearer {token}'

        def ask(op, **data):
            return client.post('/api/v1/'+op, json=data).json()

        rev = ask('replace', revision=ask('state')['revision'], circuit=DIVIDER.model_dump())['revision']
        job = ask('start', revision=rev, mode='real', probe='out',
                  options=dict(GROUND, mains={'V1': dict(rms=10)}, grid=dict(quality='poor')))['job']
        while (seen := ask('job', job=job))['status'] == 'running':
            time.sleep(.05)
        assert seen['status'] == 'done', seen
        assert seen['result']['series'] == ['ideal', 'real', 'noise'] and len(seen['result']['rows'][0]) == 4
