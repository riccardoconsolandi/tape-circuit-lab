"""Turret board: parts soldered between turrets, chassis parts wired to them.

A turret holds several leads and wires of one net. Tubes, transformers and controls
sit on the chassis, and each of their terminals lands on a turret by a wire. The
spacing check compares turret edges on different nets with a distance the user
enters. Wires, leads and part bodies are not part of it, and nothing here
certifies insulation, creepage or safety.
"""
from collections import defaultdict
from itertools import combinations
from math import ceil, dist

from .boards import MAX_TURRET_GAP
from .connectivity import Conductors, contacts, intended
from .packages import CATALOG, package_for

KIND = 'turretboard'
HAZARD = ('Hazard: on a turret board, check insulation, clearances, wire ratings and the chassis earth against '
          'the applicable standard. This layout is not a safety certification')
NO_CLEARANCE = ('Turret spacing not checked: enter the minimum distance in the board options, taken from the '
                'applicable standard')
CLEARANCE_SCOPE = ('The spacing check covers turret edges only: measure wires, leads, part bodies and the '
                   'chassis yourself')
# A part never bridges more turrets than this.
MAX_SPAN = 6
# Row counts tried when the user leaves the board size to the program.
ROWS = (2, 3, 4, 6, 8, 12, 16, 20, 28, 40, 60, 80)


def reach(layout, pkg, rotation, count):
    """Turret intervals a two-lead body needs, or an explanation when none is enough."""
    step = layout['pitch_mm'] * (layout['gap'] if rotation % 180 else 1)
    body = pkg['body_mm']
    need = (body[0] if body and count == 2 else 0) + layout['turret_mm']
    return max(1, ceil(need/step - 1e-9)), need, step


def place(p, layout, data, pkg, index):
    """Terminals of one part. Raises when it does not fit where asked."""
    order = pkg['pin_order']
    blocked = set(layout['unused'])
    if pkg['external']:
        pins = data.get('pins')
        if not isinstance(pins, dict) or set(pins) != set(order) or any(
                h not in layout['holes'] or h in blocked for h in pins.values()):
            raise ValueError(p.id+': terminal outside usable area')
        return dict(pins={k: pins[k] for k in order}, rotation=0, span=None, hole=pins[order[0]])
    rotation = data.get('rotation', 90)
    if type(rotation) is not int or rotation not in (0, 90, 180, 270):
        raise ValueError('Rotation must be 0, 90, 180 or 270 degrees')
    hole = data['hole']
    if hole not in layout['holes']:
        raise ValueError('Unknown placement hole')
    least, need, step = reach(layout, pkg, rotation, len(order))
    span = data.get('span') or least
    if type(span) is not int or not 1 <= span <= MAX_SPAN:
        raise ValueError(p.id+': lead span out of bounds')
    short = f'{p.id}: the body needs {need:.4g} mm between turret centres, not {{:.4g}} mm'
    if span < least:
        raise ValueError(short.format(span*step))
    x, y = layout['holes'][hole]
    dx, dy = {0: (1, 0), 90: (0, layout['gap']), 180: (-1, 0), 270: (0, -layout['gap'])}[rotation]
    pins = {}
    for i, terminal in enumerate(order):
        target = index.get((x+dx*span*i, y+dy*span*i))
        if not target or target in blocked:
            # One interval is too short for the body, and there is no room for more.
            raise ValueError(short.format(step) if least > 1 and span == least else
                             p.id+': terminal outside usable area')
        pins[terminal] = target
    return dict(pins=pins, rotation=rotation, span=span, hole=hole)


def body(layout, pl):
    """Rectangle of the body between its turrets, in pitch units."""
    points = [layout['holes'][h] for h in pl['pins'].values()]
    x, y = (sum(axis)/len(points) for axis in zip(*points))
    size = CATALOG[pl['package']]['body_mm'] or (6, 4)
    w, h = (side/layout['pitch_mm']/2 for side in size[:2])
    if pl['rotation'] % 180:
        w, h = h, w
    return (x-w, y-h, x+w, y+h)


def uses(layout):
    """Leads and wire ends on each turret."""
    count = defaultdict(int)
    for h in contacts(layout).values():
        count[h] += 1
    for pair in layout['jumpers']:
        for h in pair:
            count[h] += 1
    return count


def spacing(layout):
    """Turrets of separate conductors closer than the entered distance."""
    limit = layout['clearance_mm']
    if limit is None:
        return []
    graph, holes, pitch = Conductors(layout), layout['holes'], layout['pitch_mm']
    close = []
    for a, b in combinations(sorted(uses(layout)), 2):
        gap = dist(holes[a], holes[b])*pitch - layout['turret_mm']
        if gap < limit-1e-9 and graph.root(a) != graph.root(b):
            close.append((a, b, gap))
    return close


def problems(layout):
    """Checks that only this board needs."""
    found = []
    used = uses(layout)
    for i, pl in layout['placements'].items():
        if pl['external']:
            continue
        x0, y0, x1, y1 = body(layout, pl)
        for h in used:
            x, y = layout['holes'][h]
            if h not in pl['pins'].values() and x0 < x < x1 and y0 < y < y1:
                found.append(f'{i}: the body covers turret {h}, which is in use')
    limit = layout['clearance_mm']
    found += [f'Turrets {a} and {b} on different nets are {gap:.4g} mm apart, below the {limit:.4g} mm entered'
              for a, b, gap in spacing(layout)[:12]]
    return found


class Claims:
    """Which net holds each turret, and whether another may be claimed."""

    def __init__(self, circuit, layout):
        self.layout = layout
        labels = intended(circuit)
        self.net = {h: labels[t] for t, h in contacts(layout).items() if t in labels}
        self.load = uses(layout)
        limit = layout['clearance_mm']
        # Centre distance, in pitches, that two nets must keep.
        self.apart = 0 if limit is None else (limit+layout['turret_mm'])/layout['pitch_mm']
        self.blocked = set(layout['unused'])
        self.points = defaultdict(list)
        self.close, self.nearest = {}, defaultdict(dict)
        for h, net in self.net.items():
            self.points[net].append(layout['holes'][h])

    def free(self, hole, net):
        if hole in self.blocked:
            return False
        held = self.net.get(hole)
        if held is not None:
            return held == net
        if self.apart <= 0:
            return True
        if hole not in self.close:
            at = self.layout['holes'][hole]
            self.close[hole] = [h for h, q in self.layout['holes'].items() if dist(at, q) < self.apart-1e-9]
        return all(self.net.get(h, net) == net for h in self.close[hole])

    def distance(self, hole, net):
        known, points = self.nearest[net], self.points[net]
        if not points:
            return 0
        # Turrets are only ever added: compare with those added since the last answer.
        count, best = known.get(hole, (0, None))
        if count < len(points):
            at = self.layout['holes'][hole]
            fresh = min(dist(at, q) for q in points[count:])
            best = fresh if best is None else min(best, fresh)
            known[hole] = (len(points), best)
        return best

    def claim(self, hole, net):
        if hole not in self.net:
            self.net[hole] = net
            self.points[net].append(self.layout['holes'][hole])
        self.load[hole] += 1


# These stand behind the board, everything else in front of it.
BEHIND = ('tube', 'socket', 'transformer', 'electrolytic')


def land(p, claims, near=None, package_type=''):
    """Turrets for the wires of a chassis part: its nets first, then free turrets nearby."""
    layout, holes = claims.layout, claims.layout['holes']
    pins = {}
    for terminal, net in p.terminal_items():
        shared = [h for h, held in claims.net.items() if held == net and h not in claims.blocked]
        if shared:
            # Short wires on the side of the part, without crowding one turret.
            edge = 0 if package_type in BEHIND else max(y for _, y in holes.values())
            others = [holes[h][0] for h in pins.values()]
            middle = sum(others)/len(others) if others else None
            hole = min(shared, key=lambda h: (
                claims.load[h] + .3*abs(holes[h][1]-edge)
                + (0 if middle is None else .3*abs(holes[h][0]-middle)), holes[h], h))
        else:
            origin = holes[near] if near in holes else (0, 0)
            fitting = [h for h in holes if h not in claims.net and claims.free(h, net)]
            if not fitting:
                raise ValueError(f'Cannot place {p.id}. Check available space and pitch. insufficient space')
            hole = min(fitting, key=lambda h: (dist(origin, holes[h]), holes[h]))
        claims.claim(hole, net)
        pins[terminal] = hole
    return pins


def apart(claims, wanted):
    """The turrets of one part must also keep their distance from each other."""
    holes = claims.layout['holes']
    return all(a == b or dist(holes[g], holes[h]) >= claims.apart-1e-9
               for (g, a), (h, b) in combinations(wanted, 2))


def sizes(circuit, opts, data, packages):
    """Boards to try. What the user entered in `data` stays; the rest grows as needed."""
    gap = data.get('gap')
    if gap is None:
        lengths = [0.]
        for p in circuit.parts:
            pkg = package_for(p, packages.get(p.id))
            if not pkg['external'] and pkg['body_mm']:
                lengths.append(pkg['body_mm'][0])
        pitch = float(opts.get('pitch_mm', 10))
        turret = float(opts.get('turret_mm', 4))
        room = max(max(lengths)+2, opts.get('clearance_mm') or 0)+turret
        gap = min(MAX_TURRET_GAP, max(3, ceil(room/pitch - 1e-9)))
    rows = [data['rows']] if data.get('rows') else ROWS
    cols = data.get('cols') or 26
    # Two bodies between the same pair of rows never share a column: skip boards that cannot do.
    soldered = sum(len(pkg['pin_order']) == 2 and not pkg['external'] for pkg in
                   (package_for(p, packages.get(p.id)) for p in circuit.parts))
    rows = [n for n in rows if n <= 8 or n == rows[-1] or 2*(n-1)*cols >= soldered]
    return [dict(opts, rows=n, cols=cols, gap=gap, copies=1) for n in rows]


def trim(board, blank):
    """Drop the empty columns after the last turret in use."""
    last = max(board['holes'][h][0] for h in uses(board))
    small = blank(dict(board, cols=max(2, last+1),
                       unused=[h for h in board['unused'] if board['holes'][h][0] <= last]))
    return {**board, **{k: v for k, v in small.items() if k not in ('placements', 'jumpers', 'cuts', 'solders')}}
