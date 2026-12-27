"""Generated boards fill a compact rectangle instead of a corner."""
import copy

import pytest

from app import demos
from app.core import Circuit
from app.physical import execute
from app.physical.packages import CATALOG
from app.physical.placement import box, overlap
from app.physical.selection import body_size, selection

RIGID = ['perfboard', 'stripboard']


def quarters(board):
    """Share of each quarter of the occupied rectangle that lies under a part."""
    boxes = [box(board, pl) for pl in board['placements'].values()]
    points = [board['holes'][h] for pl in board['placements'].values() for h in pl['pins'].values()]
    x0, x1 = (f(x for x, _ in points)+d for f, d in ((min, -.5), (max, .5)))
    y0, y1 = (f(y for _, y in points)+d for f, d in ((min, -.5), (max, .5)))
    w, h = (x1-x0)/2, (y1-y0)/2
    shares = []
    for i in (0, 1):
        for j in (0, 1):
            left, top = x0+i*w, y0+j*h
            shares.append(sum(max(0, min(c, left+w)-max(a, left))*max(0, min(d, top+h)-max(b, top))
                              for a, b, c, d in boxes)/(w*h))
    return shares, w/h


@pytest.mark.parametrize('kind', RIGID)
@pytest.mark.parametrize('direction', ['horizontal', 'vertical'])
def test_parts_fill_a_rectangle(kind, direction):
    b = execute(demos.demo('big_muff'), {}, f'generate_{kind}_layout', dict(direction=direction))
    shares, ratio = quarters(b)
    # Filling from a corner left the opposite quarter empty (1% here).
    assert min(shares) > .4
    assert .4 < ratio < 2.5
    # It took 340 squares before, with smaller capacitor bodies.
    assert b['cost']['area'] < 260


@pytest.mark.parametrize('kind', [*RIGID, 'breadboard'])
def test_result_is_repeatable_and_bodies_stay_apart(kind):
    c = demos.demo('big_muff')
    b = execute(c, {}, f'generate_{kind}_layout', {})
    assert b == execute(c, {}, f'generate_{kind}_layout', {})
    boxes = [box(b, pl) for pl in b['placements'].values()]
    assert not any(overlap(a, d) for i, a in enumerate(boxes) for d in boxes[:i])


@pytest.mark.parametrize('kind', RIGID)
def test_locked_part_keeps_its_place(kind):
    c = demos.demo('big_muff')
    b = execute(c, {}, f'generate_{kind}_layout', {})
    name = next(i for i in b['placements'] if i.startswith('R'))
    b = copy.deepcopy(b)
    b['placements'][name]['locked'] = True
    again = execute(c, b, f'generate_{kind}_layout', {})
    assert again['placements'][name] == b['placements'][name]


def test_breadboard_wires_stay_short():
    b = execute(demos.demo('big_muff'), {}, 'generate_breadboard_layout', {})
    # 324 when parts simply followed the order of the schematic.
    assert b['cost']['length'] < 290


def supply_filter(*farads):
    parts = [dict(id='V1', value=9, a='in', b='0')]
    for i, value in enumerate(farads, 1):
        parts += [dict(id=f'R{i}', value=1000, a='in', b=f'n{i}'), dict(id=f'C{i}', value=value, a=f'n{i}', b='0')]
    return Circuit(parts=parts)


@pytest.mark.parametrize('kind', [*RIGID, 'breadboard', 'turretboard'])
def test_capacitors_get_the_datasheet_body_of_their_value(kind):
    farads = [1e-7, 1e-5, 1e-4, 4.7e-4, 1e-3]
    b = execute(supply_filter(*farads), {}, f'generate_{kind}_layout', {})
    packages = [CATALOG[b['placements'][f'C{i}']['package']] for i in range(1, 6)]
    for value, pkg in zip(farads, packages, strict=True):
        assert pkg['verification_status'] == 'documented' and value in pkg['values']
        assert pkg['ratings']['voltage_V'] >= 9*1.5
    # Panasonic FR, 16 V: 100 uF 5 mm, 470 uF 8 mm, 1000 uF 10 mm across.
    assert [pkg['body_mm'][0] for pkg in packages[2:]] == [5, 8, 10]


@pytest.mark.parametrize('kind', RIGID)
def test_no_other_part_stands_under_a_large_capacitor(kind):
    b = execute(supply_filter(1e-3, 1e-3, 1e-7, 1e-7, 1e-3), {}, f'generate_{kind}_layout', {})
    for name in ('C1', 'C2', 'C5'):
        x, y = (sum(axis)/2 for axis in zip(*(b['holes'][h] for h in b['placements'][name]['pins'].values())))
        reach = 10/2/2.54
        for other, pl in b['placements'].items():
            for h in pl['pins'].values() if other != name else ():
                px, py = b['holes'][h]
                assert abs(px-x) >= reach or abs(py-y) >= reach, (name, other)


def test_value_outside_the_datasheets_keeps_enough_room_and_says_so():
    c = supply_filter(1.2e-3, 1e-7)
    b = execute(c, {}, 'generate_perfboard_layout', {})
    assert b['placements']['C1']['package'] == 'electrolytic'
    # Still offered in the editor; a value with a datasheet offers only documented bodies.
    assert 'electrolytic' in selection(c)['C1']['suitable']
    assert 'electrolytic' not in selection(supply_filter(1e-3))['C1']['suitable']
    # The next documented value, 2200 uF, is 12.5 mm across.
    assert body_size(c.parts[2], 'electrolytic', dict(voltage_V=13.5))[:2] == [12.5, 12.5]
    assert any(w.startswith('C1: no datasheet body') for w in b['validation']['warnings'])
    assert not any(w.startswith('C2: no datasheet body') for w in b['validation']['warnings'])


@pytest.mark.parametrize('kind', RIGID)
def test_bodies_stay_on_the_board(kind):
    b = execute(supply_filter(*[1e-3, 4.7e-4, 1e-7]*4), {}, f'generate_{kind}_layout', {})
    for pl in b['placements'].values():
        if not pl['external']:
            x0, y0, x1, y1 = box(b, pl)
            assert min(x0, y0) > -.52 and x1 < b['cols']-.48 and y1 < b['rows']-.48
