"""Turret board: geometry, spacing entered by the user, chassis wires, exports."""
import base64
import csv
import io
import json
from math import dist

import pytest

from app.core import Circuit, Part
from app.demos import demo
from app.manufacturing import dispatch
from app.physical import execute, extracted_circuit
from app.physical.connectivity import Conductors, contacts, intended
from app.physical.placement import BOARD_HAZARD
from app.physical.turrets import CLEARANCE_SCOPE, HAZARD, NO_CLEARANCE
from app.spice import simulate

KIND = 'turretboard'


def table(raw):
    """Rows of a CSV without the hazard lines above it."""
    lines = raw.decode().splitlines(keepends=True)
    return csv.DictReader(line for line in lines if not line.startswith('# '))


def tube_stage():
    """A cathode-biased triode with its supply filter; 250 V."""
    def part(ref, a, b, value, **more):
        return Part(id=ref, a=a, b=b, value=value, **more)
    return Circuit(parts=[
        part('V1', 'vin', '0', .2), part('R1', 'vin', '0', 1e6), part('T1', 'p', 'vin', 1, c='k'),
        part('R2', 'hv2', 'p', 100e3), part('R3', 'k', '0', 1500), part('C1', 'k', '0', 22e-6),
        part('C2', 'p', 'out', 22e-9), part('R4', 'out', '0', 470e3), part('R5', 'hv', 'hv2', 10e3),
        part('C3', 'hv2', '0', 10e-6), part('V2', 'hv', '0', 250)])


def made(circuit, **options):
    return execute(circuit, {}, f'generate_{KIND}_layout', dict(timeout=10, **options))


def nearest(circuit, board):
    """Smallest edge distance between turrets of different nets, computed from the layout alone."""
    nets = intended(circuit)
    at = {h: nets[t] for t, h in contacts(board).items()}
    return min(dist(board['holes'][a], board['holes'][b]) * board['pitch_mm'] - board['turret_mm']
               for a in at for b in at if at[a] != at[b])


@pytest.mark.parametrize('name', ['rc', 'bjt', 'clip', 'fuzz', 'pot', 'tube', 'treble', 'cathode_follower'])
def test_layout_is_the_schematic(name):
    c = demo(name)
    b = made(c)
    assert b['validation']['valid'], b['validation']['errors']
    assert made(c) == b
    actual = extracted_circuit(c, b)
    assert actual.parts == c.parts
    assert simulate(actual, 'op', 'out')['rows'] == simulate(c, 'op', 'out')['rows']
    # Turrets of one net only: no conductor joins two.
    graph, nets = Conductors(b), intended(c)
    owner = {}
    for terminal, hole in contacts(b).items():
        assert owner.setdefault(graph.root(hole), nets[terminal]) == nets[terminal]


def test_geometry_in_millimetres():
    b = execute(demo('rc'), {}, 'create_physical_layout',
                dict(kind=KIND, rows=3, cols=5, pitch_mm=12, gap=4, turret_mm=3))
    assert b['holes']['A1'] == [0, 0] and b['holes']['E3'] == [4, 8]
    assert b['dimensions_mm'] == [60, 108]
    assert not b['groups'] and not b['power']


@pytest.mark.parametrize('clearance', [2, 6, 8, 14])
def test_entered_distance_is_kept(clearance):
    c = tube_stage()
    b = made(c, clearance_mm=clearance)
    assert b['validation']['valid']
    assert nearest(c, b) >= clearance
    assert CLEARANCE_SCOPE in b['validation']['warnings'] and NO_CLEARANCE not in b['validation']['warnings']


def test_missing_distance_is_said_and_can_be_entered_later():
    c = tube_stage()
    b = made(c)
    assert b['clearance_mm'] is None and NO_CLEARANCE in b['validation']['warnings']
    limit = nearest(c, b)
    ok = execute(c, b, 'set_turret_clearance', dict(clearance_mm=limit))
    assert ok['validation']['valid'] and ok['placements'] == b['placements']
    bad = execute(c, b, 'set_turret_clearance', dict(clearance_mm=limit + .1))
    assert any(e.startswith('Turrets ') for e in bad['validation']['errors'])
    assert execute(c, bad, 'set_turret_clearance', {})['validation']['valid']
    for wrong in (0, -1, 101, True, '6'):
        with pytest.raises(ValueError, match='Minimum turret distance'):
            execute(c, b, 'set_turret_clearance', dict(clearance_mm=wrong))


def test_the_warning_stays_and_names_this_board():
    report = made(tube_stage(), clearance_mm=6)['validation']
    assert report['hazards'][-1] == HAZARD and BOARD_HAZARD not in report['warnings']
    assert not report['assembly_verified']


def test_tubes_and_supplies_are_wired_from_the_chassis():
    b = made(tube_stage())
    outside = {i for i, p in b['placements'].items() if p['external']}
    assert outside == {'T1', 'V1', 'V2'}


def test_one_chassis_wire_moves_alone():
    c = tube_stage()
    b = made(c, rows=2, cols=14)
    pins = b['placements']['T1']['pins']
    free = next(h for h in b['holes'] if h not in contacts(b).values())
    moved = execute(c, b, 'move_component', dict(id='T1', hole=free, terminal='a'))
    assert moved['placements']['T1']['pins'] == {**pins, 'a': free}
    assert any(e.startswith('Missing connection') for e in moved['validation']['errors'])
    back = execute(c, moved, 'move_component', dict(id='T1', hole=pins['a'], terminal='a'))
    assert back['validation']['valid']
    with pytest.raises(ValueError, match='Chassis wires do not rotate'):
        execute(c, b, 'rotate_component', dict(id='T1'))


def test_hand_placement_turns_a_part_that_would_leave_the_board():
    c = demo('rc')
    b = execute(c, {}, 'create_physical_layout', dict(kind=KIND, rows=2, cols=4, gap=3))
    b = execute(c, b, 'place_component', dict(id='R1', hole='B1'))
    assert b['placements']['R1']['pins'] == {'a': 'B1', 'b': 'B2'}
    b = execute(c, b, 'move_component', dict(id='R1', hole='C2'))
    assert b['placements']['R1']['pins'] == {'a': 'C2', 'b': 'C1'}
    turned = execute(c, b, 'rotate_component', dict(id='R1'))
    assert turned['placements']['R1']['rotation'] != b['placements']['R1']['rotation']


def test_a_long_body_needs_wider_rows():
    c = Circuit(parts=[Part(id='V1', a='x', b='0', value=5), Part(id='C1', a='x', b='0', value=1e-6)])
    big = 'wima-mks4-400v-19x32x41.5'
    from app.physical.packages import CATALOG
    if CATALOG[big].get('values'):
        c.parts[1].value = CATALOG[big]['values'][0]
    elif CATALOG[big].get('value_range'):
        c.parts[1].value = CATALOG[big]['value_range'][0]
    b = made(c, packages={'C1': big})
    a, z = (b['holes'][h] for h in b['placements']['C1']['pins'].values())
    assert dist(a, z) * b['pitch_mm'] >= 41.5 + b['turret_mm']
    with pytest.raises(ValueError, match='Cannot place C1'):
        made(c, packages={'C1': big}, gap=2, rows=2)
    with pytest.raises(ValueError, match='the body needs 45.5 mm between turret centres, not 20 mm'):
        small = execute(c, {}, 'create_physical_layout', dict(kind=KIND, gap=2))
        execute(c, small, 'place_component', dict(id='C1', hole='A1', package=big, rotation=90))


def test_a_body_over_a_turret_in_use_is_refused():
    c = demo('rc')
    b = execute(c, {}, 'create_physical_layout', dict(kind=KIND, rows=2, cols=6, gap=3))
    b = execute(c, b, 'place_component', dict(id='R1', hole='A1', rotation=0, span=2))
    b = execute(c, b, 'place_component', dict(id='C1', hole='B1'))
    assert 'R1: the body covers turret B1, which is in use' in b['validation']['errors']


def test_no_tracks_solder_links_or_cut():
    c = demo('rc')
    b = made(c)
    for op in ('add_solder', 'add_track_cut'):
        with pytest.raises(ValueError, match='has no tracks'):
            execute(c, b, op, {'from': 'A1', 'to': 'A2'})
    with pytest.raises(ValueError, match='drilling template'):
        execute(c, b, 'propose_board_cut', {})
    with pytest.raises(ValueError, match='Occupied area'):
        execute(c, b, 'get_occupied_board_area', {})


def test_eight_leads_are_refused_with_advice():
    with pytest.raises(ValueError, match='more than three leads'):
        made(demo('tube_screamer_powered'))


def test_locked_parts_stay_and_changed_geometry_is_rejected():
    c = tube_stage()
    b = made(c)
    b = execute(c, b, 'lock_component_position', dict(id='R2'))
    again = execute(c, b, 'optimize_board_layout', dict(kind=KIND))
    assert again['placements']['R2'] == b['placements']['R2'] and again['validation']['valid']
    broken = json.loads(json.dumps(b))
    broken['holes']['A2'] = [0, 1]
    with pytest.raises(ValueError, match='disagree'):
        execute(c, broken, 'validate_physical_layout', {})


@pytest.mark.parametrize('bad', [dict(pitch_mm=4), dict(turret_mm=11), dict(pitch_mm=5, turret_mm=5),
                                 dict(gap=0), dict(rows=81), dict(copies=2), dict(pitch_mm=float('nan'))])
def test_impossible_boards(bad):
    with pytest.raises(ValueError):
        execute(demo('rc'), {}, 'create_physical_layout', dict(kind=KIND, **bad))


def export(c, b, layer, fmt):
    out = dispatch(c, b, 'export_physical_layout', dict(kind=KIND, layer=layer, format=fmt))
    assert out['name'] == f'{KIND}-{layer}.{fmt}'
    return base64.b64decode(out['bytes'])


def test_drilling_template_lists_the_turrets_in_use():
    c = tube_stage()
    b = made(c, clearance_mm=6)
    rows = list(table(export(c, b, 'drill', 'csv')))
    used = set(contacts(b).values()) | {h for pair in b['jumpers'] for h in pair}
    assert {r['turret'] for r in rows} == used
    for r in rows:
        x, y = b['holes'][r['turret']]
        assert float(r['x_mm']) == (x + .5) * b['pitch_mm'] and float(r['y_mm']) == (y + .5) * b['pitch_mm']
    drawn = export(c, b, 'drill', 'svg').decode()
    assert drawn.count('<circle') == len(used) and 'hole diameter from the turret datasheet' in drawn
    parts = dispatch(c, b, 'generate_bill_of_materials', dict(kind=KIND))['items']
    assert parts[-1]['quantity'] == len(used) and parts[-1]['category'] == 'turret'


def test_wire_list_has_lengths_and_other_documents_open():
    c = tube_stage()
    b = made(c)
    wires = [r for r in table(export(c, b, 'wiring', 'csv'))
             if r['operation'] == 'jumpers']
    assert [[r['start'], r['end']] for r in wires] == b['jumpers']
    for r in wires:
        assert float(r['straight_mm']) == pytest.approx(
            dist(b['holes'][r['start']], b['holes'][r['end']]) * b['pitch_mm'], abs=.06)
    for layer in ('components', 'jumpers', 'drill'):
        assert export(c, b, layer, 'png').startswith(b'\x89PNG')
        assert export(c, b, layer, 'pdf').startswith(b'%PDF')
    assert export(c, b, 'project', 'pdf').startswith(b'%PDF')
    for layer in ('copper', 'solder', 'cuts'):
        with pytest.raises(ValueError, match='Unsupported export layer'):
            export(c, b, layer, 'svg')
    with pytest.raises(ValueError, match='Unsupported export layer'):
        dispatch(demo('rc'), execute(demo('rc'), {}, 'generate_perfboard_layout', {}), 'export_physical_layout',
                 dict(kind='perfboard', layer='drill', format='svg'))


def test_assembly_order_plate_parts_wires_chassis():
    c = tube_stage()
    b = made(c)
    steps = dispatch(c, b, 'generate_assembly_instructions', dict(kind=KIND))['steps']
    kinds = [s['kind'] for s in steps]
    assert kinds[0] == 'turrets' and 'prepare' not in kinds and 'cut' not in kinds
    earth = kinds.index('chassis')
    assert kinds.count('under') == len(b['jumpers']) and max(
        i for i, k in enumerate(kinds) if k == 'under') < earth
    for i, s in enumerate(steps):
        if s['kind'] == 'insert':
            assert (i > earth) == s['external']


def test_every_board_kind_can_be_kept_in_one_project():
    from app.physical.boards import KINDS
    c = demo('rc')
    c.layouts = {k: execute(c, {}, f'generate_{k}_layout', {}) for k in KINDS}
    assert set(Circuit.model_validate(c.model_dump(mode='json')).layouts) == set(KINDS)


def test_the_drawing_marks_the_leads_of_diodes_and_polarized_capacitors():
    c = demo('tube_amp')
    b = execute(c, None, 'generate_turretboard_layout', dict(kind=KIND))
    drawn = export(c, b, 'components', 'svg').decode()
    assert drawn.count('>A</text>') == drawn.count('>K</text>') == 4
    assert '>+</text>' in drawn


def test_removing_a_wire_that_is_not_there_says_so():
    c = tube_stage()
    b = made(c)
    for op, noun in (('remove_jumper', 'jumper'), ('remove_solder', 'solder joint'), ('remove_track_cut', 'track cut')):
        with pytest.raises(ValueError, match=f'There is no {noun} between A1 and B1'):
            execute(c, b, op, {'from': 'A1', 'to': 'B1'})
