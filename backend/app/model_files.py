"""Read SPICE model files (.lib .mod .cir .spice .sub) chosen by the user.

Nothing is stored here: the models are listed, and each subcircuit is tried in ngspice. A model
enters the circuit as the model text of one part, where Part checks it again. Files are untrusted:
see spice_import for what gets through.
"""
import hashlib
import re

from . import spice_import
from .core import Part
from .engine import run_deck
from .models import FAMILIES, PARAMS, SCALE, subcircuit
from .netlist_import import NUMBER

MAX_BYTES = 1_000_000
MAX_MODELS = 2000
EXTENSIONS = ('.lib', '.mod', '.cir', '.spice', '.sub', '.model', '.spi', '.sp', '.inc')
# Subcircuits tried in ngspice when a file is read; above this, only the chosen one.
CHECKED = 40
# Words some simulators add to a .model card to describe the part. No equation uses them.
DESCRIPTIVE = {'mfg', 'type', 'vceo', 'icrating', 'iave', 'vpk', 'vds', 'ron', 'qg'}
KIND = {family: kind for kind, families in FAMILIES.items() for family in families}


def model_card(line, provenance):
    match = re.fullmatch(r'\.model\s+([\w.+-]+)\s+([a-z]+)\s*(?:\((.*)\)|(.*))', line, re.I | re.A)
    if not match:
        return dict(name=line.split()[1] if len(line.split()) > 1 else '?', kind='', problem='Unreadable .model line')
    name, family, inside, bare = match.groups()
    kind = KIND.get(family.lower(), '')
    if not kind:
        return dict(name=name, kind='', problem='Model type not supported: '+family.lower())
    allowed, kept, skipped = PARAMS[kind].split(), [], []
    body = re.sub(r'\s*=\s*', '=', inside if inside is not None else bare).replace(',', ' ')
    for pair in body.split():
        key, _, value = pair.lower().partition('=')
        if key in allowed or key not in DESCRIPTIVE:
            number = NUMBER.fullmatch(value)
            suffix = number[2] if number else ''
            # Files often end a number with its unit (10pF, 1V): SPICE ignores it.
            scale = 'meg' if suffix.startswith('meg') else suffix[:1] if suffix[:1] in SCALE else ''
            kept.append(f'{key}={number[1]}{scale}' if number else f'{key}={value}')
        else:
            skipped.append(key)
    # A card name may hold characters a part does not accept.
    card = f'.model {re.sub(r"[^A-Za-z0-9_.-]", "_", name)} {family.lower()}({" ".join(kept)})'
    row = dict(name=name, kind=kind, model=card, skipped=skipped)
    return dict(row, **checked(kind, card, provenance))


def checked(kind, model, provenance):
    try:
        Part(id=kind+'1', **dict(zip('abc', ('a', 'b', '0') if kind in 'QJMX' else ('a', '0'))),
             value=1, model=model, provenance=provenance)
    except ValueError as error:
        detail = getattr(error, 'errors', None)
        return dict(problem=(detail()[0]['msg'] if detail else str(error)).removeprefix('Value error, '))
    return dict(problem='')


def _compiles(text):
    """What ngspice says of the model with every pin loaded to ground; '' when it solves."""
    nets = [f'p{n}' for n in range(len(spice_import.outer_pins(text)))]
    try:
        part = Part(id='X1', **dict(zip('abcdefghijklmnopqr', nets)), value=1, model=text, provenance='check')
        deck = ['model check', *subcircuit(part)[0], *(f'R{n} {net} 0 1k' for n, net in enumerate(nets)),
                '.control', 'op', 'wrdata data v(p0)', 'quit', '.endc', '.end', '']
        run_deck('\n'.join(deck))
    except ValueError as error:
        detail = getattr(error, 'errors', None)
        message = (detail()[0]['msg'] if detail else str(error)).removeprefix('Value error, ')
        lines = [s.strip() for s in message.splitlines() if s.strip()]
        told = [s for s in lines if re.search(r'(?i)error|unknown|could not|undefined|too few', s)]
        return ('ngspice does not accept it: ' + ' '.join((told or lines)[:3]))[:300]
    return ''


def read(data):
    """List every model of a file: name, part kind, model text and why it cannot be used."""
    text, name = data.get('text'), data.get('name', '')
    files, orders = data.get('files') or {}, data.get('pins') or {}
    if (not isinstance(text, str) or not isinstance(name, str) or not text.strip() or not isinstance(files, dict)
            or not all(isinstance(v, str) for v in files.values()) or not isinstance(orders, dict)):
        raise ValueError('Expected the text of a model file')
    raw = text.encode()
    if len(raw) + sum(len(v.encode()) for v in files.values()) > MAX_BYTES:
        raise ValueError('Model file exceeds 1 MB')
    name = re.split(r'[/\\]', name)[-1][:120]
    digest = hashlib.sha256(raw).hexdigest()
    provenance = f'File {name or "without a name"}, SHA-256 {digest}'
    top = spice_import.parse(text, files)
    if len(top.models) + len(top.subckts) > MAX_MODELS:
        raise ValueError(f'Model file holds more than {MAX_MODELS} models')
    # The parser works in lower case: names are shown as the file writes them.
    written = {n.lower(): n for t in (text, *files.values())
               for n in re.findall(r'(?im)^\s*\.(?:model|subckt)\s+([^\s(]+)', t)}
    found = [model_card(line, provenance) for line in top.models.values()]
    for row in found:
        row['name'] = written.get(row['name'], row['name'])
    orders = {str(k).lower(): v for k, v in orders.items()}
    chosen = str(data.get('model', '')).lower()
    for key, sub in top.subckts.items():
        row = dict(name=written.get(key, key), kind='X', pins=sub.pins, skipped=[], changes=[])
        try:
            model, changes = spice_import.bundle(top, key, orders.get(key))
            row.update(model=model, changes=changes, pins=spice_import.outer_pins(model))
            # A large library is checked one model at a time, when it is chosen.
            wanted = len(top.subckts) <= CHECKED or key in orders or key == chosen
            row['problem'] = _compiles(model) if wanted else ''
        except ValueError as error:
            row['problem'] = str(error)
        found.append(row)
    if not found:
        raise ValueError('No .model or .subckt in this file')
    return dict(name=name, sha256=digest, provenance=provenance, models=found, ignored=sorted(top.ignored),
                missing=top.missing)
