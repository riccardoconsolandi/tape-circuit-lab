"""Component records: the ones shipped in library/components and the person's own.

A record follows library/component.schema.json. Nothing here is validated against a real
part, and only records we could read in full are shipped. Linking a record to a part copies
what the part needs into the project, so the project opens anywhere.
"""
import json
import math
import os
import re
from functools import lru_cache
from pathlib import Path

from jsonschema import Draft202012Validator

from .core import Part
from .ics import LAYOUTS, OPAMP_LIMITS, amplifiers, opamp_parameters

LIBRARY = Path(__file__).resolve().parents[2] / 'library'
MAX_BYTES, MAX_CUSTOM = 64_000, 500
NOT_VALIDATED = 'not validated against a real part'
_QUANTITIES = ('absolute_maximum_ratings', 'recommended_operating_conditions', 'electrical_characteristics',
               'temperature_characteristics', 'thermal_model', 'mechanical_model', 'acoustic_model')
_POLARITY = {'npn': 'npn', 'pnp': 'pnp', 'njf': 'njf', 'pjf': 'pjf', 'nmos': 'nmos', 'pmos': 'pmos'}
# Program field, record group entry it comes from.
_VALUES = {'R': (('value', 'resistance'),), 'C': (('value', 'capacitance'),), 'L': (('value', 'inductance'),),
           'F': (('value', 'inductance_primary'), ('turns_ratio', 'turns_ratio'),
                 ('primary_ohms', 'dcr_primary'), ('secondary_ohms', 'dcr_secondary'))}


@lru_cache(maxsize=1)
def shipped():
    found = {}
    for path in sorted((LIBRARY / 'components').glob('*.json')):
        for record in json.loads(path.read_text(encoding='utf-8'))['records']:
            found[record['id']] = record
    return found


def custom(folder):
    found = {}
    for path in sorted(Path(folder).glob('*.json')) if folder else []:
        try:
            record = json.loads(path.read_text(encoding='utf-8'))
            check(record)
        except (OSError, ValueError):
            continue  # A file edited by hand and broken is left alone, not offered.
        found[record['id']] = record
    return found


def get(component, folder):
    record = custom(folder).get(component) or shipped().get(component)
    if record is None:
        raise ValueError('Unknown library component')
    return record


@lru_cache(maxsize=1)
def _validator():
    schema = json.loads((LIBRARY / 'component.schema.json').read_text(encoding='utf-8'))
    return Draft202012Validator(schema)


def _quantities(record):
    for group in _QUANTITIES:
        for key, quantity in record.get(group, {}).items():
            yield group, key, quantity
    for package in record.get('packages', []):
        for key, quantity in package.get('ratings', {}).items():
            yield 'ratings', key, quantity


def check(record):
    """Raise ValueError with the first thing wrong with a record."""
    if not isinstance(record, dict) or len(json.dumps(record)) > MAX_BYTES:
        raise ValueError('A component record is one JSON object of at most 64000 characters')
    wrong = next(iter(_validator().iter_errors({'schema_version': '0.2', 'records': [record]})), None)
    if wrong:
        where = '/'.join(map(str, list(wrong.absolute_path)[2:])) or 'record'
        raise ValueError(f'Component record, {where}: {wrong.message[:200]}')
    sources = {source['id'] for source in record.get('sources', [])}
    for _, key, quantity in _quantities(record):
        if quantity.get('source') and quantity['source'] not in sources:
            raise ValueError(f'Component record, {key}: unknown source id')
        numbers = [quantity[k] for k in ('min', 'typ', 'max') if k in quantity]
        if any(not math.isfinite(n) for n in numbers) or numbers != sorted(numbers):
            raise ValueError(f'Component record, {key}: min, typ and max out of order')
    if record['kind'] == 'C' and 'polarized' not in record:
        raise ValueError('Component record: a capacitor needs "polarized"')
    if record['kind'] in ('Q', 'J', 'M') and 'subtype' not in record:
        raise ValueError('Component record: a transistor needs "subtype"')


def save(record, folder):
    check(record)
    if record['origin'] not in ('user', 'ai_mcp'):
        raise ValueError('A component of your own has origin user or ai_mcp')
    if record['id'] in shipped():
        raise ValueError('That id belongs to the shipped library. Choose another')
    folder = Path(folder)
    folder.mkdir(parents=True, exist_ok=True)
    target = folder / f"{record['id']}.json"
    if not target.exists() and len(list(folder.glob('*.json'))) >= MAX_CUSTOM:
        raise ValueError('The library of your own components is full')
    partial = target.with_suffix('.tmp')
    partial.write_text(json.dumps(record, ensure_ascii=False, indent=1), encoding='utf-8')
    os.replace(partial, target)
    return record


def remove(component, folder):
    if component not in custom(folder):
        raise ValueError('Only a component of your own can be removed')
    (Path(folder) / f'{component}.json').unlink()


def estimated(record):
    """Names of the numbers that were guessed, derived or left unknown."""
    return sorted({key for _, key, q in _quantities(record)
                   if q['provenance'] in ('ESTIMATED', 'UNKNOWN')})


def summary(record):
    return dict(id=record['id'], kind=record['kind'], name=record['name'], category=record['category'],
                origin=record['origin'], manufacturer=record.get('manufacturer', ''),
                subtype=record.get('subtype', ''), has_card=any(m.get('card') for m in record.get('models', [])) or bool(op_amp_card(record)[0]),
                amplifiers=channels(record),
                estimated=len(estimated(record)))


def search(folder, query='', kind=None, limit=20):
    words = query.casefold().split()
    found = []
    for record in [*custom(folder).values(), *shipped().values()]:
        text = ' '.join(str(record.get(k, '')) for k in (
            'id', 'name', 'manufacturer', 'manufacturer_part_number', 'family', 'subcategory',
            'subtype', 'description_en', 'description_it', 'aliases')).casefold()
        if (kind in (None, record['kind'])) and all(word in text for word in words):
            found.append(record)
    return dict(total=len(found), components=[summary(r) for r in found[:limit]])


def pinout(record):
    """Terminal letters in pin order, when every through-hole package agrees on it."""
    orders = {''.join(sorted(p['terminal_map'], key=p['terminal_map'].get))
              for p in record.get('packages', [])
              if p['mounting'] == 'THT' and p.get('pinout_status') == 'documented' and p.get('terminal_map')}
    return orders.pop() if len(orders) == 1 else None


def channels(record):
    """1, 2 or 4 for an op amp in the standard pinout for that many amplifiers, else None."""
    for package in record.get('packages', []):
        numbers = package.get('terminal_map', {})
        for count, found in LAYOUTS.items():
            keys = 'abcdefghijklmn'[:len(found['terminals'])]
            names = [re.sub(r'[^A-Z0-9+-]', '', str(p.get('name', '')).upper()) for p in package.get('pins', [])]
            if (''.join(sorted(numbers, key=numbers.get)) == keys and record['kind'] == 'A'
                    and len(names) == len(keys) and (names[1] == 'IN-') == (count == 1)):
                return count
    return None


def op_amp_card(record):
    """(card, what was assumed) for a voltage-feedback op amp whose record says enough,
    else (None, what it lacks)."""
    count = channels(record)
    if not count or record.get('subtype') not in (None, 'voltage-feedback'):
        return None, ['not a voltage-feedback op amp in a standard pinout']
    data = record.get('electrical_characteristics', {})
    missing, assumed, card = [], [], {}
    for field, names in (('gain', ('open_loop_gain',)), ('gbw', ('gbw', 'unity_gain_bw')), ('slew', ('slew_rate',)),
                         ('noise', ('voltage_noise',)), ('supply', ('supply_current',))):
        found = next((data[n] for n in names if 'typ' in data.get(n, {})), None)
        if found:
            card[field] = found['typ']
        else:
            missing.append(names[0])
    for field, side in (('high', 'output_headroom_high'), ('low', 'output_headroom_low')):
        headroom, swing = data.get(side, {}), data.get('output_swing', {})
        value = next((headroom[k] for k in ('typ', 'max', 'min') if k in headroom), None)
        if value is not None:
            card[field] = value
            if 'typ' not in headroom:
                assumed.append(f'{side} taken from a limit')
        elif 5 < swing.get('typ', 0) <= 15:
            card[field] = round(15 - swing['typ'], 4)
            if '15' not in swing.get('note', ''):
                assumed.append(f'{side} from the swing, supposing a 15 V test supply')
        else:
            missing.append(side)
    for field, name, default in (('ohms', 'output_impedance', 100), ('limit', 'output_current_sc', .025)):
        if 'typ' in data.get(name, {}):
            card[field] = data[name]['typ']
        else:
            card[field] = default
            assumed.append(f'{name} not in the record: {default:g} assumed')
    if missing:
        return None, missing
    note = ' '.join(str(data.get(n, {}).get('note', '')) for n in ('output_headroom_high', 'output_swing'))
    card['load'] = 2000 if '2 kohm' in note else 10000
    if 'kohm' not in note:
        assumed.append('output limits taken to be into 10 kohm')
    start = {1: 'opamp1(', 2: 'opamp(', 4: 'opamp4('}[count]
    text = start + ' '.join(f'{k}={card[k]:g}' for k in OPAMP_LIMITS) + ')'
    if opamp_parameters(text) is None:
        return None, ['a figure out of range']
    return text, sorted(set(assumed))


def footprint(record, order):
    """The body id of the record's own measurements, from its first package that has all three."""
    from .physical.packages import body_id
    kind = record['kind']
    leads = order if kind in 'QJM' else {'F': 'abcd'}.get(kind, 'ab')
    for package in record.get('packages', []):
        if not leads or package['mounting'] == 'SMD' or not package.get('body_mm'):
            continue
        key = body_id(kind, package['shape'], leads, package['body_mm'], package.get('pin_pitch_mm', 0),
                      package['mounting'] != 'THT')
        if key:
            return key
    return None


def _value(record, key):
    for group in _QUANTITIES:
        quantity = record.get(group, {}).get(key)
        if quantity and 'typ' in quantity:
            return quantity['typ'], quantity['provenance']
    return None


def link(part, record, model=None):
    """The fields that change on `part`, and an account of what the record could give."""
    kind = part.id[0]
    if record['kind'] != kind:
        raise ValueError(f'That component is for a {record["kind"]} part')
    order = pinout(record) if kind in 'QJM' else None
    fields = dict(device=record['id'], device_name=record.get('manufacturer_part_number') or record['name'],
                  pinout=order if order and sorted(order) == ['a', 'b', 'c'] else None)
    fields['footprint'] = footprint(record, fields['pinout'])
    cards = [m for m in record.get('models', []) if m.get('card')]
    copied, assumed = {}, []
    # A card or derived model left by another component must not pass for this one.
    stale = part.device != record['id'] and part.device and (
        opamp_parameters(part.model) is not None or 'card from library numbers' in part.provenance)
    if stale:
        families = {'Q': 'npn', 'J': 'njf', 'M': 'nmos', 'D': 'silicon-signal',
                    'A': {1: 'single-opamp', 2: 'dual-opamp', 4: 'quad-opamp'}[amplifiers(part.model)]}
        fields |= dict(model=families.get(kind, ''), provenance='')
        part = Part.model_validate(part.model_dump() | dict(model=fields['model'], provenance=''))
    derived, why = op_amp_card(record) if kind == 'A' else (None, [])
    if kind == 'A' and channels(record) != amplifiers(part.model):
        raise ValueError(f'That component holds {channels(record) or "another number of"} amplifiers: '
                         'choose a part of the same type')
    if derived:
        url = next((s['url'] for s in record.get('sources', []) if s.get('url')), '')
        source = 'datasheet typicals' if record['origin'] == 'catalog' else 'the numbers you entered'
        fields |= dict(model=derived, provenance=(
            f'Derived from {source} for {record["name"]}, {NOT_VALIDATED}. '
            + ('Assumed: ' + '; '.join(why) + '. ' if why else '') + url)[:1024])
        assumed = why
        simulation = f'model derived from {source}, {NOT_VALIDATED}'
    elif kind == 'A':
        if opamp_parameters(part.model):
            count = amplifiers(part.model)
            fields |= dict(model={1: 'single-opamp', 2: 'dual-opamp', 4: 'quad-opamp'}[count], provenance='')
        simulation = 'generic model: the record lacks ' + ', '.join(why)
    elif cards:
        if model is None:
            chosen = next((m for m in cards if m['card'].split()[1].lower().endswith('mid')), cards[0])
        elif 0 <= model < len(cards):
            chosen = cards[model]
        else:
            raise ValueError('That component has no such model')
        url = next((s['url'] for s in record.get('sources', []) if s.get('url')), '')
        fields |= dict(model=chosen['card'],
                       provenance=f'{record["name"]}: card from library numbers, {NOT_VALIDATED}. {url}'[:1024])
        simulation = f'library card, {NOT_VALIDATED}'
    else:
        wanted = _POLARITY.get(record.get('subtype', '').casefold())
        if wanted and kind in 'QJM':
            from .models import card
            if card(part).split('(', 1)[0] != wanted:
                fields |= dict(model=wanted, provenance='')
        simulation = ('the values of the part' if kind in 'RCLF'
                      else 'generic model: this component has no simulation card')
    for field, key in _VALUES.get(kind, ()):
        found = _value(record, key)
        if found:
            fields[field] = found[0]
            copied[field] = dict(value=found[0], provenance=found[1])
    if kind == 'C':
        fields['polarized'] = bool(record.get('polarized')) or None
    # A rejected value or card stops here, before the project changes.
    Part.model_validate(part.model_dump() | fields)
    return fields, dict(component=record['id'], simulation=simulation, validation=NOT_VALIDATED,
                        copied=copied, estimated=estimated(record), pinout=fields['pinout'],
                        body=fields['footprint'],
                        assumed=assumed)
