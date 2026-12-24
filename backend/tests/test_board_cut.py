"""Cut proposal and explicit crop: dimensions, warnings, nets, undo and staleness."""
import base64
from copy import deepcopy
import json
import random

import pytest

import test_api  # noqa: F401
from app.core import Circuit, Part, lowpass
from app.demos import demo
from app.physical import execute
from app.physical.board_cut import propose
from app.physical.connectivity import extract_physical_netlist
from app.workbench import command


def board(kind='stripboard', circuit=None, **options):
    circuit = circuit or lowpass()
    return circuit, execute(circuit, {}, f'generate_{kind}_layout', options)


def test_dimensions_follow_from_the_grid():
    circuit = lowpass()
    b = execute(circuit, {}, 'create_physical_layout', dict(kind='perfboard', rows=20, cols=20))
    b = execute(circuit, b, 'add_jumper', {'from': 'C3', 'to': 'L14'})
    before = deepcopy(b)
    plan = execute(circuit, b, 'propose_board_cut', dict(margin_mm=2.54, tolerance_mm=.5))
    assert b == before
    # C..L is 10 columns, 3..14 is 12 rows; a pitch of margin needs one spare half pitch: B..M.
    assert plan['keep'] == [1, 12, 1, 14]
    assert plan['centre_span_mm'] == pytest.approx([9*2.54, 11*2.54])
    assert plan['finished_mm'] == pytest.approx([12*2.54, 14*2.54])
    assert plan['rough_cut_mm'] == pytest.approx([12*2.54+1, 14*2.54+1])
    assert all(v == pytest.approx(1.5*2.54) for v in plan['hole_to_edge_mm'].values())
    tight = execute(circuit, b, 'propose_board_cut', dict(margin_mm=0))
    assert tight['keep'] == [2, 11, 2, 13]
    assert all(v == pytest.approx(1.27) for v in tight['hole_to_edge_mm'].values())


@pytest.mark.parametrize('kind', ['perfboard', 'stripboard'])
@pytest.mark.parametrize('name', ['rc', 'pot', 'clip', 'bjt', 'fuzz', 'feedback_fuzz'])
def test_crop_preserves_parts_links_cuts_and_nets(kind, name):
    circuit = lowpass() if name == 'rc' else demo(name)
    circuit, b = board(kind, circuit)
    plan = execute(circuit, b, 'propose_board_cut', {})
    if not plan['cut_needed']:
        pytest.skip('Generated layout already fills the board')
    new = execute(circuit, b, 'apply_board_cut', dict(keep=plan['keep'], confirm=True))
    assert [new['cols'], new['rows']] == [plan['finished_columns'], plan['finished_rows']]
    assert new['dimensions_mm'] == pytest.approx(plan['finished_mm'])
    assert extract_physical_netlist(new) == extract_physical_netlist(b)
    assert {k: len(new[k]) for k in ('cuts', 'jumpers', 'solders', 'placements')} == \
        {k: len(b[k]) for k in ('cuts', 'jumpers', 'solders', 'placements')}
    assert new['validation']['valid'] == b['validation']['valid']
    # Cutting the cropped board again asks for nothing more.
    assert execute(circuit, new, 'propose_board_cut', {})['cut_needed'] is False


def test_random_links_never_change_a_net():
    rng = random.Random(7)
    circuit = lowpass()
    for _ in range(25):
        b = execute(circuit, {}, 'create_physical_layout',
                    dict(kind='stripboard', rows=16, cols=18, direction=rng.choice(['horizontal', 'vertical'])))
        for _ in range(4):
            a, z = rng.sample([h for h, (x, y) in b['holes'].items() if 3 < x < 14 and 3 < y < 12], 2)
            if [a, z] not in b['jumpers'] and [z, a] not in b['jumpers']:
                b = execute(circuit, b, 'add_jumper', {'from': a, 'to': z})
        b = execute(circuit, b, 'place_component', dict(id='R1', hole='F8'))
        plan = propose(b, {})
        new = execute(circuit, b, 'apply_board_cut', dict(keep=plan['keep'], confirm=True))
        assert extract_physical_netlist(new) == extract_physical_netlist(b)


def test_apply_needs_confirmation_and_a_current_proposal():
    circuit, b = board()
    plan = execute(circuit, b, 'propose_board_cut', {})
    with pytest.raises(ValueError, match='Confirm'):
        execute(circuit, b, 'apply_board_cut', dict(keep=plan['keep']))
    with pytest.raises(ValueError, match='out of date'):
        execute(circuit, b, 'apply_board_cut', dict(keep=[0, 5, 0, 5], confirm=True))
    with pytest.raises(ValueError, match='out of date'):
        execute(circuit, b, 'apply_board_cut', dict(keep=plan['keep'], margin_mm=12, confirm=True))


@pytest.mark.parametrize('bad', [-1, 51, float('nan'), True, '3'])
def test_invalid_margin_is_refused(bad):
    circuit, b = board()
    with pytest.raises(ValueError):
        execute(circuit, b, 'propose_board_cut', dict(margin_mm=bad))


def test_external_parts_and_unknown_wire_paths_are_declared():
    circuit = Circuit(parts=[Part(id='V1', a='vin', b='0', value=1),
                             Part(id='P1', a='vin', b='out', c='0', value=10000)])
    circuit, b = board('perfboard', circuit)
    codes = {w['code']: w['items'] for w in execute(circuit, b, 'propose_board_cut', {})['warnings']}
    external = sorted(k for k, p in b['placements'].items() if p['external'])
    assert external
    assert codes['external_parts'] == codes['undefined_wire_paths'] == external


def test_jumper_over_a_body_is_reported():
    circuit = lowpass()
    b = execute(circuit, {}, 'create_physical_layout', dict(kind='perfboard'))
    b = execute(circuit, b, 'place_component', dict(id='R1', hole='D8'))
    x = [b['holes'][h][0] for h in b['placements']['R1']['pins'].values()]
    column = chr(65 + sum(x)//2)
    b = execute(circuit, b, 'add_jumper', {'from': column+'5', 'to': column+'11'})
    codes = {w['code'] for w in execute(circuit, b, 'propose_board_cut', {})['warnings']}
    assert 'jumper_crosses_body' in codes and 'layout_not_valid' in codes


def test_breadboard_gets_a_compatible_size_never_a_cut():
    circuit, b = board('breadboard')
    plan = execute(circuit, b, 'propose_board_cut', {})
    assert plan['cuttable'] is False and 'finished_mm' not in plan and 400 in plan['compatible_presets']
    with pytest.raises(ValueError, match='never cut'):
        execute(circuit, b, 'apply_board_cut', dict(confirm=True))


@pytest.mark.parametrize('fmt,magic', [('svg', b'<svg'), ('png', b'\x89PNG'), ('pdf', b'%PDF'),
                                       ('csv', b'quantity'), ('json', b'{')])
def test_cut_plan_exports(fmt, magic):
    circuit, b = board()
    circuit.layouts['stripboard'] = b
    out = command(circuit, 'export_physical_layout', dict(kind='stripboard', layer='cut', format=fmt))
    raw = base64.b64decode(out['bytes'])
    assert raw.startswith(magic) and out['name'] == f'stripboard-cut.{fmt}'
    if fmt == 'json':
        assert json.loads(raw)['estimate'] is True
    if fmt == 'svg':
        assert b'Finished board' in raw


def test_api_crop_is_one_undoable_revision(tmp_path, monkeypatch):
    from starlette.testclient import TestClient
    from app import main
    from app.persistence import Store
    monkeypatch.setattr(main, 'store', Store(tmp_path))
    with TestClient(main.app, headers={'Authorization': 'Bearer '+main.token}) as client:
        def call(op, status=200, **data):
            reply = client.post('/api/'+op, json=data)
            assert reply.status_code == status, reply.text
            return reply.json()
        made = call('generate_stripboard_layout', revision=0, kind='stripboard')
        original = made['circuit']['layouts']['stripboard']
        plan = call('propose_board_cut', revision=1, kind='stripboard')
        assert call('state')['revision'] == 1
        call('apply_board_cut', 409, revision=0, kind='stripboard', keep=plan['keep'], confirm=True)
        cropped = call('apply_board_cut', revision=1, kind='stripboard', keep=plan['keep'], confirm=True)
        assert cropped['revision'] == 2
        assert cropped['circuit']['layouts']['stripboard']['cols'] == plan['finished_columns']
        assert call('undo', revision=2)['circuit']['layouts']['stripboard'] == original
        again = call('redo', revision=3)['circuit']['layouts']['stripboard']
        assert again['cols'] == plan['finished_columns']
