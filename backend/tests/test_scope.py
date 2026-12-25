"""The live oscilloscope against closed forms and the separate analyses."""
import cmath
import math

import numpy as np
import pytest

from app.demos import demo
from app.lab import analyze as lab
from app.scope import NOTE, analyze
from test_noise_report import amplifier


def look(circuit, options):
    return analyze(circuit, 'scope', 'out', options)


def rc(f):
    parts = {p.id: p.value for p in demo('rc').parts}
    return 1/(1+2j*math.pi*f*parts['R1']*parts['C1'])


@pytest.mark.parametrize('frequency', [20, 160, 5000])
def test_a_sine_leaves_a_filter_as_the_formula_says(frequency):
    r = look(demo('rc'), {'amplitude': 1, 'frequency': frequency})
    assert r['settled']
    t = np.arange(512)/512
    gain = rc(frequency)
    expected = abs(gain)*np.sin(2*np.pi*t+cmath.phase(gain))
    assert np.array(r['output']) == pytest.approx(expected, abs=.004)
    assert np.array(r['input']) == pytest.approx(np.sin(2*np.pi*t), abs=.002)


def distortion(r):
    """In percent, from the lines above the fundamental."""
    size = {round(f/r['frequency']): out for f, _, out in r['lines']}
    return 100*math.sqrt(sum(v*v for n, v in size.items() if n > 1))/size[1]


@pytest.mark.parametrize('name', ['rc', 'highpass'])
@pytest.mark.parametrize('frequency', [160, 440, 1000, 1710, 2500, 5000, 8000, 15000])
def test_the_tail_of_a_filter_is_not_taken_for_distortion(name, frequency):
    r = look(demo(name), {'amplitude': 1, 'frequency': frequency})
    assert r['settled']
    assert distortion(r) < .01


@pytest.mark.parametrize('frequency', [100, 1710])
def test_a_fuzz_with_slow_capacitors_shows_the_distortion_it_settles_to(frequency, monkeypatch):
    options = {'amplitude': 1, 'frequency': frequency}
    r = look(demo('fuzz'), options)
    monkeypatch.setattr('app.scope.PATIENCE', (1920,))
    assert r['settled']
    assert distortion(r) == pytest.approx(distortion(look(demo('fuzz'), options)), rel=2e-3)


def test_a_square_has_odd_harmonics_and_the_filter_lowers_them():
    r = look(demo('rc'), {'amplitude': 1, 'frequency': 200, 'wave': 'square'})
    lines = {round(f): (a, b) for f, a, b in r['lines']}
    for n in (1, 3, 5):
        a, b = lines[200*n]
        assert a == pytest.approx(4/(math.pi*n)/math.sqrt(2), rel=.01)
        assert b/a == pytest.approx(abs(rc(200*n)), rel=.01)
    assert 400 not in lines or lines[400][0] < 1e-2


def test_a_triangle_and_a_note_reach_the_chosen_peak():
    for wave in ('triangle', 'note'):
        r = look(demo('rc'), {'amplitude': .5, 'frequency': 440, 'wave': wave})
        assert max(map(abs, r['input'])) == pytest.approx(.5, rel=.01)
    lines = [a for _, a, _ in r['lines']][:len(NOTE)]
    assert [a/lines[0] for a in lines] == pytest.approx(NOTE, rel=.01)


def test_two_tones_mix_only_in_a_circuit_that_distorts():
    options = {'amplitude': 1, 'frequency': 800, 'frequency2': 1000, 'wave': 'two_tones'}
    linear, clipped = look(demo('rc'), options), look(demo('clip'), options)
    assert linear['frequency2'] == 1000
    assert {round(f) for f, _, b in linear['lines'] if b > 1e-3} == {800, 1000}
    assert {600, 1200} <= {round(f) for f, _, b in clipped['lines'] if b > 1e-3}


def test_harmonics_agree_with_the_distortion_analysis():
    r = look(demo('clip'), {'amplitude': 1, 'frequency': 1000})
    wave = lab(demo('clip'), 'fft', 'out', {'amplitude': 1})
    lines = {round(f): b for f, _, b in r['lines']}
    assert lines[3000]/lines[1000] == pytest.approx(wave['harmonics'][2]/wave['harmonics'][0], rel=.01)


def test_the_noise_record_has_the_size_of_the_analysis():
    r = analyze(demo('divider'), 'scope_floor', 'out', {})
    spectrum = np.abs(np.fft.rfft(r['noise']))**2
    f = np.fft.rfftfreq(len(r['noise']), 1/r['rate'])
    audio = (f >= 20) & (f <= 20000)
    rms = math.sqrt(2*spectrum[audio].sum())/len(r['noise'])
    assert rms == pytest.approx(r['noise_V'], rel=.01)
    assert r['hum'] == []


def test_hum_repeats_with_the_mains_and_has_the_size_of_its_lines():
    circuit, wiring = amplifier()
    r = analyze(circuit, 'scope_floor', 'out', {'hum': wiring})
    assert len(r['hum']) == 400 and r['mains_hz'] == 50
    assert math.sqrt(np.mean(np.square(r['hum']))) == pytest.approx(r['hum_V'], rel=1e-9)
    shown = look(circuit, {'amplitude': .01, 'hum': wiring})
    assert max(shown['output'])-min(shown['output']) > .05


def test_refusals():
    for options in ({'wave': 'saw'}, {'frequency': 5}, {'amplitude': 0}):
        with pytest.raises(ValueError):
            look(demo('rc'), options)
