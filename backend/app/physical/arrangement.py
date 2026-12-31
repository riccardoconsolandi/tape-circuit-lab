"""Compact rectangular arrangement on perfboard, stripboard and breadboard.

Parts fill a rectangle row after row, tallest first, so that nothing is left
half empty. Parts with the same body then trade places while that shortens
their connections, which leaves the occupied area untouched. Everything is
deterministic. It is a heuristic, not a proof of the smallest board.
"""
from collections import defaultdict
from math import ceil, sqrt

from .connectivity import intended
from .packages import package_for
from .placement import box, placement
from .selection import body_size, needs

# Rectangles between these proportions (width over height) are tried.
NARROW, WIDE = .6, 1.7
# A net with more pins than this is spread everywhere: it does not steer a trade.
STEERING = 16
# Each part looks for a better place at most among this many, for this many rounds.
NEARBY, ROUNDS = 12, 12
# Rectangles this much larger than the smallest still compete on wire length, this many at most.
SLACK, FINALISTS = .12, 4
# Parts in one group on large boards.
BANDS = (32, 64)


def bodies(circuit, board):
    """Length and width in mm to keep free for each part."""
    wanted, chosen = needs(circuit), board.get('packages', {})
    return {p.id: body_size(p, package_for(p, board['placements'].get(p.id, {}).get('package') or chosen.get(p.id))
                            ['package_id'], wanted.get(p.id)) for p in circuit.parts}


def footprint(part, board, rotation, index, size):
    """Width and height, in pitches, of a part laid with this rotation; None when it never fits."""
    key = board.get('packages', {}).get(part.id)
    for hole in board['holes']:
        try:
            x0, y0, x1, y1 = box(board, placement(part, board, dict(hole=hole, rotation=rotation, package=key), index), size)
        except ValueError:
            continue
        return x1-x0, y1-y0
    return None


def in_circuit_order(parts):
    """Each part follows the one it shares most nets with, ground excluded."""
    nets = {p.id: {n for _, n in p.terminal_items()}-{'0'} for p in parts}
    left, seen, ordered = list(parts), set(), []
    while left:
        best = max(left, key=lambda p: len(nets[p.id] & seen))
        left.remove(best)
        ordered.append(best)
        # Recent nets matter most: the chain follows the signal.
        seen = nets[best.id] | (seen if len(seen) < 12 else set())
    return ordered


def plan(circuit, board, rotation, index, body):
    """Orders of the parts and widths worth trying; without a width, diagonally from the corner."""
    sizes, shapes = {}, {}
    for p in circuit.parts:
        if p.id in board['placements']:
            continue
        shape = (package_for(p, board.get('packages', {}).get(p.id))['package_id'], tuple(p.pin_keys()),
                 tuple(body[p.id] or ()))
        if shape not in shapes:
            shapes[shape] = footprint(p, board, rotation, index, body[p.id]) or (1, 1)
        sizes[p.id] = shapes[shape]
    chain = [p for p in in_circuit_order(circuit.parts) if p.id in sizes]
    def bands(count):
        """Tallest first within groups of parts that follow each other in the circuit."""
        return [p for at in range(0, len(chain), count) for p in sorted(
            chain[at:at+count], key=lambda p: (-round(sizes[p.id][1], 2), -round(sizes[p.id][0], 2)))]

    # One group closes the rectangle best; on a large board several keep neighbours close.
    orders = [bands(max(1, len(chain)))]+[bands(n) for n in BANDS if len(chain) >= 2*n]
    cols = board['cols']
    if board['kind'] == 'breadboard':
        # Its rows are contacts already: what matters is the order along them.
        return [(circuit.parts, None), (chain, None), (chain, cols)]
    if board['copies'] > 1:
        return [(order, cols) for order in orders]
    area = sum(w*h for w, h in sizes.values())
    widest = ceil(max((w for w, _ in sizes.values()), default=1))
    low = max(widest, int(sqrt(area*NARROW)))
    # A little more than the bare area: rows of unequal parts never close perfectly.
    high = max(low, ceil(sqrt(area*1.25*WIDE)))
    step = max(1, (high-low)//9)
    widths = sorted({min(cols, w) for w in range(low, high+step, step)} | {cols})
    return [(order, w) for order in orders for w in widths]


def occupied(board):
    """Sides of the rectangle around every pin on the board."""
    points = [board['holes'][h] for pl in board['placements'].values() for h in pl['pins'].values()]
    xs, ys = zip(*points)
    return max(xs)-min(xs)+1, max(ys)-min(ys)+1


def rank(board):
    """Smaller is better: the area, more so when the rectangle is a thin strip."""
    w, h = occupied(board)
    ratio = max(w/h, h/w)
    return w*h*(1+.25*max(0, ratio-WIDE))


def trade(circuit, board, fixed, index, check, body):
    """Swap parts with equal bodies, or turn a two-lead part round, while the wires get shorter.

    Returns the estimated length left.
    """
    holes, labels = board['holes'], intended(circuit)
    parts = {p.id: p for p in circuit.parts}
    along = 0 if board['direction'] == 'horizontal' else 1
    # Copper already joins the holes of a strip: distance along it costs little.
    weight = [1., 1.]
    if board['kind'] == 'stripboard':
        weight[along] = .35
    elif board['kind'] == 'breadboard':
        weight[0] = .35
    movable = [i for i in board['placements'] if i not in fixed]
    shape = {i: (pl['package'], tuple(pl['pin_order']), tuple(body[i] or ())) for i, pl in board['placements'].items()}
    alike = defaultdict(list)
    for i in movable:
        alike[shape[i]].append(i)
    spot, pins, members = {}, {}, defaultdict(list)
    for i, pl in board['placements'].items():
        spot[i] = tuple(holes[pl['pins'][k]] for k in pl['pin_order'])
        pins[i] = [labels[f'{i}.{k}'] for k in pl['pin_order']]
        for at, net in enumerate(pins[i]):
            members[net].append((i, at))
    steering = {n for n, m in members.items() if 1 < len(m) <= STEERING}

    def spans(net):
        xs, ys = zip(*(spot[i][at] for i, at in members[net]))
        return weight[0]*(max(xs)-min(xs)), weight[1]*(max(ys)-min(ys))

    def length(extents):
        # Add each axis separately, in the same order as the trade score.
        total = 0.
        for x, y in extents:
            total += x
            total += y
        return total

    extents = {n: spans(n) for n in steering}
    part_nets = {i: steering.intersection(pins[i]) for i in movable}
    for _ in range(ROUNDS):
        changed = False
        for i in movable:
            check()
            mine = part_nets[i]
            if not mine:
                continue
            if len(spot[i]) == 2:
                before = length(extents[n] for n in mine)
                spot[i] = spot[i][::-1]
                after = {n: spans(n) for n in mine}
                if length(after.values()) < before-1e-9:
                    extents.update(after)
                    changed = True
                else:
                    spot[i] = spot[i][::-1]
            pull = [spot[j][at] for n in mine for j, at in members[n] if j != i]
            if not pull or len(alike[shape[i]]) < 2:
                continue
            x, y = (sorted(q[axis] for q in pull)[len(pull)//2] for axis in (0, 1))
            near = sorted((abs(spot[j][0][0]-x)+abs(spot[j][0][1]-y), j) for j in alike[shape[i]] if j != i)
            for _, j in near[:NEARBY]:
                nets = mine | part_nets[j]
                before = length(extents[n] for n in nets)
                spot[i], spot[j] = spot[j], spot[i]
                after = {n: spans(n) for n in nets}
                if length(after.values()) < before-1e-9:
                    extents.update(after)
                    changed = True
                else:
                    spot[i], spot[j] = spot[j], spot[i]
        if not changed:
            break
    # Holes and rotations travel with the spot, whoever took it.
    origin = {frozenset(map(tuple, (holes[h] for h in pl['pins'].values()))): pl
              for pl in board['placements'].values()}
    for i in movable:
        old = origin[frozenset(map(tuple, spot[i]))]
        rotation, hole = old['rotation'], old['hole']
        here = [tuple(holes[old['pins'][k]]) for k in old['pin_order']]
        if here != [tuple(q) for q in spot[i]]:
            rotation, hole = (rotation+180) % 360, index[tuple(spot[i][0])]
        new = placement(parts[i], board, dict(hole=hole, rotation=rotation, span=old['span'],
                                              package=shape[i][0]), index)
        board['placements'][i] = new
    return length(extents.values())
