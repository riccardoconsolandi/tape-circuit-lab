"""Bounded SPICE decks and the ngspice run.

Nothing here knows about the analyses built on them (spice, analysis,
families), so none of them has to import each other back.
"""
from bisect import bisect_left
from contextlib import ExitStack, contextmanager
import hashlib
import math
import os
import pathlib
import re
import select
import shutil
import struct
import subprocess
import tempfile
import threading
import time

from .audio_parts import default_drive, rest, stimulus
from .core import Circuit
from .logs import log
from .models import component


def sweep(options, lo, hi, count):
    start = float(options.get('start', lo))
    stop = float(options.get('stop', hi))
    steps = int(options.get('steps', count))
    if not (-1e12 <= start < stop <= 1e12 and 2 <= steps <= 5001):
        raise ValueError('Expected increasing range and 2–5001 points')
    delta = (stop-start)/(steps-1)
    if delta <= max(math.ulp(start), math.ulp(stop)):
        raise ValueError('Step below floating-point resolution')
    return start, stop, delta, steps


def frequency_sweep(options):
    start = float(options.get('start', 1))
    stop = float(options.get('stop', 1e6))
    if not 1e-6 <= start < stop <= 1e12:
        raise ValueError('Use increasing frequencies from 1 µHz to 1 THz')
    scale = options.get('scale', 'log')
    if scale == 'linear':
        points = options.get('points', 201)
        if type(points) is not int or not 2 <= points <= 20000:
            raise ValueError('Use 2–20000 linear sweep points')
        if (stop-start)/(points-1) <= max(math.ulp(start), math.ulp(stop)):
            raise ValueError('Frequency step below floating-point resolution')
        return f'lin {points} {start:.17g} {stop:.17g}'
    if scale != 'log':
        raise ValueError('Expected linear or log frequency scale')
    density = options.get('points_per_decade', 200)
    if type(density) is not int or not 1 <= density <= 2000:
        raise ValueError('Use 1–2000 points per decade')
    intervals = density * math.log10(stop / start)
    if not 1-1e-10 <= intervals <= 20000:
        raise ValueError('Use a range spanning 1–20000 logarithmic intervals')
    if (start, stop, density) == (1, 1e6, 200):
        return 'dec 200 1 1Meg'
    return f'dec {density} {start:.17g} {stop:.17g}'


def transient_probes(c, probe, options):
    probes = options.get('probes', [probe])
    if (not isinstance(probes, list) or not 1 <= len(probes) <= 16
            or not all(isinstance(n, str) and n in c.nodes() for n in probes)
            or len(set(probes)) != len(probes)):
        raise ValueError('Choose 1–16 distinct transient voltage probes')
    if probe not in probes:
        raise ValueError('Primary probe must be among transient probes')
    if float(options.get('stop', .01))/float(options.get('maxstep', 2e-6)) * len(probes) > 500000:
        raise ValueError('Transient request exceeds 500000 requested voltage samples')
    return probes


def transient(options, nominal):
    waveform = options.get('waveform', 'step')
    amplitude = float(options.get('amplitude', nominal))
    offset = float(options.get('offset', 0))
    stop = float(options.get('stop', .01))
    step = float(options.get('maxstep', 2e-6))
    if not (math.isfinite(amplitude) and math.isfinite(offset+amplitude)):
        raise ValueError('Expected finite amplitude and DC offset')
    if not 1e-12 <= step <= stop <= 10 or stop / step > 100000:
        raise ValueError('Use 1 ps ≤ maxstep ≤ stop ≤ 10 s and stop/maxstep ≤ 100000')
    if waveform == 'sine':
        freq = float(options.get('frequency', 1000))
        if not 0 < freq <= 1/(16*step):
            raise ValueError('Use positive frequency and at least 16 steps per cycle')
        signal = f'SIN({offset:.17g} {amplitude:.17g} {freq:.17g})'
    elif waveform in ('square', 'triangle'):
        freq = float(options.get('frequency', 1000))
        if not 0 < freq <= 1/(16*step):
            raise ValueError('Use positive frequency and at least 16 steps per cycle')
        period = 1/freq
        if waveform == 'square':        # 50 % duty, 1 ns edges, between offset and offset + amplitude
            signal = f'PULSE({offset:.17g} {offset+amplitude:.17g} 0 1n 1n {period/2-1e-9:.17g} {period:.17g})'
        else:                           # symmetric ramp up then down
            signal = f'PULSE({offset:.17g} {offset+amplitude:.17g} 0 {period/2:.17g} {period/2:.17g} 0 {period:.17g})'
    elif waveform == 'step':
        if stop <= 1.001e-6:
            raise ValueError('Stop after the 1 µs delay and 1 ns rising edge')
        duration = '100m 200m' if stop <= .1 else '11 22'
        signal = f'PULSE({offset:.17g} {offset+amplitude:.17g} 1u 1n 1n {duration})'
    elif waveform in ('pulse', 'ramp'):
        # One event on a quiet baseline; a narrow pulse approximates an impulse of known area.
        delay = float(options.get('delay', stop/10))
        rise = float(options.get('rise', 1e-9 if waveform == 'pulse' else stop/10))
        width = float(options.get('width', stop/100)) if waveform == 'pulse' else 10*stop
        if not (1e-12 <= rise and 0 <= delay and 0 < width
                and delay + rise + (width if waveform == 'pulse' else 0) < stop):
            raise ValueError('The event must start and end before the stop time')
        signal = f'PULSE({offset:.17g} {offset+amplitude:.17g} {delay:.17g} {rise:.17g} {rise:.17g} {width:.17g} {100*stop:.17g})'
    elif waveform == 'points':
        points = options.get('points')
        if not isinstance(points, list) or not 2 <= len(points) <= 1000 or any(
                not isinstance(p, list) or len(p) != 2 for p in points):
            raise ValueError('Enter 2–1000 time and voltage pairs')
        pairs = [(float(t), float(v)) for t, v in points]
        if (pairs[0][0] < 0 or not all(math.isfinite(v) and abs(v) <= 1e6 for _, v in pairs)
                or any(b[0] <= a[0] for a, b in zip(pairs, pairs[1:]))):
            raise ValueError('Times must increase from zero and voltages must be finite')
        signal = 'PWL('+' '.join(f'{t:.17g} {v:.17g}' for t, v in pairs)+')'
    else:
        raise ValueError('Expected step, sine, square, triangle, pulse, ramp or points waveform')
    command = 'tran 2u 10m' if (step, stop) == (2e-6, .01) else (
        f'tran {step:.17g} {stop:.17g} 0 {step:.17g}')
    return signal, command


def deck(c: Circuit, mode: str, probe: str, options=None):
    c = Circuit.model_validate(c.model_dump())
    c.validate_network()
    options = options or {}
    if probe not in c.nodes():
        raise ValueError('Invalid probe')
    lines = ['TAPE Circuit Lab']
    wanted = (options or {}).get('source')
    sources = [p for p in c.parts if p.id[0] in 'VIG']
    if wanted:
        # Explicit choice of the stimulus; otherwise a microphone, then the first V or I in the list, drives the analysis.
        drive = next((p for p in sources if p.id == wanted), None)
        if drive is None:
            raise ValueError('Unknown drive source '+str(wanted))
    else:
        drive = default_drive(sources)
    if mode in ('current','noise','impedance') and drive.id[0] not in ('VG' if mode == 'noise' else 'V'):
        raise ValueError('Select a circuit with a voltage source first')
    for p in c.parts:
        if p.id[0] not in 'VI':
            lines.extend(component(p))
            if p.id[0] != 'G':
                continue
        value = f'{rest(p):.17g}'
        if p == drive and mode in ('tran','current'):
            value, tran_command = transient(options, drive.value)
        else:
            value = 'DC '+value+(' AC 1' if p == drive else '')
        name, plus, minus = stimulus(p)
        lines.append(f'{name} {plus} {minus} {value}')
    vector = f'v({probe})'
    if mode == 'op':
        command = 'op'
        vector = ' '.join(f'v({n})' for n in c.nodes())
    elif mode in ('ac','impedance','group_delay'):
        command = 'ac '+frequency_sweep(options)
        if mode == 'impedance':
            command += f'\nlet zin = -1/i({drive.id})'
            vector = 'zin'
    elif mode in ('tran','current'):
        command = tran_command
        if mode == 'current':
            vector = f'i({drive.id})'
        elif 'probes' in options:
            vector = ' '.join(f'v({n})' for n in transient_probes(c, probe, options))
    elif mode == 'noise':
        command = f'noise {vector} {stimulus(drive)[0]} {frequency_sweep(options)} 1\nsetplot noise1'
        # The last 1 asks for the share of each device at every frequency.
        from .noise import noisy
        vector = ' '.join(['onoise_spectrum', 'inoise_spectrum', *(v for vs in noisy(lines).values() for v in vs)])
    elif mode in ('dc','temperature'):
        thermal = mode == 'temperature'
        start, stop, delta, _ = sweep(options,*((-40,125,34) if thermal else (-2,2,401)))
        if thermal and not (-200 <= start < stop <= 500):
            raise ValueError('Temperature must be within -200..500 °C')
        variable = 'temp' if thermal else stimulus(drive)[0]
        command = f'dc {variable} {start:.17g} {stop:.17g} {delta:.17g}'
    else:
        raise ValueError('Invalid analysis')
    if 'temperature' in options:
        celsius = float(options['temperature'])
        if not -150 <= celsius <= 300:
            raise ValueError('Temperature must be within -200..500 °C')
        lines.append(f'.temp {celsius:.17g}')
    return '\n'.join(lines+['.control','set wr_singlescale','set numdgt=15',command,
                           'wrdata data '+vector,'quit','.endc','.end',''])


def check_cancel(cancel):
    if cancel is not None and cancel.is_set():
        raise ValueError('Simulation cancelled')


def simulator():
    """Path of ngspice: TAPE_NGSPICE when set, otherwise the first one on PATH."""
    chosen = os.environ.get('TAPE_NGSPICE')
    if chosen:
        path = pathlib.Path(chosen).expanduser()
        # A wrong setting is reported, never replaced by another version in silence.
        return str(path) if path.is_absolute() and path.is_file() and os.access(path, os.X_OK) else None
    return shutil.which('ngspice')


def time_limit(seconds):
    """TAPE_NGSPICE_SECONDS (1-3600) replaces the limit of every run."""
    chosen = os.environ.get('TAPE_NGSPICE_SECONDS', '')
    return int(chosen) if chosen.isdecimal() and 1 <= int(chosen) <= 3600 else seconds


def patience(source):
    """How many times the usual limit a deck gets: large circuits are slower, not stuck."""
    lines = source.split('\n.control', 1)[0].splitlines()[1:]
    elements = sum(1 for line in lines if line[:1].isalpha())
    return min(8, max(1, elements//40))


def run_deck(source, cancel=None, seconds=15, row_limit=250000, *, preferred_aid=None, solve=None):
    return _logged_solve(source, lambda: _run_deck(
        source, cancel, seconds, row_limit, preferred_aid, solve))


def _logged_solve(source, solve):
    """Run one generated deck and record how it ended, without its content."""
    begin, outcome, rows = time.monotonic(), 'failed', []
    try:
        rows, text = solve()
        outcome = 'ok'
        return rows, text
    except ValueError as error:
        starts = {'Simulation cancelled': 'cancelled', 'ngspice timeout': 'timeout',
                  'ngspice unavailable': 'unavailable', 'ngspice did not converge': 'no_convergence'}
        outcome = next((v for k, v in starts.items() if str(error).startswith(k)), outcome)
        raise
    finally:
        log('ngspice', outcome=outcome, ms=round(1000*(time.monotonic()-begin)), rows=len(rows),
            deck=hashlib.sha256(source.encode()).hexdigest()[:16])


# Solver aids tried, in this order, when ngspice cannot solve the DC operating point directly.
# The first only loosens the convergence test (0.5 %, 10 uV, 100 pA): large circuits with many
# behavioural chips often need nothing else. The others add 0.1 nS across the junctions and,
# last, 1 TOhm from every node to ground. The last one adds 1 pF of stray capacitance to every
# node, which lets comparators, timers and logic switch in a finite time.
SOLVER_AIDS = ('reltol=0.005 abstol=1e-10 vntol=1e-5', 'gmin=1e-10', 'rshunt=1e12',
               'gmin=1e-9 rshunt=1e11', 'cshunt=1e-12')


LOOSE = 'ngspice needed a looser convergence test (0.5 %) to solve this circuit'
STRAY = 'ngspice added 1 pF of stray capacitance to every node to follow the fast switching of this circuit'
APPROXIMATE = ('The DC operating point was not found directly: the run starts from an approximate one. '
               'Check the first part of the trace')


def cautions(log):
    """What the person must know about how a result was solved."""
    found = [LOOSE] if f'TAPE aid: {SOLVER_AIDS[0]}' in log else []
    found += [STRAY] if f'TAPE aid: {SOLVER_AIDS[-1]}' in log else []
    return found + ([APPROXIMATE] if 'transient op' in log.lower() else [])


def _run_deck(source, cancel, seconds, row_limit, preferred_aid=None, solve=None):
    """Run a deck, and never hand back a bias point that ngspice only approximated.

    When every DC method fails ngspice 47 starts a short "transient op" and reports
    wherever it stopped: capacitors still charging, a result that looks valid and is not.
    """
    solve = solve or _solve
    title, _, rest = source.partition('\n')

    def try_aid(aid):
        rows, said = solve(f'{title}\n.options {aid}\n{rest}', cancel, seconds, row_limit)
        return rows, f'{said}\nTAPE aid: {aid}\n'

    if preferred_aid in SOLVER_AIDS:
        try:
            helped = try_aid(preferred_aid)
        except ValueError as error:
            if not str(error).startswith(('ngspice did not converge', 'ngspice timeout',
                                          'ngspice could not run this circuit')):
                raise
        else:
            if 'transient op' not in helped[1].lower():
                return helped

    try:
        rows, log = solve(source, cancel, seconds, row_limit)
        failure = None
    except ValueError as error:
        if not str(error).startswith('ngspice did not converge'):
            raise
        failure = error
    if failure is None and 'transient op' not in log.lower():
        return rows, log
    # A transient starts from that point and then settles by itself; anything else would be wrong.
    timed = bool(re.search(r'^tran ', source, re.M))
    settling = (rows, log) if timed and failure is None else None
    for aid in SOLVER_AIDS:
        try:
            helped = try_aid(aid)
        except ValueError as error:
            if not str(error).startswith('ngspice did not converge'):
                raise
            continue
        if 'transient op' not in helped[1].lower():
            return helped
        if timed and settling is None:
            settling = helped
        # On a large circuit every further attempt costs most of a minute: a transient that
        # starts from a transient operating point settles by itself.
        if settling is not None and patience(source) >= 3:
            break
    if settling is not None:
        return settling
    if failure is not None:
        raise failure
    raise ValueError('ngspice did not converge on a DC operating point, so no result is shown. '
                     'Check ideal parts, feedback loops and floating nodes. An oscillator, for '
                     'example a 555 astable, has no rest point: use a transient analysis.')


# Words of the ngspice control language: a net with one of these names is only readable in quotes.
# `noise v(net)` is the exception and must stay bare: quoted, ngspice 47 reports zeros.
_OPERATORS = 'le|lt|gt|ge|eq|ne|and|or|not'
_VOLTAGE = re.compile(r'\bv\(([a-z0-9_]+)(?:,([a-z0-9_]+))?\)')


def readable(source):
    """The deck with those nets quoted where the control language reads them back."""
    def quoted(match):
        names = [n for n in match.groups() if n]
        if any(n in ('all', 'allv', 'alli') for n in names):
            raise ValueError('ngspice reserves the net names all, allv and alli. Rename the net')
        if not any(re.fullmatch(_OPERATORS, n) for n in names):
            return match[0]
        return 'v(' + ','.join(f'"{n}"' for n in names) + ')'

    head, mark, control = source.partition('\n.control\n')
    lines = [line if line.startswith('noise ') else _VOLTAGE.sub(quoted, line)
             for line in control.split('\n')]
    return head + mark + '\n'.join(lines)


def trouble(log):
    """The net ngspice stopped at, in one line instead of its whole output."""
    found = re.findall(r'(?:check node|trouble with node)\s+"?([a-z0-9_#.]+)', log, re.I)
    return f' Trouble at node {found[-1]}.' if found else ''


@contextmanager
def time_budget(seconds):
    """A cancel event that sets itself after `seconds`, for checks nobody should wait long for."""
    late = threading.Event()
    timer = threading.Timer(seconds, late.set)
    timer.daemon = True
    timer.start()
    try:
        yield late
    finally:
        timer.cancel()


@contextmanager
def _process(source, cancel, *, raw=None, **output):
    check_cancel(cancel)
    binary = simulator()
    if not binary:
        raise ValueError('ngspice unavailable')
    with tempfile.TemporaryDirectory() as d:
        path = pathlib.Path(d)
        (path/'run.cir').write_text(readable(source))
        command = [binary, '-n', '-b']
        if raw:
            os.mkfifo(path/raw)
            command.extend(('-r', raw))
        # With an open input ngspice would stop at its quit question and never end.
        with subprocess.Popen([*command, 'run.cir'], cwd=d, stdin=subprocess.DEVNULL, **output) as run:
            try:
                yield run, path
            finally:
                if run.poll() is None:
                    run.kill()
                    run.wait()


def _solve(source, cancel, seconds, row_limit):
    seconds = time_limit(seconds*patience(source))
    with _process(source, cancel, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                  text=True, errors='replace') as (run, path):
        for _ in range(10*seconds):
            check_cancel(cancel)
            try:
                log = run.communicate(timeout=.1)[0]
                break
            except subprocess.TimeoutExpired:
                pass
        else:
            raise ValueError(f'ngspice timeout ({seconds} s)')
        return _read_output(path/'data', log, run.returncode, row_limit)


def _check_output(has_data, log, returncode):
    # ngspice warns of a singular matrix while it is still searching for the bias point, then
    # finds it: a warning alone is not a failure when the run ends well.
    said = '\n'.join(line for line in log.lower().split('\n') if not line.startswith('warning:'))
    if returncode or not has_data or any(
        x in said for x in ('error:', 'singular matrix','aborted','timestep too small',
                                   'unknown parameter','unrecognized parameter','no convergence')):
        if any(x in log.lower() for x in ('timestep too small', 'no convergence', 'singular matrix')):
            raise ValueError('ngspice did not converge. Try a smaller maximum step, check ideal parts '
                             'and floating nodes.'+trouble(log))
        # One sentence, not the whole log: what ngspice said first and where.
        reason = next((line.strip() for line in said.split('\n') if 'error' in line or 'unknown' in line),
                      'no reason given')
        raise ValueError(f'ngspice could not run this circuit: {reason[:200].rstrip(".")}.'+trouble(log))


def _read_output(data, log, returncode, row_limit):
    _check_output(data.exists(), log, returncode)
    rows = []
    with data.open() as stream:
        for line in stream:
            if len(rows) >= row_limit:
                raise ValueError(f'Adaptive output exceeds {row_limit} rows. Shorten the transient.')
            rows.append(list(map(float,line.split())))
    if not rows or any(not all(map(math.isfinite, r)) for r in rows):
        raise ValueError('Invalid ngspice output')
    return rows, log


@contextmanager
def _checkpoint_process(source, windows, step, cancel, seconds, row_limit):
    # The binary raw stream provides unrounded adaptive samples without
    # inserting breakpoints that would perturb the integration on resume.
    readable(source)  # Validate reserved probe names as for a control deck.
    head = source.partition('\n.control')[0]
    vector = source.split('\nwrdata data ', 1)[1].splitlines()[0]
    data_deck = (f'{head}\n.save {vector}\n'
                 f'.tran {step:.17g} {windows[-1][1]:.17g} {windows[0][0]:.17g} {step:.17g}\n.end\n')
    seconds = time_limit(seconds*patience(source))
    sample = struct.Struct('=dd')

    # A FIFO supplies backpressure and bounds read-ahead. There is no raw
    # file to accumulate, and Python retains only the current window.
    with tempfile.TemporaryFile() as output:
        with _process(data_deck, cancel, raw='trace', stdout=output,
                      stderr=subprocess.STDOUT) as (run, path):
            fd = os.open(path/'trace', os.O_RDONLY | os.O_NONBLOCK)
            rows = []
            pending = b''
            header = True

            def read(index):
                nonlocal pending, header
                start, stop = windows[index]
                del rows[:bisect_left(rows, (start,))]
                deadline = time.monotonic()+seconds
                while not rows or rows[-1][0] < stop*(1-1e-12):
                    check_cancel(cancel)
                    remaining = deadline-time.monotonic()
                    if remaining <= 0:
                        raise ValueError(f'ngspice timeout ({seconds} s)')
                    ready, _, _ = select.select([fd], [], [], min(.05, remaining))
                    if not ready and run.poll() is None:
                        continue
                    try:
                        block = os.read(fd, 65536)
                    except BlockingIOError:
                        block = b''
                    if not block:
                        if run.poll() is not None:
                            break
                        time.sleep(.01)
                        continue
                    pending += block
                    if header:
                        meta, marker, data = pending.partition(b'\nBinary:\n')
                        if not marker:
                            if len(pending) > 8192:
                                raise ValueError('Invalid ngspice output')
                            continue
                        if b'Flags: real\n' not in meta or b'No. Variables: 2\n' not in meta:
                            raise ValueError('Invalid ngspice output')
                        header, pending = False, data
                    end = len(pending)//sample.size*sample.size
                    values = list(sample.iter_unpack(pending[:end]))
                    pending = pending[end:]
                    rows.extend(values[bisect_left(values, (start,)):])
                    if bisect_left(rows, (stop,)) >= row_limit:
                        raise ValueError(f'Adaptive output exceeds {row_limit} rows. Shorten the transient.')
                # pread keeps Python from moving ngspice's write offset.
                log_fd = output.fileno()
                said = os.pread(log_fd, os.fstat(log_fd).st_size, 0)
                log = said.decode(errors='replace').replace('\r', '\n')
                result = rows[:bisect_left(rows, (stop,))+1]
                _check_output(bool(result), log, run.poll())
                if any(not all(map(math.isfinite, row)) for row in result):
                    raise ValueError('Invalid ngspice output')
                return result, log

            try:
                yield read
            finally:
                os.close(fd)


def run_checkpoints(source, windows, step, cancel, seconds=120, row_limit=250000, *,
                    preferred_aid=None, runner=run_deck):
    """Yield checkpoint traces, preserving the solver ladder and its diagnostics."""
    head, _, tail = source.partition('\ntran ')
    _, _, tail = tail.partition('\n')

    def checkpoint_deck(index):
        start, stop = windows[index]
        command = f'tran {step:.17g} {stop:.17g} {start:.17g} {step:.17g}'
        return f'{head}\n{command}\n{tail}'

    def standalone(index, aid=None):
        return runner(checkpoint_deck(index), cancel, seconds, row_limit, preferred_aid=aid)

    if not hasattr(os, 'mkfifo'):
        for index in range(len(windows)):
            yield standalone(index, preferred_aid)
        return

    with ExitStack() as active:
        attempts = []

        def start(candidate, cancel, seconds, row_limit):
            stack = ExitStack()
            with stack:
                read = stack.enter_context(
                    _checkpoint_process(candidate, windows, step, cancel, seconds, row_limit))
                rows, said = read(0)
                attempts.append((rows, read, active.enter_context(stack.pop_all())))
                return rows, said

        rows, said = runner(checkpoint_deck(0), cancel, seconds, row_limit,
                            preferred_aid=preferred_aid, solve=start)
        for candidate, resume, stack in attempts:
            if candidate is rows:
                read = resume
            else:
                stack.close()
        if not windows[0][1] - step/2 <= rows[-1][0] <= windows[0][1] + step*1.01:
            active.close()
            for index in range(len(windows)):
                yield standalone(index)
            return
        yield rows, said
        for index in range(1, len(windows)):
            if 'transient op' in said.lower():
                # The ladder only accepted this approximation for the trace
                # it just checked. Recheck that decision at longer stops.
                break
            try:
                result = _logged_solve(checkpoint_deck(index), lambda: read(index))
            except ValueError as error:
                if not str(error).startswith(('ngspice did not converge',
                                              'ngspice could not run this circuit')):
                    raise
                # A transient can fail after a successful bias solve. Retry
                # this checkpoint with the standalone deck and full ladder.
                break
            stop = windows[index][1]
            if not stop - step/2 <= result[0][-1][0] <= stop + step*1.01:
                break
            yield result
        else:
            return

    for index in range(index, len(windows)):
        yield standalone(index)
