"""The package catalog must not claim more than its sources support."""
import json
from pathlib import Path
import pytest
from app.demos import demo
from app.physical import execute
from app.physical.packages import package_for

CATALOG = json.loads((Path(__file__).parents[2] / 'library/packages/catalog.json').read_text())
STATUSES = {'documented', 'unverified', 'template'}


def entries(**fields):
    return [(k, p) for k, p in CATALOG.items() if all(p.get(f) == v for f, v in fields.items())]


def test_every_entry_has_consistent_pinout_data():
    for key, p in CATALOG.items():
        assert len(set(p['order'])) == len(p['order']), key
        assert len(p['labels'].split()) >= len(p['order']), key


def test_declared_status_is_a_known_word():
    for key, p in CATALOG.items():
        assert p.get('verification_status', 'template') in STATUSES, key


def test_documented_entries_name_manufacturer_and_a_web_source():
    documented = entries(verification_status='documented')
    assert len(documented) >= 15
    for key, p in documented:
        assert p.get('manufacturer'), key
        assert str(p.get('source', '')).startswith('https://'), key


def test_any_entry_naming_a_manufacturer_cites_a_source():
    for key, p in CATALOG.items():
        if p.get('manufacturer') or p.get('commercial_name'):
            assert p.get('source'), key


def test_generic_package_families_never_claim_to_be_documented():
    for key in ('axial', 'ceramic', 'film', 'electrolytic', 'to92', 'to18', 'jfet', 'mosfet', 'opamp'):
        assert CATALOG[key].get('verification_status') != 'documented', key
        assert not CATALOG[key].get('manufacturer'), key


def test_documented_semiconductors_carry_ratings_for_the_screen():
    for key, p in entries(verification_status='documented'):
        if p['kind'] in ('Q', 'D', 'J', 'M'):
            assert p.get('ratings'), key


@pytest.mark.parametrize('part,package', [
    ('R1', '2n3904'),            # a resistor in a transistor package
    ('R1', 'tl072-pdip8-footprint'),
    ('C1', 'bat41'),
    ('R1', 'does-not-exist'),
])
def test_a_package_for_another_kind_of_part_is_refused(part, package):
    circuit = demo('rc')
    placed = next(p for p in circuit.parts if p.id == part)
    with pytest.raises(ValueError, match='incompatible|unknown'):
        package_for(placed, package)


def test_a_transistor_refuses_the_wrong_polarity_family():
    circuit = demo('pnp')
    q = next(p for p in circuit.parts if p.id[0] == 'Q')
    assert package_for(q, 'onsemi-2n3906')
    with pytest.raises(ValueError, match='PNP model cannot use an NPN device'):
        package_for(q, '2n3904')


def test_placing_with_an_incompatible_package_leaves_the_layout_unchanged():
    circuit = demo('rc')
    board = execute(circuit, {}, 'create_physical_layout', dict(kind='breadboard'))
    with pytest.raises(ValueError, match='incompatible'):
        execute(circuit, board, 'place_component', dict(id='R1', hole='A1', package='2n3904'))
    assert 'R1' not in board.get('placements', {})
