"""Changes to the assembly that lower the hum, each one computed, best first.

Every idea is a small edit of the options of `hum`. It is simulated alone, then the
useful ones are added one by one and kept only while the hum goes down. An idea never
touches the protective earth, and the schematic only as a suggestion of its own.
"""
from concurrent.futures import ThreadPoolExecutor
import copy
import math

from .hum import Network, analyze as analyze_hum, board_ground, measure, rms
from .core import Circuit
from .spice import check_cancel
from .stray import AXES, flux

THICK_MM2 = 2.5
TWIST_MM = 20
APART_MM = 30
AWAY_MM = 100
WORTH = .02         # a smaller change says nothing on a real assembly
RESERVOIR = 4.7e-6  # farads: from here a capacitor to ground can be a supply filter
CAPACITORS = 4


def copper(options):
    """Wires whose length counts; the others, such as a cable shield, are given by their resistance."""
    return [w for w in options.get('wires', []) if not w.get('ohms')]


def star(circuit, network, options):
    """Every ground terminal with its own wire to one point, or None when that is so already."""
    wires, board = copper(options), network.setup.board
    renamed = {}
    if board:
        terminals, tracks = board_ground(circuit, board)
        # Several terminals can share a hole. The input keeps the chassis and the cable that comes in.
        apart, mains = options.get('terminals', {}), network.setup.mains
        terminals = dict(sorted(terminals.items(), key=lambda x: (
            x[0] not in apart, x[0][0] not in 'VG' or x[0].split('.')[0] in mains, x[0])))
        for t, hole in terminals.items():
            renamed.setdefault(hole, t.replace('.', '_').lower())
        length = max((math.dist(circuit.layouts[board.kind]['holes'][a.upper()], circuit.layouts[board.kind]['holes'][b.upper()])
                      for a in terminals.values() for b in terminals.values()), default=0)
        length = math.ceil(length*circuit.layouts[board.kind]['pitch_mm']) or 1
        area, points = board.area_mm2, [t.replace('.', '_').lower() for t in terminals]
        placed = {t: t.replace('.', '_').lower() for t in terminals}
    else:
        if not wires:
            return None
        ends = [{w['a'], w['b']} for w in wires]
        if set.intersection(*ends):
            return None
        points, placed = [], {}
        for w in wires:
            points += [p for p in (w['a'], w['b']) if p not in points]
        length, area = max(w['length_mm'] for w in wires), wires[0].get('area_mm2', .5)
    if len(points) < 3:
        return None
    new = copy.deepcopy(options)
    new.pop('board', None)
    new['terminals'] = {**placed, **options.get('terminals', {})}
    kept = [w for w in new.get('wires', []) if w.get('ohms')]
    new['wires'] = [dict(a=p, b='star', length_mm=length, area_mm2=area) for p in points]+kept
    if board:
        # Points named after holes take the name of the terminal in that hole.
        known = {*points, *(w[k] for w in kept for k in 'ab' if w[k] in options.get('terminals', {}).values())}

        def at(point):
            return renamed.get(point, point if point in known else 'star')

        for w in kept:
            w.update(a=at(w['a']), b=at(w['b']))
        for j in new.get('joins', []):
            j['point'] = at(j['point'])
        for c in new.get('cables', []):
            if c.get('ground'):
                c['ground'] = at(c['ground'])
            if c.get('shield'):
                c['shield']['point'] = at(c['shield']['point'])
        if new.get('heater'):
            new['heater']['point'] = at(new['heater']['point'])
        if new.get('reference'):
            new['reference'] = at(new['reference'])
    return new, length


def turned(setup, i, axis):
    """Size of the flux in all loops with one transformer along another axis."""
    others = [t if k != i else t.model_copy(update=dict(axis=axis)) for k, t in enumerate(setup.transformers)]
    return math.sqrt(sum(flux(others, p)**2 for p in setup.pickups))


def change(circuit, options, idea):
    """The options with one idea applied, or None when it no longer changes anything."""
    kind, i, new = idea['kind'], idea.get('index'), copy.deepcopy(options)
    if kind == 'star':
        found = star(circuit, Network(circuit, options, idea['probe']), options)
        return found and found[0]
    if kind == 'thicker_wires':
        for w in copper(new)+([new['board']] if new.get('board') else []):
            w['area_mm2'] = max(w.get('area_mm2', .5), idea['area_mm2'])
    elif kind == 'join_resistor':
        new['joins'][i].update(ohms=10, farads=1e-7)
    elif kind == 'twist_heater':
        new['heater']['pitch_mm'] = idea['pitch_mm']
    elif kind == 'balance_heater':
        new['heater']['reference'] = 'centre'
    elif kind == 'cable_apart':
        new['cables'][i]['distance_mm'] = idea['distance_mm']
    elif kind == 'cable_shield':
        c = new['cables'][i]
        c['shield'] = dict(point=c.get('ground') or idea['point'])
    elif kind == 'turn_transformer':
        new['transformers'][i]['axis'] = idea['axis']
    elif kind == 'move_transformer':
        new['transformers'][i]['at'] = idea['at']
    return new


def ideas(circuit, probe, options):
    """What a builder could try here. Only things the options describe can be changed."""
    network = Network(circuit, options, probe)
    s, without = network.setup, set(network.setup.without)
    found = []
    if 'ground_wiring' not in without:
        if star_now := star(circuit, network, options):
            found.append(dict(kind='star', probe=probe, length_mm=star_now[1]))
        areas = [w.get('area_mm2', .5) for w in copper(options)]+([s.board.area_mm2] if s.board else [])
        if areas and min(areas) < THICK_MM2:
            found.append(dict(kind='thicker_wires', area_mm2=THICK_MM2))
    if 'earth_loop' not in without and len(s.chassis) > 1:
        near = {p for w in network.wires if not w.ohms for p in (w.a, w.b)}
        for i, j in enumerate(s.joins):
            # The other device keeps its own connection: it is not ours to change.
            if not j.ohms and j.point in near and s.chassis[j.chassis].protection == 'earth':
                found.append(dict(kind='join_resistor', index=i, chassis=j.chassis))
    if s.heater and any(c.beside == 'heater' for c in s.cables):
        if not s.heater.pitch_mm:
            found.append(dict(kind='twist_heater', pitch_mm=TWIST_MM))
        if s.heater.reference == 'side':
            found.append(dict(kind='balance_heater'))
    for i, c in enumerate(s.cables):
        found.append(dict(kind='cable_apart', index=i, end=c.end, beside=c.beside,
                          distance_mm=min(10000, max(APART_MM, 3*c.distance_mm))))
        if not c.shield:
            found.append(dict(kind='cable_shield', index=i, end=c.end, beside=c.beside, point=network.reference))
    if s.pickups:
        middle = [sum(p.at[k] for p in s.pickups)/len(s.pickups) for k in range(3)]
        for i, t in enumerate(s.transformers):
            sizes = {k: turned(s, i, k) for k in AXES}
            axis = min(sizes, key=sizes.get)
            if sizes[axis] < .9*math.sqrt(sum(x*x for x in network.loops)):
                found.append(dict(kind='turn_transformer', index=i, axis=axis))
            offset = [t.at[k]-middle[k] for k in range(3)]
            far = max(range(3), key=lambda k: abs(offset[k]))
            at = [round(x+(math.copysign(AWAY_MM, offset[far]) if k == far else 0), 3) for k, x in enumerate(t.at)]
            found.append(dict(kind='move_transformer', index=i, at=at, by_mm=AWAY_MM))
    if s.mains:
        filters = sorted((p for p in circuit.parts if p.id[0] == 'C' and '0' in p.pins()
                          and isinstance(p.value, (int, float)) and p.value >= RESERVOIR), key=lambda p: -p.value)
        found += [dict(kind='larger_capacitor', id=p.id, farads=2*p.value, before_F=p.value) for p in filters[:CAPACITORS]]
    return found


def with_capacitor(circuit, idea):
    data = circuit.model_dump()
    # A board holds the old part; its positions do not enter this calculation.
    for p in data['parts']:
        if p['id'] == idea['id']:
            p['value'] = idea['farads']
    return Circuit.model_validate(data)


def analyze(circuit, probe, options, cancel=None):
    # The signal says nothing about a change: its run is the slowest one.
    given, options = options, {k: v for k, v in options.items() if k not in ('trace', 'signal')}
    now = analyze_hum(circuit, probe, options, cancel)
    found = ideas(circuit, probe, options)
    noise = now['numerical_floor_V']

    def hum(new, made=circuit):
        """None for a change that cannot be built, such as wires that would touch."""
        try:
            return rms(measure(Network(made, new, probe), cancel)['hum'])
        except ValueError:
            check_cancel(cancel)
            return None

    def alone(idea):
        if idea['kind'] == 'larger_capacitor':
            return hum(options, with_capacitor(circuit, idea))
        new = change(circuit, options, idea)
        return None if new is None else hum(new)

    def better(value, than):
        return value is not None and than-value > max(3*noise, WORTH*than)

    with ThreadPoolExecutor(4) as pool:
        sizes = list(pool.map(alone, found))
    check_cancel(cancel)
    tried = [dict({k: v for k, v in idea.items() if k != 'probe'}, hum_V=size, helps=better(size, now['hum_V']),
                  schematic=idea['kind'] == 'larger_capacitor')
             for idea, size in zip(found, sizes) if size is not None]
    order = sorted((i for i, size in enumerate(sizes) if better(size, now['hum_V'])
                    and found[i]['kind'] != 'larger_capacitor'), key=lambda i: sizes[i])
    chosen, best, level = [], options, now['hum_V']
    for i in order:
        new = change(circuit, best, found[i])
        size = None if new is None else sizes[i] if not chosen else hum(new)
        if better(size, level):
            chosen.append(i)
            best, level = new, size
    together = None
    if chosen:
        after = analyze_hum(circuit, probe, best, cancel)
        # Less hum with larger causes would only be a lucky cancellation.
        lucky = sum(c['rms_V'] for c in after['causes']) > 1.02*sum(c['rms_V'] for c in now['causes'])
        together = dict(result=after, options={**best, **{k: given[k] for k in ('signal',) if k in given}}, lucky=lucky,
                        changes=[{k: v for k, v in found[i].items() if k != 'probe'} for i in chosen])
    return dict(mode='hum_advice', probe=probe, now=now, together=together,
                ideas=sorted(tried, key=lambda x: x['hum_V']), warnings=now['warnings'])
