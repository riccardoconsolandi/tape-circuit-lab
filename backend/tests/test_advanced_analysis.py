"""Independent linear filter, multivariate tolerance and sensitivity checks."""
import math

import pytest

from app.demos import demo
from app.spice import simulate


def test_linear_sweep_and_group_delay():
    c = demo('rc')
    options = dict(scale='linear', start=100, stop=300, points=2001)
    result = simulate(c, 'ac', 'out', options)
    assert result['frequency_scale'] == 'linear'
    assert len(result['rows']) == 2001
    assert result['rows'][1000][0] == pytest.approx(200)
    tau = .001
    assert result['rows'][1000][1] == pytest.approx(1/math.hypot(1, math.tau*200*tau))
    delay = tau/(1+(math.tau*200*tau)**2)
    assert result['group_delay_s'][1000] == pytest.approx(delay, rel=1e-6)
    assert simulate(c, 'group_delay', 'out', options)['rows'][1000][1] == pytest.approx(delay, rel=1e-6)


def test_multiple_transient_probes():
    c = demo('rc')
    result = simulate(c, 'tran', 'out', dict(probes=['vin','out'], stop=.005, maxstep=1e-6))
    assert result['columns'] == ['time_s','v(vin)','v(out)']
    assert result['rows'][-1][1] == pytest.approx(1)
    assert result['rows'][-1][2] == pytest.approx(1-math.exp(-4.999), rel=1e-5)
    with pytest.raises(ValueError):
        simulate(c, 'tran', 'out', dict(probes=['vin']))


def test_seeded_multivariate_and_sensitivity():
    c = demo('divider')
    options = dict(tolerances={'R1':.05,'R2':.10}, seed=15, steps=9)
    first = simulate(c, 'monte', 'out', options)
    second = simulate(c, 'monte', 'out', options)
    assert first['trial_values'] == second['trial_values']
    assert first['rows'] == second['rows']
    for changes, row in zip(first['trial_values'], first['rows'], strict=True):
        r1, r2 = changes['R1'], changes['R2']
        assert 950 <= r1 <= 1050 and 900 <= r2 <= 1100
        assert row[1] == pytest.approx(2*r2/(r1+r2))
    sens = simulate(c, 'sensitivity', 'out', dict(parts=['R1','R2'],delta=.0001))
    assert [row[1] for row in sens['rows']] == pytest.approx([-.5,.5], rel=1e-6)


def test_half_power_limits_from_real_ac_sweeps():
    rc = simulate(demo('rc'), 'ac', 'out')['frequency_features']
    assert rc['reference'] == 'sampled sweep peak'
    assert rc['lower_half_power_hz'] is None
    assert rc['upper_half_power_hz'] == pytest.approx(1/(math.tau*.001), rel=5e-5)
    assert rc['bandwidth_hz'] is None
    assert not rc['interior_peak']

    wien = simulate(demo('wien'), 'ac', 'out')['frequency_features']
    center = 1/(math.tau*10000*15.9155e-9)
    lower = center*(math.sqrt(13)-3)/2
    upper = center*(math.sqrt(13)+3)/2
    assert wien['interior_peak']
    assert wien['peak_hz'] == pytest.approx(center, rel=.006)
    assert wien['lower_half_power_hz'] == pytest.approx(lower, rel=5e-5)
    assert wien['upper_half_power_hz'] == pytest.approx(upper, rel=5e-5)
    assert wien['bandwidth_hz'] == pytest.approx(upper-lower, rel=5e-5)


def test_dc_sweep_current_source_against_ohms_law():
    from app.core import Circuit, Part
    circuit = Circuit(parts=[Part(id='I1', a='0', b='out', value=.001),
                             Part(id='R1', a='out', b='0', value=1000)])
    result = simulate(circuit, 'dc', 'out',
                      dict(source='I1', start=0, stop=.002, steps=5))
    assert [row[0] for row in result['rows']] == pytest.approx([0, .0005, .001, .0015, .002])
    assert [row[1] for row in result['rows']] == pytest.approx([0, .5, 1, 1.5, 2])


def test_half_power_limits_are_absent_when_not_observed():
    from app.spice import frequency_features
    zero = frequency_features([[1, 0, 0], [10, 0, 0]], 'log')
    assert zero['lower_half_power_hz'] is None
    assert zero['upper_half_power_hz'] is None
    flat = frequency_features([[1, 1, 0], [2, 1, 0], [3, 1, 0]], 'linear')
    assert flat['bandwidth_hz'] is None
    assert not flat['interior_peak']


@pytest.mark.parametrize('bias', [10000, 47000, 1000000])
def test_instrumented_bjt_operating_point_currents_and_power(bias):
    circuit = demo('bjt')
    next(part for part in circuit.parts if part.id == 'R1').value = bias
    result = simulate(circuit, 'op', 'out', {'details': True})
    voltages = dict(zip(result['nodes'], result['rows'][0][1:], strict=True))
    details = result['operating_point_details']
    q = details['components']['Q1']
    collector = (9-voltages['out'])/4700
    base = (9-voltages['base'])/bias - voltages['base']/10000
    emitter = -voltages['emit']/1000
    assert q['terminal_A']['a'] == pytest.approx(collector, abs=1e-9)
    assert q['terminal_A']['b'] == pytest.approx(base, abs=1e-9)
    assert q['terminal_A']['c'] == pytest.approx(emitter, abs=1e-9)
    assert sum(q['terminal_A'].values()) == pytest.approx(0, abs=1e-10)
    assert q['vbe_V'] == pytest.approx(voltages['base']-voltages['emit'], abs=1e-8)
    assert q['vce_V'] == pytest.approx(voltages['out']-voltages['emit'], abs=1e-8)
    expected_power = collector*q['vce_V'] + base*q['vbe_V']
    assert q['absorbed_W'] == pytest.approx(expected_power, abs=1e-9)
    assert 'VmeterQ1a' in details['netlist']


def test_instrumented_sources_and_connector_are_explicit():
    from app.core import Circuit, Part
    circuit = Circuit(parts=[Part(id='I1', a='0', b='out', value=.001),
                             Part(id='R1', a='out', b='0', value=1000),
                             Part(id='K1', a='out', b='0', value=1, model='ts')])
    result = simulate(circuit, 'op', 'out', {'details': True})['operating_point_details']
    assert result['components']['R1']['terminal_A']['a'] == pytest.approx(.001)
    assert result['components']['R1']['absorbed_W'] == pytest.approx(.001)
    assert result['components']['I1']['absorbed_W'] == pytest.approx(-.001)
    assert not result['components']['K1']['available']
    with pytest.raises(ValueError, match='true or false'):
        simulate(circuit, 'op', 'out', {'details': 'yes'})


def test_bjt_small_signal_parameters_match_dc_finite_difference():
    from app.core import Circuit, Part

    def operating_point(vbe, vce):
        circuit = Circuit(parts=[
            Part(id='V1', a='out', b='0', value=vce),
            Part(id='V2', a='base', b='0', value=vbe),
            Part(id='Q1', a='out', b='base', c='0', value=1, model='2n3904'),
        ])
        return simulate(circuit, 'op', 'out', {'details': True})['operating_point_details']['components']['Q1']

    step = 1e-5
    central = operating_point(.65, 5)
    base_plus, base_minus = operating_point(.65+step, 5), operating_point(.65-step, 5)
    collector_plus, collector_minus = operating_point(.65, 5+step), operating_point(.65, 5-step)
    derivative = lambda a, b, terminal: (a['terminal_A'][terminal]-b['terminal_A'][terminal])/(2*step)
    parameters = central['small_signal_S']
    assert parameters['gm'] == pytest.approx(derivative(base_plus, base_minus, 'a'), rel=1e-4)
    assert parameters['gpi'] == pytest.approx(derivative(base_plus, base_minus, 'b'), rel=1e-4)
    assert parameters['go'] == pytest.approx(derivative(collector_plus, collector_minus, 'a'), rel=1e-4)
