import math
import os
import json
from pathlib import Path
import time

import numpy as np
import pytest

from app.core import Circuit, Part
from app.demos import demo
from app.dynamics import describe, measure, sources
from test_external_access import client, post, turn_on  # noqa: F401


def divider():
    return Circuit(parts=[
        Part(id='V1', a='vin', b='0', value=0),
        Part(id='R1', a='vin', b='out', value=1000),
        Part(id='R2', a='out', b='0', value=1000),
        Part(id='V2', a='unused', b='0', value=0),
    ])


BASE = dict(source='V1', frequency=200, min_dbv=-36, max_dbv=12, step_db=6,
            min_settle_s=.08, max_settle_s=.4, offset_v=0)


def test_divider_and_connected_sources():
    circuit = divider()
    assert sources(circuit) == ['V1']
    with pytest.raises(ValueError, match='connected voltage source'):
        measure(circuit, 'out', dict(BASE, source='V2'))
    updates = []
    result = measure(circuit, 'out', BASE, progress=lambda *pair: updates.append(pair))
    assert updates == [(i, 9) for i in range(10)]
    assert result['curves'][0]['status'] == 'no_compression'
    for x, y in result['rows']:
        assert y == pytest.approx(x + 20*math.log10(.5), abs=.006)


def test_diode_bends_against_shockley_reference():
    circuit = demo('clip')
    for p in circuit.parts[-2:]:
        p.model = '.model check D(IS=1e-14 N=1)'
        p.provenance = 'Independent Shockley-law test fixture'

    result = measure(circuit, 'out', BASE)
    curve = result['curves'][0]
    assert curve['status'] == 'clipping_or_saturation'
    assert curve['ratio'] is None
    for p in curve['points']:
        vin = math.sqrt(2)*p['input_rms_v']*np.sin(np.arange(4096)*math.tau/4096)
        lo, hi = np.full_like(vin, -1.), np.full_like(vin, 1.)
        for _ in range(40):
            mid = (lo+hi)/2
            above = mid + 2e-11*np.sinh(mid/(8.617333262e-5*300.15)) > vin
            hi, lo = np.where(above, mid, hi), np.where(above, lo, mid)
        assert p['output_rms_v'] == pytest.approx(float(np.std(mid)), rel=.004)
    if path := os.environ.get('TAPE_TRANSFER_FIXTURE'):
        Path(path).write_text(json.dumps(result))


def test_long_rc_requires_time_and_short_limit_is_gap():
    circuit = demo('rc')
    circuit.parts[-1].value = 1e-5  # tau = 100 ms
    setup = dict(BASE, min_dbv=-6, max_dbv=0, step_db=6)
    short = measure(circuit, 'out', dict(setup, max_settle_s=.17))
    assert [p['status'] for p in short['curves'][0]['points']] == ['unsettled']*2
    assert all(y is None for _, y in short['rows'])
    long = measure(circuit, 'out', dict(setup, max_settle_s=2))
    expected = -10*math.log10(1+(math.tau*200*.1)**2)
    for x, y in long['rows']:
        assert y == pytest.approx(x+expected, abs=.01)


def test_ratio_and_knee_are_inferred_from_the_measured_regions():
    points = []
    for x in range(-24, 25, 2):
        gain = 4 if x < -4 else 4-(x+4)**2/32 if x <= 4 else 4-x/2
        points.append(dict(input_dbv=x, output_dbv=x+gain, status='settled', distortion=0))
    result = describe(points)
    assert result['threshold_dbv'] == pytest.approx(0, abs=.15)
    assert result['ratio'] == pytest.approx(2)
    assert result['knee_db'] == pytest.approx(8, abs=2)


def test_external_named_job_delivers_revision_and_progress(client):
    _, token = turn_on(client, 'read')
    payload = dict(token=token, probe='out', options=dict(BASE, max_dbv=-30))
    assert post(client, 'run_dynamic_transfer', revision=1, **payload).status_code == 409
    started = post(client, 'run_dynamic_transfer', revision=0, **payload)
    assert started.status_code == 200, started.text
    job = started.json()['job']
    for _ in range(200):
        result = post(client, 'get_simulation_results', token=token, job=job).json()
        if result['status'] != 'running':
            break
        time.sleep(.025)
    assert result['status'] == 'done', result
    assert result['progress'] == dict(completed=2, total=2)
    panel = post(client, 'state', analysis_since='').json()['external_analysis']
    assert panel['revision'] == 0
    assert panel['result']['curves'] == result['result']['curves']


def test_solver_non_convergence_is_a_gap(monkeypatch):
    from app import dynamics
    real = dynamics.run_deck

    def fail_one(deck, *args, **kwargs):
        # The middle amplitude alone is made to fail; neighbors still use ngspice.
        if 'SIN(0 0.708785783083941' in deck:
            raise ValueError('ngspice did not converge (test fixture)')
        return real(deck, *args, **kwargs)

    monkeypatch.setattr(dynamics, 'run_deck', fail_one)
    result = measure(divider(), 'out', dict(BASE, min_dbv=-12, max_dbv=0))
    assert [p['status'] for p in result['curves'][0]['points']] == [
        'settled', 'no_convergence', 'settled']
    assert result['rows'][1] == [-6, None]


def test_external_dynamic_job_cancels(client):
    _, token = turn_on(client, 'read')
    started = post(client, 'run_dynamic_transfer', token=token, revision=0, probe='out',
                   options=dict(BASE, step_db=.5, min_settle_s=1, max_settle_s=2))
    assert started.status_code == 200
    job = started.json()['job']
    assert post(client, 'cancel_simulation', token=token, job=job).status_code == 200
    for _ in range(100):
        result = post(client, 'get_simulation_results', token=token, job=job).json()
        if result['status'] != 'running':
            break
        time.sleep(.025)
    assert result['status'] == 'cancelled'
    assert 'result' not in result


def test_overlay_each_frequency_matches_rc_and_brief_keeps_every_estimate():
    from app.compact import result as brief

    options = dict(BASE, view='overlay', frequencies_hz=[30, 200, 3000], max_settle_s=2)
    result = measure(demo('rc'), 'out', options)
    assert result['view'] == 'overlay'
    assert [c['frequency_hz'] for c in result['curves']] == options['frequencies_hz']
    for col, curve in enumerate(result['curves'], start=1):
        assert curve['status'] == 'no_compression'
        gain_db = -10*math.log10(1+(math.tau*curve['frequency_hz']*.001)**2)
        for row in result['rows']:
            assert row[col] == pytest.approx(row[0]+gain_db, abs=.012)
    short = brief(result)
    assert [c['status'] for c in short['curves']] == ['no_compression']*3
    assert all(c['point_status_counts'] == {'settled': 9} for c in short['curves'])
    with pytest.raises(ValueError, match='five distinct'):
        measure(demo('rc'), 'out', dict(options, frequencies_hz=[100]*6))
    if path := os.environ.get('TAPE_TRANSFER_OVERLAY'):
        Path(path).write_text(json.dumps(result))


def test_log_frequency_range_is_inclusive_and_solves_every_curve():
    options = dict(BASE, view='3d', frequency_min_hz=80, frequency_max_hz=8000,
                   frequency_count=5, max_dbv=-24)
    result = measure(demo('rc'), 'out', options)
    expected = [80*10**(i/2) for i in range(5)]
    assert [c['frequency_hz'] for c in result['curves']] == pytest.approx(expected)
    for col, hz in enumerate(expected, start=1):
        for row in result['rows']:
            assert row[col] == pytest.approx(row[0]-10*math.log10(1+(math.tau*hz*.001)**2), abs=.012)
    with pytest.raises(ValueError, match='2–24'):
        measure(demo('rc'), 'out', dict(options, frequency_count=25))
    if path := os.environ.get('TAPE_TRANSFER_3D'):
        Path(path).write_text(json.dumps(result))
