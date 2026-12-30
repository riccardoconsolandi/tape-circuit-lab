"""What a Monte Carlo or worst case run varies, and how each value is drawn.

A name is a component value (R1), a number of its model (Q1.bf, J1.idss, D1.is), the input offset of
each amplifier of a package (A1.offset, in volts) or the circuit temperature (temperature, in degrees
around 27). A tolerance is a bound, not a measured spread: which distribution fills it is the choice
of the person, and it is reported with the seed.
"""
import itertools
import math
import random

from . import ics
from .core import Part
from .models import PARAMS, card, parameters

DISTRIBUTIONS = ('uniform', 'normal', 'gaussian', 'empirical')
MODEL_NUMBERS = dict(D='is rs n cjo bv', Q='bf br is vaf', J='vto beta idss lambda', M='vto kp lambda')
NOMINAL_C = 27


def _numbers(part):
    text = card(part)
    family, _, inside = text.partition('(')
    values = parameters(inside.rstrip(')'), PARAMS[part.id[0]].split()) if inside else {}
    return family, values


def _nominal(parts, name):
    """The part a name speaks of, the number in it and its nominal."""
    if name == 'temperature':
        return None, 'temperature', NOMINAL_C
    ref, _, number = name.partition('.')
    part = parts.get(ref)
    if part is None:
        raise ValueError('Choose known components to vary')
    kind = ref[0]
    if not number:
        if part.value == 0:
            raise ValueError('Relative tolerance requires a nonzero nominal component value')
        return part, '', part.value
    if number == 'offset' and kind == 'A':
        return part, number, 0.0
    if number not in MODEL_NUMBERS.get(kind, '').split():
        raise ValueError(f'{name}: this number cannot be varied')
    _, values = _numbers(part)
    if number == 'idss':
        if not {'vto', 'beta'} <= values.keys():
            raise ValueError(f'{name}: the model does not give vto and beta')
        return part, number, values['beta'] * values['vto'] ** 2
    if not values.get(number):
        raise ValueError(f'{name}: the model does not give this number')
    return part, number, values[number]


def specs(parts, tolerances):
    """Checked entries in the order of the circuit, so a seed draws the same whatever the key order."""
    if not isinstance(tolerances, dict) or not 1 <= len(tolerances) <= 20:
        raise ValueError('Choose 1–20 component tolerances')
    order = {ref: n for n, ref in enumerate(parts)}
    names = sorted(tolerances, key=lambda s: (order.get(s.partition('.')[0], len(order)), s.partition('.')[2]))
    found = []
    for name in names:
        spec = tolerances[name]
        spec = spec if isinstance(spec, dict) else dict(tolerance=spec)
        if set(spec) - {'tolerance', 'distribution', 'values'}:
            raise ValueError('Unknown component tolerance option')
        distribution = spec.get('distribution', 'uniform')
        if distribution not in DISTRIBUTIONS:
            raise ValueError('Distributions: ' + ', '.join(DISTRIBUTIONS))
        part, number, nominal = _nominal(parts, name)
        entry = dict(name=name, part=part.id if part else None, number=number, nominal=nominal,
                     distribution=distribution)
        # Offset and temperature are spans in their own unit around nominal, the others fractions of it.
        absolute = number in ('offset', 'temperature')
        if distribution == 'empirical':
            values = spec.get('values')
            if (not isinstance(values, list) or not 2 <= len(values) <= 1000
                    or not all(type(v) in (int, float) and math.isfinite(v) for v in values)):
                raise ValueError(f'{name}: empirical needs 2 to 1000 measured values')
            entry['values'] = [float(v) for v in values]
        else:
            span = float(spec.get('tolerance', math.nan))
            limit = dict(offset=1, temperature=150).get(number, 1)
            if not 0 < span < limit and not (number == 'temperature' and span == limit):
                raise ValueError('Expected fractional tolerance between 0 and 1' if not absolute
                                 else f'{name}: expected a span between 0 and {limit}')
            entry.update(tolerance=span, absolute=absolute)
        found.append(entry)
    return found


def _around(entry, offset):
    nominal, span = entry['nominal'], entry['tolerance']
    return nominal + offset * span if entry['absolute'] else nominal * (1 + offset * span)


def draw(rng, entry, amplifier=None):
    """One value. uniform fills the bounds; normal is cut at the bounds, taken as 3 sigma;
    gaussian has the same sigma and no cut; empirical picks among the measured values."""
    distribution = entry['distribution']
    if distribution == 'empirical':
        return rng.choice(entry['values'])
    if distribution == 'uniform':
        span = entry['tolerance']
        offset = rng.uniform(-span, span)
    else:
        span = entry['tolerance']
        while True:
            offset = rng.gauss(0, span / 3)
            value = entry['nominal'] + offset if entry['absolute'] else entry['nominal'] * (1 + offset)
            if distribution == 'normal' and abs(offset) <= span:
                break
            # A part value or a model number never changes sign.
            if distribution == 'gaussian' and (entry['absolute'] or offset > -1):
                break
    return entry['nominal'] + offset if entry['absolute'] else entry['nominal'] * (1 + offset)


def random_trials(entries, seed, count):
    rng = random.Random(seed)
    for _ in range(count):
        yield {e['name']: ([draw(rng, e) for _ in ics.layout_nets(e['target'])[2]]
                           if e['number'] == 'offset' else draw(rng, e)) for e in entries}


def corners(entries):
    """Every combination of the two bounds of each entry."""
    if len(entries) > 6:
        raise ValueError('Worst case covers at most 6 numbers: 64 combinations')
    ends = []
    for e in entries:
        pair = ((min(e['values']), max(e['values'])) if e['distribution'] == 'empirical'
                else (_around(e, -1), _around(e, 1)))
        if e['number'] == 'offset':
            stages = len(ics.layout_nets(e['target'])[2])
            pair = tuple([v] * stages for v in pair)
        ends.append(pair)
    for combination in itertools.product(*ends):
        yield dict(zip((e['name'] for e in entries), combination))


def apply(circuit, entries, values):
    """A copy of the circuit with these values, and the temperature of the run (None: nominal)."""
    trial = circuit.model_copy(deep=True)
    parts = {p.id: p for p in trial.parts}
    temperature, numbers = None, {}
    for e in entries:
        value = values[e['name']]
        if e['number'] == 'temperature':
            temperature = value
        elif e['number'] == '':
            parts[e['part']].value = value
        elif e['number'] == 'offset':
            part = parts[e['part']]
            _, _, stages = ics.layout_nets(part)
            keys = part.pin_keys()
            for n, ((_, _, plus), volts) in enumerate(zip(stages, value), 1):
                key = keys[part.pins().index(plus)]
                net = f'mc{part.id.lower()}_{n}'
                setattr(part, key, net)
                trial.parts.append(Part(id=f'V{900000 + len(trial.parts)}', a=net, b=plus, value=volts))
        else:
            numbers.setdefault(e['part'], {})[e['number']] = value
    for ref, changed in numbers.items():
        part = parts[ref]
        family, found = _numbers(part)
        if 'idss' in changed:
            vto = changed.get('vto', found['vto'])
            changed['beta'] = changed.pop('idss') / vto ** 2
        found.update(changed)
        part.model = f'.model mc {family}(' + ' '.join(f'{k}={v:.17g}' for k, v in found.items()) + ')'
        part.provenance = part.provenance or 'Tolerance trial'
    return trial, temperature


def prepared(circuit, tolerances):
    parts = {p.id: p for p in circuit.parts}
    entries = specs(parts, tolerances)
    for e in entries:
        e['target'] = parts.get(e['part'])
    return entries


def declared(entries):
    return [{k: v for k, v in e.items() if k != 'target'} for e in entries]
