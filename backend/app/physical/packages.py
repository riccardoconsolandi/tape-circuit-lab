"""Physical pin order and fixture geometry independent of SPICE model naming."""
from ..taper import taper  # noqa: F401 - re-exported
import json
from pathlib import Path
import math
import re
from ..ics import amplifiers
from .. import chips, tubes


_BOARDS = ['breadboard', 'perfboard', 'stripboard']


# Project choice: how far a circuit's turns ratio may be from a datasheet tap.
TURNS_TOLERANCE = 0.05


def _expand(key, spec):
    order = spec['order']
    labels = spec['labels'].split()
    if len(labels) < len(order) or len(set(order)) != len(order):
        raise ValueError('Inconsistent pinout '+key)
    span = spec.get('span', len(order)-1)
    pitch = span / (len(order)-1)
    status = spec.get('verification_status', 'template')
    # Reference-only components have no supported mounting geometry. Keep
    # documented pin labels without synthesizing a misleading straight-line footprint.
    off_board_tube = spec['type'] == 'tube' and spec.get('external', False)
    reference_only = status == 'unverified' and not off_board_tube
    offsets = {} if reference_only else {
        pin: [int(index*pitch), 0] for index, pin in enumerate(order)
    }
    if 'offsets' in spec and not reference_only:
        offsets = spec['offsets']
        if set(offsets) != set(order) or len({tuple(v) for v in offsets.values()}) != len(order):
            raise ValueError('Inconsistent explicit footprint '+key)
    compatible = [] if reference_only else _BOARDS.copy()
    # A body stands between turrets with two or three leads; anything on the chassis is wired.
    if compatible and (spec.get('external', False) or len(order) <= 3):
        compatible.append('turretboard')
    # Physical pin numbers, when the terminals are listed in logical order.
    numbers = spec.get('numbers', list(range(1, len(labels)+1)))
    if len(numbers) != len(labels):
        raise ValueError('Inconsistent pinout '+key)
    physical_pins = [
        dict(number=numbers[i], label=label, terminal=order[i] if i < len(order) else None,
             offset=offsets.get(order[i]) if i < len(order) else None)
        for i, label in enumerate(labels)
    ]
    return dict(
        package_id=key, package_type=spec['type'], name=spec['name'],
        commercial_name=spec.get('commercial_name'), manufacturer=spec.get('manufacturer'),
        kind=spec['kind'], compatible=compatible, external=spec.get('external', False),
        pin_order=list(order), offsets=offsets, pins=physical_pins,
        electrical_pin_mapping={pin: numbers[index] for index, pin in enumerate(order)},
        body_mm=spec.get('body_mm'), pin_pitch_mm=spec.get('pin_pitch_mm'),
        **({'body_measured': True} if spec.get('body_measured') else {}),
        lead_diameter_mm=spec.get('lead_diameter_mm'),
        min_span=spec.get('min_span', span), max_span=spec.get('max_span', span),
        footprint=None if status=='unverified' else key+'-fixture',
        mounting_pitch_mm=None if status=='unverified' else 2.54 if 'offsets' in spec else pitch*2.54,
        orientation=spec.get('orientation', 'Unassigned' if status=='unverified' else 'Pin 1 at origin, increasing along +X'),
        polarity=spec.get('polarity', ''), ratings=spec.get('ratings', {}),
        model_family=spec.get('model_family'),
        variants=spec.get('variants'),
        standard_values_ohm=spec.get('standard_values_ohm'),
        # Values and limits the datasheet offers this body in.
        values=spec.get('values'), value_range=spec.get('value_range'),
        temperature_C=spec.get('temperature_C'),
        # Transformer secondary/primary turns the datasheet offers, and whether it needs a balanced primary.
        turns_ratios=spec.get('turns_ratios'), push_pull=spec.get('push_pull', False),
        verification_status=status, datasheet_reference=spec.get('source'),
        asset_source='TAPE procedural vector', license='Project terms, no manufacturer artwork',
        notes=spec.get('notes', 'Measure specimen and verify pin labels before use.'),
    )


def _catalog():
    path = Path(__file__).resolve().parents[3] / 'library/packages/catalog.json'
    return {key: _expand(key, entry) for key, entry in json.loads(path.read_text()).items()}


# A body made from the measurements of a component record. The id holds all of it, so a
# saved layout opens anywhere: body:kind:shape:pin order:LxWxH:pitch:board or wire.
SHAPES = {'R': ('axial',), 'C': ('ceramic', 'film', 'electrolytic'), 'L': ('inductor', 'axial'),
          'D': ('diode',), 'Q': ('to-92', 'to-18', 'to-220'), 'J': ('to-92', 'to-18', 'to-220'),
          'M': ('to-92', 'to-18', 'to-220'), 'F': ('transformer',)}
_LEADS = {'Q': {'a': 'Collector', 'b': 'Base', 'c': 'Emitter'}, 'J': {'a': 'Drain', 'b': 'Gate', 'c': 'Source'},
          'M': {'a': 'Drain', 'b': 'Gate', 'c': 'Source'}}
_NUMBER = r'(\d{1,4}(?:\.\d{1,3})?)'
BODY_ID = (r'body:([RCLDQJMF]):([a-z0-9-]{3,12}):([abcd]{2,4}):' + _NUMBER + 'x' + _NUMBER + 'x' + _NUMBER
           + ':' + _NUMBER + ':(board|wire)')


def body_id(kind, shape, order, body, pitch=0, wire=False):
    """The package id of these measurements, or None when no body can be made of them."""
    if shape not in SHAPES.get(kind, ()) or not all(v and .1 <= v <= 1000 for v in body):
        return None
    number = lambda v: f'{round(v, 3):g}'
    key = (f"body:{kind}:{shape}:{order}:{'x'.join(map(number, body))}:{number(min(pitch or 0, 1000))}:"
           f"{'wire' if wire or kind == 'F' else 'board'}")
    return key if key in CATALOG else None


def _body_spec(key):
    match = re.fullmatch(BODY_ID, key) if isinstance(key, str) else None
    if not match:
        return None
    kind, shape, order, *size, pitch, mounting = match.groups()
    length, width, height, pitch = *map(float, size), float(pitch)
    wanted = {'F': 'abcd', 'Q': 'abc', 'J': 'abc', 'M': 'abc'}.get(kind, 'ab')
    if shape not in SHAPES[kind] or sorted(order) != list(wanted) or not all(.1 <= v <= 1000 for v in (length, width, height)):
        return None
    spec = dict(name='Body from library measurements', kind=kind, order=order, body_mm=[length, width, height],
                type=shape.upper() if shape.startswith('to-') else shape, verification_status='template',
                external=mounting == 'wire',
                notes='Dimensions taken from the library record, not validated. Measure the specimen.')
    if kind in _LEADS:
        spec['labels'] = ' '.join(_LEADS[kind][pin] for pin in order)
    elif kind == 'F':
        spec['labels'] = 'PrimaryDot PrimaryEnd SecondaryDot SecondaryEnd'
    else:
        spec['labels'] = ('Anode Cathode' if kind == 'D' else '+ -' if shape == 'electrolytic' else '1 2')
        if shape in ('axial', 'diode', 'inductor'):
            # Leads bent down one hole beyond each end of the body.
            span = min(60, math.ceil(length / 2.54) + 1)
            spec |= dict(span=span, min_span=span, max_span=span + 4)
        else:
            spec |= dict(span=min(60, max(1, round((pitch or length / 2) / 2.54))))
        if pitch:
            spec['pin_pitch_mm'] = pitch
    return spec


class _Catalog(dict):
    """The catalog, which also answers for a body id. Listing it gives only the file's entries."""

    def __missing__(self, key):
        spec = _body_spec(key)
        if spec is None:
            raise KeyError(key)
        return _expand(key, spec)

    def __contains__(self, key):
        return dict.__contains__(self, key) or _body_spec(key) is not None

    def get(self, key, default=None):
        return self[key] if key in self else default


CATALOG = _Catalog(_catalog())
_DEFAULTS = dict(R='axial', C='ceramic', L='inductor', V='power', I='connector',
                 D='diode', Q='to92', J='jfet', M='mosfet', P='pot', T='ecc83s',
                 U='opamp', X='subcircuit', A='dual-opamp-dip8', S='switch-spst', K='connector-ts', F='transformer-4wire', H='ecc83s-full-virtual',
                 Y='speaker-wires', G='microphone-wires', N='meter-wires', W='lm3914-pdip18')


def package_for(part, package_id=None):
    """Select an explicit fixture or a default. Never infer pinout by body style."""
    kind = part.id[0]
    model = part.model.strip().lower()
    choice = package_id or getattr(part, 'package', None)
    # A part linked to a library record goes by the record, never by its model text.
    pinout = getattr(part, 'pinout', None) if kind in 'QJM' else None
    if not choice and pinout:
        name = (getattr(part, 'device_name', None) or '').casefold()
        choice = next((key for key, entry in CATALOG.items()
                       if kind in entry['kind'] and (entry['commercial_name'] or '').casefold() == name
                       and entry['pin_order'] == list(pinout)), getattr(part, 'footprint', None) or _DEFAULTS[kind])
    if not choice:
        choice = getattr(part, 'footprint', None)
    if not choice:
        choice = _DEFAULTS[kind]
        if kind == 'S':
            choice = 'switch-' + (model or 'spst')
        if kind == 'W':
            name = chips.base(model)
            choice = {'that2180': 'that2180-sip8'}.get(name, f'chip-{name}' if f'chip-{name}' in CATALOG else choice)
        if kind == 'A' and amplifiers(model) != 2:
            choice = {1: 'single-opamp-dip8', 4: 'quad-opamp-dip14'}[amplifiers(model)]
        if kind == 'A' and model == 'tl072':
            choice = 'tl072-pdip8-footprint'
        if kind == 'H':
            choice = 'pentode-virtual' if tubes.is_pentode(model) else 'ecc83s-full-virtual'
        if kind == 'K':
            choice = 'connector-' + (model or 'ts')
        if kind == 'G' and part.c is None:
            choice = 'electret-capsule'
        if kind == 'Q':
            choice = {'2n3904': '2n3904', '2n2222': 'pn2222a'}.get(model, choice)
        if kind == 'D':
            choice = next((name for name in ('bat41','1n4148') if name in model), choice)
    if not isinstance(choice, str) or choice not in CATALOG:
        raise ValueError(f'{part.id}: unknown package')
    package = CATALOG[choice]
    if kind not in package['kind'] or len(package['pin_order']) != len(part.pins()):
        raise ValueError(f'{part.id}: incompatible package {choice}')
    if kind == 'W':
        model = chips.base(model)
    variants = package.get('variants')
    if kind == 'A' and '(' in model:
        # A library card is an op amp of its count like any other on a board.
        model = {1: 'single-opamp', 2: 'dual-opamp', 4: 'quad-opamp'}[amplifiers(model)]
    if kind == 'H':
        model = tubes.base(model)
    if variants and (model or {'A':'dual-opamp','S':'spst','K':'ts','F':'transformer','H':'dual-triode'}.get(kind)) not in variants:
        raise ValueError(f'{part.id}: incompatible contact variant for {choice}')
    if pinout and package['verification_status'] == 'documented' and package['pin_order'] != list(pinout):
        raise ValueError(f'{part.id}: package {choice} has another pinout than the library component')
    family = package.get('model_family')
    if family:
        from ..models import card
        if card(part).split('(',1)[0] != family:
            raise ValueError(f'{part.id}: incompatible SPICE polarity for {choice}')
    standard_values = package.get('standard_values_ohm')
    if standard_values and part.value not in standard_values:
        raise ValueError(f'{part.id}: resistance is not a documented ordering value for {choice}')
    values, limits = package.get('values'), package.get('value_range')
    ratios = package.get('turns_ratios')
    if (ratios and not any(math.isclose(part.turns_ratio, r, rel_tol=TURNS_TOLERANCE) for r in ratios)
            or values and not any(math.isclose(part.value, v, rel_tol=1e-6) for v in values)
            or limits and not limits[0]*(1-1e-6) <= part.value <= limits[1]*(1+1e-6)):
        raise ValueError(f'{part.id}: value not offered by package {choice}. Choose another package')
    if kind == 'Q' and choice in ('2n3904', 'pn2222a', 'p2n2222a'):
        own = {'2n3904': ('2n3904',), '2n2222': ('pn2222a', 'p2n2222a')}
        if model in own and choice not in own[model]:
            raise ValueError(f'{part.id}: package pinout changed, reselect the transistor and reroute')
        if model == 'pnp' or ' pnp' in model:
            raise ValueError(f'{part.id}: PNP model cannot use an NPN device')
    return package
