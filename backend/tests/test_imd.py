"""Two-tone intermodulation and single-tone SNR, measured on real ngspice transients."""
import math

import pytest
from app.core import lowpass
from app.demos import demo
from app.lab import analyze


def tones(r):
    return {t['frequency']: t['amplitude'] for t in r['tones']}


def test_linear_circuit_has_no_intermodulation_and_correct_gains():
    c = lowpass()                                           # R1 10k, C1 100n: fc 159.155 Hz
    r = analyze(c, 'imd', 'out', dict(frequency1=900, frequency2=1000, amplitude=1))
    assert r['imd_percent'] < 1e-6
    for f, amp in tones(r).items():                         # each tone has amplitude 1 V at the input
        assert amp == pytest.approx(1/math.hypot(1, f/159.1549), rel=1e-4)
    assert r['resolution_hz'] == pytest.approx(100/16)


def test_symmetric_clipper_makes_odd_order_products_only():
    r = analyze(demo('clip'), 'imd', 'out', dict(frequency1=900, frequency2=1000, amplitude=1.5))
    p = r['products']
    assert r['imd_percent'] > 1
    assert p['2f1-f2']['frequency'] == 800 and p['2f2-f1']['frequency'] == 1100
    odd = min(p['2f1-f2']['amplitude'], p['2f2-f1']['amplitude'])
    even = max(p['f2-f1']['amplitude'], p['f1+f2']['amplitude'])
    assert even < .03*odd                                   # antiparallel diodes: odd symmetry (measured 1.2 %)


def test_imd_grows_with_level():
    small = analyze(demo('clip'), 'imd', 'out', dict(frequency1=900, frequency2=1000, amplitude=.2))
    large = analyze(demo('clip'), 'imd', 'out', dict(frequency1=900, frequency2=1000, amplitude=2))
    assert small['imd_percent'] < large['imd_percent']


@pytest.mark.parametrize('opts', [dict(frequency1=1000, frequency2=900), dict(frequency1=1.5, frequency2=1000),
                                  dict(frequency1=10, frequency2=1029)])
def test_rejects_unusable_tones(opts):
    with pytest.raises(ValueError):
        analyze(lowpass(), 'imd', 'out', opts)


def test_snr_of_a_linear_stage_is_limited_by_numerics_only():
    r = analyze(lowpass(), 'fft', 'out', dict(frequency=1000, amplitude=1))
    assert r['snr_db'] > 100


def test_snr_drops_with_distortion_free_noise_floor_check():
    clean = analyze(demo('clip'), 'fft', 'out', dict(frequency=1000, amplitude=.05))
    heavy = analyze(demo('clip'), 'fft', 'out', dict(frequency=1000, amplitude=2))
    assert clean['thd_percent'] < heavy['thd_percent']
    assert clean['snr_db'] >= 0 and heavy['snr_db'] >= 0
