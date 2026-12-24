"""Curve families and device characteristics, always solved by ngspice."""
import hashlib
import math

import numpy as np

from .core import Circuit, Part
from .models import component
from .analysis import operating_point_details
from .engine import check_cancel, deck, run_deck

MAX_CURVES = 12
TRANSIENT_POINTS = 4001


def family(c, probe, options, cancel, simulate):
    """The same analysis for several values, or several models, of one part."""
    options = dict(options)
    key, values = options.pop('part', None), options.pop('values', None)
    kind = options.pop('analysis', 'ac')
    trial = c.model_copy(deep=True)
    part = next((p for p in trial.parts if p.id == key), None)
    if part is None:
        raise ValueError('Choose a component to vary')
    if kind not in ('ac', 'dc', 'tran'):
        raise ValueError('Curve families support ac, dc and tran')
    if not isinstance(values, list) or not 2 <= len(values) <= MAX_CURVES:
        raise ValueError('Enter 2–12 values or models')
    models = all(isinstance(v, str) for v in values) and part.id[0] in 'DQJMY'
    options.pop('probes', None)
    series, columns, hashes, logs, base = [], [], [], [], None
    for value in values:
        check_cancel(cancel)
        changed = dict(part.model_dump(), **({'model': value} if models else {'value': value}))
        variant = Circuit(parts=[Part(**changed) if p.id == key else p for p in trial.parts])
        result = simulate(variant, kind, probe, options, cancel)
        data = np.asarray(result['rows'], dtype=float)
        x, y = data[:, 0], data[:, 1]
        if kind == 'tran':
            grid = np.linspace(0, float(options.get('stop', .01)), TRANSIENT_POINTS)
            x, y = grid, np.interp(grid, x, y)
        if base is not None and (len(x) != len(base) or not np.allclose(x, base, rtol=1e-9)):
            raise ValueError('Curves were not solved on the same points')
        base = x
        columns.append(y)
        series.append(value if models else changed['value'])
        hashes.append(result['sha256'])
        logs.append(result['log'])
    return dict(mode='family', analysis=kind, part=key, probe=probe, nodes=c.nodes(), series=[str(v) for v in series],
                varied='model' if models else 'value',
                rows=[[float(a), *map(float, row)] for a, row in zip(base, zip(*columns, strict=True), strict=True)],
                frequency_scale=options.get('scale', 'log') if kind == 'ac' else None,
                sampling=f'{TRANSIENT_POINTS} points, linear interpolation of adaptive samples' if kind == 'tran'
                else 'solver points', netlist=result['netlist'], sha256=result['sha256'],
                trial_hashes=hashes, log='\n'.join(logs))


def _numbers(values):
    if not isinstance(values, list) or not 1 <= len(values) <= MAX_CURVES:
        raise ValueError('Enter 1–12 control values')
    result = [float(v) for v in values]
    if not all(map(math.isfinite, result)):
        raise ValueError('Enter finite control values')
    return result


def _is_negative(part):
    text = part.model.lower()
    return any(name in text for name in ('pnp', 'pjf', 'pmos'))


def _load_line(c, part, current, sign, cancel):
    """What the rest of the circuit allows: the device is replaced by a current source.

    The base, gate or grid current is left out, the usual static approximation.
    """
    used = {p.id for p in c.parts}
    ref = next(f'I{n}' for n in range(999999, 0, -1) if f'I{n}' not in used)
    rest = Circuit(parts=[p for p in c.parts if p.id != part.id]
                   + [Part(id=ref, a=part.a, b=part.c, value=0)])

    def solve(stop, steps):
        voltage = np.zeros(steps)
        for net, weight in ((part.a, 1), (part.c, -1)):
            if net == '0':
                continue
            source = deck(rest, 'dc', net, dict(source=ref, start=min(0, stop), stop=max(0, stop), steps=steps))
            rows, _ = run_deck(source, cancel)
            values = np.asarray(rows, dtype=float)[:, 1]
            voltage += weight*(values if stop > 0 else values[::-1])
        return sign*voltage
    reference = max(abs(current), 1e-6)
    v = solve(sign*reference, 2)
    if v[0]-v[1] <= 1e-12*max(1, abs(v[0])):
        return [[float(v[0]), 0.], [float(v[1]), 2*reference]]
    limit = max(1e-9, v[0]/((v[0]-v[1])/reference))
    points = solve(sign*limit, 21)
    return [[float(a), float(b)] for a, b in zip(points, np.linspace(0, limit, 21), strict=True)]


def curves(c, options, cancel=None):
    """Output characteristics of one device with its operating point and load line."""
    part = next((p for p in c.parts if p.id == options.get('part')), None)
    if part is None or part.id[0] not in 'DQJMT':
        raise ValueError('Choose a diode, transistor or triode')
    kind, sign = part.id[0], -1 if _is_negative(part) else 1
    c.validate_network()
    detail = operating_point_details(c, c.nodes()[0], {}, cancel)
    volts, record = detail['voltages'], detail['components'][part.id]
    current = sign*record['terminal_A']['a']
    if kind == 'D':
        across = volts[part.a]-volts[part.b]
        low, high = float(options.get('start', -1)), float(options.get('stop', max(1., across*1.2)))
        if not -1000 <= low < high <= 1000:
            raise ValueError('Enter low and high voltage bounds')
        local = [*component(part.model_copy(update=dict(a='x', b='0'))), 'Vx x 0 0']
        controls, series, unit = [None], ['I'], ''
    else:
        across = sign*(volts[part.a]-volts[part.c])
        supply = max([abs(p.value) for p in c.parts if p.id[0] == 'V']+[1.])
        low, high = 0., float(options.get('stop', supply))
        if not 0 < high <= 1000:
            raise ValueError('Enter low and high voltage bounds')
        local = component(part.model_copy(update=dict(a='x', b='g', c='0')))+['Vx x 0 0']
        if kind == 'Q':
            base = sign*record['terminal_A']['b']
            default = ([base*f for f in (.5, .75, 1, 1.25, 1.5)] if base > 1e-9
                       else [5e-6, 1e-5, 1.5e-5, 2e-5, 2.5e-5])
            unit = 'A'
        else:
            bias = sign*(volts[part.b]-volts[part.c])
            default = [bias+d for d in (-.5, -.25, 0, .25, .5)]
            unit = 'V'
        controls = _numbers(options.get('control', default))
        series = [f'{v:.6g}' for v in controls]
    columns, x, hashes = [], None, []
    step = (high-low)/200
    for control in controls:
        check_cancel(cancel)
        drive = [] if control is None else (
            [f'Ig 0 g {sign*control:.17g}'] if kind == 'Q' else [f'Vg g 0 {sign*control:.17g}'])
        first, last = (low, high) if sign > 0 else (0., -high)
        source = '\n'.join(['TAPE device characteristic', *local, *drive, '.control', 'set wr_singlescale',
                            'set numdgt=15', f'dc Vx {first:.17g} {last:.17g} {sign*step:.17g}',
                            'wrdata data i(Vx)', 'quit', '.endc', '.end', ''])
        rows, log = run_deck(source, cancel)
        data = np.asarray(rows, dtype=float)
        if len(data) != 201:
            raise ValueError('Incomplete DC sweep')
        x = sign*data[:, 0]
        columns.append(-sign*data[:, 1])
        hashes.append(hashlib.sha256(source.encode()).hexdigest())
    result = dict(mode='curves', part=part.id, kind=kind, probe=part.a, nodes=c.nodes(), series=series,
                  control_unit=unit, polarity='negative, shown as magnitudes' if sign < 0 else 'positive',
                  rows=[[float(a), *map(float, r)] for a, r in zip(x, zip(*columns, strict=True), strict=True)],
                  operating_point=[float(across), float(current)], region=record.get('region'),
                  netlist=source, sha256=hashes[-1], trial_hashes=hashes, log=log)
    if kind != 'D':
        try:
            result['load_line'] = _load_line(c, part, current, sign, cancel)
            result['load_line_method'] = ('External circuit with the device replaced by a current source; '
                                          'control current neglected')
        except ValueError as exc:
            check_cancel(cancel)
            result['load_line_unavailable'] = str(exc)[:300]
    return result
