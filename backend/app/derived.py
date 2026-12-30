"""What a record of speakers, valves, magnetics or digital parts can become in a circuit.

A record that lacks a number stays for consultation: nothing is guessed for it.
"""
from . import catalog, tubes
from .audio_parts import SPEAKER

# Parts the program has no model for, though their letter is one it uses for something else.
_ONLY_CONSULT = ('quartz-crystal', 'thermistor-ntc', 'relay')
_TRANSFORMER = ('inductance_primary', 'turns_ratio', 'dcr_primary', 'dcr_secondary')


def _typ(record, key):
    for group in ('electrical_characteristics', 'acoustic_model'):
        quantity = record.get(group, {}).get(key, {})
        if 'typ' in quantity:
            return quantity['typ']
    return None


def _table(record, name):
    for table in record.get('tables', []):
        if table.get('name') == name and table.get('rows'):
            return dict(zip((c['key'] for c in table['columns']), table['rows'][0])), table
    return None, None


def _speaker(record):
    return record.get('category') == 'electroacoustic' and record.get('subcategory', '').endswith(
        ('speaker', 'woofer'))


def plan(record):
    """(part kinds it fits, what it lacks to be used or None, {kind: card})."""
    if catalog.electromechanical(record):
        return ('none',), 'a verified model in this program', {}
    kinds, lacking, cards = _plan(record)
    # A component of the person's own gives what it has and the part keeps the rest, as ever.
    if record.get('origin') != 'catalog' and not cards:
        return (record['kind'],), None, {}
    return kinds, lacking, cards


def _plan(record):
    category, kind = record.get('category', ''), record['kind']
    if record.get('subcategory') in _ONLY_CONSULT:
        return ('none',), 'a model in this program', {}
    if _speaker(record):
        values = {key: _typ(record, key) for key in SPEAKER}
        lacking = [k for k, v in values.items() if v is None or not SPEAKER[k][0] <= v <= SPEAKER[k][1]]
        if lacking:
            return ('Y',), ', '.join(lacking), {}
        return ('Y',), None, {'Y': 'speaker(' + ' '.join(f'{k}={v:.17g}' for k, v in values.items()) + ')'}
    if category == 'vacuum_tubes':
        return _valve(record)
    if category == 'magnetics':
        wanted = _TRANSFORMER if kind == 'F' else ('inductance',)
        lacking = [k for k in wanted if _typ(record, k) is None]
        # A resistance given for one winding of several does not say what the whole side measures.
        if any('singolo avvolgimento' in record.get('electrical_characteristics', {}).get(k, {}).get('note', '')
               for k in ('dcr_primary', 'dcr_secondary')):
            lacking.append('the resistance of each whole side')
        return (kind,), ', '.join(lacking) or None, {}
    if kind == 'none' and category in ('electroacoustic', 'digital_ic', 'semiconductors', 'sensors',
                                       'electromechanical'):
        return ('none',), 'a model in this program', {}
    return (kind,), None, {}


def _valve(record):
    diode, _ = _table(record, 'diode_fit')
    if diode:
        return ('D',), None, {'D': f'tubediode(k={diode["K"]:.17g} n={diode["n"]:.17g})'}
    fit, _ = _table(record, 'koren_fit')
    if not fit:
        double = record.get('subcategory', '').endswith(('pentode', 'tetrode'))
        return ('H' if double else 'none',), 'a model fitted to its plate curves', {}
    values = {k: fit[k] for k in ('mu', 'ex', 'kg1', 'kp', 'kvb')}
    for key, name in (('cgp', 'capacitance_grid_plate'), ('cin', 'capacitance_input'),
                      ('cout', 'capacitance_output')):
        values[key] = _typ(record, name) or 0

    def text(name, numbers):
        return name + '(' + ' '.join(f'{k}={v:.17g}' for k, v in numbers.items()) + ')'
    if 'kg2' in fit:
        return ('H',), None, {'H': text('korenp', dict(values, kg2=fit['kg2']))}
    cards = {'T': text('koren', values)}
    centre_tap = any('i' in p.get('terminal_map', {}) for p in record.get('packages', []))
    if centre_tap and record.get('subcategory') in ('double-triode', 'dual-triode'):
        return ('H', 'T'), None, dict(cards, H=text('koren2', values))
    return ('T',), None, cards


def fitted_range(record):
    """The sentence that says where a fit of the curves was made."""
    for name in ('koren_fit', 'diode_fit'):
        _, table = _table(record, name)
        if table:
            shown = ', '.join(f'{k} {v}' for k, v in table.get('conditions', {}).items())
            return f'Fitted to curves read from the datasheet graph; verified only for {shown}'[:300]
    return ''


def heater_ohms(record, centre_tap):
    """Hot heater resistance; a centre tapped one is split in two halves in parallel."""
    volts, amps = _typ(record, 'heater_voltage'), _typ(record, 'heater_current')
    if not volts or not amps:
        return None
    return volts / amps * ((2 if volts < 10 else .5) if centre_tap else 1)


def family_of(card):
    return tubes.family(card) or card.partition('(')[0]
