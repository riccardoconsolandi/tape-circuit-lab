"""Polarized capacitors, and the pinout offered for the 2N2222."""
import pytest

from app.core import Circuit, Part
from app.erc import check
from app.physical import execute
from app.physical.packages import CATALOG, package_for


def part(id, value, *nets, **fields):
    return Part(id=id, value=value, **dict(zip('abc', nets)), **fields)


def circuit(a, b, **fields):
    return Circuit(parts=[part('V1', 9, 'vcc', '0'), part('R1', 1e4, 'vcc', 'out'),
                          part('R2', 1e4, 'out', '0'), part('C1', 1e-5, a, b, **fields)])


def reversed_findings(c):
    return [f for f in check(c) if f['code'] == 'reverse_polarity']


def test_the_wrong_way_round_is_reported_without_a_board():
    found = reversed_findings(circuit('0', 'out', polarized=True))
    assert [f['parts'] for f in found] == [['C1']]
    assert found[0]['detail'] == '-4.5 V' and found[0]['severity'] == 'warning'
    assert not reversed_findings(circuit('out', '0', polarized=True))
    assert not reversed_findings(circuit('0', 'out'))


def test_old_projects_keep_their_form_and_only_capacitors_take_the_flag():
    assert 'polarized' not in circuit('out', '0').model_dump()['parts'][3]
    assert 'polarized' not in circuit('out', '0', polarized=False).model_dump()['parts'][3]
    with pytest.raises(ValueError, match='only a capacitor'):
        part('R1', 1, 'a', 'b', polarized=True)


def test_a_board_gets_an_electrolytic_for_a_polarized_capacitor():
    c = circuit('out', '0', polarized=True)
    layout = execute(c, None, 'generate_perfboard_layout', {})
    assert layout['validation']['valid']
    assert CATALOG[layout['placements']['C1']['package']]['package_type'] == 'electrolytic'


def test_the_2n2222_defaults_to_the_emitter_base_collector_part():
    q = part('Q1', 1, 'c', 'b', 'e', model='2n2222')
    package = package_for(q)
    assert package['package_id'] == 'pn2222a'
    # The fields are collector, base, emitter: pin 1 of the PN2222A is the emitter.
    assert package['pin_order'] == ['c', 'b', 'a']
    assert package_for(q, 'p2n2222a')['pin_order'] == ['a', 'b', 'c']
