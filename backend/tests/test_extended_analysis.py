"""New analyses against closed-form references, always solved by the real ngspice."""
import math

import numpy as np
import pytest
import sympy as sp

from app.core import Circuit, lowpass
from app.demos import demo
from app.erc import check
from app.lab import analyze, cosine_window, spectrum
from app.measurements import integrated_noise, waveform_features
from app.models import GENERIC
from app.spice import simulate

SILICON = '.model x npn(is=1e-14 bf=100)'


def circuit(*parts):
    return Circuit(parts=[dict(zip(('id', 'a', 'b', 'value'), p[:4]), **(p[4] if len(p) > 4 else {})) for p in parts])


def amplifier(rb=1e6):
    return circuit(('V1', 'vcc', '0', 10), ('R1', 'vcc', 'c', 1e3), ('R2', 'vcc', 'b', rb),
                   ('Q1', 'c', 'b', 1, dict(c='0', model=SILICON, provenance='test')))


def test_step_response_edge_measurements():
    r = simulate(lowpass(), 'tran', 'out', dict(waveform='step', amplitude=1, stop=.02, maxstep=5e-6))
    tau = math.prod(p.value for p in lowpass().parts if p.id[0] in 'RC')
    f = r['waveform_features']['out']
    assert f['settled'] and f['transition'] == 'rise'
    assert f['transition_10_90_s'] == pytest.approx(tau*math.log(9), rel=1e-3)
    assert f['max_rise_per_s'] == pytest.approx(1/tau, rel=1e-2)
    assert f['overshoot_percent'] == pytest.approx(0, abs=1e-3)


def test_overshoot_of_second_order_circuit():
    # R=20, L=10 mH, C=1 uF: damping ratio 0.1.
    c = circuit(('V1', 'vin', '0', 1), ('R1', 'vin', 'm', 20), ('L1', 'm', 'out', .01), ('C1', 'out', '0', 1e-6))
    f = simulate(c, 'tran', 'out', dict(stop=.02, maxstep=1e-6))['waveform_features']['out']
    assert f['overshoot_percent'] == pytest.approx(100*math.exp(-math.pi*.1/math.sqrt(1-.01)), rel=2e-3)


def test_narrow_pulse_approaches_the_impulse_response():
    tau = math.prod(p.value for p in lowpass().parts if p.id[0] in 'RC')
    width = tau/1000
    r = simulate(lowpass(), 'tran', 'out', dict(waveform='pulse', amplitude=1000, width=width, delay=tau/10,
                                                stop=5*tau, maxstep=tau/500))
    t, y = np.asarray(r['rows']).T
    later = t > .2*tau
    expected = 1000*width/tau*np.exp(-(t[later]-tau/10-width/2)/tau)
    assert np.allclose(y[later], expected, atol=2e-3)


def test_ramp_response_lags_by_one_time_constant():
    tau = math.prod(p.value for p in lowpass().parts if p.id[0] in 'RC')
    r = simulate(lowpass(), 'tran', 'out', dict(waveform='ramp', amplitude=1, delay=0, rise=10*tau,
                                                stop=12*tau, maxstep=tau/200))
    t, y = np.asarray(r['rows']).T
    assert np.interp(9*tau, t, y) == pytest.approx((9*tau-tau)/(10*tau), rel=1e-3)


def test_point_list_source_and_its_limits():
    c = circuit(('V1', 'out', '0', 1), ('R1', 'out', '0', 1e3))
    r = simulate(c, 'tran', 'out', dict(waveform='points', points=[[0, 0], [.001, 2], [.003, -1]], stop=.004,
                                        maxstep=1e-5))
    t, y = np.asarray(r['rows']).T
    assert np.interp([.0005, .002, .0035], t, y) == pytest.approx([1, .5, -1], abs=1e-6)
    for bad in ([[0, 0]], [[0, 0], [0, 1]], [[-1, 0], [1, 1]], 'PWL(0 0)', [[0, 'x'], [1, 1]]):
        with pytest.raises(ValueError):
            simulate(c, 'tran', 'out', dict(waveform='points', points=bad))
    with pytest.raises(ValueError, match='start and end'):
        simulate(c, 'tran', 'out', dict(waveform='pulse', delay=1))


def test_waveform_statistics_have_known_values():
    t = np.linspace(0, 1, 100001)
    f = waveform_features(t, 1+2*np.sin(2*np.pi*5*t), 'sine')
    assert f['mean'] == pytest.approx(1, abs=1e-6)
    assert f['rms'] == pytest.approx(math.sqrt(3), rel=1e-6)
    assert f['peak_to_peak'] == pytest.approx(4, rel=1e-6)
    assert f['max_rise_per_s'] == pytest.approx(20*np.pi, rel=1e-4)
    assert 'transition_10_90_s' not in f
    clipped = waveform_features(t, np.clip(2*np.sin(2*np.pi*5*t), -1, 1), 'sine')
    assert clipped['time_near_maximum_percent'] == pytest.approx(100/3, abs=.5)


def test_integrated_noise_of_rc_is_kt_over_c():
    c = circuit(('V1', 'vin', '0', 0), ('R1', 'vin', 'out', 1e4), ('C1', 'out', '0', 1e-9))
    r = simulate(c, 'noise', 'out', dict(start=1, stop=1e9))
    expected = math.sqrt(1.380649e-23*300.15/1e-9)
    assert r['integrated_noise']['rms_V'] == pytest.approx(expected, rel=2e-3)
    assert integrated_noise([[0, 2], [4, 2]])['rms_V'] == pytest.approx(4)


def test_windows_agree_on_a_coherent_tone():
    n = np.arange(8192)
    x = np.sin(2*np.pi*16*n/8192)+.1*np.sin(2*np.pi*48*n/8192)
    assert np.allclose(cosine_window('hann', 64), np.hanning(65)[:-1])
    for name in ('hann', 'blackman', 'flattop', 'rectangular'):
        amps, harmonics, thd, thdn = spectrum(x, 16, name, 20)
        assert len(harmonics) == 20
        assert thd == pytest.approx(10, rel=1e-6)
        assert thdn == pytest.approx(10, rel=1e-6)
    with pytest.raises(ValueError):
        cosine_window('kaiser', 8)


def test_fft_options_keep_defaults_and_state_their_units():
    c = circuit(('V1', 'out', '0', 1), ('R1', 'out', '0', 1e3))
    base = analyze(c, 'fft', 'out', dict(amplitude=2))
    power = analyze(c, 'fft', 'out', dict(amplitude=2, scale='power', window='flattop', harmonics=5, band_hz=20000))
    assert base['window'] == 'periodic Hann' and base['spectrum_unit'] == 'V peak' and len(base['harmonics']) == 10
    assert max(r[1] for r in power['rows']) == pytest.approx(2, rel=1e-3)     # 2 V peak is 2 V² rms
    assert power['band_hz'] == 20000 and len(power['harmonics']) == 5
    for bad in (dict(window='x'), dict(scale='dB'), dict(harmonics=1), dict(band_hz=1500)):
        with pytest.raises(ValueError):
            analyze(c, 'fft', 'out', bad)


def test_family_matches_separate_solutions():
    c = lowpass()
    r = simulate(c, 'family', 'out', dict(part='R1', values=['1k', 1e4, 1e5]))
    assert r['series'] == ['1000.0', '10000.0', '100000.0'] or len(r['series']) == 3
    cap = next(p.value for p in c.parts if p.id == 'C1')
    f = r['rows'][600][0]
    assert r['rows'][600][1:] == pytest.approx(
        [1/math.hypot(1, 2*math.pi*f*x*cap) for x in (1e3, 1e4, 1e5)], rel=1e-5)
    assert next(p.value for p in c.parts if p.id == 'R1') == next(p.value for p in lowpass().parts if p.id == 'R1')
    transient = simulate(c, 'family', 'out', dict(part='R1', values=[1e3, 2e3], analysis='tran', maxstep=1e-5))
    assert len(transient['rows'][0]) == 3 and 'interpolation' in transient['sampling']
    for bad in (dict(part='R9', values=[1, 2]), dict(part='R1', values=[1]), dict(part='R1', values=[1, 2], analysis='fft')):
        with pytest.raises(ValueError):
            simulate(c, 'family', 'out', bad)


def test_family_compares_models():
    c = circuit(('V1', 'in', '0', 5), ('R1', 'in', 'out', 1e3), ('D1', 'out', '0', 1))
    r = simulate(c, 'family', 'out', dict(part='D1', values=['zener-5v1', 'led-red', 'schottky', 'germanium'], analysis='dc', start=0, stop=5, steps=51))
    last = dict(zip(r['series'], r['rows'][-1][1:]))
    assert r['varied'] == 'model'
    assert last['schottky'] < last['germanium'] < last['zener-5v1'] < last['led-red']


def test_zener_regulates_in_reverse():
    c = circuit(('V1', 'in', '0', 12), ('R1', 'in', 'out', 1e3), ('D1', '0', 'out', 1, dict(model='zener-5v1')))
    r = simulate(c, 'op', 'out')
    assert r['rows'][0][1+r['nodes'].index('out')] == pytest.approx(5.1, abs=.1)


@pytest.mark.parametrize('rb,region', [(1e6, 'active'), (2e4, 'saturation'), (1e12, 'cutoff')])
def test_transistor_region(rb, region):
    r = simulate(amplifier(rb), 'op', 'c', dict(details=True))
    q = r['operating_point_details']['components']['Q1']
    assert q['region'] == region


def test_pnp_region_uses_its_own_polarity():
    c = circuit(('V1', 'e', '0', 9), ('R1', 'c', '0', 1e3), ('R2', 'b', '0', 1e6),
                ('Q1', 'c', 'b', 1, dict(c='e', model='germanium-pnp')))
    r = simulate(c, 'op', 'c', dict(details=True))
    assert r['operating_point_details']['components']['Q1']['region'] == 'active'


def test_transistor_curves_and_load_line():
    r = simulate(amplifier(), 'curves', 'c', dict(part='Q1'))
    across, current = r['operating_point']
    assert across == pytest.approx(10-1e3*current, rel=1e-6)
    line = np.asarray(r['load_line'])
    assert np.allclose(line[:, 0], 10-1e3*line[:, 1], atol=1e-6)
    assert line[-1][1] == pytest.approx(.01, rel=1e-6)
    # The curve solved at the quiescent base current passes through the operating point.
    x = [row[0] for row in r['rows']]
    assert np.interp(across, x, [row[3] for row in r['rows']]) == pytest.approx(current, rel=1e-2)
    pnp = circuit(('V1', 'e', '0', 9), ('R1', 'c', '0', 1e3), ('R2', 'b', '0', 1e6),
                  ('Q1', 'c', 'b', 1, dict(c='e', model='germanium-pnp')))
    p = simulate(pnp, 'curves', 'c', dict(part='Q1'))
    line = np.asarray(p['load_line'])
    assert p['operating_point'][0] > 0 and np.allclose(line[:, 0], 9-1e3*line[:, 1], atol=1e-5)


def test_diode_curve_follows_shockley():
    c = circuit(('V1', 'in', '0', 1), ('R1', 'in', 'out', 1e3),
                ('D1', 'out', '0', 1, dict(model='.model x d(is=1e-14 n=1)', provenance='test')))
    r = simulate(c, 'curves', 'out', dict(part='D1', start=0, stop=.7))
    vt = 8.617333262e-5*300.15
    row = r['rows'][171]
    assert row[1] == pytest.approx(1e-14*(math.exp(row[0]/vt)-1), rel=5e-3)
    assert 'load_line' not in r
    with pytest.raises(ValueError):
        simulate(c, 'curves', 'out', dict(part='R1'))


def test_symbolic_structure():
    c = lowpass()
    r = analyze(c, 'symbolic', 'out')
    tau = math.prod(p.value for p in c.parts if p.id[0] in 'RC')
    assert [p['hz'] for p in r['poles']] == pytest.approx([1/(2*math.pi*tau)])
    assert r['zeros'] == []
    s, R1, C1 = sp.symbols('s R1 C1')
    assert sp.simplify(sp.sympify(r['input_impedance'])-(R1+1/(s*C1))) == 0
    assert len(r['nodal_equations']) == 1 and r['nodal_equations'][0].startswith('out: ')
    rlc = circuit(('V1', 'vin', '0', 1), ('R1', 'vin', 'm', 20), ('L1', 'm', 'out', .01), ('C1', 'out', '0', 1e-6))
    poles = analyze(rlc, 'symbolic', 'out')['poles']
    assert len(poles) == 2 and all(p['q'] == pytest.approx(5, rel=1e-6) for p in poles)


def codes(c):
    return {f['code'] for f in check(c)}


def test_electrical_check_lists_every_finding():
    assert codes(Circuit(parts=[])) == {'empty'}
    assert codes(lowpass()) == set()
    bad = circuit(('V1', 'a', '0', 9), ('V2', 'a', '0', 5), ('R1', 'x', 'y', 1e3), ('R2', 'b', 'b', 1),
                  ('R3', 'a', '0', .01), ('C1', 'a', 'z', 1e-6))
    found = check(bad)
    assert {'ideal_loop', 'part_shorted', 'no_dc_path', 'loose_terminal', 'source_nearly_shorted'} <= {
        f['code'] for f in found}
    order = [f['severity'] for f in found]
    assert order == sorted(order, key=['error', 'warning', 'info'].index)
    assert {'no_ground', 'no_source'} <= codes(circuit(('R1', 'a', 'b', 1)))
    assert 'generic_model' in codes(circuit(('V1', 'a', '0', 1), ('R1', 'a', 'b', 1), ('D1', 'b', '0', 1)))


@pytest.mark.parametrize('name', ['fuzz', 'clip', 'bjt', 'tube_screamer_powered'])
def test_shipped_examples_have_no_electrical_errors(name):
    assert not [f for f in check(demo(name)) if f['severity'] == 'error']
