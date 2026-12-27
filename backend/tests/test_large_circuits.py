"""Circuits of up to 500 parts: project limit, growing boards, analyses and drawing."""
from time import perf_counter

import pytest

from app.analysis import measure, operating_point_details
from app.arrange import arrange
from app.core import MAX_PARTS, Circuit, Part
from app.demos import demo
from app.physical import execute, extracted_circuit
from app.physical.boards import definition, larger
from test_physical_routing_scale import rc_ladder

KINDS = ['breadboard', 'perfboard', 'stripboard', 'turretboard']


def pedals(copies):
    """Independent Big Muff pedals on one 9 V supply: transistors, diodes, potentiometers."""
    parts, count = [], {}
    for k in range(copies):
        for p in demo('big_muff').parts:
            supply = p.id[0] == 'V' and p.value >= 3
            if supply:
                rail = p.a
                if k:
                    continue
            count[p.id[0]] = count.get(p.id[0], 0)+1
            parts.append((p, k, f'{p.id[0]}{count[p.id[0]]}'))
    return Circuit(parts=[p.model_copy(update=dict(
        {t: n if n in ('0', rail) else f'{n}_{k}' for t, n in p.terminal_items()}, id=name)).model_dump()
        for p, k, name in parts])


def test_a_project_holds_500_parts_and_no_more():
    parts = [Part(id=f'R{i}', a='x', b='0', value=1) for i in range(1, MAX_PARTS+2)]
    assert MAX_PARTS == 500 and len(Circuit(parts=parts[:-1]).parts) == 500
    with pytest.raises(ValueError):
        Circuit(parts=parts)


@pytest.mark.parametrize('kind', KINDS)
def test_real_parts_beyond_64_get_a_valid_board(kind):
    # The rating check used to refuse more than 64 parts, and with it the whole board.
    circuit = pedals(3)
    assert len(circuit.parts) > 64
    board = execute(circuit, {}, f'generate_{kind}_layout', {})
    assert board['validation']['valid'] and board['validation']['rating_screen']['components']
    assert extracted_circuit(circuit, board).parts == circuit.parts


@pytest.mark.parametrize('kind', KINDS)
def test_500_parts_fit_by_growing_the_board(kind):
    circuit = rc_ladder(249)
    circuit = Circuit(parts=[*circuit.parts, Part(id='R250', a='n249', b='0', value=1000)])
    start = perf_counter()
    board = execute(circuit, {}, f'generate_{kind}_layout', {})
    assert perf_counter()-start < 60
    assert board['validation']['valid'] and len(board['placements']) == MAX_PARTS
    assert (board['copies'] > 1) == (kind == 'breadboard')


def test_a_full_breadboard_gets_a_neighbour_and_keeps_locked_parts():
    small = execute(rc_ladder(8), {}, 'generate_breadboard_layout', {'size': 400})
    small['placements']['R1']['locked'] = True
    board = execute(rc_ladder(40), small, 'generate_breadboard_layout', {})
    assert (board['size'], board['copies']) == (830, 2) and board['validation']['valid']
    assert board['placements']['R1'] == small['placements']['R1']
    assert any(h.startswith('2/') for p in board['placements'].values() for h in p['pins'].values())


def test_a_perfboard_already_made_grows_too():
    small = execute(rc_ladder(8), {}, 'generate_perfboard_layout', {'rows': 10, 'cols': 10})
    board = execute(rc_ladder(40), small, 'generate_perfboard_layout', {})
    assert board['rows'] > 10 and board['validation']['valid']


@pytest.mark.parametrize('kind,asked', [('breadboard', {'size': 400, 'copies': 1}),
                                       ('perfboard', {'rows': 10, 'cols': 10, 'copies': 1})])
def test_the_size_the_user_asked_for_is_never_changed(kind, asked):
    with pytest.raises(ValueError, match='Cannot place'):
        execute(rc_ladder(40), {}, f'generate_{kind}_layout', asked)


def test_every_larger_board_is_allowed_and_really_larger():
    for kind in KINDS[:3]:
        steps = [definition(s) for s in larger(dict(kind=kind), {})]
        areas = [s['rows']*s['cols']*s['copies'] for s in steps]
        assert areas == sorted(set(areas)) and areas[-1] >= 6300


def test_currents_and_power_of_500_parts():
    circuit = Circuit(parts=[Part(id='V1', a='x', b='0', value=5)]
                      + [Part(id=f'R{i}', a='x', b='0', value=1000) for i in range(1, MAX_PARTS)])
    details = operating_point_details(circuit, 'x', {})['components']
    assert details['R499']['terminal_A']['a'] == pytest.approx(.005, rel=1e-6)
    options = dict(waveform='sine', amplitude=0, offset=5, stop=1e-4, maxstep=1e-5)
    power = measure(circuit, 'power', 'x', options)['components']
    assert power['R499']['mean_W'] == pytest.approx(.025, rel=1e-6)
    with pytest.raises(ValueError, match='limited to 5120 requested steps'):
        measure(circuit, 'power', 'x', dict(options, stop=1, maxstep=1e-5))


def test_a_long_schematic_continues_below():
    tidy = arrange(rc_ladder(249))
    spots = {(p.x, p.y) for p in tidy.parts}
    assert len(spots) == len(tidy.parts) and arrange(tidy) == tidy
    assert max(x for x, _ in spots) < 12000 and max(y for _, y in spots) < 12000
