"""Signal, distortion, device noise and hum on one frequency axis.

ngspice computes the noise of resistors and junctions at the operating point and
the harmonics from a transient. `hum.py` computes the mains lines. They are added
as independent disturbances: hum does not modulate the signal here.
"""
from concurrent.futures import ThreadPoolExecutor
import math
import re

import numpy as np

from .ics import opamp_parameters
from .audio_parts import default_drive
from .measurements import integrated_noise
from .spice import check_cancel, simulate

AUDIO = (20., 20000.)
# Families whose models are controlled sources: they add nothing to the noise.
SILENT = 'UATH'


def silent(parts):
    """The parts whose model adds no noise. The TL072 and the THAT 2180 carry their own."""
    return [p.id for p in parts
            if p.id[0] in SILENT and p.model.lower() != 'tl072' and not opamp_parameters(p.model) or p.model.lower() == 'lm3914' or p.model.lower().startswith('tubediode(')
            or p.id[0] == 'W' and p.model.lower() != 'that2180']


def level(signal, disturbance):
    return 20*math.log10(signal/disturbance) if signal > 0 and disturbance > 0 else None


def within(rows, low, high):
    """The rows from `low` to `high`, with both ends interpolated."""
    f, y = np.asarray(rows, dtype=float).T[:2]
    low, high = max(low, f[0]), min(high, f[-1])
    if not low < high:
        return None
    inside = (f > low) & (f < high)
    grid = np.concatenate([[low], f[inside], [high]])
    return np.vstack([grid, np.interp(grid, f, y)]).T


def drive_of(circuit, options):
    wanted = options.get('source')
    drive = default_drive(circuit.parts) if wanted is None else next(
        (p for p in circuit.parts if p.id == wanted), None)
    if drive is None or drive.id[0] not in 'VG':
        raise ValueError('Select a voltage drive source')
    return drive


PEAK = 'Bias taken with each mains winding at its peak: the average supply is slightly lower'


RECORD_RATE = 96000


def record(rows, seconds):
    """One random signal with the noise density ngspice computed, from 1 Hz to half the sample rate.

    It repeats after `seconds` or more. The seed is fixed, so a result can be repeated."""
    count = 1 << max(14, math.ceil(math.log2(max(1, seconds*RECORD_RATE))))
    f = np.fft.rfftfreq(count, 1/RECORD_RATE)
    density = np.interp(f, *np.asarray(rows).T[:2])
    density[f < 1] = 0
    phases = np.random.default_rng(1).uniform(0, 2*np.pi, len(f))
    # Each line holds the power of its band: density squared times the spacing.
    return np.fft.irfft(density*np.sqrt(RECORD_RATE/count/2)*np.exp(1j*phases)*count, count)


def powered(circuit, settings):
    """The circuit with its mains windings held at their peak, where the supply capacitors charge.

    Small signals need a rest point, and at rest an alternating winding gives nothing. Voltage
    doublers, which need both half waves, stay below their real voltage."""
    from .grid import Wave
    from .hum import assembly
    setup = assembly({k: settings[k] for k in ('mains', 'grid', 'without') if settings.get(k) is not None})
    windings = setup.mains
    level = Wave(setup.frequency, setup.grid, setup.without).level
    circuit = circuit.model_copy(deep=True)
    for p in circuit.parts:
        if p.id in windings:
            w = windings[p.id]
            p.value = level*w.rms*math.sqrt(2)*math.cos(math.radians(w.phase))
    return circuit


def check_mains(drive, settings):
    """Refuse hum settings that are not an object or that use the signal source as mains."""
    if settings is None:
        return
    if not isinstance(settings, dict):
        raise ValueError('Expected the hum settings')
    if drive.id in (settings.get('mains') or {}):
        raise ValueError('The signal needs a source that is not the mains')


def tone(drive, options):
    """Peak and frequency of the signal. Its size is that of the source, as in a transient."""
    amplitude = float(options.get('amplitude', abs(drive.value)))
    frequency = float(options.get('frequency', 1000))
    if not (math.isfinite(amplitude) and 0 <= amplitude <= 1000):
        raise ValueError('Use a signal amplitude from 0 to 1000')
    if not 1 <= frequency <= 1e6:
        raise ValueError('Use a signal frequency from 1 Hz to 1 MHz')
    return amplitude, frequency


def mains(circuit, probe, settings, cancel):
    """RMS lines of the mains at the probe, with everything the hum window describes."""
    from .hum import Network, measure
    network = Network(circuit, {k: v for k, v in settings.items() if k not in ('signal', 'trace')}, probe)
    found = measure(network, cancel)
    f, floor = network.setup.frequency, 3*max(found['noise'], 1e-9)
    warnings = network.unknown()+([PEAK] if network.setup.mains else [])
    if not found['steady']:
        warnings.append('The hum had not settled: slow supply filters need a longer simulation')
    kept = [(f*(n+1), complex(x)) for n, x in enumerate(found['hum']) if abs(x) > floor]
    return f, kept, floor, warnings


def disturbances(circuit, probe, options, cancel):
    sweep = {k: v for k, v in options.items()
             if k in ('start', 'stop', 'scale', 'points', 'points_per_decade', 'source')}
    with ThreadPoolExecutor(2) as pool:
        hum, fed = None, circuit
        if options.get('hum') is not None:
            fed = powered(circuit, options['hum'])
            hum = pool.submit(mains, circuit, probe, options['hum'], cancel)
        noise = simulate(fed, 'noise', probe, sweep, cancel)
        return noise, hum.result() if hum else None


def report(circuit, noise, hum, amplitude, frequency, drive, fundamental=None, harmonics=()):
    """Figures over the audio band and the lines to draw above the noise."""
    band = within(noise['rows'], *AUDIO)
    result = dict(source=drive.id, amplitude=amplitude, frequency=frequency,
                  unit='Pa' if drive.id[0] == 'G' else 'V', lines=[],
                  silent=silent(circuit.parts))
    gains = np.asarray(noise['transfer'])
    signal = None
    if fundamental is not None:
        signal = fundamental
    elif amplitude and gains[0, 0] <= frequency <= gains[-1, 0]:
        signal = amplitude/math.sqrt(2)*float(np.interp(frequency, *gains.T))
    if signal:
        result['signal_V'] = signal
        result['lines'].append([frequency, signal, 'signal'])
    result['lines'] += [[f, v, 'harmonic'] for f, v in harmonics]
    hums = []
    if hum:
        result.update(mains_hz=hum[0], hum_floor_V=hum[2])
        hums = [(f, abs(v)) for f, v in hum[1] if AUDIO[0] <= f <= AUDIO[1]]
        result['hum_V'] = math.sqrt(sum(v*v for _, v in hums))
        result['lines'] += [[f, abs(v), 'hum'] for f, v in hum[1]]
    if band is None:
        return result
    total = integrated_noise(band)
    result.update(noise_V=total['rms_V'], from_hz=total['from_hz'], to_hz=total['to_hz'],
                  input_noise_V=integrated_noise(within(noise['input_noise'], *AUDIO))['rms_V'])
    shares = []
    for part, rows in noise['contributions'].items():
        rms = integrated_noise(within(rows, *AUDIO))['rms_V']
        shares.append(dict(part=part, rms_V=rms, percent=100*(rms/total['rms_V'])**2 if total['rms_V'] else 0.))
    result['parts'] = sorted(shares, key=lambda s: -s['rms_V'])
    if signal:
        result['snr_db'] = level(signal, total['rms_V'])
        if hum:
            result['snr_hum_db'] = level(signal, math.hypot(total['rms_V'], result['hum_V']))
    return result


def analyze(circuit, mode, probe, options, cancel=None):
    """`noise`, `spectrum` with the harmonics as well, or `ac` with the disturbances beside the response."""
    options = options or {}
    drive = drive_of(circuit, options)
    amplitude, frequency = tone(drive, options)
    check_mains(drive, options.get('hum'))
    if mode == 'ac':
        if not amplitude:
            raise ValueError('Set the signal amplitude: the disturbances are compared with it')
        fed = circuit if options.get('hum') is None else powered(circuit, options['hum'])
        result = simulate(fed, 'ac', probe, {k: v for k, v in options.items() if k != 'hum'}, cancel)
        noise, hum = disturbances(circuit, probe, options, cancel)
        found = report(circuit, noise, hum, amplitude, frequency, drive)
        # The response is output over input: so is a disturbance, with the signal as input.
        scale = math.sqrt(2)/amplitude
        result['disturbance'] = dict(
            rows=[[f, v*scale] for f, v in noise['rows']], amplitude=amplitude,
            lines=[[f, v*scale, kind] for f, v, kind in found['lines'] if kind == 'hum'])
        return dict(result, noise_report=found, warnings=hum[3] if hum else [])
    if mode == 'noise':
        noise, hum = disturbances(circuit, probe, options, cancel)
        found = report(circuit, noise, hum, amplitude, frequency, drive)
        return dict(slim(noise), noise_report=found, warnings=hum[3] if hum else [])
    if not amplitude:
        raise ValueError('Set the signal amplitude')
    from .lab import analyze as experiment
    options = {'start': 10, 'stop': 1e5, 'points_per_decade': 100, **options}
    # The signal swings around its offset, so the noise belongs to that rest point.
    quiet = circuit.model_copy(deep=True)
    offset = float(options.get('offset', 0))
    next(p for p in quiet.parts if p.id == drive.id).value = offset if drive.id[0] == 'V' else drive.value
    with ThreadPoolExecutor(1) as pool:
        both = pool.submit(disturbances, quiet, probe, options, cancel)
        fed = circuit if options.get('hum') is None else powered(circuit, options['hum'])
        wave = experiment(fed, 'fft', probe, dict(
            source=drive.id, amplitude=amplitude, frequency=frequency, offset=offset,
            warmup_cycles=options.get('warmup_cycles', 24), harmonics=10), cancel)
        noise, hum = both.result()
    check_cancel(cancel)
    tones = [h/math.sqrt(2) for h in wave['harmonics']]
    # Between the harmonics a settled periodic wave has nothing: what is there is error.
    beside = [r[1] for i, r in enumerate(wave['rows']) if i < 176 and 4 <= i % 16 <= 12]
    floor = max(3*max(beside)/math.sqrt(2), 1e-5*tones[0])
    stop = noise['rows'][-1][0]
    harmonics = [(frequency*(n+2), v) for n, v in enumerate(tones[1:]) if v > floor and frequency*(n+2) <= stop]
    found = report(circuit, noise, hum, amplitude, frequency, drive, tones[0], harmonics)
    found.update(harmonic_floor_V=floor, distortion_V=math.sqrt(sum(v*v for _, v in harmonics)),
                 harmonics=len(harmonics))
    if found['distortion_V']:
        found['thd_percent'] = 100*found['distortion_V']/tones[0]
    if 'noise_V' in found:
        found['sinad_db'] = level(tones[0], math.hypot(found['noise_V'], found.get('hum_V', 0), found['distortion_V']))
    warnings = hum[3] if hum else []
    if wave['cycle_drift'] > .001:
        warnings = [*warnings, 'The signal had not settled: harmonics are approximate']
    return dict(slim(noise), mode='spectrum', noise_report=found, warnings=warnings, cycle_drift=wave['cycle_drift'])


def slim(noise):
    """The figures replace the curves of the single devices, which can be large."""
    return {k: v for k, v in noise.items() if k not in ('contributions', 'transfer')}


def noisy(lines):
    """Vectors ngspice writes for the noise of each part, from the lines of a deck."""
    found, inside = {}, False
    for line in lines:
        word = line.split(maxsplit=1)[0] if line.strip() else ''
        if word.lower() in ('.subckt', '.ends'):
            inside = word.lower() == '.subckt'
        elif not inside and 'noisy=0' not in line and word[:1] in 'RDQJM' and word and (owner := re.search(r'[A-Z][1-9][0-9]*', word)):
            found.setdefault(owner[0], []).append('onoise_'+word.lower())
    return found
