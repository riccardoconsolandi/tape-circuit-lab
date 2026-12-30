"""Reliability level of each named model (specification §8.3).

The level follows from what the entry already declares: 1 for an ideal or
illustrative set, 2 for one with a documented source. Level 3 means a comparison
with measurements of the real part, which none of these models has had, so
nothing here is ever level 3.
"""
from .audio_parts import LIBRARY
from .ics import CATALOG
from .models import DC, GENERIC


def catalog_levels():
    """{model name: level} for every named model the service offers."""
    levels = {name: 1 for entries in GENERIC.values() for name in entries}
    for group in ('speakers', 'microphones'):
        for name, entry in LIBRARY[group].items():
            documented = entry.get('status') == 'datasheet' and entry.get('source')
            levels[name] = 2 if documented else 1
    levels.update({name: 2 for name in DC})
    levels.update({name: entry['level'] for name, entry in CATALOG.items()})
    return levels


def part_level(part, levels=None):
    """Level of the model a part uses. A typed or imported card is only as good as
    the source given for it."""
    name = part.model.strip().lower()
    if name.startswith('.'):
        return 2 if part.provenance.strip() else 1
    return (catalog_levels() if levels is None else levels).get(name, 1)
