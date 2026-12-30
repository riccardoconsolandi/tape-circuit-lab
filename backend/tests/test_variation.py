"""Tolerances: distributions, worst case, model numbers, offset and temperature."""
import pytest

from app.core import Circuit, Part
from app.spice import simulate


def divider():
    return Circuit(parts=[Part(id='V1', a='vin', b='0', value=10), Part(id='R1', a='vin', b='out', value=1000),
                          Part(id='R2', a='out', b='0', value=1000)])


def monte(circuit, probe='out', **options):
    return simulate(circuit, 'monte', probe, options)


def test_the_seed_and_the_distributions_are_recorded():
    spec = {'R1': dict(tolerance=.05, distribution='gaussian'), 'R2': .01}
    first = monte(divider(), tolerances=spec, seed=7, steps=20)
    assert first['rows'] == monte(divider(), tolerances=dict(reversed(spec.items())), seed=7, steps=20)['rows']
    assert first['seed'] == 7 and first['method'] == 'random'
    assert [(d['name'], d['distribution']) for d in first['distributions']] == [('R1', 'gaussian'), ('R2', 'uniform')]
    assert first['summary']['minimum'] <= first['summary']['mean'] <= first['summary']['maximum']


def test_empirical_values_are_the_measured_ones():
    result = monte(divider(), tolerances={'R2': dict(distribution='empirical', values=[990, 1010])}, steps=30)
    assert {t['R2'] for t in result['trial_values']} == {990, 1010}


def test_worst_case_visits_every_corner():
    result = monte(divider(), method='worst', tolerances={'R1': .1, 'R2': .1})
    assert len(result['rows']) == 4
    assert result['summary']['minimum'] == pytest.approx(10 * 900 / 2000, abs=1e-3)
    assert result['summary']['maximum'] == pytest.approx(10 * 1100 / 2000, abs=1e-3)
    with pytest.raises(ValueError):
        monte(Circuit(parts=divider().parts + [Part(id=f'R{n}', a='out', b='0', value=1e4) for n in range(3, 9)]),
              method='worst', tolerances={f'R{n}': .1 for n in range(1, 8)})


def emitter_follower():
    return Circuit(parts=[Part(id='V1', a='vcc', b='0', value=10), Part(id='R1', a='vcc', b='base', value=1e6),
                          Part(id='R2', a='e', b='0', value=1000),
                          Part(id='Q1', a='vcc', b='base', c='e', value=1,
                               model='.model t npn(is=1e-14 bf=200)', provenance='made up')])


def test_bjt_gain_and_temperature():
    result = monte(emitter_follower(), 'e', method='worst', tolerances={'Q1.bf': .5})
    low, high = result['rows'][0][1], result['rows'][1][1]
    assert [d['nominal'] for d in result['distributions']] == [200]
    assert high > 1.3 * low
    result = monte(emitter_follower(), 'e', method='worst', tolerances={'temperature': 50})
    assert result['rows'][0][1] != pytest.approx(result['rows'][1][1], abs=1e-4)


def test_jfet_idss():
    circuit = Circuit(parts=[Part(id='V1', a='vcc', b='0', value=20), Part(id='R1', a='vcc', b='d', value=1000),
                             Part(id='J1', a='d', b='0', c='0', value=1,
                                  model='.model t njf(vto=-2 beta=1m)', provenance='made up')])
    result = monte(circuit, 'd', method='worst', tolerances={'J1.idss': .5})
    assert result['distributions'][0]['nominal'] == pytest.approx(4e-3)
    assert [r[1] for r in result['rows']] == pytest.approx([18, 14], abs=.1)


def test_opamp_offset_is_added_at_each_input():
    nets = dict(a='out', b='out', c='0', d='vee', e='0', f='o2', g='o2', h='vcc')
    circuit = Circuit(parts=[Part(id='V1', a='vcc', b='0', value=9), Part(id='V2', a='0', b='vee', value=9),
                             Part(id='A1', **nets, value=100000, model='dual-opamp'),
                             Part(id='R1', a='out', b='0', value=1e4)])
    result = monte(circuit, method='worst', tolerances={'A1.offset': .006})
    assert [r[1] for r in result['rows']] == pytest.approx([-.006, .006], abs=2e-4)


@pytest.mark.parametrize('tolerances', [{'R9': .1}, {'R1.bf': .1}, {'R1': dict(distribution='flat', tolerance=.1)},
                                        {'R1': dict(distribution='empirical', values=[1])}, {'R1': 2}])
def test_wrong_requests_are_refused(tolerances):
    with pytest.raises(ValueError):
        monte(divider(), tolerances=tolerances)
