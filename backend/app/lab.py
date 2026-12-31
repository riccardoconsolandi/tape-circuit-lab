"""Signal experiments on the authoritative, validated ngspice deck."""
import base64
import hashlib
import io
import math

import numpy as np
from .audio_parts import default_drive, stimulus
from .spice import deck, run_deck, simulate, check_cancel


def symbolic(c, probe, cancel):
    """Solve the grounded single-input passive network, then check against AC."""
    import sympy as sp

    nodes = c.nodes()
    sources = [p for p in c.parts if p.id.startswith('V')]
    if (len(sources) != 1 or sources[0].b != '0' or len(nodes) > 5 or
            len(c.parts) > 8 or any(p.id[0] not in 'RLCV' for p in c.parts)):
        raise ValueError('Use one grounded voltage input and RLC only, ≤5 nodes and ≤8 parts')
    reference = simulate(c, 'ac', probe, cancel=cancel)
    s = sp.Symbol('s')
    v = {n: sp.Dummy(n) for n in nodes}
    v.update({'0': 0, sources[0].a: 1})
    equations = {n: 0 for n in nodes if n != sources[0].a}
    values = {}
    for p in c.parts:
        if p.id.startswith('V'):
            continue
        x = sp.Symbol(p.id)
        values[x] = sp.Rational(str(p.value))
        current = (v[p.a]-v[p.b])*{'R': 1/x, 'L': 1/(s*x), 'C': s*x}[p.id[0]]
        for node, sign in ((p.a, 1), (p.b, -1)):
            if node in equations:
                equations[node] += sign*current
    transfer = sp.Integer(1)
    solution = None
    if probe in equations:
        unknowns = [v[n] for n in equations]
        a, b = sp.linear_eq_to_matrix(list(equations.values()), unknowns)
        solution = a.inv(method='DM').multiply(b)
        transfer = sp.cancel(solution[unknowns.index(v[probe])])
    numeric = sp.cancel(transfer.subs(values))
    errors = []
    for frequency, gain, phase in reference['rows'][::100]:
        expected = complex(numeric.subs(s, 2j*math.pi*frequency))
        errors.append(abs(expected-gain*np.exp(1j*np.deg2rad(phase))))
    check_cancel(cancel)
    if any(not math.isfinite(e) or e > 1e-5 for e in errors):
        raise ValueError('Symbolic solution disagrees with AC')
    # Current leaving the source gives the input impedance seen by it.
    solved = {} if solution is None else dict(zip([v[n] for n in equations], solution, strict=True))
    drawn = 0
    for p in c.parts:
        if p.id.startswith('V') or sources[0].a not in (p.a, p.b):
            continue
        x = sp.Symbol(p.id)
        flow = (v[p.a]-v[p.b])*{'R': 1/x, 'L': 1/(s*x), 'C': s*x}[p.id[0]]
        drawn += (1 if p.a == sources[0].a else -1)*flow
    if solution is None and drawn != 0:
        unknowns = [v[n] for n in equations]
        if unknowns:
            a, b = sp.linear_eq_to_matrix(list(equations.values()), unknowns)
            solved = dict(zip(unknowns, a.inv(method='DM').multiply(b), strict=True))
    drawn = sp.cancel(sp.sympify(drawn).subs(solved))
    impedance = None if drawn == 0 else sp.cancel(1/drawn)
    names = {v[n]: sp.Symbol('V('+n+')') for n in nodes if n != sources[0].a}
    vin = sp.Symbol('Vin')

    def roots(poly):
        return [dict(real=float(z.real), imag=float(z.imag), hz=float(abs(z))/(2*math.pi),
                     q=None if abs(z.imag) <= 1e-9*abs(z) or z.real == 0 else float(abs(z)/(-2*z.real)))
                for z in np.roots([float(k) for k in poly.all_coeffs()])]
    top, bottom = (sp.Poly(part, s) for part in sp.fraction(numeric))
    nodal = []
    for node, equation in equations.items():
        text = 0
        for p in c.parts:
            if p.id.startswith('V') or node not in (p.a, p.b):
                continue
            ends = [vin if n == sources[0].a else 0 if n == '0' else names[v[n]] for n in (p.a, p.b)]
            flow = (ends[0]-ends[1])*{'R': 1/sp.Symbol(p.id), 'L': 1/(s*sp.Symbol(p.id)), 'C': s*sp.Symbol(p.id)}[p.id[0]]
            text += flow if node == p.a else -flow
        nodal.append(f'{node}: {sp.sympify(text)} = 0')

    def derivatives(poly, name):
        # s^n becomes the n-th time derivative; the state before the signal is zero.
        terms = []
        for (n,), k in poly.terms():
            symbol = f'{name}(t)' if n == 0 else f'd{name}/dt' if n == 1 else f'd^{n}{name}/dt^{n}'
            terms.append(symbol if k == 1 else f'({k})*{symbol}')
        return ' + '.join(terms) or '0'
    over, under = (sp.Poly(part, s) for part in sp.fraction(transfer))
    return dict(reference, mode='symbolic', differential_equation=derivatives(under, 'vout')+' = '+derivatives(over, 'vin'), expression=str(transfer), numeric=str(numeric),
                poles=roots(bottom), zeros=roots(top), nodal_equations=nodal,
                input_impedance=None if impedance is None else str(impedance),
                max_complex_error=float(max(errors)))


WINDOWS = {
    # Periodic cosine-sum windows; amplitudes are divided by the coherent gain.
    'hann': (.5, .5), 'blackman': (.42, .5, .08), 'rectangular': (1.,),
    'flattop': (.21557895, .41663158, .277263158, .083578947, .006947368),
}


def cosine_window(name, n):
    if name not in WINDOWS:
        raise ValueError('Choose hann, blackman, flattop or rectangular window')
    angle = 2*np.pi*np.arange(n)/n
    return sum((-1)**k*a*np.cos(k*angle) for k, a in enumerate(WINDOWS[name]))*np.ones(n)


def spectrum(samples, cycles=16, window_name='hann', harmonics=10):
    """Coherent single-tone measurement, periodic window, one-sided V peak."""
    n = len(samples)
    if type(harmonics) is not int or not 2 <= harmonics <= 100:
        raise ValueError('Use 2–100 harmonics')
    if n <= 2*harmonics*cycles:
        raise ValueError('Insufficient samples for the requested harmonics')
    centered = samples - np.mean(samples)
    window = np.hanning(n+1)[:-1] if window_name == 'hann' else cosine_window(window_name, n)
    amplitudes = np.abs(np.fft.rfft(centered*window))*2/window.sum()
    amplitudes[0] /= 2
    if n % 2 == 0:
        amplitudes[-1] /= 2
    harmonic = amplitudes[cycles*np.arange(1, harmonics+1)]
    if harmonic[0] < 1e-12:
        raise ValueError('Fundamental below 1 pV')
    # AUDIO.DIST.THD, Benchmark Standard 1.0.0, adapted from
    # 01_Benchmark-Plugin/03_Distortion/DistortionBenchmark.cpp (178–216).
    thd = 100*math.sqrt(sum(float(a)**2 for a in harmonic[1:]))/harmonic[0]
    phase = np.arange(n)*2*np.pi*cycles/n
    basis = np.stack([np.sin(phase), np.cos(phase)])
    fit = centered @ basis.T * (2/n) @ basis
    thdn = 100*np.linalg.norm(centered-fit)/np.linalg.norm(fit)
    return amplitudes, harmonic.tolist(), float(thd), float(thdn)


def intermodulation(samples, f1, f2, spacing):
    """Two-tone intermodulation on a coherent record (bin width spacing/16, periodic Hann).

    IMD % is the RSS of the second and third order products (f2-f1, f1+f2, 2f1-f2, 2f2-f1,
    2f1+f2, 2f2+f1) over the RSS of the two tones, the CCIF style ratio.
    """
    n = len(samples)
    window = np.hanning(n+1)[:-1]
    amps = np.abs(np.fft.rfft((samples-np.mean(samples))*window))*2/window.sum()

    def at(freq):
        return float(amps[round(16*freq/spacing)])
    tones = {f1: at(f1), f2: at(f2)}
    products = {'f2-f1': f2-f1, 'f1+f2': f1+f2, '2f1-f2': 2*f1-f2,
                '2f2-f1': 2*f2-f1, '2f1+f2': 2*f1+f2, '2f2+f1': 2*f2+f1}
    found = {name: dict(frequency=freq, amplitude=at(freq)) for name, freq in products.items() if freq > 0}
    ref = math.hypot(*tones.values())
    if ref < 1e-12:
        raise ValueError('Tones below 1 pV')
    imd = 100*math.sqrt(sum(v['amplitude']**2 for v in found.values()))/ref
    return dict(tones=[dict(frequency=k, amplitude=v) for k, v in tones.items()], products=found,
                imd_percent=imd, resolution_hz=spacing/16, sample_rate_hz=n*spacing/16,
                # A wide pair is listed up to just past its highest product.
                rows=[[i*spacing/16, float(a)] for i, a in enumerate(amps if n == 8192 else
                      amps[:round(16*(2*f2+f1+spacing)/spacing)])], window='periodic Hann')


def encode(samples, rate):
    import soundfile as sf
    buffer = io.BytesIO()
    sf.write(buffer, samples, rate, format='WAV', subtype='PCM_24')
    return base64.b64encode(buffer.getvalue()).decode()


def level_match(dry, wet):
    """Playback volume factors that give A and B the same AC RMS level.

    Only the louder one is turned down, so matching can never clip. The samples
    and the exported WAV are not changed. None when either side is silent.
    """
    levels = [float(np.std(dry)), float(np.std(wet))]
    if not all(math.isfinite(v) and v > 1e-12 for v in levels):
        return None
    quiet = min(levels)
    return dict(dry=quiet/levels[0], wet=quiet/levels[1])


OVERSAMPLING = (2, 4, 8)
OUTPUT_RATES = (44100, 48000, 88200, 96000, 192000)
MAX_INPUT_POINTS = 192000


def load_audio(options):
    import soundfile as sf
    from scipy.signal import resample_poly
    raw = base64.b64decode(options['wav'], validate=True)
    with sf.SoundFile(io.BytesIO(raw)) as stream:
        if stream.format not in ('WAV','WAVEX') or stream.channels > 2 or not 8000 <= stream.samplerate <= 192000:
            raise ValueError('Expected mono or stereo WAV, 8–192 kHz')
        start = int(options.get('start_frame', 0))
        length = int(options.get('frames', 48000))
        if not 0 <= start < stream.frames or not 16 <= length <= 48000:
            raise ValueError('Invalid WAV range')
        stream.seek(start)
        x = stream.read(length, always_2d=True)
        channel = options.get('channel', 'mix')
        if channel not in ('mix', 'left', 'right') or (channel == 'right' and stream.channels < 2):
            raise ValueError('Invalid input channel')
        dry = x.mean(axis=1) if channel == 'mix' else x[:, int(channel == 'right')]
        if len(dry) < 16 or not np.isfinite(dry).all() or np.max(np.abs(dry)) > 1:
            raise ValueError('Expected at least 16 finite WAV samples within ±1')
        factor = options.get('oversampling', 2)
        if type(factor) is not int or factor not in OVERSAMPLING:
            raise ValueError('Choose oversampling 2, 4 or 8')
        if len(dry)*factor > MAX_INPUT_POINTS:
            raise ValueError('Too many samples at this oversampling. Shorten the WAV segment')
        return dry, stream.samplerate, resample_poly(dry, factor, 1, padtype='line')


def analyze(c, mode, probe, options=None, cancel=None):
    options = options or {}
    if mode == 'symbolic':
        return symbolic(c, probe, cancel)
    # Choose the same stimulus for AC/transient and every signal experiment.
    wanted = options.get('source')
    drive = default_drive(c.parts) if wanted is None else next(
        (p for p in c.parts if p.id == wanted and p.id[0] in 'VIG'), None)
    if drive is None or drive.id[0] not in 'VG':
        raise ValueError('Select a voltage drive source')
    lines = deck(c, 'tran', probe, {'source': drive.id}).splitlines()
    amplitude = float(options.get('amplitude', 1))
    offset = float(options.get('offset', 0))
    if not (0 < amplitude <= 100 and -500 <= offset <= 500):
        raise ValueError('Use 0–100 V peak and ±500 V offset')
    if mode == 'fft':
        freq = float(options.get('frequency', 1000))
        if not 10 <= freq <= 100000:
            raise ValueError('Use 10 Hz to 100 kHz')
        waveform = f'SIN({offset} {amplitude} {freq})'
        warmup = options.get('warmup_cycles', 24)
        if type(warmup) is not int or not 1 <= warmup <= 384:
            raise ValueError('Use 1–384 settling cycles')
        dt, stop = 1/(512*freq), (warmup+16)/freq
    elif mode == 'imd':
        # Two coherent tones: the second source sits in series with the first.
        f1, f2 = options.get('frequency1', 900), options.get('frequency2', 1000)
        if type(f1) is not int or type(f2) is not int or not 10 <= f1 < f2 <= 100000:
            raise ValueError('Use integer tones 10 Hz <= f1 < f2 <= 100 kHz')
        spacing = math.gcd(f1, f2)
        if f2 // spacing > 1024:
            raise ValueError('Tones must be within 1024 times their common spacing')
        # 512 samples in each period of the spacing, more when the upper tone needs 8 per cycle:
        # the SMPTE pair, 60 Hz and 7 kHz, has a spacing of 20 Hz.
        per_period = max(512, 1 << math.ceil(math.log2(8*f2/spacing)))
        amplitude2 = float(options.get('amplitude2', amplitude))
        if not 0 < amplitude2 <= 100:
            raise ValueError('Use 0–100 V peak')
        if 'imd_mid' in c.nodes():
            raise ValueError('Reserved net imd_mid')
        warmup = options.get('warmup_cycles', 12 if per_period == 512 else min(12, max(2, math.ceil(.2*spacing))))
        if type(warmup) is not int or not 1 <= warmup <= 96:
            raise ValueError('Use 1–96 settling cycles of the tone spacing')
        waveform = f'SIN(0 {amplitude} {f1})'
        dt, stop = 1/(per_period*spacing), (warmup+16)/spacing
    elif mode == 'audio':
        dry, rate, samples = load_audio(options)
        factor = options.get('oversampling', 2)
        out_rate = options.get('output_rate') or rate
        if out_rate != rate and out_rate not in OUTPUT_RATES:
            raise ValueError('Choose an output rate from the list')
        ohms = float(options.get('source_ohms', 0))
        if not 0 <= ohms <= 1e7:
            raise ValueError('Use a source resistance from 0 to 10 Mohm')
        if ohms and 'wav_source' in c.nodes():
            raise ValueError('Reserved net wav_source')
        dt, stop = 1/(factor*rate), len(dry)/rate
        pairs = [f'{i*dt:.16g} {x:.16g}' for i,x in enumerate(samples*amplitude+offset)]
        waveform = 'PWL(\n+ '+'\n+ '.join(' '.join(pairs[i:i+8]) for i in range(0,len(pairs),8))+')'
    else:
        raise ValueError('Unknown lab experiment')
    name, plus, minus = stimulus(drive)
    index = next(i for i,line in enumerate(lines) if line.startswith(name+' '))
    if mode == 'imd':
        lines[index] = f'{name} {plus} imd_mid {waveform}'
        lines.insert(index+1, f'Vimd2 imd_mid {minus} SIN({offset} {amplitude2} {f2})')
    elif mode == 'audio' and ohms:
        lines[index] = f'{name} wav_source {minus} {waveform}'
        lines.insert(index+1, f'Rwavsource wav_source {plus} {ohms:.17g}')
    else:
        lines[index] = f'{name} {plus} {minus} {waveform}'
    step = dt/8 if mode == 'imd' else dt        # IMD reads small products: integrate on a finer grid
    lines[lines.index('tran 2u 10m')] = f'tran {step:.16g} {stop:.16g} 0 {step:.16g}'
    source = '\n'.join(lines)+'\n'
    # A WAV of 48000 samples has 96000 input points, each a breakpoint for ngspice:
    # it needs more time and rows than the other experiments. It can be cancelled.
    limits = dict(seconds=60*factor, row_limit=500000*factor) if mode == 'audio' else {}
    if mode == 'imd' and per_period > 512:
        limits = dict(seconds=120, row_limit=int(stop/step*1.5)+1000)
    rows, log = run_deck(source, cancel, **limits)
    t, voltage = np.asarray(rows).T
    if t[-1] < stop*(1-1e-9) or np.any(np.diff(t) <= 0):
        raise ValueError('Incomplete or unordered transient')
    result = dict(mode=mode, probe=probe, nodes=c.nodes(), log=log, netlist=source,
                  sha256=hashlib.sha256(source.encode()).hexdigest(), source=drive.id)
    if mode == 'fft':
        x = np.interp((warmup*512+np.arange(8192))*dt, t, voltage)
        window_name, count = options.get('window', 'hann'), options.get('harmonics', 10)
        scale, band = options.get('scale', 'amplitude'), options.get('band_hz')
        if scale not in ('amplitude', 'power'):
            raise ValueError('Choose amplitude or power spectrum')
        amps, harmonics, thd, thdn = spectrum(x, 16, window_name, count)
        if band is not None:
            band = float(band)
            if not 2*freq <= band <= 256*freq:
                raise ValueError('The band must reach from the second harmonic up to 256 times the tone')
            # Coherent record: without a window every bin holds its own exact share (Parseval).
            bins = np.abs(np.fft.rfft(x-x.mean()))[:int(band/(freq/16)*(1+1e-12))+1]
            thdn = float(100*np.linalg.norm(np.delete(bins, 16))/bins[16])
        delta = np.linalg.norm(x[-512:]-x[-1024:-512])
        relative_drift = delta/max(1e-12, np.linalg.norm(x[-512:]-x[-512:].mean()))
        fund_rms = harmonics[0]/math.sqrt(2)
        residual = thdn/100*fund_rms
        noise = math.sqrt(max(residual**2 - sum((h/math.sqrt(2))**2 for h in harmonics[1:]), 0.))
        snr = 20*math.log10(fund_rms/noise) if noise > 0 else float('inf')
        return dict(result, warmup_cycles=warmup, cycle_drift=float(relative_drift),
                    snr_db=min(snr, 400.),
                    snr_definition=f'Fundamental RMS / residual after removing H2–H{count}; includes higher harmonics',
                    dc_V=float(x.mean()), peak_V=float(np.max(np.abs(x))),
                    resolution_hz=freq/16, window='periodic Hann' if window_name == 'hann' else 'periodic '+window_name,
                    sample_rate_hz=freq*512, harmonic_count=count, spectrum_scale=scale,
                    spectrum_unit='V peak' if scale == 'amplitude' else 'V² rms',
                    band_hz=band if band is not None else freq*256,
                    resampling='linear interpolation of adaptive samples, mean removed before the FFT',
                    rows=[[i*freq/16, float(a if scale == 'amplitude' else a*a/(2 if i else 1))]
                          for i,a in enumerate(amps)],
                    harmonics=harmonics, thd_percent=thd, thdn_percent=thdn, frequency=freq)
    if mode == 'imd':
        x = np.interp((warmup*per_period+np.arange(16*per_period))*dt, t, voltage)
        return dict(result, warmup_cycles=warmup, **intermodulation(x, f1, f2, spacing))
    from scipy.signal import resample_poly
    uniform = np.interp(np.arange(len(samples))*dt, t, voltage)
    # One polyphase stage: its low-pass filter is the anti-alias filter of the output rate.
    common = math.gcd(out_rate, factor*rate)
    wet = resample_poly(uniform, out_rate//common, factor*rate//common, padtype='line')
    peak = float(np.max(np.abs(wet)))
    remove_dc = options.get('remove_dc', True)
    if type(remove_dc) is not bool:
        raise ValueError('Expected boolean remove_dc')
    monitor = wet - wet.mean() if remove_dc else wet
    raw = io.BytesIO()
    import soundfile as sf
    sf.write(raw, wet, out_rate, format='WAV', subtype='DOUBLE')
    gain = .95/max(1., float(np.max(np.abs(monitor))), float(np.max(np.abs(dry*amplitude))))
    return dict(result, rows=[[i/out_rate,float(v)] for i,v in enumerate(wet)], peak=peak,
                gain=gain, frames=len(dry), rate=rate, output_rate=out_rate, oversampling=factor,
                source_ohms=ohms, removed_dc=remove_dc,
                raw_wav=base64.b64encode(raw.getvalue()).decode(), dry=encode(dry*amplitude*gain,rate),
                wet=encode(monitor*gain,out_rate), dc=float(wet.mean()),
                level_match=level_match(dry*amplitude, monitor))
