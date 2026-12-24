"""The AC probe result carries a structural hint from the circuit it measured."""
from app.core import Part, lowpass
from app.smart_probe_ac import simulate_ac_transfer


def hint(circuit, output='out'):
    return simulate_ac_transfer(circuit, 'vin', output)['topology']


def test_plain_rc_is_a_candidate_with_its_witnesses():
    assert hint(lowpass()) == dict(status='candidate', kind='rc_lowpass', witnesses=['R1', 'C1'])


def test_a_load_makes_it_ambiguous():
    c = lowpass()
    c.parts.append(Part(id='R2', a='out', b='0', value=10000))
    assert hint(c)['status'] == 'ambiguous'


def test_probing_the_source_node_gives_no_hint():
    assert hint(lowpass(), output='vin') is None
