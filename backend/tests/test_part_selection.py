"""Catalog parts are offered and picked according to what the circuit asks of them."""
import pytest
from app.core import Circuit
from app.demos import demo
from app.physical.packages import CATALOG
from app.physical.placement import validate
from app.physical.routing import generate
from app.physical.selection import _rectifier, needs, recommend, selection


def part(i, a, b, value):
    return dict(id=i, a=a, b=b, value=value)


HIGH = Circuit(parts=[part('V1', 'rail', '0', 300), part('R1', 'rail', 'k', 100000),
                      part('R2', 'k', '0', 1500), part('C1', 'rail', '0', 100e-6)])
LOW = Circuit(parts=[part('V1', 'v', '0', 9), part('R1', 'v', 'n', 10000),
                     part('R2', 'n', '0', 10000), part('C1', 'n', '0', 100e-6)])


def test_high_voltage_hides_parts_that_cannot_stand_it():
    offered = selection(HIGH)['C1']
    assert offered['voltage_V'] >= 450
    assert offered['hidden'] > 0 and offered['suitable']
    for key in offered['suitable']:
        rating = CATALOG[key].get('ratings', {}).get('voltage_V')
        assert rating is None or rating >= offered['voltage_V'], key


def test_the_same_value_gets_a_smaller_part_at_nine_volts():
    low, high = selection(LOW)['C1'], selection(HIGH)['C1']
    assert set(low['suitable']) > set(high['suitable'])
    small = CATALOG[recommend(LOW)['C1']]
    chosen = CATALOG[recommend(HIGH)['C1']]
    assert small['verification_status'] == 'documented'
    assert small['body_mm'][0]*small['body_mm'][1] < chosen['body_mm'][0]*chosen['body_mm'][1]
    assert chosen['ratings']['voltage_V'] >= 450
    assert chosen['verification_status'] == 'documented'


def test_resistor_power_decides_the_body():
    hot = Circuit(parts=[part('V1', 'v', '0', 12), part('R1', 'v', '0', 100)])
    assert needs(hot)['R1']['power_W'] >= 2.8
    assert CATALOG[recommend(hot)['R1']]['ratings']['power_W'] >= 2.8


def test_generated_board_uses_the_recommended_parts_and_passes_the_screen():
    board = generate(HIGH, None, dict(kind='perfboard', timeout=10))
    assert board['placements']['C1']['package'] == recommend(HIGH)['C1']
    assert not validate(HIGH, board)['errors']


def test_a_choice_of_the_user_is_kept_and_an_unrated_one_is_reported():
    board = generate(HIGH, None, dict(kind='perfboard', timeout=10,
                                      packages={'R1': 'axial'}))
    assert board['placements']['R1']['package'] == 'axial'
    assert any(w.startswith('R1: no datasheet rating') for w in validate(HIGH, board)['warnings'])


def transformer(turns, blocked):
    series = dict(id='C1', a='in', b='p', value=1e-6) if blocked else part('R2', 'in', 'p', 1000)
    return Circuit(parts=[part('V1', 'in', '0', 12), series,
                          dict(id='F1', a='p', b='0', c='s', d='0', value=5.6,
                               model='transformer', turns_ratio=turns),
                          part('R1', 's', '0', 8)])


def hammond(circuit):
    return [k for k in selection(circuit)['F1']['suitable'] if k.startswith('hammond')]


def test_an_output_transformer_is_offered_only_for_its_turns_ratio():
    assert hammond(transformer(0.028284, blocked=True)) == ['hammond-125h-8ohm']
    assert hammond(transformer(0.02, blocked=True)) == ['hammond-125h-4ohm']
    assert hammond(transformer(0.04, blocked=True)) == []


def test_a_push_pull_transformer_is_hidden_when_direct_current_crosses_its_primary():
    fed = transformer(0.028284, blocked=False)
    assert needs(fed)['F1']['primary_A'] > 0.01
    assert hammond(fed) == []
    assert 'transformer-4wire' in selection(fed)['F1']['suitable']


def test_a_circuit_without_a_solution_hides_nothing():
    broken = Circuit(parts=[part('V1', 'a', '0', 5), part('V2', 'a', '0', 9),
                            part('R1', 'a', '0', 1000)])
    assert needs(broken) == {}
    assert selection(broken)['R1']['hidden'] == 0


def winding(volts, *rest):
    return Circuit(parts=[part('V1', 'w', '0', volts), *rest])


def diode(i, a, b):
    return dict(id=i, a=a, b=b, value=1)


def rated(circuit, name):
    ratings = CATALOG[recommend(circuit)[name]]['ratings']
    return ratings.get('VR_V') or ratings['voltage_V']


def test_every_diode_of_a_bridge_blocks_the_peak_of_its_winding():
    """The two-tube example mounted a 75 V 1N4148 in its 200 V supply bridge."""
    amp = demo('tube_amp')
    board = generate(amp, None, dict(kind='turretboard', timeout=20))
    peak = 200 * 2 ** .5
    for name in ('D1', 'D2', 'D3', 'D4'):
        assert needs(amp)[name]['voltage_V'] == pytest.approx(peak * 2)
        assert CATALOG[board['placements'][name]['package']]['ratings']['VR_V'] >= peak * 2
    for name in ('C4', 'C5', 'R2'):
        assert CATALOG[board['placements'][name]['package']]['ratings']['voltage_V'] >= peak
    assert not any(' calls for ' in w for w in validate(amp, board)['warnings'])

    board['placements']['D4']['package'] = '1n4148'
    assert any(w.startswith('D4: rated 75 V, this circuit calls for 566 V')
               for w in validate(amp, board)['warnings'])


@pytest.mark.parametrize('volts', [55, 250])
@pytest.mark.parametrize('turned', [False, True])
def test_a_half_wave_diode_blocks_twice_the_peak_and_its_capacitor_the_peak(volts, turned):
    peak = volts * 2 ** .5
    ends = ('out', 'w') if turned else ('w', 'out')  # Turned: a negative supply, off in the DC solution.
    circuit = winding(volts, diode('D1', *ends), part('C1', 'out', '0', 1e-6), part('R1', 'out', '0', 100000))
    assert rated(circuit, 'D1') >= 2 * peak
    assert rated(circuit, 'C1') >= peak


@pytest.mark.parametrize('volts', [55, 250])
def test_centre_tap_diodes_block_twice_the_peak(volts):
    circuit = winding(volts, part('V2', '0', 'x', volts), diode('D1', 'w', 'out'), diode('D2', 'x', 'out'),
                      part('C1', 'out', '0', 1e-6), part('R1', 'out', '0', 100000))
    for name in ('D1', 'D2'):
        assert rated(circuit, name) >= 2 * volts * 2 ** .5
    assert rated(circuit, 'C1') >= volts * 2 ** .5


def test_a_rectifier_behind_a_transformer_a_fuse_and_a_doubler_is_found():
    circuit = Circuit(parts=[
        part('V1', 'live', '0', 40),
        dict(id='F1', a='live', b='0', c='s', d='0', value=5, model='transformer', turns_ratio=3),
        part('R1', 's', 'x', 1), part('C1', 'x', 'y', 1e-6),
        diode('D1', '0', 'y'), diode('D2', 'y', 'out'), part('C2', 'out', '0', 1e-6),
        diode('D3', 'q', '0'), part('R2', 'out', 'q', 100000)])
    fed, floor, _ = _rectifier(circuit)
    peak = 120 * 2 ** .5
    assert fed == pytest.approx({'D1': 2 * peak, 'D2': 2 * peak})
    assert floor['C2'] == pytest.approx(2 * peak)
    assert rated(circuit, 'C2') >= 2 * peak


def test_parts_after_a_transformer_fed_bridge_are_rated_for_its_secondary():
    circuit = Circuit(parts=[
        part('V1', 'live', '0', 20),
        dict(id='F1', a='live', b='0', c='s', d='t', value=5, model='transformer', turns_ratio=5),
        diode('D1', 's', 'hv'), diode('D2', 't', 'hv'), diode('D3', '0', 's'), diode('D4', '0', 't'),
        part('R1', 'hv', 'mid', 10000), part('C1', 'mid', '0', 1e-6), part('R2', 'mid', '0', 100000)])
    assert needs(circuit)['C1']['voltage_V'] >= 100 * 2 ** .5 * .85
    assert rated(circuit, 'D1') >= 200 * 2 ** .5


def test_a_nine_volt_rectifier_keeps_the_small_diode():
    circuit = Circuit(parts=[part('V1', 'a', 'b', 9), diode('D1', 'a', '0'),
                             diode('D2', '0', 'b'), part('R1', 'a', '0', 1000)])
    assert _rectifier(circuit)[0] == {}
    assert 'D1' not in recommend(circuit)
