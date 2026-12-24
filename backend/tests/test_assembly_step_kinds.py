"""Assembly steps carry a kind and structured data, so a client can localize them."""
import pytest
from app.demos import demo
from app.manufacturing import dispatch, step_orientation
from app.physical import execute

KINDS = {'prepare', 'warning', 'cut', 'insert', 'solder', 'join', 'continuity', 'bridges'}


def steps_for(kind, name='rc'):
    circuit = demo(name)
    board = execute(circuit, None, f'generate_{kind}_layout', dict(kind=kind))
    return circuit, board, dispatch(circuit, board, 'generate_assembly_instructions', {})['steps']


@pytest.mark.parametrize('kind', ['breadboard', 'perfboard', 'stripboard'])
def test_every_step_has_a_known_kind_and_keeps_its_english_text(kind):
    _, _, steps = steps_for(kind)
    assert steps[0]['kind'] == 'prepare'
    assert steps[-1]['kind'] == 'bridges'
    for step in steps:
        assert step['kind'] in KINDS
        assert step['text']


def test_the_first_step_names_the_board_and_pitch():
    _, board, steps = steps_for('perfboard')
    assert steps[0]['board'] == 'perfboard'
    assert steps[0]['pitch'] == board['pitch_mm']


def test_each_part_has_one_insert_step_with_its_terminals_and_holes():
    circuit, board, steps = steps_for('perfboard')
    inserts = {s['id']: s for s in steps if s['kind'] == 'insert'}
    assert set(inserts) == {p.id for p in circuit.parts}
    for part_id, step in inserts.items():
        pins = board['placements'][part_id]['pins']
        assert {t['terminal']: t['hole'] for t in step['terminals']} == pins
        assert step['rotation'] == board['placements'][part_id]['rotation']
        assert step['name'] and step['units']


def test_solder_steps_exist_only_off_the_breadboard():
    circuit, _, soldered = steps_for('perfboard')
    assert sum(s['kind'] == 'solder' for s in soldered) == len(circuit.parts)
    _, _, plain = steps_for('breadboard')
    assert not any(s['kind'] == 'solder' for s in plain)


def test_joins_say_how_they_are_made():
    _, board, steps = steps_for('perfboard')
    joins = [s for s in steps if s['kind'] == 'join']
    assert len(joins) == len(board['solders']) + len(board['jumpers'])
    assert {s['via'] for s in joins} <= {'solder', 'jumper'}
    assert all(s['soldered'] for s in joins)


def test_cuts_are_reported_with_both_holes_on_a_stripboard():
    _, board, steps = steps_for('stripboard')
    cuts = [s for s in steps if s['kind'] == 'cut']
    assert [tuple(s['holes']) for s in cuts] == [tuple(c) for c in board['cuts']]


def test_terminals_are_printed_with_the_letters_of_the_schematic_symbol():
    import re
    from pathlib import Path

    from app.manufacturing import SYMBOLS, symbol

    assert [symbol('Q1', t) for t in 'abc'] == ['C', 'B', 'E']
    assert symbol('R1', 'a') == 'a'
    dart = (Path(__file__).parents[2] / 'frontend/lib/design_system/pin_names.dart').read_text()
    table = {k: tuple(re.findall(r"'([^']+)'", v)) for k, v in re.findall(r"'(\w)': \[([^\]]+)\]", dart)}
    assert table == SYMBOLS


@pytest.mark.parametrize('kind', ['breadboard', 'perfboard', 'stripboard'])
def test_insert_text_prints_a_pin_number_once_and_no_double_spaces(kind):
    _, _, steps = steps_for(kind)
    inserts = [s for s in steps if s['kind'] == 'insert']
    assert inserts
    for step in inserts:
        for terminal in step['terminals']:
            number = str(terminal['number'])
            if str(terminal['label']) == number:
                assert f"{number} ({terminal['symbol']}) to {terminal['hole']}" in step['text']
                assert f"{number} {number} (" not in step['text']
        assert '  ' not in step['text']
        if step['polarity']:
            assert f"{step['polarity'].rstrip('.')}. Check each terminal." in step['text']


def test_a_turned_part_is_not_described_as_if_it_were_not():
    """The sentence of the unturned package would contradict the holes of the same step."""
    for name in ('rc', 'bjt', 'fuzz'):
        for kind in ('breadboard', 'perfboard', 'stripboard'):
            for step in steps_for(kind, name)[2]:
                assert '+X' not in step['text']
    pkg = {'orientation': 'Top view: pin 1 upper left; numbers run counterclockwise'}
    assert step_orientation(pkg, 0) == pkg['orientation']
    assert step_orientation(pkg, 90).startswith('Top view before turning the part: pin 1')
