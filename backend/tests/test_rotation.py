"""A quarter turn skips orientations that fall off the board instead of getting stuck."""
import pytest
from app.demos import demo
from app.physical import execute


def capacitor_at(hole, rotation):
    circuit = demo('rc')
    board = execute(circuit, None, 'create_physical_layout', dict(kind='breadboard'))
    board = execute(circuit, board, 'place_component',
                    dict(kind='breadboard', id='C1', hole=hole, rotation=rotation, package='ceramic'))
    return circuit, board


def rotate(placed, **extra):
    circuit, board = placed
    board = execute(circuit, board, 'rotate_component', dict(kind='breadboard', id='C1', **extra))
    return board['placements']['C1']['rotation']


def test_skips_the_orientation_that_leaves_the_board():
    # Vertical at column B: turning to 180 degrees would need a column left of A.
    assert rotate(capacitor_at('B12', 90)) == 270


def test_takes_the_plain_quarter_turn_when_it_fits():
    assert rotate(capacitor_at('B12', 0)) == 90


def test_an_explicit_rotation_is_never_replaced():
    with pytest.raises(ValueError, match='outside usable area'):
        rotate(capacitor_at('B12', 90), rotation=180)
