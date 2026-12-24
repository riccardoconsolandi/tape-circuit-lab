"""Square and triangle transient sources through an RC low pass, against closed forms."""
import math

import pytest
from app.core import lowpass
from app.spice import simulate

TAU = 10000*1e-7          # R1 C1 of the default low pass: 1 ms


def last_cycle(options):
    rows = simulate(lowpass(), 'tran', options=dict(stop=.02, maxstep=2e-6, **options))['rows']
    return [v for t, v in rows if t > .019]


def test_square_wave_ripple_matches_tanh_formula():
    amplitude = 1.0
    v = last_cycle(dict(waveform='square', frequency=1000, amplitude=amplitude))
    expected = amplitude*math.tanh(1/(1000*4*TAU))             # peak to peak of the settled ripple
    assert max(v) - min(v) == pytest.approx(expected, rel=2e-3)
    assert (max(v) + min(v))/2 == pytest.approx(amplitude/2, rel=1e-3)   # mean of a 50 % duty wave


def test_triangle_wave_matches_an_independent_ode_integration():
    freq, amplitude, stop = 50, 2.0, .1
    rows = simulate(lowpass(), 'tran', options=dict(waveform='triangle', frequency=freq,
                                                   amplitude=amplitude, stop=stop, maxstep=2e-6))['rows']
    late = [v for t, v in rows if t > .08]
    # Independent reference: exact discrete step of dv/dt = (vin - v)/tau for a piecewise linear vin.
    dt, v, period = 1e-6, 0.0, 1/freq
    lo, hi = 1e9, -1e9
    for k in range(int(stop/dt)):
        t = (k + .5)*dt
        phase = (t % period)/period
        vin = amplitude*(2*phase if phase < .5 else 2*(1 - phase))
        v += (vin - v)*(1 - math.exp(-dt/TAU))
        if t > .08:
            lo, hi = min(lo, v), max(hi, v)
    assert max(late) == pytest.approx(hi, abs=2e-3) and min(late) == pytest.approx(lo, abs=2e-3)


def test_rejects_unsampleable_frequency():
    with pytest.raises(ValueError):
        simulate(lowpass(), 'tran', options=dict(waveform='square', frequency=1e6))
