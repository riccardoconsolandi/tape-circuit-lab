"""Which catalog parts suit each component, from the nominal DC operating point.

The margins are this project's design choices, not datasheet limits: a rating of at least 1.5 times
the voltage and twice the dissipation, 1.25 times the current. A part touching a node above
HIGH_NODE_V is rated for the whole supply, which reaches it while tubes are cold.
A source feeding a rectifier is taken as a winding given in RMS volts: the diodes are asked to
block twice its peak and the supply to stand the peak. Multipliers beyond a doubler are not seen.
Signals, transients and temperature derating are not included.
"""
from functools import lru_cache
import math

from ..core import Part
from ..engine import time_budget
from .packages import CATALOG, package_for

VOLTAGE_MARGIN, POWER_MARGIN, CURRENT_MARGIN = 1.5, 2.0, 1.25
# Above any of these a part needs a datasheet rating.
SAFE_SPAN_V, SAFE_PART_W, HIGH_NODE_V = 24.0, 0.25, 60.0
# More direct current than this in the primary means the stage is not push-pull.
UNBALANCED_A = 0.001
# A hard circuit can keep ngspice busy for minutes, and the board must not wait for it.
CURRENT_SECONDS = 20
# Which rating of the package must cover which need, per designator letter.
_LIMITS = {
    'R': (('voltage_V', 'voltage_V'), ('power_W', 'power_W')),
    'C': (('voltage_V', 'voltage_V'),),
    'D': (('VR_V', 'voltage_V'), ('IF_A', 'current_A')),
    'Q': (('VCEO_V', 'voltage_V'), ('IC_A', 'current_A')),
    'M': (('VDSS_V', 'voltage_V'), ('ID_A', 'current_A')),
}
_REQUIRED = {'R': ('voltage_V', 'power_W'), 'C': ('voltage_V',), 'D': ('VR_V',), 'Q': ('VCEO_V',), 'M': ('VDSS_V',)}
# Only parts whose model says nothing about the body are chosen automatically.
AUTOMATIC = 'RCD'
# Above this value the size of a capacitor changes too much for a generic body.
GENERIC_F = 1e-6


def _rectifier(circuit):
    """What the windings above SAFE_SPAN_V at their peak do to the parts of a rectifier.

    Returns (reverse volts per diode, floor volts per component on the rectified supply,
    circuits with the windings held at each crest). A diode blocks twice the peak after a
    half-wave, centre-tapped or doubling rectifier, so every one is asked for that. A DC supply
    with a series diode looks the same and gets the same, larger, rating.
    """
    volts, pumped, moved = {}, set(), {}

    def drive(source, a, b, value):
        for node in (a, b):
            if node != '0' and abs(value) * math.sqrt(2) > SAFE_SPAN_V:
                volts[node] = max(volts.get(node, 0), abs(value) * math.sqrt(2))
                moved.setdefault(node, set()).add(source)

    sources = [p for p in circuit.parts if p.id[0] == 'V']
    windings = {}
    for v in sources:
        drive(v.id, v.a, v.b, v.value)
        for f in circuit.parts:
            if f.id[0] != 'F':
                continue
            if {v.a, v.b} == {f.a, f.b}:
                windings[f.id] = (v, f.c, f.d, f.turns_ratio * (1 if v.a == f.a else -1))
            elif {v.a, v.b} == {f.c, f.d}:
                windings[f.id] = (v, f.a, f.b, (1 if v.a == f.c else -1) / f.turns_ratio)
    for v, a, b, ratio in windings.values():
        drive(v.id, a, b, v.value * ratio)

    def spread(reached, kinds, on_step=None):
        """Carry the largest value of each component's nodes to the others, ground excluded."""
        links = [p for p in circuit.parts if p.id[0] in kinds or p.id[0] == 'R' and p.value <= 1000]
        grown = True
        while grown:
            grown = False
            for p in links:
                nodes = [n for _, n in p.terminal_items() if n != '0']
                top = max((reached.get(n, 0) for n in nodes), default=0)
                for n in nodes:
                    if reached.get(n, 0) < top:
                        reached[n], grown = top, True
                        if on_step:
                            on_step(p, nodes, n)

    def step(part, nodes, new):
        if part.id[0] == 'C' or pumped & set(nodes):
            pumped.add(new)  # A capacitor in the feed: the doubler's.
        moved.setdefault(new, set()).update(*(moved.get(n, ()) for n in nodes))

    # A fuse, a switch, a meter, a choke, a small resistor or a doubler's capacitor may sit between.
    spread(volts, 'CLSN', step)
    diodes = [p for p in circuit.parts if p.id[0] == 'D'
              and not p.model.strip().lower().startswith(('led', 'zener', '.model led_library ', '.model zener_library '))]
    fed = {p.id: 2 * max(volts.get(p.a, 0), volts.get(p.b, 0)) for p in diodes}
    fed = {i: v for i, v in fed.items() if v}
    supply, feeding = {}, set()
    for p in diodes:
        if p.id in fed:
            level = fed[p.id] if pumped & {p.a, p.b} else fed[p.id] / 2
            for n in (p.a, p.b):
                feeding |= moved.get(n, set())
                if n != '0':
                    supply[n] = max(supply.get(n, 0), level)
    spread(supply, 'DLSN')
    floor = {p.id: max(supply.get(n, 0) for _, n in p.terminal_items())
             for p in circuit.parts if p.id[0] == 'C'}
    crests = []
    for sign in (1, -1) if fed else ():
        parts = []
        for p in circuit.parts:
            if p.id in feeding:
                p = p.model_copy(update=dict(value=p.value * math.sqrt(2) * sign))
            if p.id in windings and windings[p.id][0].id in feeding:
                v, a, b, ratio = windings[p.id]
                p = Part(id='V' + str(900 + len(parts)), a=a, b=b,
                         value=v.value * ratio * math.sqrt(2) * sign)
            parts.append(p)
        crests.append(parts)
    return fed, floor, crests


@lru_cache(maxsize=32)
def _needs(part_json):
    from ..audio_parts import default_drive, rest
    from ..core import Circuit
    from ..spice import simulate
    from ..analysis import measure

    circuit = Circuit(parts=[Part.model_validate_json(payload) for payload in part_json])
    try:
        op = simulate(circuit, 'op', circuit.nodes()[0])
        voltages = dict(zip(op['nodes'], op['rows'][0][1:], strict=True))
        voltages['0'] = 0.0
        drive = default_drive(circuit.parts)
        with time_budget(CURRENT_SECONDS) as late:
            try:
                stats = measure(circuit, 'power', circuit.nodes()[0], {
                    'waveform': 'sine', 'amplitude': 0, 'offset': rest(drive),
                    'stop': 0.0001, 'maxstep': 0.00001
                }, late)['components']
            except ValueError:
                if not late.is_set():
                    raise
                # The voltages still choose a package; the rating screen says what it could not check.
                stats = {}
    except (ValueError, KeyError, IndexError, TypeError, OverflowError, StopIteration, OSError):
        return {}
    span = max(voltages.values()) - min(voltages.values())
    rectifiers, floor, crests = _rectifier(circuit)
    peak = max(rectifiers.values(), default=0) / 2
    crest_volts = {}
    for parts in crests:
        try:
            held = Circuit(parts=parts)
            op = simulate(held, 'op', held.nodes()[0])
        except (ValueError, KeyError, IndexError, OverflowError, OSError):
            continue  # The floor below still applies.
        level = dict(zip(op['nodes'], op['rows'][0][1:], strict=True), **{'0': 0.0})
        for p in circuit.parts:
            nodes = [level.get(n, 0) for _, n in p.terminal_items()]
            crest_volts[p.id] = max(crest_volts.get(p.id, 0), max(nodes) - min(nodes))
    needs = {}
    for p in circuit.parts:
        nodes = [voltages[n] for _, n in p.terminal_items()]
        across = max(nodes) - min(nodes)
        power = abs(stats.get(p.id, {}).get('mean_W', 0))
        volts = across * VOLTAGE_MARGIN
        if span > HIGH_NODE_V and max(abs(v) for v in nodes) > HIGH_NODE_V:
            volts = max(volts, span, peak)
        volts = max(volts, rectifiers.get(p.id, 0), floor.get(p.id, 0), crest_volts.get(p.id, 0))
        needs[p.id] = dict(
            voltage_V=volts, power_W=power * POWER_MARGIN,
            current_A=abs(stats.get(p.id, {}).get('peak_A', 0)) * CURRENT_MARGIN,
            reverse=p.id[0] == 'C' and voltages[p.a] - voltages[p.b] < -1e-8,
            primary_A=stats.get(p.id, {}).get('terminal_peak_A', {}).get('a', 0) if p.id[0] == 'F' else 0,
            demanding=span > SAFE_SPAN_V or power >= SAFE_PART_W or volts > SAFE_SPAN_V * VOLTAGE_MARGIN
            or p.id in rectifiers)
    return needs


def needs(circuit):
    """Per component: the ratings a package should offer. Empty when the circuit cannot be solved."""
    return _needs(tuple(
        p.model_dump_json(exclude={'x', 'y', 'vertical', 'reversed', 'package'}) for p in circuit.parts))


def generic(part, key):
    """Whether this is a capacitor body with a made-up size: real ones depend on value and voltage."""
    return (part.id[0] == 'C' and not key.startswith('body:')
            and CATALOG[key]['verification_status'] != 'documented')


def offered(part):
    """Whether some documented body comes in this capacitor's value."""
    return any('C' in pkg['kind'] and pkg['verification_status'] == 'documented' and any(
        math.isclose(part.value, v, rel_tol=1e-6) for v in pkg['values'] or ()) for pkg in CATALOG.values())


def body_size(part, key, need):
    """Length and width to keep free, in mm.

    For a generic capacitor above GENERIC_F, the documented body of the next larger value and
    voltage, or the largest one: a value outside the datasheets never gets a smaller space.
    """
    own = CATALOG[key]['body_mm']
    if not generic(part, key) or part.value <= GENERIC_F:
        return own
    volts = (need or {}).get('voltage_V', 0)
    known = [(min(v for v in pkg['values'] if v >= part.value), pkg['body_mm'])
             for pkg in CATALOG.values()
             if pkg['package_type'] == 'electrolytic' and not pkg['external'] and pkg['values']
             and max(pkg['values']) >= part.value and pkg['ratings'].get('voltage_V', 0) >= volts]
    if known:
        nearest = min(value for value, _ in known)
        size = min((body for value, body in known if value == nearest), key=lambda b: b[0]*b[1])
    else:
        size = max((pkg['body_mm'] for pkg in CATALOG.values()
                    if pkg['package_type'] == 'electrolytic' and not pkg['external'] and pkg['values']),
                   key=lambda b: b[0]*b[1])
    return [max(own[0], size[0]), max(own[1], size[1]), own[2]]


def unmeasured(circuit, layout):
    """Large capacitors mounted with a generic body."""
    return [p.id for p in circuit.parts if p.value > GENERIC_F and p.id in layout['placements']
            and generic(p, layout['placements'][p.id]['package'])]


def suits(part, key, need):
    """Whether catalog entry `key` can take this component. `need` is one value of needs()."""
    try:
        pkg = package_for(part, key)
    except ValueError:
        return False
    # A generic body stands in only for values no datasheet covers, and only as an electrolytic.
    if generic(part, key) and part.value > GENERIC_F and (
            pkg['package_type'] != 'electrolytic' or offered(part)):
        return False
    if need is None:
        return True
    kind, ratings = part.id[0], pkg['ratings']
    if pkg['package_type'] == 'electrolytic' and need['reverse']:
        return False
    if pkg['push_pull'] and need['primary_A'] > UNBALANCED_A:
        return False
    if need['demanding'] and any(name not in ratings for name in _REQUIRED.get(kind, ())):
        return False
    return all(ratings[name] * (1 + 1e-8) >= need[wanted]
               for name, wanted in _LIMITS.get(kind, ()) if name in ratings)


def _preference(part, pkg):
    """Smallest documented body first; for capacitors the usual dielectric for the value comes first."""
    kinds = ('ceramic', 'film', 'electrolytic') if part.id[0] == 'C' and part.value <= 1e-9 else (
        'film', 'ceramic', 'electrolytic') if part.id[0] == 'C' and part.value <= 1e-6 else (
        'electrolytic', 'film', 'ceramic')
    if part.polarized:
        kinds = ('electrolytic', 'film', 'ceramic')
    family = kinds.index(pkg['package_type']) if pkg['package_type'] in kinds else 0
    size = [v or 0 for v in pkg['body_mm'] or (0, 0, 0)]
    return (pkg['external'], family, size[0] * size[1] * size[2], pkg['package_id'])


def unrated(circuit, layout):
    """Components mounted with a body that states no rating although the circuit calls for one."""
    wanted = needs(circuit)
    return [p.id for p in circuit.parts
            if wanted.get(p.id, {}).get('demanding') and p.id in layout['placements']
            and any(name not in CATALOG[layout['placements'][p.id]['package']]['ratings']
                    for name in _REQUIRED.get(p.id[0], ()))]


def underrated(circuit, layout):
    """(component, rated volts, wanted volts) for bodies too weak for a high-voltage circuit."""
    found, known = [], needs(circuit)
    for p in circuit.parts:
        need = known.get(p.id)
        if not need or need['voltage_V'] <= SAFE_SPAN_V * VOLTAGE_MARGIN or p.id not in layout['placements']:
            continue
        ratings = CATALOG[layout['placements'][p.id]['package']]['ratings']
        for name, wanted in _LIMITS.get(p.id[0], ()):
            if wanted == 'voltage_V' and name in ratings and ratings[name] * (1 + 1e-8) < need[wanted]:
                found.append((p.id, ratings[name], need[wanted]))
    return found


def recommend(circuit):
    """Packages for the components whose default body does not suit this circuit.

    Capacitors always get the datasheet body of their value when there is one.
    """
    wanted, chosen = needs(circuit), {}
    for part in circuit.parts:
        need = wanted.get(part.id)
        if part.id[0] not in AUTOMATIC or need is None:
            continue
        try:
            current = package_for(part)['package_id']
        except ValueError:
            current = None
        # Measurements of this very component beat another maker's datasheet body.
        if current and current == part.footprint:
            continue
        if current and suits(part, current, need) and not generic(part, current):
            continue
        fits = [pkg for key, pkg in CATALOG.items()
                if pkg['verification_status'] == 'documented' and suits(part, key, need)]
        if fits:
            chosen[part.id] = min(fits, key=lambda pkg: _preference(part, pkg))['package_id']
        elif part.id[0] == 'C' and part.value > GENERIC_F and not need['reverse']:
            chosen[part.id] = 'electrolytic'
    return chosen


def selection(circuit):
    """For the editor: what each component needs and which mountable entries offer it."""
    wanted = needs(circuit)
    result = {}
    for part in circuit.parts:
        fitting = []
        offered = []
        for key, pkg in CATALOG.items():
            if part.id[0] not in pkg['kind'] or not pkg['compatible']:
                continue
            offered.append(key)
            if suits(part, key, wanted.get(part.id)):
                fitting.append(key)
        need = wanted.get(part.id)
        result[part.id] = dict(suitable=fitting, hidden=len(offered) - len(fitting),
                               demanding=bool(need and need['demanding']),
                               voltage_V=need and need['voltage_V'], power_W=need and need['power_W'])
    return result
