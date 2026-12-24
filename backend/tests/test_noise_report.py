"""Signal, distortion, noise and hum on one axis, against formulas and the separate analyses."""
import asyncio
import json
import math
from pathlib import Path

import pytest

from app.core import Circuit
from app.demos import demo
from app.hum import analyze as hum
from app.jobs import Jobs
from app.lab import analyze as lab
from app.noise import analyze, powered
from app.spice import simulate

BOLTZMANN, T = 1.380649e-23, 300.15
FIXTURES = Path(__file__).resolve().parents[2]/'frontend/test/fixtures'


def amplifier():
    """A tube amplifier with the request the hum window sends for it."""
    circuit = Circuit.model_validate(json.loads((FIXTURES/'hum_circuit.json').read_text()))
    return circuit, json.loads((FIXTURES/'hum_options.json').read_text())['chain']


def figures(name, mode, options=None, probe='out'):
    return analyze(demo(name), mode, probe, options or {})


def test_divider_noise_and_ratio_follow_johnson():
    c = demo('divider')
    r1, r2 = (next(p.value for p in c.parts if p.id == i) for i in ('R1', 'R2'))
    r = analyze(c, 'noise', 'out', {'amplitude': 1})
    report = r['noise_report']
    parallel = r1*r2/(r1+r2)
    expected = math.sqrt(4*BOLTZMANN*T*parallel*(20000-20))
    assert report['noise_V'] == pytest.approx(expected, rel=1e-3)
    assert report['input_noise_V'] == pytest.approx(expected*(r1+r2)/r2, rel=1e-3)
    signal = r2/(r1+r2)/math.sqrt(2)
    assert report['signal_V'] == pytest.approx(signal, rel=1e-6)
    assert report['snr_db'] == pytest.approx(20*math.log10(signal/expected), abs=.01)
    # The louder part is the one across which the other divides less.
    share = {p['part']: p['percent'] for p in report['parts']}
    assert share['R1'] == pytest.approx(100*r2/(r1+r2), rel=1e-3)
    assert 'hum_V' not in report


@pytest.mark.parametrize('name', ['mains_preamp', 'fuzz', 'tube_screamer', 'jfet', 'mosfet'])
def test_parts_account_for_all_the_noise(name):
    report = figures(name, 'noise')['noise_report']
    assert sum(p['percent'] for p in report['parts']) == pytest.approx(100, abs=.01)


def test_spectrum_has_the_harmonics_of_the_distortion_analysis():
    report = figures('clip', 'spectrum', {'amplitude': 1})['noise_report']
    wave = lab(demo('clip'), 'fft', 'out', {'amplitude': 1})
    lines = {round(f): v for f, v, kind in report['lines'] if kind == 'harmonic'}
    assert lines[3000] == pytest.approx(wave['harmonics'][2]/math.sqrt(2), rel=1e-9)
    assert report['thd_percent'] == pytest.approx(wave['thd_percent'], rel=1e-3)
    assert report['sinad_db'] < report['snr_db']


def test_a_linear_circuit_shows_no_harmonics():
    report = figures('rc', 'spectrum')['noise_report']
    assert report['harmonics'] == 0
    assert [k for _, _, k in report['lines']] == ['signal']


def test_hum_joins_the_noise_and_lowers_the_ratio():
    circuit, wiring = amplifier()
    r = analyze(circuit, 'spectrum', 'out', {'amplitude': .1, 'hum': wiring})
    report = r['noise_report']
    alone = hum(circuit, 'out', wiring)
    assert report['signal_V'] > .1 and report['input_noise_V'] < 1e-4
    lines = [(f, v) for f, v, kind in report['lines'] if kind == 'hum']
    assert lines and all(f % report['mains_hz'] == 0 for f, _ in lines)
    assert report['hum_V'] == pytest.approx(alone['hum_V'], rel=.02)
    assert report['snr_hum_db'] < report['snr_db']
    assert report['snr_hum_db'] == pytest.approx(
        20*math.log10(report['signal_V']/math.hypot(report['noise_V'], report['hum_V'])), abs=1e-9)


def test_response_keeps_its_shape_and_gains_the_disturbances():
    circuit, wiring = amplifier()
    plain = simulate(powered(circuit, wiring), 'ac', 'out')
    # The amplifier must be on: with its windings at rest it would amplify nothing.
    assert max(row[1] for row in plain['rows']) > 5
    r = analyze(circuit, 'ac', 'out', {'amplitude': .01, 'hum': wiring})
    assert r['rows'] == plain['rows']
    f, level, _ = r['disturbance']['lines'][0]
    volts = next(v for g, v, k in r['noise_report']['lines'] if k == 'hum' and g == f)
    assert level == pytest.approx(volts/(.01/math.sqrt(2)), rel=1e-9)


def test_refusals_are_explained():
    c = demo('rc')
    for options, words in (({'amplitude': 0}, 'signal amplitude'), ({'frequency': 0}, 'signal frequency'),
                           ({'source': 'V9'}, 'drive source'), ({'hum': 3}, 'hum settings')):
        with pytest.raises(ValueError, match=words):
            analyze(c, 'spectrum', 'out', options)


def test_a_job_returns_the_report():
    async def go():
        jobs = Jobs(lambda *_: None)
        job = jobs.start(4, demo('rc'), 'spectrum', 'out', {})
        await job.task
        return job
    job = asyncio.run(go())
    assert job.status == 'done', job.error
    assert job.result['revision'] == 4 and job.result['noise_report']['snr_db'] > 100
