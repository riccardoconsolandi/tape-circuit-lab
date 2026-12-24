from copy import deepcopy

import pytest

from app.core import lowpass
from app.physical import execute
from app.physical.boards import blank


@pytest.mark.parametrize('kind', ['perfboard', 'stripboard'])
def test_hole_extent_and_mm_are_read_only(kind):
    board = blank({'kind': kind, 'rows': 20, 'cols': 20})
    board['jumpers'] = [['C3', 'L14']]
    board['solders'] = [['E5', 'F5']]
    before = deepcopy(board)
    report = execute(lowpass(), board, 'get_occupied_board_area', {})
    assert (report['hole_columns'], report['hole_rows']) == (10, 12)
    assert report['centre_span_mm'] == pytest.approx([22.86, 27.94])
    assert report['envelope_mm'] == pytest.approx([25.4, 30.48])
    assert report['edge_margin_mm'] == pytest.approx(1.27)
    assert board == before


def test_empty_and_breadboard_refusal():
    assert execute(lowpass(), blank({'kind': 'perfboard'}),
                   'get_occupied_board_area', {}) == {'empty': True}
    with pytest.raises(ValueError, match='only available'):
        execute(lowpass(), blank({'kind': 'breadboard'}),
                'get_occupied_board_area', {})
    with pytest.raises(ValueError, match='single board'):
        execute(lowpass(), blank({'kind': 'perfboard', 'copies': 2}),
                'get_occupied_board_area', {})


def test_cut_and_component_envelope_are_included():
    circuit = lowpass()
    board = execute(circuit, {}, 'create_physical_layout', {'kind': 'stripboard'})
    board = execute(circuit, board, 'place_component',
                    {'id': 'R1', 'hole': 'F6', 'rotation': 90})
    board = execute(circuit, board, 'add_track_cut', {'from': 'B2', 'to': 'C2'})
    report = execute(circuit, board, 'get_occupied_board_area', {})
    assert report['hole_columns'] >= 5
    assert report['hole_rows'] >= 5
    assert report['envelope_mm'][0] >= report['centre_span_mm'][0] + 2.54
    assert report['envelope_mm'][1] >= report['centre_span_mm'][1] + 2.54


def test_external_parts_are_reported_as_incomplete():
    board = blank({'kind': 'perfboard'})
    board['placements']['P1'] = {'pins': {'a': 'A1', 'b': 'B1'},
                                  'package': 'unknown', 'external': True}
    report = execute(lowpass(), board, 'get_occupied_board_area', {})
    assert report['incomplete_parts'] == ['P1']


def test_body_extending_beyond_existing_board_is_flagged():
    circuit = lowpass()
    board = execute(circuit, {}, 'create_physical_layout', {'kind': 'perfboard'})
    board = execute(circuit, board, 'place_component',
                    {'id': 'R1', 'hole': 'B1'})
    report = execute(circuit, board, 'get_occupied_board_area', {})
    assert report['exceeds_board'] is True
