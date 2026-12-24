"""Generate bounded, reproducible ngspice jobs from typed circuits."""
import hashlib
import math
import random

from .analysis import operating_point_details
from .audio_parts import default_drive, meters
from .engine import (check_cancel, deck, frequency_sweep, run_deck, simulator,  # noqa: F401
                     sweep, time_limit, transient, transient_probes)
from .families import curves, family
from .logs import log
from .measurements import integrated_noise, waveform_features
from .models import component


def group_delay(rows):
    """Estimate -d(unwrapped phase in rad)/d(angular frequency) in seconds.

    A phase at a numerical transfer null is undefined. Use independent
    contiguous valid runs; never differentiate across an invalid phase.
    """
    import numpy as np
    f, magnitude, phase = np.asarray(rows, dtype=float).T
    if len(f) < 2 or np.any(np.diff(f) <= 0):
        raise ValueError('Group delay needs increasing frequencies')
    limit = max(1e-15, float(magnitude.max()) * 1e-12)
    values = [None] * len(f)
    valid = magnitude > limit
    start = 0
    while start < len(f):
        if not valid[start]:
            start += 1
            continue
        end = start+1
        while end < len(f) and valid[end]:
            end += 1
        if end-start >= 2:
            phase_rad = np.unwrap(np.deg2rad(phase[start:end]))
            estimated = -np.gradient(phase_rad, 2*np.pi*f[start:end],
                                     edge_order=2 if end-start >= 3 else 1)
            for i, value in enumerate(estimated, start):
                if math.isfinite(value):
                    values[i] = float(value)
        start = end
    return values


def frequency_features(rows, scale):
    """Half-power limits relative to the sampled peak within this sweep."""
    peak_index = max(range(len(rows)), key=lambda index: rows[index][1])
    peak_frequency, peak, _ = rows[peak_index]
    features = dict(reference='sampled sweep peak', peak_hz=peak_frequency,
                    peak_magnitude=peak, lower_half_power_hz=None,
                    upper_half_power_hz=None, bandwidth_hz=None,
                    interior_peak=False)
    if peak <= 0:
        return features
    threshold = peak / math.sqrt(2)

    def crossing(left, right):
        f1, y1 = rows[left][:2]
        f2, y2 = rows[right][:2]
        fraction = (threshold-y1)/(y2-y1)
        if scale == 'log':
            return math.exp(math.log(f1)+fraction*(math.log(f2)-math.log(f1)))
        return f1+fraction*(f2-f1)

    for i in range(peak_index-1, -1, -1):
        if rows[i][1] < threshold <= rows[i+1][1]:
            features['lower_half_power_hz'] = crossing(i, i+1)
            break
    for i in range(peak_index, len(rows)-1):
        if rows[i][1] >= threshold > rows[i+1][1]:
            features['upper_half_power_hz'] = crossing(i, i+1)
            break
    lower, upper = features['lower_half_power_hz'], features['upper_half_power_hz']
    if lower is not None and upper is not None:
        features['bandwidth_hz'] = upper-lower
    features['interior_peak'] = (0 < peak_index < len(rows)-1 and
                                  peak > max(rows[0][1], rows[-1][1])*(1+1e-6))
    return features


def metric_result(c, probe, options, cancel):
    """Return one real-solve scalar with its units and the source result."""
    metric = options.get('metric', 'op')
    source = options.get('source')
    cfg = {'source': source} if source is not None else {}
    if metric == 'op':
        result = simulate(c, 'op', probe, cfg, cancel)
        return result['rows'][0][1+c.nodes().index(probe)], 'V', result
    if metric == 'ac_gain':
        frequency = float(options.get('frequency', 1000))
        if not 1e-6 <= frequency < 1e12:
            raise ValueError('AC metric frequency must be within 1 µHz–1 THz')
        cfg.update(scale='linear', start=frequency, stop=min(frequency*1.001, 1e12), points=3)
        result = simulate(c, 'ac', probe, cfg, cancel)
        drive = next((p for p in c.parts if p.id == source), None) or default_drive(c.parts)
        return result['rows'][0][1], {'V': 'V/V', 'I': 'V/A', 'G': 'V/Pa'}[drive.id[0]], result
    if metric == 'cutoff_hz':
        cfg.update(start=options.get('frequency_start', 1),
                   stop=options.get('frequency_stop', 1e6),
                   points_per_decade=options.get('points_per_decade', 200))
        result = simulate(c, 'ac', probe, cfg, cancel)
        rows = result['rows']
        if rows[0][1] <= 1e-15:
            raise ValueError('No nonzero starting gain for falling cutoff')
        cutoff = rows[0][1]/math.sqrt(2)
        for left, right in zip(rows, rows[1:]):
            if left[1] > cutoff >= right[1] and right[1] > 0:
                # The cutoff is the first falling -3.0103 dB crossing
                # relative to the starting gain, interpolated in log-log space.
                fraction = math.log(cutoff/left[1])/math.log(right[1]/left[1])
                return left[0]*(right[0]/left[0])**fraction, 'Hz', result
        raise ValueError('No falling cutoff in the selected frequency sweep')
    raise ValueError('Choose metric op, ac_gain or cutoff_hz')


def ensemble_parameters(parts, options):
    tolerances = options.get('tolerances')
    if not isinstance(tolerances, dict) or not 1 <= len(tolerances) <= 20:
        raise ValueError('Choose 1–20 component tolerances')
    result = {}
    # Use circuit ordering for deterministic draws even if JSON object keys
    # are supplied in a different order by another API client.
    if not tolerances.keys() <= parts.keys():
        raise ValueError('Choose known components to vary')
    for key in parts:
        if key not in tolerances:
            continue
        spec = tolerances[key]
        if isinstance(spec, dict):
            if set(spec) - {'tolerance', 'distribution'}:
                raise ValueError('Unknown component tolerance option')
            fraction = float(spec['tolerance'])
            distribution = spec.get('distribution', 'uniform')
        else:
            fraction, distribution = float(spec), 'uniform'
        if not 0 < fraction < 1 or distribution not in ('uniform', 'normal'):
            raise ValueError('Expected fractional tolerance between 0 and 1 and uniform or normal distribution')
        if parts[key].value == 0:
            raise ValueError('Relative tolerance requires a nonzero nominal component value')
        result[key] = (parts[key].value, fraction, distribution)
    return result


def tolerance_value(rng, nominal, fraction, distribution):
    if distribution == 'uniform':
        offset = rng.uniform(-fraction, fraction)
    else:
        # Truncated normal: tolerance is the hard ±3 sigma bound.
        while True:
            offset = rng.gauss(0, fraction/3)
            if abs(offset) <= fraction:
                break
    return nominal*(1+offset)


def ensemble(c,mode,probe,options,cancel):
    check_cancel(cancel)
    trial = c.model_copy(deep=True)
    parts = {p.id:p for p in trial.parts}
    multivariate = mode == 'monte' and 'tolerances' in options
    seed = options.get('seed', 42)
    if type(seed) is not int:
        raise ValueError('Expected integer random seed')
    rng = random.Random(seed)
    if multivariate:
        specs = ensemble_parameters(parts, options)
        count = options.get('steps', 11)
        if type(count) is not int or not 2 <= count <= 100:
            raise ValueError('Use 2–100 Monte Carlo trials')
        key = next(iter(specs))
    else:
        key = options.get('part',next((i for i in parts if i[0] in 'RLCP'),None))
        if key not in parts:
            raise ValueError('Choose a component to vary')
        nominal = parts[key].value
        tol = float(options.get('tolerance',.05))
        if not 0 < tol < 1:
            raise ValueError('Expected a fractional tolerance between 0 and 1')
        start,stop,delta,count = sweep(options,nominal-abs(nominal)*tol,nominal+abs(nominal)*tol,11)
        if count > 100:
            raise ValueError('Maximum 100 trials')
    rows, logs, values, hashes, trial_values = [], [], [], [], []
    for index in range(count):
        check_cancel(cancel)
        if multivariate:
            changes = {ref: tolerance_value(rng, *spec) for ref,spec in specs.items()}
        else:
            value = nominal*(1+rng.uniform(-tol,tol)) if mode == 'monte' else start+index*delta
            changes = {key: value}
        for ref,value in changes.items():
            parts[ref].value = value
        scalar, units, result = metric_result(trial, probe, options, cancel)
        rows.append([index+1 if mode == 'monte' else changes[key], scalar])
        values.append(changes[key])
        trial_values.append(changes)
        hashes.append(result['sha256'])
        logs.append(result['log'])
    check_cancel(cancel)
    return dict(mode=mode,probe=probe,rows=rows,nodes=c.nodes(),part=key,values=values,seed=seed,
                trial_values=trial_values,metric=options.get('metric','op'),metric_unit=units,
                netlist=result['netlist'],trial_hashes=hashes,sha256=result['sha256'],log='\n'.join(logs))


def sensitivity(c, probe, options, cancel):
    """Central finite differences with a dimensionless relative sensitivity."""
    check_cancel(cancel)
    trial = c.model_copy(deep=True)
    parts = {p.id:p for p in trial.parts}
    chosen = options.get('parts', [p.id for p in trial.parts if p.id[0] in 'RLCP'])
    if (not isinstance(chosen, list) or not 1 <= len(chosen) <= 20
            or not all(isinstance(ref,str) and ref in parts for ref in chosen)
            or len(set(chosen)) != len(chosen)):
        raise ValueError('Choose 1–20 distinct component references')
    delta = float(options.get('delta', .001))
    if not 1e-6 <= delta <= .1:
        raise ValueError('Use a fractional sensitivity delta between 1e-6 and 0.1')
    baseline, units, result = metric_result(trial, probe, options, cancel)
    if abs(baseline) < 1e-15:
        raise ValueError('Relative sensitivity undefined for zero nominal output')
    items, rows, logs, hashes = [], [], [result['log']], [result['sha256']]
    for ref in chosen:
        check_cancel(cancel)
        part = parts[ref]
        nominal = part.value
        if nominal == 0:
            raise ValueError('Relative sensitivity requires a nonzero component value')
        low, high = nominal*(1-delta), nominal*(1+delta)
        part.value = low
        before, _, left = metric_result(trial, probe, options, cancel)
        part.value = high
        after, _, right = metric_result(trial, probe, options, cancel)
        part.value = nominal
        derivative = (after-before)/(high-low)
        normalized = derivative*nominal/baseline
        if not math.isfinite(derivative) or not math.isfinite(normalized):
            raise ValueError('Sensitivity beyond finite numeric range')
        items.append(dict(part=ref, nominal=nominal, low=low, high=high, low_output=before,
                          high_output=after, derivative=derivative,
                          derivative_unit=f'{units}/SI component value', relative=normalized))
        rows.append([len(items), normalized])
        hashes.extend([left['sha256'], right['sha256']])
        logs.extend([left['log'], right['log']])
    check_cancel(cancel)
    return dict(mode='sensitivity', probe=probe, rows=rows, nodes=c.nodes(),
                metric=options.get('metric','op'), metric_unit=units, delta=delta,
                nominal_output=baseline, sensitivities=items, trial_hashes=hashes,
                netlist=result['netlist'],sha256=result['sha256'],log='\n'.join(logs))


def simulate(c, mode='ac', probe='out', options=None, cancel=None):
    options = options or {}
    if mode == 'op' and 'details' in options and type(options['details']) is not bool:
        raise ValueError('Operating point details must be true or false')
    if mode in ('parameter','monte'):
        return ensemble(c,mode,probe,options,cancel)
    if mode == 'sensitivity':
        return sensitivity(c,probe,options,cancel)
    if mode == 'family':
        return family(c,probe,options,cancel,simulate)
    if mode == 'curves':
        return curves(c,options,cancel)
    source = deck(c,mode,probe,options)
    rows,log = run_deck(source,cancel)
    probes = transient_probes(c,probe,options) if mode=='tran' and 'probes' in options else None
    width = {'ac':3,'group_delay':3,'impedance':3,'op':len(c.nodes())+1}.get(mode,2)
    if probes:
        width = 1+len(probes)
    shares = {}
    if mode == 'noise':
        from .noise import noisy
        shares = noisy(source.splitlines())
        width = 3+sum(map(len, shares.values()))
    if any(len(r)!=width for r in rows):
        raise ValueError('Unexpected ngspice column count')
    if probes and len(rows)*len(probes) > 1000000:
        raise ValueError('Adaptive output exceeds 1000000 voltage samples')
    if mode in ('ac','group_delay','impedance'):
        rows = [[f,math.hypot(a,b),math.degrees(math.atan2(b,a))] for f,a,b in rows]
    if mode in ('tran','current') and not math.isclose(rows[-1][0],float(options.get('stop',.01)),rel_tol=1e-9):
        raise ValueError('Incomplete transient')
    extras = {}
    if mode == 'op' and any(p.id[0] == 'N' for p in c.parts):
        extras['meter_readings'] = meters(c, dict(zip(c.nodes(), rows[0][1:])))
    if mode == 'op' and options.get('details', False):
        detail = operating_point_details(c, probe, options, cancel)
        for index, node in enumerate(c.nodes(), start=1):
            if not math.isclose(rows[0][index], detail['voltages'][node], rel_tol=1e-5, abs_tol=1e-8):
                raise ValueError('Instrumented operating point differs from original solve')
        extras['operating_point_details'] = detail
    if probes:
        extras.update(probes=probes, columns=['time_s']+[f'v({n})' for n in probes])
    if mode in ('tran','current'):
        columns = list(zip(*rows))
        extras['waveform_features'] = {
            name: waveform_features(columns[0], values, options.get('waveform','step'))
            for name, values in zip(probes or [probe], columns[1:], strict=True)}
    if mode == 'noise':
        full, column = rows, 3
        rows = [r[:2] for r in full]
        extras['integrated_noise'] = integrated_noise(rows)
        extras['input_noise'] = [[r[0], r[2]] for r in full]
        extras['transfer'] = [[r[0], r[1]/r[2] if r[2] > 0 else 0.] for r in full]
        extras['contributions'] = {}
        for part, vectors in shares.items():
            extras['contributions'][part] = [
                [r[0], math.sqrt(sum(v*v for v in r[column:column+len(vectors)]))] for r in full]
            column += len(vectors)
    if mode in ('ac','group_delay','impedance','noise'):
        end = float(options.get('stop',1e6))
        start = float(options.get('start',1))
        if options.get('scale','log') == 'linear':
            if (len(rows)!=options.get('points',201) or
                    not math.isclose(rows[0][0],start,rel_tol=1e-9) or
                    not math.isclose(rows[-1][0],end,rel_tol=1e-9)):
                raise ValueError('Incomplete linear frequency sweep')
        else:
            # ngspice can omit the upper endpoint for sub-decade sweeps.
            density = options.get('points_per_decade',200)
            if (len(rows)<2 or rows[-1][0] < end * 10**(-1/density) * (1-1e-9)
                    or (frequency_sweep(options)=='dec 200 1 1Meg' and len(rows)!=1201)):
                raise ValueError('Incomplete frequency sweep')
        extras['frequency_scale'] = options.get('scale','log')
    if mode in ('ac','group_delay'):
        delays = group_delay(rows)
        if mode=='group_delay':
            if any(delay is None for delay in delays):
                raise ValueError('Group delay undefined at a numerical transfer null')
            rows = [[r[0],delay] for r,delay in zip(rows,delays)]
        else:
            extras['group_delay_s'] = delays
            extras['frequency_features'] = frequency_features(rows, options.get('scale','log'))
        extras['group_delay_method'] = 'unwrapped phase gradient; undefined at transfer nulls'
    if mode in ('dc','temperature') and len(rows)!=int(options.get('steps',401 if mode=='dc' else 34)):
        raise ValueError('Incomplete DC sweep')
    check_cancel(cancel)
    return dict(mode=mode,probe=probe,rows=rows,nodes=c.nodes(),netlist=source,
                sha256=hashlib.sha256(source.encode()).hexdigest(),log=log,**extras)
