"""Valves and speakers built from the numbers of their records, and what stays for consultation."""
import math

import pytest

from app import derived, library, tubes
from app.core import Circuit, Part
from app.physical import execute
from app.spice import simulate

LETTERS = 'abcdefghij'


def part(id, nets, value=1, **fields):
    return Part(id=id, value=value, **dict(zip(LETTERS, nets)), **fields)


def linked(target, record):
    fields, _ = library.link(target, library.shipped()[record])
    return Part.model_validate(target.model_dump() | fields)


def volts(*parts, probe='p'):
    op = simulate(Circuit(parts=list(parts)), 'op', probe)
    return dict(zip(op['nodes'], op['rows'][0][1:]))


def triode_current(d, va, vg):
    e1 = va / d['kp'] * math.log1p(math.exp(d['kp'] * (1 / d['mu'] + vg / math.sqrt(d['kvb'] + va * va))))
    return 2 * e1 ** d['ex'] / d['kg1'] if e1 > 0 else 0


@pytest.mark.parametrize('record, vg', [('tube-ecc83', -2), ('tube-6sn7gtb', -8), ('tube-300b', -60)])
def test_triodes_follow_their_fit(record, vg):
    valve = linked(part('T1', ('p', 'g', '0')), record)
    found = volts(part('V1', ('p', '0'), 250), part('V2', ('g', '0'), vg), valve)
    assert found['p'] == pytest.approx(250)
    load = volts(part('V1', ('b', '0'), 300), part('V2', ('g', '0'), vg), part('R1', ('b', 'p'), 100), valve)
    current = (300 - load['p']) / 100
    assert current == pytest.approx(triode_current(tubes.numbers('T1', valve.model), load['p'], vg), rel=.01)


def test_ecc83_at_its_typical_point():
    valve = linked(part('T1', ('p', 'g', '0')), 'tube-ecc83')
    found = volts(part('V1', ('b', '0'), 350), part('V2', ('g', '0'), -2), part('R1', ('b', 'p'), 1e5), valve)
    # The datasheet curves give about 1 mA around Va 250 V with a 100 kohm load.
    assert (350 - found['p']) / 1e5 == pytest.approx(1.1e-3, rel=.25)


def test_dual_triode_with_its_centre_tapped_heater():
    nets = ('p1', 'g', '0', 'h', 'h', 'p2', 'g', '0', '0')
    valve = linked(part('H1', nets), 'tube-ecc83')
    assert tubes.family(valve.model) == 'koren2' and valve.heater_ohms == pytest.approx(42, rel=.01)
    found = volts(part('V1', ('b', '0'), 300), part('V2', ('g', '0'), -1), part('V3', ('h', '0'), 6.3),
                  part('R1', ('b', 'p1'), 1e5), part('R2', ('b', 'p2'), 1e5), valve, probe='p1')
    assert found['p1'] == pytest.approx(found['p2']) and 100 < found['p1'] < 290


def test_pentode_and_rectifier():
    pentode = linked(part('H1', ('p', 'g1', 'g2', 'k', 'k', 'h', '0'), model='pentode'), 'tube-el34')
    found = volts(part('V1', ('p', '0'), 250), part('V2', ('g2', '0'), 250), part('V3', ('g1', '0'), -13.5),
                  part('R9', ('k', '0'), 1e-3), pentode)
    assert found['p'] == pytest.approx(250)
    diode = linked(part('D1', ('a', 'k')), 'tube-gz34')
    found = volts(part('V1', ('a', '0'), 20), diode, part('R1', ('k', '0'), 1e-3), probe='k')
    # 0.348 A at 20 V on the forward curve.
    assert found['k'] / 1e-3 == pytest.approx(.348, rel=.07)
    for valve in (pentode, diode):
        circuit = Circuit(parts=[part('V1', ('p', '0'), 12), valve,
                                 *(part(f'R{n}', (net, '0'), 1000) for n, net in enumerate(dict.fromkeys(valve.pins()), 1)
                                   if net != '0')])
        assert execute(circuit, None, 'generate_perfboard_layout', {})['validation']['valid']


def test_speakers_take_their_own_numbers():
    speaker = linked(part('Y1', ('a', '0'), model='visaton-frs8'), 'eminence-820h')
    assert speaker.model.startswith('speaker(re=3.64') and speaker.watts == 20


def test_vacuum_rectifier_excludes_breadboard_even_below_24_volts():
    diode = linked(part('D1', ('a', 'k')), 'tube-gz34')
    circuit = Circuit(parts=[part('V1', ('a', '0'), 10), diode, part('R1', ('k', '0'), 470)])
    with pytest.raises(ValueError, match='Breadboard excluded'):
        execute(circuit, None, 'generate_breadboard_layout', {})
    report = execute(circuit, None, 'generate_stripboard_layout', {})['validation']
    assert report['valid']
    assert report['hazards'][0].startswith('Hazard: tube circuit')


def test_what_lacks_numbers_is_only_consulted():
    target = part('Y1', ('a', '0'), model='visaton-frs8')
    with pytest.raises(ValueError, match='consulted'):
        library.link(target, library.shipped()['orange-ppc108'])
    found = library.search(None, 'PPC108')['components'][0]
    assert found['consult_only'] and not found['has_card']


@pytest.mark.parametrize('name', ['tube-6ak5', 'tube-kt66', 'tube-kt77', 'tube-kt88'])
def test_fixed_screen_curve_cannot_be_linked_as_a_triode(name):
    record = library.shipped()[name]
    assert library.summary(record)['consult_only'] == 'a screen-grid model for the fitted plate curves'
    assert not library.summary(record)['has_card']
    with pytest.raises(ValueError, match='screen-grid model'):
        library.link(part('T1', ('p', 'g', '0')), record)


def test_every_derived_card_is_accepted_and_solves():
    for record in library.shipped().values():
        kinds, lacking, cards = derived.plan(record)
        for kind, card in cards.items():
            if kind == 'Y':
                part('Y1', ('a', '0'), model=card)
            elif tubes.family(card):
                tubes.numbers(record['id'], card)
