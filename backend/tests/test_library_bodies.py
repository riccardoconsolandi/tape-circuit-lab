"""Every library part that goes into a schematic has a body with as many pins as the part."""
from app import derived, library, tubes
from app.core import PINS, Part
from app.ics import LAYOUTS
from app.physical.packages import package_for

COUNT = dict(F=4, T=3, Q=3, J=3, M=3, D=2, R=2, C=2, L=2, Y=2)
OP_AMPS = {1: 'single-opamp', 2: 'dual-opamp', 4: 'quad-opamp'}


def generic(record, kind, cards):
    model, count = '', COUNT.get(kind, 2)
    if kind == 'A':
        model = OP_AMPS[library.channels(record)]
        count = len(LAYOUTS[library.channels(record)]['terminals'])
    elif kind == 'H':
        pentode = tubes.is_pentode(cards['H'])
        model, count = ('pentode', 7) if pentode else ('', 9)
    elif kind == 'Q':
        model = 'pnp' if record.get('subtype') == 'pnp' else 'npn'
    elif kind == 'Y':
        model = 'visaton-frs8'
    elif kind == 'F':
        model = 'transformer'
    pins = {PINS[i]: f'n{i}' for i in range(count)}
    if kind == 'A':
        layout = LAYOUTS[library.channels(record)]
        pins |= {PINS[layout['low']]: '0', PINS[layout['high']]: 'vcc'}
    if model == 'pentode':
        pins['d'] = pins['e']
    return Part(id=kind + '1', value=1, model=model, **pins)


def test_default_bodies_have_the_terminals_of_the_part():
    seen = set()
    for record in library.shipped().values():
        kinds, lacking, cards = derived.plan(record)
        if library.chip(record) or lacking or kinds[0] in ('none', 'U'):
            continue
        kind = kinds[0]
        key = (kind, library.channels(record), tubes.is_pentode(cards.get('H', '')))
        if key in seen:
            continue
        seen.add(key)
        part = generic(record, kind, cards)
        assert len(package_for(part)['pin_order']) == len(part.pins()), record['id']
    assert {k for k, *_ in seen} >= set('ACDFHJLMQRTY')
