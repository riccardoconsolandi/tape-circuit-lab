"""Filter and amplifier examples against their closed form transfer functions (real ngspice AC)."""
import cmath
import math

import pytest
from app.demos import demo
from app.spice import simulate


def rows(name):
    return simulate(demo(name), 'ac')['rows']


def complex_gain(row):
    return cmath.rect(row[1], math.radians(row[2]))


def test_wien_band_pass_matches_closed_form_and_peaks_at_one_third():
    r, c = 10000, 15.9155e-9
    for freq, mag, phase in rows('wien')[::50]:
        s = 2j*math.pi*freq
        series, shunt = r + 1/(s*c), 1/(1/r + s*c)
        expected = shunt/(series + shunt)
        assert cmath.rect(mag, math.radians(phase)) == pytest.approx(expected, abs=1e-9)
    ac = rows('wien')
    peak = max(ac, key=lambda x: x[1])
    assert peak[1] == pytest.approx(1/3, rel=1e-6) and peak[0] == pytest.approx(1000, rel=.01)


def test_twin_t_notch_is_deep_at_the_design_frequency_and_flat_far_away():
    ac = rows('twin_t')
    assert ac[600][1] < 1e-5                                # ideal null at 1 kHz
    assert ac[0][1] == pytest.approx(1, abs=1e-2) and ac[-1][1] == pytest.approx(1, abs=1e-2)
    assert min(ac, key=lambda x: x[1])[0] == pytest.approx(1000, rel=.02)


def test_sallen_key_is_second_order_butterworth():
    r, c1, c2 = 10000, 20e-9, 10e-9
    for freq, mag, phase in rows('sallen_key')[::50]:
        s = 2j*math.pi*freq
        expected = 1/(1 + s*c2*2*r + s*s*r*r*c1*c2)
        assert cmath.rect(mag, math.radians(phase)) == pytest.approx(expected, abs=2e-4)
    fc = 1/(2*math.pi*r*math.sqrt(c1*c2))
    ac = rows('sallen_key')
    at_fc = min(ac, key=lambda x: abs(x[0]-fc))
    assert at_fc[1] == pytest.approx(1/math.sqrt(2), rel=5e-3)        # -3 dB at fc for Q = 1/sqrt(2)
    low, high = ac[900], ac[1000]                                   # about one octave of rolloff
    assert 20*math.log10(low[1]/high[1]) / math.log2(high[0]/low[0]) == pytest.approx(12, rel=.1)


def test_inverting_amplifier_gain_is_minus_ten_with_finite_gain_error():
    ideal = -10/(1 + 11/100000)
    for row in rows('inverting')[::100]:
        assert complex_gain(row) == pytest.approx(ideal, rel=1e-6)
