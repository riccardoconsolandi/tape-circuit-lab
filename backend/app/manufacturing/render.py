"""Bench documents drawn from a validated board: SVG, PNG and PDF.

Standard library plus numpy only. All geometry is in millimetres at 1:1, so a
printout at 100 % scale can be checked against the 10 mm reference bar and the
pitch of a real board. Drawing shows the stored layout. It is not a measurement
of lead spacing, insulation or part dimensions.
"""
import struct
import textwrap
import zlib
from unicodedata import combining, normalize
from xml.sax.saxutils import escape

import numpy as np

from . import amount, symbol
from .words import Words

PX_PER_MM = 300 / 25.4
BASE = dict(board='#2f4038', pad='#c98f56', strip='#b8774a', hole='#101418', group='#aab6bf',
            body='#e5c07b', ink='#101418', jumper='#3b82c4', cut='#d6264a', solder='#d9dde2',
            paper='#ffffff', pin='#ffffff', danger='#8f1230')
LAYERS = ('components', 'copper', 'solder', 'cuts', 'jumpers', 'drill')


def _pairs(items):
    return {frozenset(pair) for pair in items}


def scene(b, layer, words=Words()):
    """Return (width_mm, height_mm, primitives) for one drawing layer."""
    if layer not in LAYERS:
        raise ValueError('Unsupported drawing layer')
    kind, pitch = b['kind'], float(b['pitch_mm'])
    if layer == 'copper' and kind == 'breadboard':
        raise ValueError('A breadboard has no copper side to draw')
    margin = 6.0
    width, height = (float(v) for v in b['dimensions_mm'])
    mirrored = layer in ('copper', 'solder')

    def at(name):
        col, row = b['holes'][name]
        x = (col + .5) * pitch
        return (width - x if mirrored else x) + margin, (row + .5) * pitch + margin

    if kind == 'turretboard':
        return turret_scene(b, layer, width, height, margin, at, words)
    prims = [('rect', margin, margin, width, height, BASE['board'], BASE['ink'], .3)]
    cuts = _pairs(b['cuts'])
    # Lines of holes that share a strip or contact group.
    for group in b['groups']:
        ordered = sorted(group, key=lambda n: b['holes'][n])
        if kind == 'stripboard' and layer != 'jumpers':
            for a, z in zip(ordered, ordered[1:], strict=False):
                if frozenset((a, z)) not in cuts:
                    (x1, y1), (x2, y2) = at(a), at(z)
                    prims.append(('line', x1, y1, x2, y2, BASE['strip'], pitch * .72))
        elif kind == 'breadboard' and layer in ('components', 'cuts', 'jumpers') and len(ordered) > 1:
            (x1, y1), (x2, y2) = at(ordered[0]), at(ordered[-1])
            prims.append(('line', x1, y1, x2, y2, BASE['group'], pitch * .62))
    for name in b['holes']:
        x, y = at(name)
        if kind == 'perfboard':
            prims.append(('circle', x, y, pitch * .36, BASE['pad'], None, 0))
        prims.append(('circle', x, y, pitch * .17, BASE['hole'], None, 0))
    # Column letters and row numbers. Mirrored views keep each hole's own name.
    for name, (col, row) in b['holes'].items():
        x, y = at(name)
        letters = ''.join(ch for ch in name if ch.isalpha())
        number = name[len(letters):]
        if row == 0:
            prims.append(('text', x, margin - 1.2, letters, 1.7, BASE['paper'], 'middle'))
        if col == 0:
            side = margin + width + 1.2 if mirrored else margin - 1.2
            prims.append(('text', side, y + .5, number, 1.7, BASE['paper'], 'start' if mirrored else 'end'))
    labels, terminals, wire_ends = [], [], []
    if layer in ('components', 'solder'):
        for ref, pl in sorted(b['placements'].items()):
            ordered = [(pin, at(pl['pins'][pin])) for pin in pl['pin_order']
                       if pl['pins'].get(pin) in b['holes']]
            if not ordered:
                continue
            xs, ys = zip(*(point for _, point in ordered))
            if layer == 'components' and not pl['external']:
                pad = pitch * .55
                span = max(xs) - min(xs) + 2 * pad
                prims.append(('rect', min(xs) - pad, min(ys) - pad, span,
                              max(ys) - min(ys) + 2 * pad, BASE['body'], BASE['ink'], .2))
                cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
                size = min(2.2, .9 * span / (.8 * len(ref)))
                labels.append((('text', cx, cy + .27 * size, ref, size, BASE['ink'], 'middle'), (cx, cy)))
            for index, (pin, (x, y)) in enumerate(ordered, 1):
                prims.append(('circle', x, y, pitch * .24, BASE['pin'] if layer == 'components'
                              else BASE['solder'], BASE['ink'], .15))
                if layer != 'components':
                    continue
                if pl['external']:
                    label = ('text', x + pitch * .28, y + pitch * .38, f'{ref}.{index}', 1.3, BASE['paper'], 'start')
                    wire_ends.append((label, (x, y)))
                    continue
                elif len(ordered) > 3:
                    label = ('text', x + pitch * .28, y + pitch * .38, str(index), 1.3, BASE['ink'], 'start')
                    if index == 1:
                        prims.append(('circle', x, y, pitch * .11, BASE['ink'], None, 0))
                elif name := lead_name(ref, pl, pin):
                    flat = max(xs) - min(xs) >= max(ys) - min(ys)
                    lx, ly = (x, y + pitch * .55 + .7) if flat else (x + pitch * .55 + .8, y)
                    label = ('text', lx, ly + .45, name, 1.3, BASE['ink'], 'middle')
                else:
                    continue
                terminals.append((label, (x, y)))
    if layer in ('components', 'solder', 'jumpers'):
        for a, z in b['jumpers']:
            (x1, y1), (x2, y2) = at(a), at(z)
            prims.append(('line', x1, y1, x2, y2, BASE['jumper'], .7))
            for x, y in ((x1, y1), (x2, y2)):
                prims.append(('circle', x, y, pitch * .2, BASE['jumper'], BASE['ink'], .15))
            if layer == 'jumpers':
                cx, cy = (x1 + x2) / 2, (y1 + y2) / 2
                labels.append((('text', cx + 1, cy, f'{a}-{z}', 1.6, BASE['paper'], 'start'), (cx, cy)))
    if layer in ('copper', 'solder', 'cuts', 'components'):
        for a, z in b['solders']:
            (x1, y1), (x2, y2) = at(a), at(z)
            prims.append(('line', x1, y1, x2, y2, BASE['solder'], pitch * .3))
        for a, z in b['cuts']:
            (x1, y1), (x2, y2) = at(a), at(z)
            cx, cy = (x1 + x2) / 2, (y1 + y2) / 2
            r = pitch * .38
            prims += [('line', cx - r, cy - r, cx + r, cy + r, BASE['cut'], .6),
                      ('line', cx - r, cy + r, cx + r, cy - r, BASE['cut'], .6)]
            if layer == 'cuts':
                labels.append((('text', cx + r + .6, cy + .6, f'{a}|{z}', 1.6, BASE['paper'], 'start'), (cx, cy)))
    if mirrored:
        prims.append(('text', margin, margin + height + 4.5, words('VIEWED FROM THE COPPER SIDE (MIRRORED)'), 1.9,
                      BASE['paper'], 'start'))
    bar_y = margin + height + 9
    prims += scale_bar(margin, bar_y, words('10 mm bar, pitch {pitch} mm', pitch=f'{pitch:g}'))
    return place_labels(prims, terminals + labels + wire_ends, max(width + 2 * margin, 60.0),
                        height + 2 * margin + 12, bar_y - 4, pitch, margin + width / 2)


def text_bounds(label):
    _, x, y, text, size, _, anchor = label
    count = len(_plain(text))
    cell = max(1, round(PX_PER_MM * size / 5))
    pixel_width = count * 4 * cell / PX_PER_MM
    vector_width = sum(1 if ch in 'MW@%' else .76 for ch in text) * size
    align = {'start': 0, 'middle': .5, 'end': 1}[anchor]
    # PDF uses a fixed advance for anchoring; SVG uses the actual font advance.
    left = min(x - align * pixel_width, x - align * vector_width)
    right = max(x + (1 - align) * pixel_width, x + (1 - align) * vector_width,
                x - align * len(text) * size * .55 + vector_width)
    return (left - .15, y - max(size, 5 * cell / PX_PER_MM) - .15, right + .15, y + .25 * size)


def place_labels(prims, labels, width, height, bottom, pitch, board_middle):
    """Place crowded names at the nearest edge, then below the drawing if needed."""
    taken = [text_bounds(p) for p in prims if p[0] == 'text']
    bodies, pins = [], []
    for p in prims:
        if p[0] == 'rect' and p[5] == BASE['body']:
            bodies.append((p[1], p[2], p[1] + p[3], p[2] + p[4]))
        elif p[0] == 'circle' and p[4] in (BASE['pin'], BASE['solder']):
            pins.append((p[1] - p[3], p[2] - p[3], p[1] + p[3], p[2] + p[3]))
    leaders, chips, text = [], [], []
    crowded = ([], [])
    step = min(pitch / 2, 1.25)
    offsets = sorted(((i, j) for i in range(-7, 8) for j in range(-7, 8)),
                     key=lambda d: d[0]**2 + d[1]**2)
    for label, (ax, ay) in labels:
        _, x, y, name, size, color, anchor = label
        left, top, right, base = text_bounds(label)
        blocked = taken if color == BASE['ink'] else taken + pins
        nearby = None
        on_body = False
        for i, j in offsets:
            dx, dy = i * step, j * step
            box = (left + dx, top + dy, right + dx, base + dy)
            l, t, r, b = box
            if (l < .5 or t < .5 or r > width - .5 or b > bottom
                    or any(l < x1 and x0 < r and t < y1 and y0 < b for x0, y0, x1, y1 in blocked)):
                continue
            covers_body = color != BASE['ink'] and any(
                l < x1 and x0 < r and t < y1 and y0 < b for x0, y0, x1, y1 in bodies)
            if not covers_body:
                nearby = (dx, dy, box, False)
                break
            if nearby is None:
                nearby = (dx, dy, box, True)
        if nearby is None:
            side = 0 if ax < board_middle else 1
            crowded[side].append((label, ax, ay))
            continue
        dx, dy, box, on_body = nearby
        l, t, r, b = box
        taken.append(box)
        if abs(dx) + abs(dy) > step:
            leaders.append(('line', ax, ay, min(r, max(l, ax)), min(b, max(t, ay)), BASE['group'], .15))
        if on_body or color == BASE['ink']:
            fill = '#1b2026' if on_body else BASE['body']
            chips.append(('rect', l, t, r - l, b - t, fill, fill, 0))
        text.append(('text', x + dx, y + dy, name, size, color, anchor))
    extra_left, extra_right = 0., 0.
    spill = []
    gap = .55
    for side, entries in enumerate(crowded):
        edge = width if side else 0.
        column = edge + (2 if side else -2)
        slots, remaining = [], 0.
        for label, ax, ay in sorted(entries, key=lambda entry: (entry[2], entry[1])):
            _, _, _, name, size, _, _ = label
            # Align the inner edge of each text box to the same column.
            callout = ('text', 0., 0., name, size, BASE['paper'], 'start' if side else 'end')
            l, t, r, b = text_bounds(callout)
            advance = b - t + gap
            if remaining + advance > bottom - 1:
                spill.append((callout, ax, ay))
                continue
            remaining += advance
            slots.append((callout, ax, ay, (l, t, r, b), advance))
        cursor = .5
        for callout, ax, ay, (l, t, r, b), advance in slots:
            top = min(max(cursor, ay - (b - t) / 2), bottom - remaining)
            cursor = top + advance
            remaining -= advance
            dx = column - (l if side else r)
            text.append(('text', dx, top - t, *callout[3:]))
            if side:
                extra_right = max(extra_right, dx + r - width + 1)
            else:
                extra_left = max(extra_left, 1 - dx - l)
            # Dashes distinguish the approach from wiring. The bends enter
            # the margin in anchor-row order so their diagonal runs cannot cross.
            direction = 1 if side else -1
            length = abs(edge - ax)
            for i in range(int(length / 1.6) + 1):
                start, end = i * 1.6, min(i * 1.6 + .8, length)
                if start < end:
                    leaders.append(('line', ax + direction * start, ay,
                                    ax + direction * end, ay, BASE['group'], .15))
            leaders.append(('line', edge, ay, column, top + (b - t) / 2, BASE['group'], .15))

    left_edge, right_edge = -extra_left, width + extra_right
    overflow_x, overflow_y, row_height = left_edge + 1, height + 2, 0.
    for callout, ax, ay in spill:
        l, t, r, b = text_bounds(callout)
        right_edge = max(right_edge, left_edge + r - l + 2)
        if overflow_x + r - l > right_edge - 1:
            overflow_x = left_edge + 1
            overflow_y += row_height + 1
            row_height = 0.
        dx = overflow_x - l
        dy = overflow_y - t
        leaders.append(('line', ax, ay, min(dx + r, max(overflow_x, ax)), overflow_y, BASE['group'], .15))
        text.append(('text', dx, dy, *callout[3:]))
        overflow_x += r - l + 1
        row_height = max(row_height, b - t)

    # Keep headings and the scale-bar caption legible over callout leaders.
    drawing = [p for p in prims if p[0] != 'text'] + leaders + chips + [
        p for p in prims if p[0] == 'text'] + text
    if extra_left:
        drawing = [(p[0], p[1] + extra_left, p[2], p[3] + extra_left, *p[4:]) if p[0] == 'line'
                   else (p[0], p[1] + extra_left, *p[2:]) for p in drawing]
    return right_edge - left_edge, overflow_y + row_height + 1 if row_height else height, drawing


def lead_name(ref, placement, terminal):
    """Letter of a lead that must not be swapped (C, B, E, A, K, +), empty when it can."""
    from ..physical.packages import CATALOG
    name = symbol(ref, terminal)
    if name != terminal:
        return name.replace('−', '-')
    label = next((str(p['label']) for p in CATALOG[placement['package']]['pins']
                  if p['terminal'] == terminal), '')
    return label if label in ('+', '-') else ''


def scale_bar(margin, y, text):
    return [('line', margin, y, margin + 10, y, BASE['paper'], .5),
            ('line', margin, y - 1, margin, y + 1, BASE['paper'], .5),
            ('line', margin + 10, y - 1, margin + 10, y + 1, BASE['paper'], .5),
            ('text', margin + 12, y + .7, text, 1.7, BASE['paper'], 'start')]


def turret_scene(b, layer, width, height, margin, at, words):
    """Plan, underside wires or drilling template of a turret board, all seen from above."""
    from ..physical.packages import CATALOG
    from ..physical.turrets import body, uses
    pitch, radius = b['pitch_mm'], b['turret_mm'] / 2
    prims = [('rect', margin, margin, width, height, BASE['board'], BASE['ink'], .3)]
    used = uses(b)
    if layer in ('components', 'jumpers'):
        # Under the plate, so everything else covers them.
        for a, z in b['jumpers']:
            prims.append(('line', *at(a), *at(z), BASE['jumper'], .9 if layer == 'jumpers' else .45))
    labels = []
    if layer == 'components':
        for ref, pl in sorted(b['placements'].items()):
            if pl['external']:
                continue
            ends = [at(h) for h in pl['pins'].values()]
            prims.append(('line', *ends[0], *ends[-1], BASE['solder'], .8))
            x0, y0, x1, y1 = ((v + .5) * pitch + margin for v in body(b, pl))
            prims.append(('rect', x0, y0, x1 - x0, y1 - y0, BASE['body'], BASE['ink'], .2))
            size = min(2.2, .9 * (x1 - x0) / (.8 * len(ref)))
            cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
            labels.append((('text', cx, cy + .35 * size, ref, size, BASE['ink'], 'middle'), (cx, cy)))
            for terminal, hole in pl['pins'].items():
                letter = lead_name(ref, pl, terminal)
                if letter:  # Beside its lead, just outside the body.
                    x, y = at(hole)
                    labels.append((('text', x + .8, y0 - 1 if y < y0 else y1 + 2.6, letter, 2, BASE['paper'], 'start'), (x, y)))
    for name in b['holes']:
        x, y = at(name)
        if name not in used:
            if layer != 'drill':
                prims.append(('circle', x, y, .35, BASE['group'], None, 0))
            continue
        if layer == 'drill':
            # The hole depends on the turret shank, so only its centre is given.
            arm = radius + 1
            prims += [('circle', x, y, radius, BASE['board'], BASE['paper'], .15),
                      ('line', x - arm, y, x + arm, y, BASE['paper'], .15),
                      ('line', x, y - arm, x, y + arm, BASE['paper'], .15)]
        else:
            prims.append(('circle', x, y, radius, BASE['solder'], BASE['ink'], .2))
        labels.append((('text', x - radius, y - radius, name, 1.6, BASE['paper'], 'end'), (x, y)))
    if layer == 'components':
        # Where the wires of the chassis parts land, one line per wire.
        landing = {}
        for ref, pl in sorted(b['placements'].items()):
            if pl['external']:
                numbers = CATALOG[pl['package']]['electrical_pin_mapping']
                for pin in pl['pin_order']:
                    landing.setdefault(pl['pins'][pin], []).append(f'{ref}.{numbers[pin]}')
        for name, wires in landing.items():
            x, y = at(name)
            for i, text in enumerate(wires):
                labels.append((('text', x + radius + .4, y + 1.9 + 1.7 * i, text, 1.3, BASE['body'], 'start'), (x, y)))
    notes = [words('10 mm bar, pitch {pitch} mm, rows {gap} mm apart',
                   pitch=f'{pitch:g}', gap=f'{pitch * b["gap"]:g}')]
    if layer == 'drill':
        notes += [words('Marks are turret centres. Take the hole diameter from the turret datasheet.'),
                  words('Plate {width} x {height} mm. Mounting holes are not included.',
                        width=f'{width:g}', height=f'{height:g}')]
    elif layer == 'jumpers':
        notes.append(words('Wires under the board, seen from above.'))
    # Room for the names of wires that share a turret of the last row.
    y = margin + height + 9
    prims += scale_bar(margin, y, notes[0])
    for i, text in enumerate(notes[1:], 1):
        prims.append(('text', margin, y + 4 * i, text, 1.7, BASE['paper'], 'start'))
    return place_labels(prims, labels, max(width + 2 * margin, 90.0), y + 4 * len(notes) + 2, y - 2, pitch, margin + width / 2)


def svg(w, h, prims):
    out = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{w:.2f}mm" height="{h:.2f}mm" '
           f'viewBox="0 0 {w:.2f} {h:.2f}"><rect width="100%" height="100%" fill="#1b2026"/>']
    for p in prims:
        if p[0] == 'rect':
            _, x, y, rw, rh, fill, stroke, sw = p
            out.append(f'<rect x="{x:.3f}" y="{y:.3f}" width="{rw:.3f}" height="{rh:.3f}" fill="{fill}" '
                       f'stroke="{stroke}" stroke-width="{sw}"/>')
        elif p[0] == 'circle':
            _, x, y, r, fill, stroke, sw = p
            s = f' stroke="{stroke}" stroke-width="{sw}"' if stroke else ''
            out.append(f'<circle cx="{x:.3f}" cy="{y:.3f}" r="{r:.3f}" fill="{fill}"{s}/>')
        elif p[0] == 'line':
            _, x1, y1, x2, y2, color, sw = p
            out.append(f'<line x1="{x1:.3f}" y1="{y1:.3f}" x2="{x2:.3f}" y2="{y2:.3f}" stroke="{color}" '
                       f'stroke-width="{sw:.3f}" stroke-linecap="round"/>')
        else:
            _, x, y, text, size, color, anchor = p
            out.append(f'<text x="{x:.3f}" y="{y:.3f}" font-size="{size}" fill="{color}" '
                       f'font-family="Helvetica, Arial, sans-serif" text-anchor="{anchor}">{escape(text)}</text>')
    out.append('</svg>')
    return '\n'.join(out).encode()


# Three by five glyphs, one bit per pixel, row-major, enough for labels and coordinates.
GLYPHS = {
    '0': 0b111101101101111, '1': 0b010110010010111, '2': 0b111001111100111, '3': 0b111001111001111,
    '4': 0b101101111001001, '5': 0b111100111001111, '6': 0b111100111101111, '7': 0b111001010010010,
    '8': 0b111101111101111, '9': 0b111101111001111, 'A': 0b010101111101101, 'B': 0b110101110101110,
    'C': 0b011100100100011, 'D': 0b110101101101110, 'E': 0b111100110100111, 'F': 0b111100110100100,
    'G': 0b011100101101011, 'H': 0b101101111101101, 'I': 0b111010010010111, 'J': 0b001001001101010,
    'K': 0b101101110101101, 'L': 0b100100100100111, 'M': 0b101111111101101, 'N': 0b110101101101101,
    'O': 0b010101101101010, 'P': 0b110101110100100, 'Q': 0b010101101111011, 'R': 0b110101110101101,
    'S': 0b011100010001110, 'T': 0b111010010010010, 'U': 0b101101101101111, 'V': 0b101101101101010,
    'W': 0b101101111111101, 'X': 0b101101010101101, 'Y': 0b101101010010010, 'Z': 0b111001010100111,
    '-': 0b000000111000000, '|': 0b010010010010010, '.': 0b000000000000010, ' ': 0,
    '(': 0b001010010010001, ')': 0b100010010010100, ',': 0b000000000010100,
    ':': 0b000010000010000, "'": 0b010010000000000, '/': 0b001001010100100, '%': 0b101001010100101,
    '+': 0b000010111010000, ';': 0b000010000010100, '=': 0b000111000111000,
}


def _plain(text):
    """Capitals for the pixel letters; an accent becomes the apostrophe Italian capitals use."""
    marks = ''.join("'" if c in '\u0300\u0301' else '' if combining(c) else c for c in normalize('NFD', text.upper()))
    return marks.replace('’', "'").replace('×', 'X')


def _hex(color):
    return np.array([int(color[i:i + 2], 16) for i in (1, 3, 5)], dtype=np.uint8)


def png(w, h, prims):
    sx, sy = int(np.ceil(w * PX_PER_MM)), int(np.ceil(h * PX_PER_MM))
    if sx * sy > 40_000_000:
        raise ValueError('Drawing too large for PNG')
    img = np.empty((sy, sx, 3), dtype=np.uint8)
    img[:] = _hex('#1b2026')
    yy, xx = np.mgrid[0:sy, 0:sx]

    def px(v):
        return v * PX_PER_MM

    def box(x0, y0, x1, y1):
        return (max(0, int(x0) - 1), max(0, int(y0) - 1), min(sx, int(x1) + 2), min(sy, int(y1) + 2))

    for p in prims:
        if p[0] == 'rect':
            _, x, y, rw, rh, fill, stroke, sw = p
            x0, y0, x1, y1 = box(px(x), px(y), px(x + rw), px(y + rh))
            img[y0:y1, x0:x1] = _hex(stroke)
            t = max(1, int(px(sw)))
            img[y0 + t:y1 - t, x0 + t:x1 - t] = _hex(fill)
        elif p[0] == 'circle':
            _, x, y, r, fill, stroke, sw = p
            cx, cy, rr = px(x), px(y), px(r)
            x0, y0, x1, y1 = box(cx - rr, cy - rr, cx + rr, cy + rr)
            d = (xx[y0:y1, x0:x1] - cx) ** 2 + (yy[y0:y1, x0:x1] - cy) ** 2
            if stroke:
                img[y0:y1, x0:x1][d <= (rr + px(sw)) ** 2] = _hex(stroke)
            img[y0:y1, x0:x1][d <= rr ** 2] = _hex(fill)
        elif p[0] == 'line':
            _, x1_, y1_, x2_, y2_, color, sw = p
            ax, ay, bx, by, rr = px(x1_), px(y1_), px(x2_), px(y2_), px(sw) / 2
            x0, y0, x1, y1 = box(min(ax, bx) - rr, min(ay, by) - rr, max(ax, bx) + rr, max(ay, by) + rr)
            gx, gy = xx[y0:y1, x0:x1], yy[y0:y1, x0:x1]
            dx, dy = bx - ax, by - ay
            length = dx * dx + dy * dy
            t = np.zeros_like(gx, dtype=float) if length == 0 else np.clip(((gx - ax) * dx + (gy - ay) * dy) / length, 0, 1)
            d = (gx - (ax + t * dx)) ** 2 + (gy - (ay + t * dy)) ** 2
            img[y0:y1, x0:x1][d <= max(rr, .5) ** 2] = _hex(color)
        else:
            _, x, y, text, size, color, anchor = p
            text = _plain(text)
            cell = max(1, int(round(px(size) / 5)))
            total = len(text) * 4 * cell
            left = px(x) - (total / 2 if anchor == 'middle' else total if anchor == 'end' else 0)
            top = px(y) - 5 * cell
            for i, ch in enumerate(text):
                bits = GLYPHS.get(ch, GLYPHS['-'] if ch not in GLYPHS else 0)
                for j in range(15):
                    if bits >> (14 - j) & 1:
                        gx0 = int(left + (i * 4 + j % 3) * cell)
                        gy0 = int(top + (j // 3) * cell)
                        if 0 <= gx0 < sx and 0 <= gy0 < sy:
                            img[gy0:min(sy, gy0 + cell), gx0:min(sx, gx0 + cell)] = _hex(color)
    raw = b''.join(b'\x00' + img[row].tobytes() for row in range(sy))

    def chunk(tag, data):
        body = tag + data
        return struct.pack('>I', len(data)) + body + struct.pack('>I', zlib.crc32(body))
    dpm = round(1000 * PX_PER_MM)
    return (b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', sx, sy, 8, 2, 0, 0, 0)) +
            chunk(b'pHYs', struct.pack('>IIB', dpm, dpm, 1)) + chunk(b'IDAT', zlib.compress(raw, 9)) +
            chunk(b'IEND', b''))


def _pdf_text(text):
    # Windows-1252 is the declared font encoding: signs outside it get a readable
    # substitute, because a "?" could hide which terminal is the inverting one.
    for sign, plain in (('−', '-'), ('Ω', 'ohm'), ('μ', 'µ'), ('→', '->'), ('≤', '<='), ('≥', '>='), ('≈', '~')):
        text = text.replace(sign, plain)
    return text.encode('cp1252', 'replace').replace(b'\\', b'\\\\').replace(b'(', b'\\(').replace(b')', b'\\)')


def _color(color):
    r, g, b = (int(color[i:i + 2], 16) / 255 for i in (1, 3, 5))
    return f'{r:.3f} {g:.3f} {b:.3f}'


def _drawing_stream(w, h, prims, page_w, page_h, words):
    """One page of vector drawing, scaled only when the board does not fit A4."""
    avail_w, avail_h = (page_w - 40) / 2.834646, (page_h - 90) / 2.834646
    scale = min(1.0, avail_w / w, avail_h / h)
    k = 2.834646 * scale
    ox, oy = 20, page_h - 60 - h * k

    def X(v):
        return ox + v * k

    def Y(v):
        return oy + (h - v) * k
    out = [f'{_color("#1b2026")} rg {ox:.2f} {oy:.2f} {w * k:.2f} {h * k:.2f} re f']
    for p in prims:
        if p[0] == 'rect':
            _, x, y, rw, rh, fill, stroke, sw = p
            out.append(f'{_color(fill)} rg {_color(stroke)} RG {sw * k:.2f} w {X(x):.2f} {Y(y + rh):.2f} '
                       f'{rw * k:.2f} {rh * k:.2f} re B')
        elif p[0] == 'circle':
            _, x, y, r, fill, stroke, sw = p
            c = .5523 * r * k
            cx, cy, rr = X(x), Y(y), r * k
            path = (f'{cx + rr:.2f} {cy:.2f} m {cx + rr:.2f} {cy + c:.2f} {cx + c:.2f} {cy + rr:.2f} {cx:.2f} {cy + rr:.2f} c '
                    f'{cx - c:.2f} {cy + rr:.2f} {cx - rr:.2f} {cy + c:.2f} {cx - rr:.2f} {cy:.2f} c '
                    f'{cx - rr:.2f} {cy - c:.2f} {cx - c:.2f} {cy - rr:.2f} {cx:.2f} {cy - rr:.2f} c '
                    f'{cx + c:.2f} {cy - rr:.2f} {cx + rr:.2f} {cy - c:.2f} {cx + rr:.2f} {cy:.2f} c h')
            if stroke:
                out.append(f'{_color(fill)} rg {_color(stroke)} RG {sw * k:.2f} w {path} B')
            else:
                out.append(f'{_color(fill)} rg {path} f')
        elif p[0] == 'line':
            _, x1, y1, x2, y2, color, sw = p
            out.append(f'1 J {_color(color)} RG {sw * k:.2f} w {X(x1):.2f} {Y(y1):.2f} m {X(x2):.2f} {Y(y2):.2f} l S')
        else:
            _, x, y, text, size, color, anchor = p
            width = len(text) * size * k * .55
            left = X(x) - (width / 2 if anchor == 'middle' else width if anchor == 'end' else 0)
            out.append(f'BT /F1 {max(size * k, 3):.2f} Tf {_color(color)} rg {left:.2f} {Y(y):.2f} Td '
                       f'({_pdf_text(text).decode("cp1252")}) Tj ET')
    note = words('Printed at 1:1. Verify the 10 mm bar with a ruler.') if scale == 1 else words(
        'NOT 1:1: scaled to {percent} % to fit A4. Do not use for dimensions.', percent=f'{scale * 100:.0f}')
    out.append(f'BT /F1 9 Tf 0 0 0 rg 20 {page_h - 40:.2f} Td ({_pdf_text(note).decode("cp1252")}) Tj ET')
    return '\n'.join(out).encode('cp1252', 'replace')


# Fields of a parts list that are printed, with the words for them.
FACTS = dict(commercial_name='part', manufacturer='manufacturer', package='body', watts='power limit (W)',
             volts='voltage limit (V)', amps='current limit (A)', model='model', datasheet='datasheet',
             availability='catalogue status', variant='variant', turns_ratio='turns ratio', coupling='coupling',
             primary_ohms='primary (ohm)', secondary_ohms='secondary (ohm)',
             simulation_fidelity='simulation', law='law', gang='gang')


def _row_text(title, number, row, words=Words()):
    """One record of the printed report, in words instead of field names."""
    if isinstance(row, str):
        return words(row)
    if title == 'Assembly':
        return f"{number}. {words(row['text'])}"
    if title == 'Wiring':
        ends = dict(start=row['start'], end=row['end'])
        if row['operation'] == 'terminal':
            pin = words(', pin {pin},', pin=words(row['pin'])) if row.get('pin') else ''
            return words('{start}{pin} to {end} (net {net})', pin=pin, net=row['node'], **ends)
        if 'straight_mm' in row:
            return words('Wire {start} to {end}, {length} mm in a straight line',
                         length=f"{row['straight_mm']:g}", **ends)
        return words({'cuts': 'Cut {start} to {end}', 'solders': 'Solder {start} to {end}',
                      'jumpers': 'Jumper {start} to {end}'}[row['operation']], **ends)
    refs = [words(r) if row['category'] == 'turret' else r for r in row['refs']]
    facts = [words('{refs} (quantity {quantity}): {value}', refs=', '.join(refs), quantity=row['quantity'],
                   value=amount(row['value'], words(row['unit']) if row['category'] == 'turret' else row['unit'])
                   or words('single device'))]
    if row.get('tolerance') is not None:
        facts.append(words('tolerance {value} %', value=f"{row['tolerance'] * 100:g}"))
    facts += [f'{words(name)} {words(row[key]) if isinstance(row[key], str) else row[key]}'
              for key, name in FACTS.items() if row.get(key) not in (None, '', [], {})]
    facts += [words('rating {name} {value}', name=words(key.replace('_', ' ')), value=value)
              for key, value in (row.get('ratings') or {}).items()]
    return ', '.join(facts)


def _table_stream(title, rows, words):
    lines = []
    for number, row in enumerate(rows, 1):
        lines += textwrap.wrap(_row_text(title, number, row, words), 100) or ['']
        lines.append('')
    return words(title), lines


def with_hazards(drawing, hazards, words):
    """The drawing under a strip with its hazard warnings, or as it is when there are none."""
    w, h, prims = drawing
    if not hazards:
        return drawing
    size, margin = 1.7, 3.0
    # The PNG letters are the widest: eight tenths of their height, space included.
    columns = max(20, int((w - 2 * margin) / (.8 * size)))
    lines = [line for text in hazards for line in textwrap.wrap(words(text), columns)]
    top = 2.4 * len(lines) + 3
    moved = []
    for p in prims:
        if p[0] == 'line':
            moved.append((p[0], p[1], p[2] + top, p[3], p[4] + top, *p[5:]))
        else:
            moved.append((p[0], p[1], p[2] + top, *p[3:]))
    strip = [('rect', .5, .5, w - 1, top - 1, BASE['danger'], BASE['paper'], .3)]
    strip += [('text', margin, 3.2 + 2.4 * i, line, size, BASE['paper'], 'start') for i, line in enumerate(lines)]
    return w, h + top, strip + moved


def pdf(pages, words=Words()):
    """pages: list of ('draw', w, h, prims) or ('text', title, lines)."""
    page_w, page_h = 595, 842
    objects = [None, None, b'<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>']
    kids = []
    expanded = []
    for page in pages:
        if page[0] == 'text':
            _, title, lines = page
            per = 58
            for i in range(0, max(len(lines), 1), per):
                expanded.append(('text', title if i == 0 else title + words(' (cont.)'), lines[i:i + per]))
        else:
            expanded.append(page)
    for page in expanded:
        if page[0] == 'draw':
            stream = _drawing_stream(page[1], page[2], page[3], page_w, page_h, words)
        else:
            body = [f'BT /F1 14 Tf 40 {page_h - 50} Td ({_pdf_text(page[1]).decode("cp1252")}) Tj ET']
            y = page_h - 80
            for line in page[2]:
                body.append(f'BT /F1 8 Tf 40 {y} Td ({_pdf_text(line).decode("cp1252")}) Tj ET')
                y -= 12
            stream = '\n'.join(body).encode('cp1252', 'replace')
        compressed = zlib.compress(stream)
        objects.append(b'<< /Length %d /Filter /FlateDecode >>\nstream\n' % len(compressed) + compressed + b'\nendstream')
        content_id = len(objects)
        objects.append(f'<< /Type /Page /Parent 2 0 R /MediaBox [0 0 {page_w} {page_h}] '
                       f'/Resources << /Font << /F1 3 0 R >> >> /Contents {content_id} 0 R >>'.encode())
        kids.append(len(objects))
    objects[0] = b'<< /Type /Catalog /Pages 2 0 R >>'
    objects[1] = ('<< /Type /Pages /Kids [' + ' '.join(f'{k} 0 R' for k in kids) + f'] /Count {len(kids)} >>').encode()
    out, offsets = bytearray(b'%PDF-1.4\n'), []
    for number, obj in enumerate(objects, 1):
        offsets.append(len(out))
        out += b'%d 0 obj\n' % number + obj + b'\nendobj\n'
    start = len(out)
    out += b'xref\n0 %d\n0000000000 65535 f \n' % (len(objects) + 1)
    for offset in offsets:
        out += b'%010d 00000 n \n' % offset
    out += b'trailer\n<< /Size %d /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n' % (len(objects) + 1, start)
    return bytes(out)


def render(b, layer, fmt, packet=None, hazards=(), words=Words()):
    """Return the bytes of one document. Multi page output is PDF only."""
    if packet:
        pages = [('text', *_table_stream('Hazard warnings', hazards, words))] if hazards else []
        if layer == 'project':
            for name in {'breadboard': ('components', 'jumpers'),
                         'turretboard': ('components', 'jumpers', 'drill')}.get(
                             b['kind'], ('components', 'solder', 'cuts', 'jumpers')):
                pages.append(('draw', *scene(b, name, words)))
        for title, rows in packet.items():
            heading, lines = _table_stream(title, rows, words)
            pages.append(('text', heading, lines))
        return pdf(pages, words)
    w, h, prims = with_hazards(scene(b, layer, words), hazards, words)
    if fmt == 'svg':
        return svg(w, h, prims)
    if fmt == 'png':
        return png(w, h, prims)
    if fmt == 'pdf':
        return pdf([('draw', w, h, prims)], words)
    raise ValueError('Unsupported format')


CUT_NOTES = dict(
    missing_dimensions='No body dimensions', external_parts='Mounted off the board',
    undefined_wire_paths='Path of external wires not defined',
    indicative_dimensions='Indicative dimensions, measure the part',
    overlapping_bodies='Overlapping bodies', jumper_crosses_body='Jumper passes over a body',
    margin_limited_by_board='Requested margin does not fit on side',
    body_beyond_edge='Body extends beyond edge', layout_not_valid='Layout does not pass validation')


def render_cut(b, plan, fmt, hazards=(), words=Words()):
    """The current board at 1:1 with the proposed outline and every size in words."""
    w, h, prims = scene(b, 'components', words)
    pitch, margin = float(b['pitch_mm']), 6.0
    board_x = prims[0][1]
    x0, y0, x1, y1 = plan['outline_grid']
    left, right = (board_x + (v + .5) * pitch for v in (x0, x1))
    top, bottom = (margin + (v + .5) * pitch for v in (y0, y1))
    for x1, y1, x2, y2 in ((left, top, right, top), (right, top, right, bottom),
                           (right, bottom, left, bottom), (left, bottom, left, top)):
        length = abs(x2 - x1) + abs(y2 - y1)
        steps = max(1, int(length / 3))
        for i in range(steps):  # Dashes, so holes under the line stay visible.
            f, g = i / steps, (i + .6) / steps
            prims.append(('line', x1 + (x2 - x1) * f, y1 + (y2 - y1) * f,
                          x1 + (x2 - x1) * g, y1 + (y2 - y1) * g, BASE['cut'], .5))

    def size(pair):
        return f'{pair[0]:.2f} x {pair[1]:.2f} mm'
    lines = [
        words('Occupied holes: {columns} columns x {rows} rows',
              columns=plan['hole_columns'], rows=plan['hole_rows']),
        words('Between outermost hole centres: {size}', size=size(plan['centre_span_mm'])),
        words('Occupied envelope with bodies: {size}', size=size(plan['envelope_mm'])),
        words('Finished board: {columns} x {rows} holes, {size}', columns=plan['finished_columns'],
              rows=plan['finished_rows'], size=size(plan['finished_mm'])),
        words('Rough cut before filing: {size} (allowance {allowance} mm per cut side)',
              size=size(plan['rough_cut_mm']), allowance=f"{plan['tolerance_mm']:g}"),
        words('Hole centre to finished edge: {sides}', sides=', '.join(
            f'{words(k)} {v:.2f} mm' for k, v in plan['hole_to_edge_mm'].items())),
        words('Sides to cut: {sides}', sides=', '.join(words(s) for s in plan['cut_sides']) or words('none')),
        '', *(words('Check: {note} {items}', note=words(CUT_NOTES[n['code']]), items=', '.join(
            words(i) if i in plan['hole_to_edge_mm'] else i for i in n['items'])).rstrip() for n in plan['warnings']),
        '', words('Estimate from stored geometry, not a certification. '
                  'Measure board, parts and kerf before cutting.')]
    if fmt == 'pdf':
        return pdf([('draw', *with_hazards((w, h, prims), hazards, words)),
                    ('text', words('Board cut: {board}', board=words(b['kind'])), lines)], words)
    lines = [part for line in lines for part in textwrap.wrap(line, 70)]
    w = max(w, 90.0)
    for i, line in enumerate(lines):
        prims.append(('text', margin, h + 3 + i * 3.2, line, 1.9, BASE['paper'], 'start'))
    h += 6 + len(lines) * 3.2
    if fmt == 'svg':
        return svg(w, h, prims)
    if fmt == 'png':
        return png(w, h, prims)
    raise ValueError('Unsupported format for this layer')
