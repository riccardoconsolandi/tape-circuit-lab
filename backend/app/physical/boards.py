"""Parametric teaching boards. All coordinates are in pitch units."""
from math import isfinite

KINDS = ('breadboard', 'perfboard', 'stripboard', 'turretboard')
# Rows of turrets stand this many pitches apart, at most.
MAX_TURRET_GAP = 10


def count(x, low, high):
    if type(x) is not int or not low <= x <= high:
        raise ValueError(f'Expected integer between {low} and {high}')
    return x


def millimetres(value, name, low, high):
    if isinstance(value, bool) or not isinstance(value, (int, float)) or not isfinite(value) or not low <= value <= high:
        raise ValueError(f'{name} must be {low}–{high} mm')
    return float(value)


def turret_board(data):
    """Turrets in rows. The pitch runs along a row; rows are `gap` pitches apart."""
    rows = count(data.get('rows', 2), 1, 20)
    cols = count(data.get('cols', 12), 2, 26)
    count(data.get('copies', 1), 1, 1)
    gap = count(data.get('gap', 4), 1, MAX_TURRET_GAP)
    pitch = millimetres(data.get('pitch_mm', 10.), 'Turret pitch', 5, 30)
    turret = millimetres(data.get('turret_mm', 4.), 'Turret diameter', 1, 10)
    if turret >= pitch:
        raise ValueError('Turret diameter must be smaller than the pitch')
    clearance = data.get('clearance_mm')
    if clearance is not None:
        clearance = millimetres(clearance, 'Minimum turret distance', .1, 100)
    unused = data.get('unused', [])
    if not isinstance(unused, list) or not all(isinstance(s, str) for s in unused):
        raise ValueError('Specify unused holes as a list of IDs')
    holes = {chr(65+x) + str(y+1): [x, y*gap] for y in range(rows) for x in range(cols)}
    if not set(unused) <= holes.keys():
        raise ValueError('Unknown unused hole')
    return dict(kind='turretboard', rows=rows, cols=cols, pitch_mm=pitch, direction='horizontal',
                size=830, copies=1, gap=gap, segmented=False, rails=False, unused=unused,
                turret_mm=turret, clearance_mm=clearance, holes=holes, groups=[], power={},
                dimensions_mm=[pitch*cols, pitch*((rows-1)*gap+1)])


def definition(data):
    kind = data['kind']
    if kind not in KINDS:
        raise ValueError('Unknown board technology')
    if kind == 'turretboard':
        return turret_board(data)
    size = int(data.get('size', 830))
    if kind == 'breadboard' and size not in (170, 400, 830):
        raise ValueError('Breadboard presets are 170, 400 and 830 points')
    bread = kind == 'breadboard'
    rows = count(data.get('rows', {170:17,400:30,830:63}[size] if bread else 24), 1, 100)
    cols = count(data.get('cols', 10 if bread else 20), 2, 26)
    copies = count(data.get('copies', 1), 1, 4)
    if rows * cols * copies > 4096 or (bread and cols % 2):
        raise ValueError('Maximum 4096 pads. Breadboard needs two equal banks')
    pitch = float(data.get('pitch_mm', 2.54))
    if not isfinite(pitch) or not .5 <= pitch <= 10:
        raise ValueError('Pitch must be 0.5–10 mm')
    gap = count(data.get('gap', 2), 0, 10) if bread else 0
    rails = bool(bread and data.get('rails', size != 170))
    segmented = bool(data.get('segmented', size == 830))
    direction = data.get('direction', 'horizontal')
    if direction not in ('horizontal', 'vertical'):
        raise ValueError('Invalid strip direction')
    unused = data.get('unused', [])
    if not isinstance(unused, list) or not all(isinstance(s, str) for s in unused):
        raise ValueError('Specify unused holes as a list of IDs')
    holes, groups, power = {}, [], {}
    width = cols + gap + (6 if rails else 0)
    for k in range(copies):
        pre = '' if k == 0 else str(k+1)+'/'
        offset = k*(width+2)
        grid = []
        for y in range(rows):
            row = []
            for x in range(cols):
                name = pre + chr(65+x) + str(y+1)
                holes[name] = [offset + x + (3 if rails else 0) + (gap if x >= cols//2 else 0), y]
                row.append(name)
            grid.append(row)
            if bread:
                groups.extend([row[:cols//2], row[cols//2:]])
        if rails:
            n = min(rows, 25 if size == 400 else 50)
            for x, label in [(0,'L+'), (1,'L-'), (width-2,'R+'), (width-1,'R-')]:
                line = []
                for i in range(n):
                    h = pre + label + str(i+1)
                    holes[h] = [offset+x, (i*rows)//n]
                    line.append(h)
                power[pre+label] = line
                if segmented and len(line)>1:
                    groups.extend([line[:n//2], line[n//2:]])
                else:
                    groups.append(line)
        if kind == 'stripboard':
            groups.extend(grid if direction == 'horizontal' else map(list, zip(*grid)))
    if not set(unused) <= holes.keys():
        raise ValueError('Unknown unused hole')
    return dict(kind=kind, rows=rows, cols=cols, pitch_mm=pitch, direction=direction,
                size=size, copies=copies, gap=gap, segmented=segmented, rails=rails,
                unused=unused, holes=holes, groups=groups, power=power,
                dimensions_mm=[pitch*((width+2)*copies-2), pitch*rows])


def blank(data):
    return dict(**definition(data), placements={}, jumpers=[], cuts=[], solders=[])


def check_board(layout):
    # Recreate conductors even for imported documents, never trust saved validation.
    expected = definition(layout)
    if any(layout.get(k) != v for k,v in expected.items()):
        raise ValueError('Board definition and stored geometry disagree')
    holes = layout['holes']
    cuts = {frozenset(pair) for line in layout['groups'] for pair in zip(line,line[1:])} if layout['kind']=='stripboard' else set()
    for key in ('cuts', 'jumpers', 'solders'):
        pairs = layout[key]
        if not isinstance(pairs, list) or len(pairs) > 4096:
            raise ValueError('Invalid edge list')
        if key == 'solders' and pairs and layout['kind']=='breadboard':
            raise ValueError('No solder links on a breadboard')
        if key != 'jumpers' and pairs and layout['kind']=='turretboard':
            raise ValueError('A turret board has no tracks: connect turrets with wires')
        seen = set()
        for pair in pairs:
            if not isinstance(pair,list) or len(pair)!=2 or not all(h in holes for h in pair) or pair[0]==pair[1]:
                raise ValueError('Expected two distinct board holes')
            edge = frozenset(pair)
            if key == 'cuts' and edge not in cuts:
                raise ValueError('Cut must lie between adjacent holes on one strip')
            if edge in seen:
                raise ValueError('Duplicate '+key)
            seen.add(edge)
