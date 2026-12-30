"""Tidy schematic positions. Only x, y and vertical change, never a net or value.

Columns follow the signal: the number of parts between a net and the input
source. Rows follow the role: parts on a supply above, parts in the signal line
in the middle, parts returning to ground below. Which voltage source is a supply
is a guess from its value, used for placement only.
"""
from collections import deque
from math import ceil, sqrt

from .areas import around, holds

COLUMN, ROW = 220, 180
# A schematic wider than this many columns continues below, like lines of text.
WIDEST, BAND = 40, 3*180+120
LEFT, TOP = 120, 120
ABOVE, LINE, BELOW = 0, 1, 2


def _supplies(parts):
    """Ground-referred voltage sources of 3 V or more, unless it is the only one."""
    sources = [p for p in parts if p.id[0] == 'V' and '0' in (p.a, p.b)]
    supplies = [p for p in sources if abs(p.value) >= 3]
    if len(supplies) == len(sources) and len(supplies) == 1:
        return []
    return supplies


def _net_distance(parts, start, stop):
    """Breadth-first distance in parts from the start nets, not through stop nets."""
    distance = {net: 0 for net in start}
    queue = deque(start)
    while queue:
        net = queue.popleft()
        for part in parts:
            pins = part.pins()
            if net not in pins:
                continue
            for other in pins:
                if other not in distance and other not in stop:
                    distance[other] = distance[net]+1
                    queue.append(other)
    return distance


def arrange(circuit):
    """Return a copy of the circuit with deterministic, non-overlapping positions.

    With areas, the parts of each are tidied as one block and the area is fitted to
    it, so nothing strays out. A part in two areas belongs to the smaller one.
    """
    if not circuit.areas:
        return _arrange(circuit)
    groups = [[] for _ in circuit.areas]
    loose = []
    for part in circuit.parts:
        inside = [i for i, a in enumerate(circuit.areas) if holds(a, part)]
        if inside:
            groups[min(inside, key=lambda i: circuit.areas[i].width*circuit.areas[i].height)].append(part)
        else:
            loose.append(part)
    # Left to right and top to bottom, as the user had them.
    order = sorted(range(len(groups)), key=lambda i: (circuit.areas[i].y//BAND, circuit.areas[i].x))
    moved, areas = {}, list(circuit.areas)
    x, y, tallest = 40, 40, 0
    for index in [*order, None]:
        parts = loose if index is None else groups[index]
        if parts:
            tidy = _arrange(circuit.model_copy(update=dict(parts=parts, areas=[]))).parts
            box = around(tidy)
        elif index is not None:
            tidy, box = [], dict(x=0, y=0, width=areas[index].width, height=areas[index].height)
        else:
            continue
        if x > 40 and x+box['width'] > WIDEST*COLUMN//4:
            x, y, tallest = 40, y+tallest+60, 0
        shift = x-box['x'], y-box['y']
        moved.update({p.id: p.model_copy(update=dict(x=p.x+shift[0], y=p.y+shift[1])) for p in tidy})
        if index is not None:
            areas[index] = areas[index].model_copy(update=dict(box, x=x, y=y))
        x, tallest = x+box['width']+60, max(tallest, box['height'])
    return circuit.model_copy(update=dict(parts=[moved[p.id] for p in circuit.parts], areas=areas))


def _arrange(circuit):
    parts = list(circuit.parts)
    supplies = _supplies(parts)
    rails = {net for p in supplies for net in (p.a, p.b) if net != '0'}
    reference = rails | {'0'}
    inputs = [p for p in parts if p.id[0] in 'VIG' and p not in supplies]
    start = sorted({net for p in inputs for net in p.pins() if net not in reference})
    if not start:
        start = sorted({net for p in parts for net in p.pins() if net not in reference})[:1]
    distance = _net_distance(parts, start, reference)
    last = max(distance.values(), default=0)

    def place(part):
        if part in inputs:
            return 0, LINE
        if part in supplies:
            return 0, ABOVE
        signal = [distance[net] for net in part.pins() if net in distance]
        column = 1+(min(signal) if signal else last+1)
        if len(part.pins()) == 2 and rails & set(part.pins()):
            return column, ABOVE
        if len(part.pins()) == 2 and '0' in part.pins():
            return column, BELOW
        return column, LINE

    cells = {}
    for part in parts:
        cells.setdefault(place(part), []).append(part)
    # A column with several parts in one row grows sideways, keeping rows aligned.
    widths = {}
    for (column, _), members in cells.items():
        widths[column] = max(widths.get(column, 1), len(members))
    offsets, total = {}, 0
    for column in sorted(widths):
        offsets[column] = total
        total += widths[column]

    line = total if total <= WIDEST else max(24, ceil(sqrt(total*1.6*BAND/COLUMN)))
    moved = {}
    for (column, row), members in cells.items():
        for index, part in enumerate(members):
            two = len(part.pins()) == 2
            band, slot = divmod(offsets[column]+index, line)
            moved[part.id] = part.model_copy(update=dict(
                x=LEFT+COLUMN*slot, y=TOP+ROW*row+BAND*band,
                vertical=two and bool(reference & set(part.pins()))))
    return circuit.model_copy(update=dict(parts=[moved[p.id] for p in parts]))
