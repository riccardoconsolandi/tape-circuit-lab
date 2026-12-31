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


def test_parallel_matches_serial_in_frequency_and_level_order(monkeypatch):
    from app import dynamics

    options = dict(BASE, view='overlay', frequencies_hz=[200, 3000], max_dbv=-18)
    monkeypatch.setattr(dynamics, '_worker_count', lambda: 1)
    serial = measure(demo('rc'), 'out', options)
    monkeypatch.setattr(dynamics, '_worker_count', lambda: 4)
    updates = []
    assert measure(demo('rc'), 'out', options, progress=lambda *pair: updates.append(pair)) == serial
    assert updates == [(i, 8) for i in range(9)]


@pytest.mark.parametrize('external_cancel', [False, True])
def test_parallel_stops_active_siblings(monkeypatch, external_cancel):
    from threading import Barrier, Event
    from app import dynamics

    ready = Barrier(3, timeout=3)
    cancel = Event()
    exited = []

    def solve(_circuit, _source, _probe, _frequency, dbv, _offset, _first, _limit,
              stop, preferred_aid=None, remember=lambda _: None):
        remember(None)
        ready.wait()
        if dbv == -12:
            if not external_cancel:
                raise RuntimeError('point failed')
            cancel.set()
        try:
            while not stop.is_set():
                time.sleep(.005)
            dynamics.check_cancel(stop)
        finally:
            exited.append(dbv)

    monkeypatch.setattr(dynamics, '_worker_count', lambda: 3)
    monkeypatch.setattr(dynamics, '_point', solve)
    error, message = ((ValueError, 'Simulation cancelled') if external_cancel
                      else (RuntimeError, 'point failed'))
    with pytest.raises(error, match=message):
        measure(divider(), 'out', dict(BASE, min_dbv=-12, max_dbv=0), cancel=cancel)
    assert sorted(exited) == ([-12, -6, 0] if external_cancel else [-6, 0])


def test_working_bias_aid_is_discovered_once_and_reused(monkeypatch):
    from contextlib import contextmanager
    from app import engine

    real = engine._checkpoint_process
    attempts = []

    @contextmanager
    def need_aid(source, *args):
        aided = f'.options {engine.SOLVER_AIDS[0]}' in source
        attempts.append(aided)
        if not aided:
            raise ValueError('ngspice did not converge (test fixture)')
        with real(source, *args) as read:
            yield read

    monkeypatch.setattr(engine, '_checkpoint_process', need_aid)
    result = measure(divider(), 'out', dict(BASE, min_dbv=-18, max_dbv=0))
    assert attempts == [False, True, True, True, True]
    assert all(p['status'] == 'settled' for p in result['curves'][0]['points'])


def test_remembered_approximate_bias_retries_original_ladder():
    from app import engine

    attempts = []

    def solve(source, *_):
        aid = next((aid for aid in engine.SOLVER_AIDS if f'.options {aid}' in source), None)
        attempts.append(aid)
        return [[0., 0.]], 'transient op' if aid else 'exact operating point'

    rows, said = engine.run_deck('title\ntran 1 2', preferred_aid=engine.SOLVER_AIDS[0], solve=solve)
    assert attempts == [engine.SOLVER_AIDS[0], None]
    assert (rows, said) == ([[0., 0.]], 'exact operating point')


def test_checkpoint_continuation_matches_separate_runs_and_stops_early(monkeypatch):
    from contextlib import contextmanager
    from app import dynamics, engine

    circuit = demo('rc')
    circuit.parts[-1].value = 1e-5
    circuit.parts[-1].a = circuit.parts[-2].b = 'or'
    step = .005/128
    source = engine.deck(circuit, 'tran', 'or', dict(
        source='V1', waveform='sine', frequency=200, amplitude=1, stop=.005, maxstep=step))
    head, _, command = source.partition('\ntran ')
    tail = command.split('\n', 1)[1]
    cycles = [16, 32, 64, 128, 256, 400]
    windows = [((count-9)*.005, count*.005) for count in cycles]
    spawned = []
    real = engine._process

    @contextmanager
    def track(*args, **kwargs):
        with real(*args, **kwargs) as (process, directory):
            spawned.append(process)
            yield process, directory

    monkeypatch.setattr(engine, '_process', track)
    traces = engine.run_checkpoints(source, windows, step, None)
    try:
        continued = [next(traces)[0] for _ in cycles[:4]]
        assert len(spawned) == 1
        assert spawned[0].poll() is None
    finally:
        traces.close()
    assert spawned[0].poll() is not None
    for count, (start, stop), rows in zip(cycles, windows, continued):
        standalone, _ = engine.run_deck(
            f'{head}\ntran {step:.17g} {stop:.17g} {start:.17g} {step:.17g}\n{tail}')
        assert stop-1e-12 <= rows[-1][0] <= stop+step
        np.testing.assert_allclose(dynamics._periods(rows, count, .005),
                                   dynamics._periods(standalone, count, .005), atol=5e-6)


def test_compression_that_ends_below_the_top_is_still_estimated():
    # A guitar compressor whose gain reduction runs out near -11 dBV.
    levels = [-35, -32, -29, -26, -23, -20, -17, -14, -11, -8, -5]
    outputs = [-28.8, -25.8, -22.8, -19.8, -17.2, -16.4, -15.6, -14.85, -14.1, -11.15, -8.15]
    points = [dict(input_dbv=x, output_dbv=y, status='settled', distortion=0)
              for x, y in zip(levels, outputs)]
    result = describe(points)
    assert result['status'] == 'estimated'
    assert result['threshold_dbv'] == pytest.approx(-23.5, abs=.6)
    assert result['ratio'] == pytest.approx(3.9, abs=.2)
    assert result['range_end_dbv'] == -11
    assert describe(points[:5])['reason'] == 'too_few_points'


def test_release_that_bends_over_one_interval_is_still_estimated():
    outputs = [-29.07, -26.07, -23.07, -20.07, -17.13, -16.28, -15.5, -14.74, -14.01,
               -11.47, -8.48]
    points = [dict(input_dbv=-35+3*i, output_dbv=y, status='settled', distortion=0)
              for i, y in enumerate(outputs)]
    result = describe(points)
    assert result['status'] == 'estimated'
    assert result['ratio'] == pytest.approx(3.9, abs=.2)
    assert result['range_end_dbv'] == -11
