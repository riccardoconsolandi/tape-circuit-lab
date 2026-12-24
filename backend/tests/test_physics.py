"""Section 18 consistency checks on actual ngspice output, without vendor accuracy claims."""
import math

import numpy as np
import pytest

from app.demos import demo
from app.lab import analyze
from app.spice import simulate


@pytest.mark.parametrize('resistance', [10000, 20000])
def test_gain_at_exact_rc_corner(resistance):
    c = demo('rc')
    c.parts[1].value = resistance
    fc = 1 / (math.tau * resistance * 1e-7)
    # Force fc onto the grid independently of the threshold interpolation.
    hz, gain, phase = simulate(c, 'ac', options=dict(start=fc, stop=fc*10))['rows'][0]
    db = 20 * math.log10(gain)
    print('RC', resistance, hz, db, phase)
    assert hz == pytest.approx(fc, rel=1e-12)
    assert db == pytest.approx(-10*math.log10(2), abs=1e-9)
    assert phase == pytest.approx(-45, abs=1e-9)


def test_rlc_capacitor_peak():
    c = demo('rlc')
    resistance, inductance, capacitance = 10, .01, 1e-6
    f0 = 1 / (math.tau * math.sqrt(inductance*capacitance))
    q = math.sqrt(inductance/capacitance) / resistance
    peak = f0 * math.sqrt(1 - 1/(2*q*q))
    rows = simulate(c, 'ac', options=dict(start=1000, stop=10000, points_per_decade=2000))['rows']
    hz, gain, _ = max(rows, key=lambda row: row[1])
    print('RLC', f0, peak, hz, gain)
    assert hz < f0
    assert abs(math.log10(hz/peak)) <= 1/2000
    assert gain == pytest.approx(1/math.hypot(1-(hz/f0)**2, hz/(q*f0)), rel=1e-9)


def test_clipper_shockley_kcl():
    # Specify the parameters whose physical law is being checked.
    c = demo('clip')
    for p in c.parts[-2:]:
        p.model = '.model check D(IS=1e-14 N=1)'
        p.provenance = 'Analytical test fixture without series resistance'
    vt = 1.380649e-23 * 300.15 / 1.602176634e-19
    errors = []
    for vin, vout in simulate(c, 'dc')['rows']:
        if abs(vin) < .59:
            continue  # Avoid dividing by currents near the solver's absolute floor.
        branch = (vin-vout)/1000
        pair = 2e-14 * math.sinh(vout/vt)
        errors.append(abs(pair/branch-1))
    print('Diode KCL worst relative error', max(errors), len(errors))
    assert len(errors) >= 280
    assert max(errors) < .001


def test_bjt_slope_and_regions():
    c = demo('bjt')
    _, gain, phase = simulate(c, 'ac')['rows'][600]
    # Fit the last ten periods of a settled 1 mV excitation. The small-signal
    # AC source is unity, so the transient phasor needs division by 1 mV.
    signal = dict(waveform='sine', amplitude=.001, frequency=1000, stop=.09, maxstep=1e-6)
    times, volts = np.array(simulate(c, 'tran', options=signal)['rows']).T
    t = .08 + np.arange(10000)*1e-6
    v = np.interp(t, times, volts)
    angle = math.tau*1000*t
    phasor = 2*np.mean(v*(np.sin(angle)+1j*np.cos(angle))) / .001
    print('BJT AC, transient gain & phase', gain, phase, abs(phasor), np.angle(phasor, deg=True))
    assert abs(phasor) == pytest.approx(gain, rel=.001)
    assert np.angle(phasor, deg=True) == pytest.approx(phase, abs=.05)
    assert phase < -170

    def bias(resistance):
        next(p for p in c.parts if p.id == 'R1').value = resistance
        data = simulate(c, 'op')
        return dict(zip(data['nodes'], data['rows'][0][1:], strict=True))

    active = bias(47000)
    assert active['emit'] < active['base'] < active['out'] < 9
    sat = bias(10000)
    assert sat['base'] - sat['out'] > .5 and sat['base'] - sat['emit'] > .5
    assert 0 < sat['out'] - sat['emit'] < .2
    off = bias(1000000)
    assert off['out'] == pytest.approx(9, abs=1e-5)
    print('BJT saturation Vce and cutoff Vc', sat['out']-sat['emit'], off['out'])


def test_fuzz_settling():
    values = []
    for cycles in (24, 256, 384):
        result = analyze(demo('fuzz'), 'fft', 'out',
                         dict(warmup_cycles=cycles, amplitude=1, frequency=1000))
        values.append((result['cycle_drift'], result['thd_percent'], result['harmonics'][0]))
    print('Fuzz drift, THD %, H1', values)
    early, late, final = values
    assert early[0] > .001 and final[0] < 1e-5
    assert abs(final[1]-early[1]) > 1
    assert final[1] == pytest.approx(late[1], abs=.05)
    assert final[2] == pytest.approx(late[2], rel=.001)
