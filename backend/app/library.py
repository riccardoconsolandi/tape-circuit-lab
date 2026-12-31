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

from . import analog, catalog, chips, devices, derived as derivation
from . import semiconductor_fit, tubes
from .catalog import LIBRARY, shipped
from .core import Part
from .ics import CATALOG, LAYOUTS, OPAMP_LIMITS, amplifiers, opamp_parameters

MAX_BYTES, MAX_CUSTOM = 64_000, 500
NOT_VALIDATED = 'not validated against a real part'
_QUANTITIES = ('absolute_maximum_ratings', 'recommended_operating_conditions', 'electrical_characteristics',
               'temperature_characteristics', 'thermal_model', 'mechanical_model', 'acoustic_model')
_POLARITY = {'npn': 'npn', 'pnp': 'pnp', 'njf': 'njf', 'pjf': 'pjf', 'nmos': 'nmos', 'pmos': 'pmos'}
# Program field, record group entry it comes from.
_VALUES = {'R': (('value', 'resistance'),), 'C': (('value', 'capacitance'),), 'L': (('value', 'inductance'),)}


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


def model_plan(record, given=None):
    """Card, missing link fields, consultation reason, and model limitations."""
    kind = record['kind']
    if record.get('origin') != 'catalog' or any(m.get('card') for m in record.get('models', [])):
        return None, [], None, []
    if kind == 'none' and record['id'].startswith('section13-'):
        prefix = 'Consultation only. Requires '
        notes = record.get('notes', '')
        if notes.startswith(prefix):
            return None, [], notes.removeprefix(prefix).removesuffix('.'), []
    if reason := semiconductor_fit.UNSUPPORTED.get(record.get('subcategory')):
        return None, [], reason, []
    if kind == 'A':
        if op_amp_card(record)[0]:
            return None, [], None, []
        card, details = op_amp_card(record, given or {}, strict=True)
        if card:
            params = opamp_parameters(card)
            return card, [], None, [key for key in OPAMP_LIMITS if key not in params] + [
                'input offset and bias current', 'input common-mode range', 'distortion and 1/f noise']
        if not channels(record) or details == ['a figure out of range']:
            return None, [], ', '.join(details), []
        return None, details, ', '.join(details), []
    if kind not in ('D', 'Q', 'J', 'M') or record.get('category') != 'semiconductors':
        return None, [], None, []
    params, required, reason = semiconductor_fit.fit(record, given)
    missing = sorted(required.keys() - (given or {}).keys())
    if reason or missing or not params:
        return None, missing, reason or ', '.join(missing) or 'a supported fit to its operating points', []
    limits = semiconductor_fit.unmodelled(kind, params)
    limits += {'D': ['reverse leakage and recovery waveform'], 'Q': ['avalanche'],
               'J': ['gate leakage and breakdown'], 'M': ['body effect, breakdown and switching times']}[kind]
    if kind == 'D' and not {'is', 'n'} & params.keys():
        limits.append('forward voltage')
    if kind == 'Q':
        if 'br' not in params:
            limits.append('collector-emitter saturation voltage')
        limits.append('base-emitter saturation voltage')
    return semiconductor_fit.spice_card(record, params), [], None, limits


def summary(record):
    kinds, lacking, cards = derivation.plan(record)
    model, needed, reason, _ = model_plan(record)
    builtin = chip(record)
    consultation = lacking or reason
    if not builtin and kinds == ('none',) and not consultation:
        consultation = 'a verified model in this program'
    value_conditions = {}
    if needed and record['kind'] in ('D', 'Q', 'J', 'M'):
        _, required, _ = semiconductor_fit.fit(record)
        value_conditions = {key: required[key] for key in needed if required[key]}
    return dict(id=record['id'], chip=builtin, kind='W' if builtin else kinds[0], name=record['name'],
                category=record['category'],
                origin=record['origin'], manufacturer=record.get('manufacturer', ''),
                subtype=record.get('subtype', ''), has_card=any(m.get('card') for m in record.get('models', [])) or bool(op_amp_card(record)[0]) or bool(builtin) or bool(cards) or bool(model),
                consult_only=None if builtin else consultation,
                missing_values=needed or missing_values(record, kinds, lacking),
                value_conditions=value_conditions,
                amplifiers=channels(record),
                estimated=len(estimated(record)))


def missing_values(record, kinds, lacking):
    if kinds != ('F',) or lacking:
        return []
    copied, _ = derivation.transformer_values(record)
    return [field for field in derivation.TRANSFORMER_FIELDS if field not in copied]


def compatible(record, part, kinds, lacking, cards, polarity):
    kind = part.id[0]
    builtin = chip(record)
    if kind == 'W':
        return bool(builtin) and same_pins(part.model, builtin)
    if builtin or lacking or kind not in kinds:
        return False
    _, needed, reason, _ = model_plan(record)
    if reason and not needed:
        return False
    if kind == 'A':
        return channels(record) == amplifiers(part.model)
    if kind == 'H':
        return 'H' in cards and tubes.base(cards['H']) == tubes.base(part.model or 'dual-triode')
    if polarity:
        # A supplied card takes precedence over the subtype when linking.
        supplied = [m['card'] for m in record.get('models', []) if m.get('card')]
        if supplied:
            chosen = next((m for m in supplied if m.split()[1].lower().endswith('mid')), supplied[0])
            match = re.match(r'\.model\s+\S+\s+([a-z]+)', chosen.strip().lower())
            return bool(match and match[1] == polarity)
        return record.get('subtype', '').casefold() == polarity
    return True


def search(folder, query='', kind=None, limit=20, *, offset=0, manufacturer=None,
           part=None, own_only=False):
    from .models import card

    words = query.casefold().split()
    polarity = card(part).split('(', 1)[0] if part and part.id[0] in 'QJM' else None
    available = 0
    makers = set()
    found = []
    own = custom(folder)
    for record in [*own.values(), *([] if own_only else shipped().values())]:
        kinds, lacking, cards = derivation.plan(record)
        if kind is not None and kind not in (('W',) if chip(record) else kinds):
            continue
        if part is not None and not compatible(record, part, kinds, lacking, cards, polarity):
            continue
        available += 1
        maker = record.get('manufacturer', '')
        if maker:
            makers.add(maker)
        if manufacturer is not None and maker != manufacturer:
            continue
        text = ' '.join(str(record.get(k, '')) for k in (
            'id', 'name', 'manufacturer', 'manufacturer_part_number', 'family', 'subcategory',
            'subtype', 'description_en', 'description_it', 'aliases')).casefold()
        if all(word in text for word in words):
            found.append(record)
    if part is None:
        page = [summary(r) for r in found[offset:offset + limit]]
    else:
        # Records that simulate at once come first, ahead of those still asking for a value.
        page = sorted(map(summary, found), key=lambda row: bool(row['missing_values']))[offset:offset + limit]
    return dict(total=len(found), available=available, manufacturers=sorted(makers, key=str.casefold),
                components=page)


def unlink(part):
    fields = dict(device=None, device_name=None, pinout=None, footprint=None, link_values=None)
    if not part.device:
        return fields
    kind = part.id[0]
    if kind == 'W' and part.model.startswith('cable('):
        fields.update(model='cable')
    elif kind == 'H' and tubes.family(part.model) and (not tubes.is_pentode(part.model) or part.d == part.e):
        fields.update(model=tubes.base(part.model), heater_ohms=None, provenance='')
    elif kind == 'T' and tubes.family(part.model):
        fields.update(model='', provenance='')
    elif kind == 'A' and opamp_parameters(part.model) and 'Derived from ' in part.provenance:
        fields.update(model={1: 'single-opamp', 2: 'dual-opamp', 4: 'quad-opamp'}[amplifiers(part.model)],
                      provenance='')
    elif 'card from library numbers' in part.provenance and kind in 'DQJM':
        from .models import card
        fields.update(model=card(part).split('(', 1)[0], provenance='')
    elif kind == 'D' and tubes.family(part.model) == 'tubediode':
        fields.update(model='d', provenance='')
    elif kind == 'Y' and part.model.startswith('speaker('):
        fields.update(model='visaton-frs8', watts=30, provenance='')
    elif kind == 'F':
        fields.update(provenance='')
    return fields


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


def op_amp_card(record, given=None, *, strict=False):
    """(card, what was assumed) for a voltage-feedback op amp whose record says enough,
    else (None, what it lacks)."""
    count = channels(record)
    if not count or record.get('subtype') not in (None, 'voltage-feedback'):
        return None, ['not a voltage-feedback op amp in a standard pinout']
    data = record.get('electrical_characteristics', {})
    given = given or {}
    missing, assumed, card = [], [], {}
    for field, names in (('gain', ('open_loop_gain',)), ('gbw', ('gbw', 'unity_gain_bw')), ('slew', ('slew_rate',)),
                         ('noise', ('voltage_noise',)), ('supply', ('supply_current',))):
        found = next((data[n] for n in names if 'typ' in data.get(n, {})), None)
        if found:
            card[field] = found['typ']
        elif strict and names[0] in given:
            card[field] = given[names[0]]
        elif not strict or field not in ('supply', 'noise'):
            missing.append(names[0])
    for field, side in (('high', 'output_headroom_high'), ('low', 'output_headroom_low')):
        headroom, swing = data.get(side, {}), data.get('output_swing', {})
        value = next((headroom[k] for k in ('typ', 'max', 'min') if k in headroom), None)
        if value is not None:
            card[field] = value
            if 'typ' not in headroom:
                assumed.append(f'{side} taken from a limit')
        elif strict and (test := re.search(r'VS ±(\d+(?:\.\d+)?) V', swing.get('note', ''))) and (
                swing_value := swing.get('typ', swing.get('min'))) is not None:
            card[field] = float(test[1]) - swing_value
            if 'typ' not in swing:
                assumed.append('headroom uses the guaranteed output swing at the stated supply')
        elif strict and side in given:
            card[field] = given[side]
        elif not strict and 5 < swing.get('typ', 0) <= 15:
            card[field] = round(15 - swing['typ'], 4)
            if '15' not in swing.get('note', ''):
                assumed.append(f'{side} from the swing, supposing a 15 V test supply')
        else:
            missing.append(side)
    for field, name, default in (('ohms', 'output_impedance', 100), ('limit', 'output_current_sc', .025)):
        if 'typ' in data.get(name, {}):
            card[field] = data[name]['typ']
        elif not strict:
            card[field] = default
            assumed.append(f'{name} not in the record: {default:g} assumed')
    if missing:
        return None, missing
    note = ' '.join(str(data.get(n, {}).get('note', '')) for n in ('output_headroom_high', 'output_swing'))
    if strict:
        if loads := re.findall(r'(?<![.\d])(\d+(?:\.\d+)?) kohm', note):
            if len(set(loads)) == 1:
                card['load'] = float(loads[0]) * 1000
    else:
        card['load'] = 2000 if '2 kohm' in note else 10000
    if strict and 'ohms' not in card:
        card.pop('limit', None)
    if not strict and 'kohm' not in note:
        assumed.append('output limits taken to be into 10 kohm')
    start = {1: 'opamp1(', 2: 'opamp(', 4: 'opamp4('}[count]
    precision = '.12g' if strict else 'g'
    text = start + ' '.join(f'{k}={card[k]:{precision}}' for k in OPAMP_LIMITS if k in card) + ')'
    if opamp_parameters(text) is None:
        return None, ['a figure out of range']
    return text, sorted(set(assumed))


# Part numbers of the collection and the built-in model that stands for each.
CHIP_RECORDS = {'LM393': 'lm393', 'LM311': 'lm311', 'LM13700': 'lm13700', 'NE555': 'ne555', 'TLC555': 'tlc555',
                'uA7805': '7805', 'uA7812': '7812', 'uA7815': '7815', 'uA7824': '7824', 'UA78L05': '78l05',
                'LM7905': '7905', 'LM7912': '7912', 'LM7915': '7915', 'LM317': 'lm317', 'LM337': 'lm337',
                'TL431': 'tl431',
                **{f'THAT218{series}{grade}': f'that218{series}' for series in (0, 1) for grade in 'ABC'},
                # Records named as their model: logic, sensors and optocouplers.
                **{name.upper(): name for name in devices.CATALOG | analog.CATALOG if name != 'cable'}}


def cable_model(record):
    """The cable(...) figures a shipped cable gives, or None without its resistance."""
    if record.get('category') != 'cables':
        return None
    data = record.get('electrical_characteristics', {})
    words = []
    for key, names in (('r', ('resistance_conductor_per_m',)), ('rs', ('resistance_shield_per_m',)),
                       ('c', ('capacitance_per_m', 'capacitance_conductor_conductor_per_m')),
                       ('l', ('inductance_per_m',))):
        for name in names:
            quantity = data.get(name, {})
            value = quantity.get('typ', quantity.get('max'))
            if value is not None:
                words.append(f'{key}={value:.12g}')
                break
    text = 'cable(' + ' '.join(words) + ')'
    return text if devices.cable_numbers(text) else None


def same_pins(model, other):
    """Whether two built-in circuits take the same wires, so that one can replace the other."""
    names = [CATALOG[chips.base(m)]['terminals'] if chips.base(m) in CATALOG else None for m in (model, other)]
    return names[0] is not None and names[0] == names[1]


def chip(record):
    """The built-in integrated circuit a shipped record can be linked to, or None."""
    if record['origin'] == 'catalog' and cable_model(record):
        return 'cable'
    if record['origin'] == 'catalog' and not catalog.electromechanical(record):
        return CHIP_RECORDS.get(record['name'])
    return None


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


def _link_derived(part, record, card):
    """Put on the part the model computed from the numbers of a speaker or valve."""
    kind = part.id[0]
    if kind == 'H' and tubes.base(part.model or 'dual-triode') != tubes.base(card):
        raise ValueError(f'That valve needs a {tubes.base(card)} part: choose that tube type first')
    url = next((s['url'] for s in record.get('sources', []) if s.get('url')), '')
    fields = dict(device=record['id'], device_name=record.get('manufacturer_part_number') or record['name'][:80],
                  pinout=None, footprint=None, model=card, link_values=None,
                  provenance=f'{record["name"]}: model from library numbers, {NOT_VALIDATED}. {url}'[:1024])
    assumed, copied = [], {}
    if kind == 'Y':
        watts = _value(record, 'power_rated')
        if watts:
            fields['watts'] = watts[0]
            copied['watts'] = dict(value=watts[0], provenance=watts[1])
    else:
        assumed.append(derivation.fitted_range(record))
        ohms = derivation.heater_ohms(record, tubes.family(card) == 'koren2') if kind == 'H' else None
        if ohms:
            fields['heater_ohms'] = ohms
    Part.model_validate(part.model_dump() | fields)
    return fields, dict(component=record['id'], simulation=f'model from library numbers, {NOT_VALIDATED}',
                        validation=NOT_VALIDATED, copied=copied, estimated=estimated(record), pinout=None,
                        body=None, assumed=assumed)


def _link_transformer(part, record, values):
    copied, assumed = derivation.transformer_values(record)
    if extra := sorted(values.keys() - derivation.TRANSFORMER_FIELDS.keys()):
        raise ValueError('Unknown transformer values: ' + ', '.join(extra))
    if existing := sorted(values.keys() & copied.keys()):
        raise ValueError('Transformer values already available from the record: ' + ', '.join(existing))
    if missing := [key for key in derivation.TRANSFORMER_FIELDS if key not in copied and key not in values]:
        raise ValueError('Missing transformer values: ' + ', '.join(missing))
    for key, value in values.items():
        if type(value) not in (int, float) or not math.isfinite(value) or value <= 0:
            raise ValueError(f'Transformer value must be a positive finite number: {key}')
        copied[key] = dict(value=value, provenance='USER_SUPPLIED')
    simulation = 'Linear coupled-inductor transformer. ' + derivation.TRANSFORMER_LIMIT
    fields = dict(device=record['id'], device_name=record.get('manufacturer_part_number') or record['name'],
                  model='transformer', pinout=None, footprint=footprint(record, None), link_values=None,
                  provenance=f'{record["name"]}: {simulation}. {NOT_VALIDATED}. ' +
                  ', '.join(f'{key}: {item["provenance"]}' for key, item in copied.items()))
    fields.update({key: item['value'] for key, item in copied.items()})
    Part.model_validate(part.model_dump() | fields)
    return fields, dict(component=record['id'], simulation=simulation, validation=NOT_VALIDATED,
                        copied=copied, estimated=estimated(record), pinout=None,
                        body=fields['footprint'], assumed=assumed)


def link(part, record, model=None, values=None):
    """The fields that change on `part`, and an account of what the record could give."""
    kind = part.id[0]
    values = values or {}
    if chip(record):
        if values:
            raise ValueError('Unexpected model values: ' + ', '.join(sorted(values)))
        if kind != 'W' or not same_pins(part.model, chip(record)):
            raise ValueError(f'That component is the {chip(record)}: place that integrated circuit first')
        fields = dict(device=record['id'], device_name=record.get('manufacturer_part_number') or record['name'],
                      pinout=None, footprint=None, link_values=None,
                      model=cable_model(record) if chip(record) == 'cable' else chip(record))
        Part.model_validate(part.model_dump() | fields)
        return fields, dict(component=record['id'], simulation=f'built-in model, {NOT_VALIDATED}',
                            validation=NOT_VALIDATED, copied={}, estimated=estimated(record), pinout=None,
                            body=None, assumed=[CATALOG[chip(record)]['note']])
    if record['kind'] == 'none' and record['id'].startswith('section13-'):
        _, _, reason, _ = model_plan(record)
        if reason:
            raise ValueError(f'This record can only be consulted: it lacks {reason}')
    kinds, lacking, cards = derivation.plan(record)
    if lacking:
        raise ValueError(f'This record can only be consulted: it lacks {lacking}')
    if kind not in kinds:
        raise ValueError(f'That component is for a {kinds[0]} part')
    if kind == 'F':
        return _link_transformer(part, record, values or {})
    if cards:
        if values:
            raise ValueError('Unexpected model values: ' + ', '.join(sorted(values)))
        return _link_derived(part, record, cards[kind])
    _, requested, _, _ = model_plan(record)
    if extra := sorted(values.keys() - set(requested)):
        raise ValueError('Unexpected model values: ' + ', '.join(extra))
    for key, value in values.items():
        zero_headroom = key.startswith('output_headroom_') and type(value) in (int, float) and value == 0
        if not zero_headroom and (type(value) not in (int, float) or not 1e-18 <= value <= 1e12):
            raise ValueError(f'Invalid model value: {key}')
    fitted, _, reason, limits = model_plan(record, values)
    if reason:
        raise ValueError(f'This record can only be consulted: it lacks {reason}')
    order = pinout(record) if kind in 'QJM' else None
    fields = dict(link_values=values or None, device=record['id'], device_name=record.get('manufacturer_part_number') or record['name'],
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
    if fitted:
        if model is not None:
            raise ValueError('That component has no such model')
        copied = {key: dict(value=value, provenance='USER_SUPPLIED') for key, value in values.items()}
        if kind == 'A':
            derived, why = op_amp_card(record, values, strict=True)
        else:
            cards = [{'card': fitted}]
            fields['value'] = 1
    if derived:
        url = next((s['url'] for s in record.get('sources', []) if s.get('url')), '')
        if fitted and values:
            source = 'the record and the values you entered'
        elif record['origin'] == 'catalog':
            source = 'datasheet typicals'
        else:
            source = 'the numbers you entered'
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
        label = 'model from library numbers' if fitted else 'library card'
        simulation = f'{label}, {NOT_VALIDATED}'
    else:
        wanted = _POLARITY.get(record.get('subtype', '').casefold())
        if wanted and kind in 'QJM':
            from .models import card
            if card(part).split('(', 1)[0] != wanted:
                fields |= dict(model=wanted, provenance='')
        simulation = ('the values of the part' if kind in 'RCL'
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
                        assumed=assumed, not_modelled=limits)
