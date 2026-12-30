"""Library records: what is shipped, linking to a part, and components of your own."""
import pytest

from app import library
from app.core import Part
from app.physical.packages import package_for
from app.spice import simulate
from app.core import Circuit


def part(id, value=1, **fields):
    letters = 'abc' if id[0] in 'QJM' else 'ab'
    return Part(id=id, value=value, **{k: f'n{k}' for k in letters}, **fields)


def own(**changes):
    return dict(id='mio-trasformatore', record_type='device', kind='F', category='magnetics',
                name='Trasformatore del caricatore', origin='ai_mcp', electrical_characteristics={
                    'turns_ratio': dict(typ=.05, unit='1', provenance='USER_MEASURED'),
                    'inductance_primary': dict(typ=2.0, unit='H', provenance='ESTIMATED',
                                               method='from size')}) | changes


def test_every_shipped_record_is_well_formed_and_says_so():
    records = library.shipped()
    assert len(records) > 300
    for record in records.values():
        library.check(record)
        assert record['record_type'] != 'generic'
        assert 'VALIDATED' not in record.get('status', [])


def test_every_shipped_card_is_accepted_by_the_simulator_whitelist():
    for record in library.shipped().values():
        for index, _ in enumerate(m for m in record.get('models', []) if m.get('card')):
            fields, _ = library.link(part(record['kind']+'1'), record, index)
            assert fields['model'].startswith('.model')


def test_linking_a_transistor_keeps_the_pinout_of_the_record():
    found = library.search(None, '2n3904 onsemi', 'Q')['components']
    assert 'onsemi-2n3904' in [c['id'] for c in found]
    q = part('Q1')
    fields, account = library.link(q, library.get('onsemi-2n3904', None))
    linked = Part.model_validate(q.model_dump() | fields)
    assert linked.pinout == 'cba' and 'generic' in account['simulation']
    assert package_for(linked)['package_id'] == '2n3904'
    with pytest.raises(ValueError, match='another pinout'):
        package_for(linked, 'p2n2222a')
    with pytest.raises(ValueError, match='for a Q'):
        library.link(part('R1'), library.get('onsemi-2n3904', None))


def test_a_linked_card_simulates():
    record = next(r for r in library.shipped().values()
                  if r['kind'] == 'J' and r.get('subtype') == 'njf' and any(m.get('card') for m in r.get('models', [])))
    j = Part(id='J1', a='drain', b='0', c='s', value=1)
    fields, _ = library.link(j, record)
    circuit = Circuit(parts=[Part(id='V1', a='vcc', b='0', value=9), Part(id='R1', a='vcc', b='drain', value=4700),
                             Part(id='R2', a='s', b='0', value=1000), Part.model_validate(j.model_dump() | fields)])
    result = simulate(circuit, 'op', 'drain')
    assert 0 < result['rows'][0][1+result['nodes'].index('drain')] < 9


def test_a_component_of_your_own_with_partial_data(tmp_path):
    library.save(own(), tmp_path)
    record = library.get('mio-trasformatore', tmp_path)
    assert library.estimated(record) == ['inductance_primary']
    fields, account = library.link(Part(id='F1', a='p1', b='0', c='s1', d='0', value=1, model='transformer'), record)
    assert fields['turns_ratio'] == .05 and fields['value'] == 2.0
    assert account['copied']['value']['provenance'] == 'ESTIMATED'
    library.remove('mio-trasformatore', tmp_path)
    with pytest.raises(ValueError, match='Unknown'):
        library.get('mio-trasformatore', tmp_path)


@pytest.mark.parametrize('changes, message', [
    (dict(origin='catalog'), 'origin user or ai_mcp'),
    (dict(id='../x'), 'does not match'),
    (dict(id='onsemi-2n3904'), 'shipped library'),
    (dict(electrical_characteristics={'turns_ratio': dict(typ=1, unit='1', provenance='ESTIMATED')}), 'method'),
])
def test_a_wrong_record_is_refused(tmp_path, changes, message):
    with pytest.raises(ValueError, match=message):
        library.save(own(**changes), tmp_path)
    assert not list(tmp_path.glob('*.json'))


def test_shipped_records_cannot_be_removed(tmp_path):
    with pytest.raises(ValueError, match='your own'):
        library.remove('onsemi-2n3904', tmp_path)
