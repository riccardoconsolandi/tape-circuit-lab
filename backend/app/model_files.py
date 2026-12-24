"""Read SPICE model files (.lib .mod .cir .spice .sub) chosen by the user.

The text is only listed: nothing is stored or run here. A model enters the circuit
as the model text of one part, where Part checks it again. Files are untrusted:
.include, .lib sections, .control and any other directive are refused by name.
"""
import hashlib
import re

from .core import Part
from .models import FAMILIES, PARAMS, SCALE
from .netlist_import import NUMBER

MAX_BYTES = 1_000_000
MAX_MODELS = 2000
EXTENSIONS = ('.lib', '.mod', '.cir', '.spice', '.sub')
# Words some simulators add to a .model card to describe the part. No equation uses them.
DESCRIPTIVE = {'mfg', 'type', 'vceo', 'icrating', 'iave', 'vpk', 'vds', 'ron', 'qg'}
KIND = {family: kind for kind, families in FAMILIES.items() for family in families}


def logical_lines(text):
    joined, index = [], 0
    for raw in text.replace('\u00b5', 'u').replace('\u03bc', 'u').splitlines():
        index += 1
        line = raw.split(';', 1)[0].strip()
        if not line or line.startswith(('*', '$')):
            continue
        if line.startswith('+'):
            if joined:
                joined[-1][1] += ' '+line[1:].strip()
        else:
            joined.append([index, line])
    return joined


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


def read(data):
    """List every model of a file: name, part kind, model text and why it cannot be used."""
    text, name = data.get('text'), data.get('name', '')
    if not isinstance(text, str) or not isinstance(name, str) or not text.strip():
        raise ValueError('Expected the text of a model file')
    raw = text.encode()
    if len(raw) > MAX_BYTES:
        raise ValueError('Model file exceeds 1 MB')
    name = re.split(r'[/\\]', name)[-1][:120]
    digest = hashlib.sha256(raw).hexdigest()
    provenance = f'File {name or "without a name"}, SHA-256 {digest}'
    found, ignored, block = [], {}, None
    for index, line in logical_lines(text):
        word = line.split()[0].lower()
        if block is not None:
            block.append(line)
            if word == '.ends':
                pins = block[0].split()[2:]
                body = '\n'.join(block).lower()
                row = dict(name=(block[0].split()+['?'])[1], kind='X', model=body, skipped=[])
                problem = ('Only subcircuits with three terminals are supported' if len(pins) != 3
                           else checked('X', body, provenance)['problem'])
                found.append(dict(row, problem=problem))
                block = None
        elif word == '.subckt':
            block = [line]
        elif word == '.model':
            found.append(model_card(line, provenance))
        elif word.startswith('.'):
            if word not in ('.end', '.ends'):
                ignored[word] = ignored.get(word, 0)+1
        if len(found) > MAX_MODELS:
            raise ValueError(f'Model file holds more than {MAX_MODELS} models')
    if block is not None:
        found.append(dict(name=(block[0].split()+['?'])[1], kind='X', problem='Subcircuit without .ends'))
    if not found:
        raise ValueError('No .model or .subckt in this file')
    return dict(name=name, sha256=digest, provenance=provenance, models=found, ignored=sorted(ignored))
