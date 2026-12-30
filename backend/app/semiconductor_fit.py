"""Numerical fits for the library's existing whitelisted device cards."""
import math

import numpy as np

from .models import FAMILIES, PARAMS

# ngspice nominal temperature and Boltzmann constant / electron charge.
VT = 300.15 * 8.617333262e-5
UNSUPPORTED = {
    'diode-switching-dual': 'a model for the complete dual diode',
    'bjt-darlington': 'a model for the Darlington topology',
    'opamp-high-speed': 'a powered current-feedback amplifier model',
}


def _typ(data, key):
    point = data.get(key, {})
    value = point.get('typ')
    if (point.get('provenance') not in ('ESTIMATED', 'UNKNOWN') and
            type(value) in (float, int) and math.isfinite(value) and value > 0):
        return value
    return None


def _biases(data, key, *conditions):
    for name, point in data.items():
        if name != key and not name.startswith(key + '_'):
            continue
        bias = point.get('conditions', {})
        coordinates = tuple(bias.get(condition) for condition in conditions)
        if bias.get('temperature_C', 25) in (25, 27) and all(
                type(x) in (float, int) and math.isfinite(x) for x in coordinates):
            yield coordinates, _typ(data, name)


def _points(data, key, *conditions):
    for coordinates, value in _biases(data, key, *conditions):
        if value is not None:
            yield (*coordinates, value)


def _inputs(required, given, keys, values):
    points = dict(zip(keys, values, strict=True))
    conditions = {key: value for key, value in points.items() if value is not None}
    required.update({key: conditions for key, value in points.items() if value is None})
    return tuple(value if value is not None else given.get(key) for key, value in points.items())



def _forward(points):
    """Fit V = N VT log(1 + I/IS) + I RS using ngspice defaults where underdetermined."""
    currents, volts = np.array(points).T
    if len(points) == 1:
        i, v = points[0]
        # For high forward voltages, fit N with the ngspice default IS instead
        # of driving IS below ngspice's useful numerical range.
        if v / VT > 50:
            return {'n': v / (VT * math.log1p(i / 1e-14))}
        return {'is': i / math.expm1(v / VT)}
    # The log(I/IS) approximation seeds the fit. Check the exact equation before accepting.
    columns = [np.ones(len(points)), np.log(currents)]
    if len(points) >= 3:
        columns.append(currents)
    offset, slope, *series = np.linalg.lstsq(np.array(columns).T, volts, rcond=None)[0]
    resistance = series[0] if series else 0
    if not (slope > 0 and resistance >= 0 and -700 < -offset / slope < 700):
        return {}
    saturation = math.exp(-offset / slope)
    if not np.allclose(slope * np.log1p(currents / saturation) + currents * resistance, volts,
                       rtol=.025, atol=0):
        return {}
    result = {'is': saturation, 'n': slope / VT}
    if series:
        result['rs'] = resistance
    return result


def _diode(record, data, given):
    category = record.get('subcategory')
    reverse = category in ('diode-zener', 'tvs')
    forward = sorted(set((i, v) for i, v in _points(data, 'vf', 'current_A') if i > 0))
    params = _forward(forward) if forward and len({i for i, _ in forward}) == len(forward) else {}
    required = {}
    if not params and not reverse:
        current = next((i for (i,), _ in _biases(data, 'vf', 'current_A') if i > 0), None)
        v, i = _inputs(required, given, ('vf', 'if_A'), (None, current))
        if v and i:
            params = _forward([(i, v)])
    reverse_keys = ('vz', 'v_br', 'vbr')
    breakdown = next(((i, v) for key in reverse_keys
                      for i, v in _points(data, key, 'current_A') if i > 0), None)
    if reverse and breakdown is None:
        current = next((i for key in reverse_keys
                        for (i,), _ in _biases(data, key, 'current_A') if i > 0), None)
        v, i = _inputs(required, given, ('breakdown_voltage', 'breakdown_current'), (None, current))
        if v and i:
            breakdown = i, v
    if breakdown:
        current, voltage = breakdown
        if not params:
            resistance = next((z - VT / current for i, z in _points(data, 'zz', 'current_A')
                               if math.isclose(i, current, rel_tol=1e-6)), 0)
            if 0 < resistance < voltage / current:
                params['rs'] = resistance
        params.update(bv=voltage - current * params.get('rs', 0), ibv=current)
    caps = list(_points(data, 'cj', 'voltage_V'))
    if caps:
        voltage, cap = min(caps)
        if voltage >= 0:
            # ngspice D defaults VJ=1 V and M=0.5.
            params['cjo'] = cap * math.sqrt(1 + voltage)
    return params, required


def _bjt_active(data, given, required):
    gains = [(i, v, b) for i, v, b in _points(data, 'hfe', 'current_A', 'voltage_V') if i > 0 and v >= 1]
    biases = [(i, v, be) for i, v, be in _points(data, 'vbe', 'current_A', 'voltage_V') if i > 0 and v >= be + .1]
    for key, points in (('hfe', gains), ('vbe', biases)):
        if points:
            continue
        current, voltage = next(((i, v) for (i, v), _ in _biases(data, key, 'current_A', 'voltage_V')
                                 if i > 0 and v >= 1), (None, None))
        points.append(_inputs(required, given, (key + '_current', key + '_vce', key),
                              (current, voltage, None)))
    if not all(gains[0]) or not all(biases[0]):
        return {}
    if gains[0][1] < 1:
        return {}
    i, vce, be = biases[0]
    if be + .1 > vce or be / VT > 700:
        return {}

    params = {'is': i / math.expm1(be / VT), 'bf': gains[0][2]}
    if len({ic for ic, _, _ in biases}) >= 2:
        log_current = np.log([ic for ic, _, _ in biases])
        offset, slope = np.linalg.lstsq(np.column_stack((np.ones(len(biases)), log_current)),
                                        [vbe for _, _, vbe in biases], rcond=None)[0]
        if slope <= 0 or abs(offset / slope) >= 700:
            return {}
        params.update({'is': math.exp(-offset / slope), 'nf': slope / VT})
    if not all(math.isclose(params.get('nf', 1) * VT * math.log1p(ic / params['is']), vbe, rel_tol=.025)
               for ic, _, vbe in biases):
        return {}

    measured = np.array([beta for _, _, beta in gains])
    if np.allclose(params['bf'], measured, rtol=.035, atol=0):
        return params
    currents = np.array([ic for ic, _, _ in gains])
    if len(set(currents)) < 2:
        return {}
    # At forward-active bias, two identifiable corrections to 1/hFE are
    # IC/(BF*IKF) at high current and ISE*expm1(VBE/(NE*VT))/IC at low current.
    inverse_beta, slope = np.linalg.lstsq(np.column_stack((np.ones(len(gains)), currents)),
                                          1 / measured, rcond=None)[0]
    if inverse_beta > 0 and slope > 0 and np.allclose(1 / (inverse_beta + slope * currents),
                                                     measured, rtol=.035, atol=0):
        high_current = dict(params, bf=1 / inverse_beta, ikf=inverse_beta / slope)
        factor = 1 + np.array([ic for ic, _, _ in biases]) / high_current['ikf']
        if len(biases) == 1:
            high_current['is'] *= factor[0]
        if all(math.isclose(high_current.get('nf', 1) * VT * math.log1p(ic * m / high_current['is']),
                            vbe, rel_tol=.025) for (ic, _, vbe), m in zip(biases, factor, strict=True)):
            return high_current
    # For three or more independent current points, choose NE by minimizing
    # relative error. For each trial NE, BF and ISE follow from a linear fit.
    if len(set(currents)) >= 3:
        normalized_vbe = params.get('nf', 1) * np.log1p(currents / params['is'])
        best = None
        for ne in np.linspace(1.05, 4, 296):
            recombination = np.expm1(normalized_vbe / ne) / currents
            matrix = np.column_stack((measured, measured * recombination))
            baseline, leakage = np.linalg.lstsq(matrix, np.ones(len(gains)), rcond=None)[0]
            if baseline <= 0 or leakage <= 0:
                continue
            error = max(abs(1 / (baseline + leakage * recombination) / measured - 1))
            if best is None or error < best[0]:
                best = (error, baseline, leakage, ne)
        if best and best[0] <= .035:
            _, baseline, leakage, ne = best
            return dict(params, bf=1 / baseline, ise=leakage, ne=ne)
    return {}


def _bjt(data, given):
    required = {}
    params = _bjt_active(data, given, required)
    if not params:
        return {}, required
    sat = next(((ic, ib, ce) for ic, ib, ce in
                _points(data, 'vce_sat', 'current_A', 'base_current_A') if ic > 0 and ib > 0), None)
    if sat and 'ikf' not in params and 'nf' not in params:
        ic, ib, ce = sat
        # Ebers–Moll with default NF=NR=1 and no Early effect or high-current roll-off.
        ratio = math.exp(-ce / VT)
        forward = (ic - params['is'] * (ratio - 1)) / (1 - ratio)
        reverse = (forward + params['is']) * ratio - params['is']
        junction = VT * math.log1p(forward / params['is'])
        recombination = params['ise'] * math.expm1(junction / (params['ne'] * VT)) if 'ise' in params else 0
        residual = ib - forward / params['bf'] - recombination
        if reverse > 0 and residual > 0:
            params['br'] = reverse / residual
    for name, field in (('cob', 'cjc'), ('cib', 'cje')):
        cap = next(((v, c) for v, c in _points(data, name, 'voltage_V') if v >= 0), None)
        if cap:
            v, c = cap
            # ngspice BJT defaults VJE=VJC=0.75 V and MJE=MJC=0.33.
            params[field] = c * (1 + v / .75) ** .33
    speed = next(((ic, ce, hz) for ic, ce, hz in _points(data, 'ft', 'current_A', 'voltage_V')
                  if ic > 0 and ce >= 1), None)
    if speed and 'ikf' not in params and 'nf' not in params:
        ic, ce, hz = speed
        gm = ic / VT
        vbe = VT * math.log1p(ic / params['is'])
        if ce > vbe:
            cbc = params.get('cjc', 0) * (1 + (ce - vbe) / .75) ** -.33
            # Above FC*VJE, ngspice uses the tangent continuation of junction capacitance.
            bias = min(vbe / .75, .5)
            cbe = params.get('cje', 0) * (1 - bias) ** -.33 * (
                1 + .33 * (vbe / .75 - bias) / (1 - bias))
            gpi = gm / params['bf']
            if 'ise' in params:
                nv = params['ne'] * VT
                gpi += params['ise'] * math.exp(vbe / nv) / nv
            total = math.sqrt(max(0, (gm ** 2 - gpi ** 2) / (math.tau * hz) ** 2 + cbc ** 2))
            if total > cbc + cbe:
                params['tf'] = (total - cbc - cbe) / gm
    return params, required


def _fet(kind, subtype, data, given):
    if kind == 'J':
        required = {key: {} for key in ('idss', 'vgs_off') if _typ(data, key) is None}
        # MPF102 specifies cutoff at a small nonzero drain current. A device
        # giving VGS(off) as the zero-current intercept needs no such correction.
        note = data.get('vgs_off', {}).get('conditions', {}).get('note')
        cutoff_current = 2e-9 if note == 'modulo (canale N: VGS(off) negativo); VDS=15 V, ID=2 nA' else 0
        if cutoff_current:
            if 'idss' in required:
                required['idss'] = {'vds': 15}
            if 'vgs_off' in required:
                required['vgs_off'] = {'cutoff_current': cutoff_current, 'vds': 15}
        idss, cutoff = (_typ(data, key) or given.get(key) for key in ('idss', 'vgs_off'))
        if not idss or not cutoff or idss <= cutoff_current:
            return {}, required
        # Level 1 saturation with lambda=0 at the two documented gate biases.
        root_beta = (math.sqrt(idss) - math.sqrt(cutoff_current)) / cutoff
        vto = math.sqrt(idss) / root_beta
        return dict(vto=-vto if subtype == 'njf' else vto, beta=root_beta ** 2), required
    gm = _typ(data, 'gfs') if (data.get('gfs', {}).get('conditions', {}).get('note') ==
                             'ID=3 A, VDS=10 V' and
                             data.get('vgs_th', {}).get('conditions', {}).get('note') ==
                             'cutoff a ID=100 mA, VDS=10 V, modulo') else None
    # The two lateral MOSFET records specify gm at 3 A and threshold at 100 mA.
    # Require explicit magnitudes if either of those test points is unavailable.
    required = {'vgs_th': {'threshold_current': .1, 'vds': 10} if gm else {}}
    if not gm:
        required.update(gfs={}, gfs_current={}, threshold_current={})
    if not required.keys() <= given.keys():
        return {}, required
    current = 3 if gm else given['gfs_current']
    threshold_current = .1 if gm else given['threshold_current']
    kp = (gm or given['gfs']) ** 2 / (2 * current)
    vto = given['vgs_th'] - math.sqrt(2 * threshold_current / kp)
    if vto <= 0:
        return {}, required
    return dict(vto=vto if subtype == 'nmos' else -vto, kp=kp), required


def fit(record, given=None):
    """Return parameters, requested fields and any topology limitation."""
    kind = record['kind']
    reason = UNSUPPORTED.get(record.get('subcategory'))
    subtype = record.get('subtype')
    if (kind in 'QJM' and subtype not in FAMILIES[kind]):
        reason = 'a supported transistor polarity'
    if reason:
        return {}, {}, reason
    data = record.get('electrical_characteristics', {})
    given = given or {}
    if kind == 'D':
        params, required = _diode(record, data, given)
    elif kind == 'Q':
        params, required = _bjt(data, given)
    else:
        params, required = _fet(kind, subtype, data, given)
    if any(not math.isfinite(v) or (k != 'vto' and v <= 0) for k, v in params.items()):
        params = {}
    return params, required, None


def spice_card(record, params):
    family = 'd' if record['kind'] == 'D' else record['subtype']
    name = {
        'diode-led': 'led_library', 'diode-zener': 'zener_library', 'tvs': 'zener_library',
        'diode-schottky': 'schottky_library',
    }.get(record.get('subcategory'), 'library_fit')
    return f'.model {name} {family}(' + ' '.join(f'{k}={v:.17g}' for k, v in params.items()) + ')'


def unmodelled(kind, params):
    return [key.upper() for key in PARAMS[kind].split() if key not in params]
