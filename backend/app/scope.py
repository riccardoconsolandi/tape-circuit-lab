"""A steady picture of input and output for the live oscilloscope.

ngspice runs the circuit until a longer wait no longer changes the spectrum and
one period is kept: the oscilloscope repeats it. Comparing only neighbouring
periods is not enough: a slow tail moves little from one to the next, and what
is left of it looks like distortion. Noise and hum come apart, in `floor`, because
they do not follow the generator. They are added on the screen as independent
disturbances; the noise is one random record with the density ngspice computes.
"""
import math

import numpy as np

from .audio_parts import stimulus
from .engine import deck, run_deck
from .noise import AUDIO, check_mains, disturbances, drive_of, powered, tone, within

WAVES = ('sine', 'square', 'triangle', 'note', 'two_tones')
# Relative strength of the first harmonics of the note, falling like those of a plucked string.
NOTE = (1, .5, .33, .2, .12, .08)
POINTS = 512         # samples kept for one period
PATIENCE = (6, 30, 120, 480)
SETTLED = 5e-4      # change that ends the wait, relative to the strongest line
UNSETTLED = 5e-3    # change worth a warning after the longest wait
RATE = 96000


def generator(options, amplitude, frequency):
    """Sources in series, the period in cycles of the first tone, and the second tone if any."""
    wave = options.get('wave', 'sine')
    if wave not in WAVES:
        raise ValueError('Choose sine, square, triangle, note or two tones')
    period = 1/frequency
    if wave == 'square':
        edge = period/500
        return [f'PULSE({-amplitude:.17g} {amplitude:.17g} 0 {edge:.17g} {edge:.17g} {period/2-edge:.17g} {period:.17g})'], 1, None
    if wave == 'triangle':
        return [f'PULSE({-amplitude:.17g} {amplitude:.17g} 0 {period/2:.17g} {period/2:.17g} 1e-15 {period:.17g})'], 1, None
    if wave == 'note':
        t = np.arange(4096)/4096
        peak = np.abs(sum(a*np.sin(2*np.pi*(n+1)*t) for n, a in enumerate(NOTE))).max()
        return [f'SIN(0 {amplitude*a/peak:.17g} {frequency*(n+1):.17g})' for n, a in enumerate(NOTE)], 1, None
    if wave == 'two_tones':
        # Tones an eighth of the first apart repeat together after eight cycles.
        second = max(1, min(64, round(8*float(options.get('frequency2', frequency*1.25))/frequency)))
        if second == 8:
            second = 9
        f2 = frequency*second/8
        return [f'SIN(0 {amplitude/2:.17g} {f:.17g})' for f in (frequency, f2)], 8, f2
    return [f'SIN(0 {amplitude:.17g} {frequency:.17g})'], 1, None


def steady(circuit, probe, options, cancel=None):
    """One settled period of input and output, with the lines of both."""
    drive = drive_of(circuit, options)
    amplitude, frequency = tone(drive, options)
    if not amplitude:
        raise ValueError('Set the signal amplitude')
    if not 10 <= frequency <= 20000:
        raise ValueError('Use 10 Hz to 20 kHz')
    if options.get('hum') is not None:
        check_mains(drive, options['hum'])
        circuit = powered(circuit, options['hum'])
    waves, cycles, second = generator(options, amplitude, frequency)
    period = cycles/frequency
    lines = deck(circuit, 'tran', probe, {'source': drive.id, 'amplitude': amplitude}).splitlines()
    name, plus, minus = stimulus(drive)
    index = next(i for i, line in enumerate(lines) if line.startswith(name+' '))
    nodes = [plus]+[f'_gen_{i}' for i in range(1, len(waves))]+[minus]
    lines[index:index+1] = [f'{name if i == 0 else f"Vgen{i}"} {nodes[i]} {nodes[i+1]} {w}' for i, w in enumerate(waves)]
    at = lines.index('tran 2u 10m')
    lines[next(i for i, line in enumerate(lines) if line.startswith('wrdata data '))] = \
        f'wrdata data v({plus}{"" if minus == "0" else ","+minus}) v({probe})'
    step = 1/(256*frequency) if cycles == 1 else period/2048
    last = None
    for wait in PATIENCE:
        start = math.ceil(wait/cycles)*period
        stop = start+2*period
        lines[at] = f'tran {step:.17g} {stop:.17g} {start:.17g} {step:.17g}'
        rows, _ = run_deck('\n'.join(lines)+'\n', cancel)
        t, given, out = np.asarray(rows).T
        grid = start+np.arange(2*POINTS)*period/POINTS
        x, y = np.interp(grid, t, given), np.interp(grid, t, out)
        before, after = np.fft.rfft(y[:POINTS]), np.fft.rfft(y[POINTS:])
        scale = max(np.abs(after[1:]).max(), 1e-6*POINTS)
        # A tail as slow as the wait itself can still move by the last step times the wait.
        left = np.abs(after-before).max()*wait/cycles/scale
        if last is not None:
            left = min(left, np.abs(after-last).max()/scale)
        if left <= SETTLED:
            break
        last = after
    x, y = x[POINTS:], y[POINTS:]
    strength = [np.abs(np.fft.rfft(v))*math.sqrt(2)/POINTS for v in (x, y)]
    top = max(s[1:].max() for s in strength)
    tones = [[k/period, float(strength[0][k]), float(strength[1][k])] for k in range(1, POINTS//4)
             if k/period <= 1e5 and max(s[k] for s in strength) > 1e-4*top]
    result = dict(mode='scope', probe=probe, source=drive.id, unit='Pa' if drive.id[0] == 'G' else 'V',
                  wave=options.get('wave', 'sine'), amplitude=amplitude, frequency=frequency, period_s=period,
                  settled=bool(left <= UNSETTLED), input=x.tolist(), output=y.tolist(), lines=tones, rows=[])
    if second:
        result['frequency2'] = second
    return result


def floor(circuit, probe, options, cancel=None):
    """What lies below the signal: a repeating record of noise and one mains period of hum."""
    sweep = {'start': 1, 'stop': RATE/2, 'points_per_decade': 50}
    check_mains(drive_of(circuit, options), options.get('hum'))
    noise, hum = disturbances(circuit, probe, {**sweep, **{k: options[k] for k in ('hum', 'source') if k in options}}, cancel)
    count = 16384
    f = np.fft.rfftfreq(count, 1/RATE)
    density = np.interp(f, *np.asarray(noise['rows']).T[:2])
    density[f < 1] = 0
    phases = np.random.default_rng(1).uniform(0, 2*np.pi, len(f))
    # Each line holds the power of its band: density squared times the spacing.
    record = np.fft.irfft(density*np.sqrt(RATE/count/2)*np.exp(1j*phases)*count, count)
    band = within(noise['rows'], *AUDIO)
    result = dict(mode='scope_floor', probe=probe, rate=RATE, noise=record.tolist(), rows=noise['rows'],
                  noise_V=float(math.sqrt(np.trapezoid(band[:, 1]**2, band[:, 0]))),
                  silent=[p.id for p in circuit.parts if p.id[0] in 'UATH'], hum=[], hum_lines=[], warnings=[])
    if hum:
        mains, phasors, _, result['warnings'] = hum
        t = np.arange(400)/400
        result.update(mains_hz=mains, hum_lines=[[g, abs(v)] for g, v in phasors],
                      hum=sum((math.sqrt(2)*(v*np.exp(2j*np.pi*g/mains*t)).real for g, v in phasors),
                              np.zeros(400)).tolist(),
                      hum_V=math.sqrt(sum(abs(v)**2 for _, v in phasors)))
    return result


def analyze(circuit, mode, probe, options, cancel=None):
    return (floor if mode == 'scope_floor' else steady)(circuit, probe, options or {}, cancel)
