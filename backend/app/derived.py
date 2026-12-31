"""What a record of speakers, valves, magnetics or digital parts can become in a circuit.

Transformer gaps can be filled explicitly at link time.
"""
import math
import re

from . import catalog, tubes
from .audio_parts import SPEAKER

# Parts the program has no model for, though their letter is one it uses for something else.
_ONLY_CONSULT = ('quartz-crystal', 'thermistor-ntc', 'relay')
TRANSFORMER_FIELDS = {'value': 'inductance_primary', 'turns_ratio': 'turns_ratio',
                      'primary_ohms': 'dcr_primary', 'secondary_ohms': 'dcr_secondary'}
TRANSFORMER_LIMIT = 'Core saturation, hysteresis and core losses are not simulated'
_TURNS = r'\d+(?:[.,]\d+)?'
_SIDE = rf'(?:\d+x{_TURNS}|{_TURNS}(?:\+{_TURNS})*)'
_CONNECTION = re.compile(r'(primari[oi]|secondari[oi]) (?:tutto )?in (serie|parallelo)')


def _ratio_sections(text):
    repeated = re.fullmatch(rf'(\d+)x({_TURNS})', text)
    if repeated:
        count = int(repeated[1])
        return (float(repeated[2].replace(',', '.')),) * count if 1 <= count <= 32 else ()
    return tuple(float(n.replace(',', '.')) for n in text.split('+'))


def _has_winding_ends(record, count):
    expected = [(n, end) for n in range(1, count + 1) for end in ('fine', 'inizio')]
    for package in record.get('packages', []):
        if package.get('pinout_status') != 'documented':
            continue
        ends = [(int(m[1]), m[2], p['number']) for p in package.get('pins', []) if
                (m := re.fullmatch(r'avvolgimento (\d+), (inizio|fine)(?: \(\+\))?', p.get('name', '')))]
        if sorted((n, end) for n, end, _ in ends) == expected and len({pin for _, _, pin in ends}) == len(ends):
            return True
    return False


def _winding_connections(record, ratio):
    """Resolve the turns notation against the documented winding ends and numeric ratio."""
    note = ratio.get('note', '').casefold()
    match = re.match(rf'^({_SIDE})\s*:\s*({_SIDE})(?=[,; ]|$)', note)
    if not match or ratio.get('typ') is None or 'secondo il collegamento' in note:
        return None
    sections = [_ratio_sections(text) for text in match.groups()]
    if not all(sections) or not _has_winding_ends(record, sum(map(len, sections))):
        return None

    # A later clause can describe a different ratio, as on LL1538.
    first = re.split(r';\s*\d', note[match.end():], maxsplit=1)[0]
    explicit = {name.startswith('secondari'): mode for name, mode in _CONNECTION.findall(first)}

    def options(index, turns):
        if len(turns) == 1:
            return [(turns[0], 'single')]
        choices = [(sum(turns), 'series')]
        if len(set(turns)) == 1:
            choices.append((turns[0], 'parallel'))
        mode = {'serie': 'series', 'parallelo': 'parallel'}.get(explicit.get(index))
        return [(n, connection) for n, connection in choices if mode is None or connection == mode]

    matches = [(p, s) for np, p in options(0, sections[0]) for ns, s in options(1, sections[1])
               if np > 0 and math.isclose(ns / np, ratio['typ'], rel_tol=2e-5)]
    if not matches:
        return None
    return [(len(turns), next(iter(choices)) if len(choices) == 1 else None)
            for turns, choices in zip(sections, map(set, zip(*matches)))]


def transformer_values(record):
    """Return usable part values with provenance and the calculated connections."""
    data = record.get('electrical_characteristics', {})
    connections = _winding_connections(record, data.get('turns_ratio', {}))
    notes = record.get('notes', '').casefold()
    copied, assumed = {}, []
    for field, key in TRANSFORMER_FIELDS.items():
        quantity = data.get(key, {})
        value = quantity.get('typ')
        if value is None:
            continue
        provenance = quantity['provenance']
        if key.startswith('dcr_') and 'singolo avvolgimento' in quantity.get('note', '').casefold():
            if connections is None:
                continue
            count, mode = connections[int(key == 'dcr_secondary')]
            # The quantity note can defer to a whole-side figure in the record note.
            if key == 'dcr_primary' and 'dcr_primary: tutto il primario in serie' in notes:
                if mode != 'series':
                    continue
            elif mode == 'series':
                value *= count
                provenance = 'CALCULATED'
            elif mode == 'parallel' and count == 2 and f'{key}: ogni secondario (media)' not in notes:
                value /= 2
                provenance = 'CALCULATED'
            elif mode != 'single':
                continue
            if provenance == 'CALCULATED':
                assumed.append(f'{field}: calculated for {count} windings in {mode}')
        copied[field] = dict(value=value, provenance=provenance)
    return copied, assumed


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
    if record['kind'] != 'F' and record.get('origin') != 'catalog' and not cards:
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
    if kind == 'F':
        return ('F',), None, {}
    if category == 'magnetics':
        return (kind,), 'inductance' if _typ(record, 'inductance') is None else None, {}
    if kind == 'none' and category in ('electroacoustic', 'digital_ic', 'semiconductors', 'sensors',
                                       'electromechanical'):
        return ('none',), 'a model in this program', {}
    return (kind,), None, {}


def _valve(record):
    diode, _ = _table(record, 'diode_fit')
    if diode:
        return ('D',), None, {'D': f'tubediode(k={diode["K"]:.17g} n={diode["n"]:.17g})'}
    fit, table = _table(record, 'koren_fit')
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
    if 'screen_voltage_V' in table.get('conditions', {}):
        return ('H',), 'a screen-grid model for the fitted plate curves', {}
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
