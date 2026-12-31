"""Steady periodic voltage transfer from bounded, isolated transient solves."""
from concurrent.futures import ThreadPoolExecutor, as_completed
from contextlib import closing
import math
import os
from threading import Event, Lock

import numpy as np

from .engine import SOLVER_AIDS, check_cancel, deck, run_checkpoints, run_deck, simulator
from .audio_parts import rest

PERIOD_TOLERANCE = 0.002
SETTLING_CYCLES = 8
MAX_CYCLES = 20000
SAMPLES = 256
FLOOR_V = 1e-10


def sources(circuit):
    """Both terminals must join the rest of the circuit."""
    return [
        part.id for part in circuit.parts
        if part.id.startswith('V') and part.a != part.b
        and {part.a, part.b} <= {
            node for other in circuit.parts if other is not part for node in other.pins()
        }
    ]


def _fit(points):
    x, y = np.array(points).T
    slope = float(np.dot(x-x.mean(), y-y.mean()) / np.sum((x-x.mean())**2))
    offset = float(y.mean() - slope*x.mean())
    return slope, offset, float(np.max(np.abs(y - (slope*x + offset))))


def _compressed_run(slopes, low):
    """The longest stretch of at least two steady compressed intervals."""
    best = None
    for first in range(low, len(slopes)):
        last = first
        while last < len(slopes) and .08 <= slopes[last] <= .9 and \
                np.ptp(slopes[first:last+1]) <= .05:
            last += 1
        if last-first >= 2 and (best is None or last-first > best[1]-best[0]):
            best = first, last
    return best


def describe(points):
    """Only estimate compression with observed linear regions on both sides.

    The compressed region may reach the top of the sweep or end below it, where
    the gain reduction runs out: range_end_dbv then says where.
    """
    def result(status, **values):
        return dict(threshold_dbv=None, knee_db=None, ratio=None, status=status,
                    reason=None, range_end_dbv=None) | values

    def unknown(reason):
        return result('not_determinable', reason=reason)

    if any(p['status'] != 'settled' for p in points):
        return unknown('unsettled_points')
    curve = [(p['input_dbv'], p['output_dbv']) for p in points]
    if len(curve) < 6:
        return unknown('too_few_points')
    x, y = np.array(curve).T
    slopes = np.diff(y)/np.diff(x)
    if np.max(np.abs(slopes-1)) <= .04:
        return result('no_compression')
    # A distorted waveform coincident with gain reduction is not enough to
    # distinguish clipping from compression with significant distortion.
    if any(p['distortion'] >= .05 for p in points[-3:]) or np.median(slopes[-2:]) < .08:
        return result('clipping_or_saturation')
    low = next((i for i, slope in enumerate(slopes) if abs(slope-1) > .05), len(slopes))
    if low < 2:
        return unknown('starts_low')
    if low >= len(slopes)-1:
        return unknown('ends_high')
    # The last interval alone may already be linear again, the one before it
    # still bending out of the compressed region.
    released = bool(slopes[-1] > .9)
    if released:
        run = _compressed_run(slopes, low)
        if run is None:
            return unknown('irregular')
        first, stop = run
        end = _fit(curve[first:stop+1])
    else:
        stop = len(slopes)
        end = _fit(curve[-3:])
    start = _fit(curve[:low+1])
    failure = 'ends_high' if len(slopes)-low < 3 else 'irregular'
    if not (.08 <= end[0] <= .9 and max(start[2], end[2]) <= .15):
        return unknown(failure)
    # Ensure the upper slope is observed over at least two intervals and
    # the departure from linear gain exceeds fit tolerance.
    if np.max(np.abs(slopes[stop-2:stop] - end[0])) > .05 \
            or abs(y[stop] - (start[0]*x[stop] + start[1])) < .5:
        return unknown(failure)
    threshold = (end[1]-start[1])/(start[0]-end[0])
    if not x[low] <= threshold <= x[stop-1]:
        return unknown(failure)
    last_transition = stop-1
    while last_transition >= low and abs(slopes[last_transition]-end[0]) <= .05:
        last_transition -= 1
    # A transition within one sampled interval has unresolved width.
    knee = float(x[last_transition+1]-x[low]) if last_transition > low else None
    return result('estimated', threshold_dbv=float(threshold), knee_db=knee, ratio=1/end[0],
                  range_end_dbv=float(x[stop]) if released else None)


def _distance(previous, current):
    ac = current - current.mean()
    return float(np.sqrt(np.mean((previous-current)**2)) /
                 max(FLOOR_V, np.sqrt(np.mean(ac**2))))


def _periods(rows, cycles, period):
    t, y = np.asarray(rows).T
    if t[-1] < cycles*period-period/SAMPLES:
        raise ValueError('ngspice did not converge to the requested stop time')
    phase = (np.arange(SAMPLES*SETTLING_CYCLES)+.5)/SAMPLES
    return np.interp((cycles-SETTLING_CYCLES+phase)*period, t, y).reshape(-1, SAMPLES)


def _point(circuit, source, probe, frequency, dbv, offset, first, limit, cancel,
           preferred_aid=None, remember=lambda _: None):
    voltage = 10**(dbv/20)
    point = dict(input_dbv=dbv, input_rms_v=voltage, output_dbv=None, output_rms_v=None)
    period = 1/frequency
    step = period/128
    generated = deck(circuit, 'tran', probe, dict(
        source=source, waveform='sine', frequency=frequency, offset=offset,
        amplitude=math.sqrt(2)*voltage, stop=period, maxstep=step))
    checkpoints = [first]
    while checkpoints[-1] < limit:
        checkpoints.append(min(2*checkpoints[-1], limit))
    windows = [((cycles-SETTLING_CYCLES-1)*period, cycles*period) for cycles in checkpoints]
    traces = run_checkpoints(generated, windows, step, cancel, preferred_aid=preferred_aid,
                             runner=run_deck)
    previous = None
    with closing(traces):
        for cycles in checkpoints:
            check_cancel(cancel)
            try:
                rows, said = next(traces)
                periods = _periods(rows, cycles, period)
            except ValueError as error:
                message = str(error)
                if not message.startswith(('ngspice did not converge', 'ngspice timeout')):
                    raise
                return dict(point, status='timeout' if message.startswith('ngspice timeout')
                            else 'no_convergence', simulated_s=cycles/frequency, diagnostic=message)
            if cycles == first:
                aid = next((aid for aid in SOLVER_AIDS if f'TAPE aid: {aid}\n' in said), None)
                remember(aid if 'transient op' not in said.lower() else None)
            last = periods[-1]
            drift = max(_distance(p, last) for p in periods[:-1])
            if previous is not None:
                drift = max(drift, _distance(previous, last))
                if drift <= PERIOD_TOLERANCE:
                    ac = last-last.mean()
                    rms = float(np.sqrt(np.mean(ac**2)))
                    if rms < FLOOR_V:
                        return dict(point, status='below_floor', simulated_s=cycles/frequency, drift=drift)
                    spectrum = np.fft.rfft(ac)
                    distortion = float(np.linalg.norm(spectrum[2:]) / np.linalg.norm(spectrum[1:]))
                    return dict(point, status='settled', simulated_s=cycles/frequency, drift=drift,
                                output_dbv=20*math.log10(rms), output_rms_v=rms, distortion=distortion)
            if cycles == limit:
                return dict(point, status='unsettled', simulated_s=cycles/frequency, drift=drift)
            previous = last


def _number(options, key, default, low, high):
    value = options.get(key, default)
    if type(value) not in (int, float) or not low <= value <= high:
        raise ValueError(f'{key} must be a number in {low:g}..{high:g}')
    return float(value)


def _frequencies(options):
    view = options.get('view', 'single')
    if view == 'single':
        return view, [_number(options, 'frequency', 1000, 10, 100000)]
    if view == '3d':
        low = _number(options, 'frequency_min_hz', 80, 10, 100000)
        high = _number(options, 'frequency_max_hz', 8000, 10, 100000)
        count = options.get('frequency_count', 12)
        if type(count) is not int or not 2 <= count <= 24 or not low < high:
            raise ValueError('Choose an increasing frequency range and 2–24 frequencies')
        frequencies = np.geomspace(low, high, count).tolist()
        if len(set(frequencies)) != count:
            raise ValueError('Choose a wider frequency range')
        return view, frequencies
    if view != 'overlay':
        raise ValueError('Choose single, overlay or 3d transfer view')
    raw = options.get('frequencies_hz')
    if not isinstance(raw, list) or not 1 <= len(raw) <= 5:
        raise ValueError('Choose up to five distinct frequencies')
    frequencies = [_number({'frequency': hz}, 'frequency', None, 10, 100000) for hz in raw]
    if len(set(frequencies)) != len(frequencies):
        raise ValueError('Choose up to five distinct frequencies')
    return view, frequencies


def _checkpoints(frequency, minimum_time, maximum_time):
    first = max(16, math.ceil(minimum_time*frequency/2))
    limit = min(MAX_CYCLES, math.floor(maximum_time*frequency))
    if limit < 2*first:
        raise ValueError('Settling limit must permit two checkpoints and at least 32 periods')
    return first, limit


def _worker_count():
    # Keep one worker per two logical CPUs, capped to limit solver memory.
    return min(8, max(1, (os.process_cpu_count() or 1)//2))


def _measure_points(circuit, source, probe, frequencies, levels, offset, checkpoints,
                    cancel, progress):
    jobs = [(hz, dbv, first, limit) for hz, (first, limit) in zip(frequencies, checkpoints)
            for dbv in levels]
    total = len(jobs)
    progress(0, total)
    stop = Event()
    discovery = Lock()
    discovered = False
    preferred = None

    class Cancellation:
        def is_set(self):
            return stop.is_set() or (cancel is not None and cancel.is_set())

    combined = Cancellation()

    def solve(hz, dbv, first, limit):
        check_cancel(combined)
        if probe == '0':
            return dict(input_dbv=dbv, input_rms_v=10**(dbv/20), output_dbv=None,
                        output_rms_v=0., status='below_floor')
        while not discovery.acquire(timeout=.05):
            check_cancel(combined)
        if discovered:
            discovery.release()
            return _point(circuit, source, probe, hz, dbv, offset, first, limit,
                          combined, preferred_aid=preferred)

        def remember(aid):
            nonlocal discovered, preferred
            preferred = aid
            discovered = True
            discovery.release()

        try:
            return _point(circuit, source, probe, hz, dbv, offset, first, limit,
                          combined, remember=remember)
        finally:
            if not discovered:
                discovery.release()

    points = [None]*total
    with ThreadPoolExecutor(max_workers=min(total, _worker_count())) as pool:
        pending = {pool.submit(solve, *job): i for i, job in enumerate(jobs)}
        try:
            for done, future in enumerate(as_completed(pending), 1):
                points[pending[future]] = future.result()
                progress(done, total)
        except BaseException:
            stop.set()
            for future in pending:
                future.cancel()
            raise
    check_cancel(combined)
    return [points[i:i+len(levels)] for i in range(0, total, len(levels))]


def measure(circuit, probe, options, cancel=None, progress=lambda *_: None):
    available = sources(circuit)
    if not available:
        raise ValueError('No connected voltage source')
    source = options.get('source')
    if source not in available:
        raise ValueError('Choose a connected voltage source')
    if probe not in circuit.nodes() and probe != '0':
        raise ValueError('Invalid probe')
    circuit.validate_network()
    if not simulator():
        raise ValueError('ngspice unavailable')
    view, frequencies = _frequencies(options)
    minimum = _number(options, 'min_dbv', -60, -180, 120)
    maximum = _number(options, 'max_dbv', 0, -180, 120)
    step = _number(options, 'step_db', 3, .01, 300)
    intervals = math.floor((maximum-minimum)/step + 1e-10)
    if not 1 <= intervals <= 120:
        raise ValueError('Choose 2–121 input levels')
    levels = [minimum+i*step for i in range(intervals+1)]
    offset = _number(options, 'offset_v', rest(next(p for p in circuit.parts if p.id == source)), -1e9, 1e9)
    minimum_time = _number(options, 'min_settle_s', .1, 0, 10)
    maximum_time = _number(options, 'max_settle_s', 4, .002, 10)
    checkpoints = [_checkpoints(hz, minimum_time, maximum_time) for hz in frequencies]
    points = _measure_points(circuit, source, probe, frequencies, levels, offset,
                             checkpoints, cancel, progress)
    curves = []
    for frequency, (first, limit), group in zip(frequencies, checkpoints, points):
        curves.append(dict(frequency_hz=frequency, points=group, minimum_s=2*first/frequency,
                           limit_s=limit/frequency, **describe(group)))
    return dict(mode='dynamic_transfer', probe=probe, source=source, offset_v=offset, view=view,
                level_unit='dBV (AC RMS re 1 V)',
                rows=[[x, *(c['points'][i]['output_dbv'] for c in curves)] for i, x in enumerate(levels)],
                settling=dict(relative_waveform_tolerance=PERIOD_TOLERANCE, periods=SETTLING_CYCLES,
                              minimum_s=minimum_time, limit_s=maximum_time, max_periods=MAX_CYCLES,
                              floor_v=FLOOR_V),
                curves=curves,
                limitations=[
                    'Ideal single sine at each level, separate runs from DC bias; output is AC RMS including harmonics.',
                    'Finite observed periodic convergence can miss slower dynamics; increase minimum and maximum settling time.',
                    'Clipping or saturation is inferred from waveform distortion or flattening; model predictions are not laboratory measurements.',
                ])
