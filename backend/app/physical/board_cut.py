"""Cut proposal for perfboard and stripboard, and the explicit crop that applies it.

Cuts always fall midway between two rows of holes, so the finished size is a whole
number of pitches and the remaining grid is a valid board. The proposal never edits
the layout. It is an estimate from stored geometry, not a certification: measure the
real board, its components and the tool kerf before cutting.
"""
from math import ceil, floor, isfinite

from .boards import KINDS, check_board, definition
from .connectivity import extract_physical_netlist
from .occupied_area import occupied_area
from .packages import CATALOG
from .placement import box, overlap

EPS = 1e-6
CUTTABLE = tuple(k for k in KINDS if k not in ('breadboard', 'turretboard'))


def _number(data, key, default, high):
    value = data.get(key, default)
    if isinstance(value, bool) or not isinstance(value, (int, float)) or not isfinite(value) \
            or not 0 <= value <= high:
        raise ValueError(f'{key} must be between 0 and {high} mm')
    return float(value)


def _crosses(a, z, area):
    """Whether the straight path a to z enters the rectangle (Liang-Barsky)."""
    low, high = 0.0, 1.0
    for axis in (0, 1):
        delta = z[axis] - a[axis]
        near, far = area[axis] - a[axis], area[axis + 2] - a[axis]
        if abs(delta) < EPS:
            if near >= 0 or far <= 0:
                return False
            continue
        first, last = sorted((near / delta, far / delta))
        low, high = max(low, first), min(high, last)
        if high - low < EPS:
            return False
    return True


def _warnings(layout):
    found = []

    def warn(code, items=()):
        found.append(dict(code=code, items=sorted(items)))
    bodies, missing, external, template = {}, [], [], []
    for name, pl in layout['placements'].items():
        package = CATALOG.get(pl.get('package')) or {}
        if pl.get('external'):
            external.append(name)
        elif not package.get('body_mm'):
            missing.append(name)
        else:
            bodies[name] = box(layout, pl)
            if package.get('verification_status') == 'template':
                template.append(name)
    if missing:
        warn('missing_dimensions', missing)
    if external:
        warn('external_parts', external)
        warn('undefined_wire_paths', external)
    if template:
        warn('indicative_dimensions', template)
    names = sorted(bodies)
    clash = [f'{a}/{z}' for i, a in enumerate(names) for z in names[i+1:] if overlap(bodies[a], bodies[z])]
    if clash:
        warn('overlapping_bodies', clash)
    crossing = set()
    for a, z in layout['jumpers']:
        for name, area in bodies.items():
            if not {a, z} & set(layout['placements'][name]['pins'].values()) and \
                    _crosses(layout['holes'][a], layout['holes'][z], area):
                crossing.add(f'{a}-{z}/{name}')
    if crossing:
        warn('jumper_crosses_body', crossing)
    return found, bodies


def _breadboard(layout):
    """A solderless board is chosen by size and never cut."""
    if layout['copies'] != 1:
        raise ValueError('Occupied area estimate requires a single board')
    used = {h for p in layout['placements'].values() for h in p['pins'].values()}
    used |= {h for pair in layout['jumpers'] for h in pair}
    if not used:
        return dict(empty=True, cuttable=False)
    rows = [layout['holes'][h][1] for h in used]
    count = max(rows) - min(rows) + 1
    rails = any(h.startswith(('L+', 'L-', 'R+', 'R-')) for h in used)
    presets = [size for size, available in ((170, 17), (400, 30), (830, 63))
               if count <= available and layout['cols'] == 10 and not (rails and size == 170)]
    return dict(empty=False, cuttable=False, occupied_rows=count, uses_rails=rails,
                compatible_presets=presets)


def propose(layout, data):
    check_board(layout)
    if layout['kind'] == 'turretboard':
        raise ValueError('A turret board is made to size: use its drilling template')
    if layout['kind'] == 'breadboard':
        return _breadboard(layout)
    report = occupied_area(layout)
    if report['empty']:
        return dict(empty=True, cuttable=True)
    pitch = layout['pitch_mm']
    margin = _number(data, 'margin_mm', pitch, 50)
    tolerance = _number(data, 'tolerance_mm', 1.0, 10)
    warnings, bodies = _warnings(layout)
    points = [layout['holes'][h] for pl in layout['placements'].values() for h in pl['pins'].values()]
    points += [layout['holes'][h] for key in ('jumpers', 'solders', 'cuts') for pair in layout[key] for h in pair]
    # Never cut closer than half a pitch to a hole in use.
    reach = max(margin / pitch, .5)
    keep, limited, beyond, spacing = [], [], [], []
    for axis, count in ((0, layout['cols']), (1, layout['rows'])):
        low, high = min(p[axis] for p in points), max(p[axis] for p in points)
        body_low = min((b[axis] for b in bodies.values()), default=low)
        body_high = max((b[axis + 2] for b in bodies.values()), default=high)
        first = floor(min(low - reach, body_low - margin / pitch) + .5 + EPS)
        last = ceil(max(high + reach, body_high + margin / pitch) - .5 - EPS)
        sides = ('left', 'right') if axis == 0 else ('top', 'bottom')
        if first < 0:
            limited.append(sides[0])
        if last > count - 1:
            limited.append(sides[1])
        if body_low < -.5 - EPS:
            beyond.append(sides[0])
        if body_high > count - .5 + EPS:
            beyond.append(sides[1])
        first, last = max(first, 0), min(last, count - 1)
        if axis == 0 and first == last:  # A board needs two columns.
            last, first = (last + 1, first) if last < count - 1 else (last, first - 1)
        keep += [first, last]
        spacing += [(low - first + .5) * pitch, (last + .5 - high) * pitch]
    x0, x1, y0, y1 = keep
    if limited:
        warnings.append(dict(code='margin_limited_by_board', items=limited))
    if beyond:
        warnings.append(dict(code='body_beyond_edge', items=beyond))
    if not (layout.get('validation') or {}).get('valid'):
        warnings.append(dict(code='layout_not_valid', items=[]))
    sides = [name for name, cut in (('left', x0 > 0), ('right', x1 < layout['cols'] - 1),
                                    ('top', y0 > 0), ('bottom', y1 < layout['rows'] - 1)) if cut]
    finished = [(x1 - x0 + 1) * pitch, (y1 - y0 + 1) * pitch]
    allowance = [tolerance * sum(s in sides for s in pair) for pair in (('left', 'right'), ('top', 'bottom'))]
    return dict(report, cuttable=True, keep=keep, cut_needed=bool(sides), cut_sides=sides,
                finished_columns=x1 - x0 + 1, finished_rows=y1 - y0 + 1, finished_mm=finished,
                rough_cut_mm=[a + b for a, b in zip(finished, allowance)],
                requested_margin_mm=margin, tolerance_mm=tolerance,
                hole_to_edge_mm=dict(zip(('left', 'right', 'top', 'bottom'), spacing)),
                outline_grid=[x0 - .5, y0 - .5, x1 + .5, y1 + .5],
                warnings=warnings, estimate=True)


def apply(layout, data):
    """Crop to a confirmed, still current proposal. Terminals, links and nets survive."""
    if layout['kind'] not in CUTTABLE:
        raise ValueError('A breadboard is never cut. Choose a compatible size instead')
    if data.get('confirm') is not True:
        raise ValueError('Confirm the board cut')
    plan = propose(layout, data)
    if plan['empty']:
        raise ValueError('Place parts before cutting the board')
    if data.get('keep') != plan['keep']:
        raise ValueError('Cut proposal out of date. Ask for a new one')
    if not plan['cut_needed']:
        raise ValueError('The board already has the proposed size')
    x0, x1, y0, y1 = plan['keep']
    names = {hole: chr(65 + x - x0) + str(y - y0 + 1) for hole, (x, y) in layout['holes'].items()
             if x0 <= x <= x1 and y0 <= y <= y1}
    new = dict(layout)
    new.update(definition(dict(layout, cols=x1 - x0 + 1, rows=y1 - y0 + 1,
                               unused=[names[h] for h in layout['unused'] if h in names])))
    for key in ('jumpers', 'solders', 'cuts'):
        new[key] = [[names[h] for h in pair] for pair in layout[key]]
    new['placements'] = {
        ref: dict(pl, hole=names[pl['hole']], pins={k: names[h] for k, h in pl['pins'].items()})
        for ref, pl in layout['placements'].items()}
    new.pop('highlight', None)
    if extract_physical_netlist(new) != extract_physical_netlist(layout):
        raise ValueError('The cut would change a connection. Nothing was modified')
    return new
