from app.audio_parts import LIBRARY
from app.ics import CATALOG
from app.models import DC, GENERIC
from app.reliability import catalog_levels


def test_every_named_model_has_a_level_and_none_claims_measurements():
    levels = catalog_levels()
    names = [name for entries in GENERIC.values() for name in entries]
    names += [*DC, *LIBRARY['speakers'], *LIBRARY['microphones'], *CATALOG]
    assert sorted(levels) == sorted(names)  # One flat list: no name is used twice.
    assert set(levels.values()) == {1, 2}


def test_documented_means_the_entry_names_its_source():
    levels = catalog_levels()
    for group in ('speakers', 'microphones'):
        for name, entry in LIBRARY[group].items():
            assert (levels[name] == 2) == bool(entry.get('source')), name
    assert all(levels[name] == 2 for name in DC)
    assert all(levels[name] == 1 for entries in GENERIC.values() for name in entries)
