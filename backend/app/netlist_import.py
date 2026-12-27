"""Read a documented subset of SPICE into components.

Nothing from the text reaches ngspice: every element becomes a validated Part and
the deck is written again by the app. Anything outside the subset is refused, not
skipped, unless it changes no component; what is left out is reported.

Supported: R C L V I D Q J M E, .model for D, Q, J and M, comments, + lines, .end.
Analysis and output directives are ignored with a warning.
"""
import math
import re

from .core import MAX_PARTS, Circuit, Part
from .models import DC, FAMILIES, GENERIC, SCALE

MAX_BYTES = 65536
MAX_LINES = 2000
IGNORED = {'.op', '.ac', '.dc', '.tran', '.noise', '.options', '.option', '.probe',
           '.print', '.plot', '.save', '.temp', '.backanno'}
# letter in the netlist -> component kind in the app, number of nodes
NODES = {'r': ('R', 2), 'c': ('C', 2), 'l': ('L', 2), 'v': ('V', 2), 'i': ('I', 2),
         'd': ('D', 2), 'q': ('Q', 3), 'j': ('J', 3), 'm': ('M', 4), 'e': ('U', 4)}
STIMULUS = re.compile(r'\b(ac|sin|sine|pulse|pwl|exp|sffm)\b')
NUMBER = re.compile(r'([+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:e[+-]?\d+)?)([a-z]*)')


def number(text, where):
    """SPICE reading: case does not matter, m is milli, meg is mega, f is femto."""
    match = NUMBER.fullmatch(text)
    if not match:
        raise ValueError(f'{where}: invalid number "{text}"')
    suffix = match[2]
    scale = 'meg' if suffix.startswith('meg') else suffix[:1]
    if suffix.startswith('mil') or scale not in SCALE:
        scale = ''
    if suffix[len(scale):] not in ('', 'f', 'h', 'v', 'a', 'ohm', 'ohms'):
        raise ValueError(f'{where}: unsupported scale or unit "{text}"')
    value = float(match[1])*SCALE[scale]
    if not math.isfinite(value):
        raise ValueError(f'{where}: value out of range')
    return value


def logical_lines(text):
    """Join + continuations and drop comments. Keeps the first line number."""
    lines = text.replace('\u00b5', 'u').replace('\u03bc', 'u').splitlines()
    if len(lines) > MAX_LINES:
        raise ValueError(f'Netlist has more than {MAX_LINES} lines')
    title, joined = (lines[0].strip() if lines else ''), []
    for index, raw in enumerate(lines[1:], start=2):
        line = raw.split(';', 1)[0].strip()
        if not line or line.startswith('*'):
            continue
        if line.startswith('+'):
            if not joined:
                raise ValueError(f'Line {index}: continuation without a previous line')
            joined[-1][1] += ' '+line[1:].strip()
        else:
            joined.append([index, line])
    return title, joined


def looks_like_element(line):
    """A title that could be a component is refused rather than swallowed.

    A component here has every node plus a value or model, and either a name
    such as R1 or a ground among its nodes before a number. Prose such as
    "Common emitter stage 9 V" has neither.
    """
    words = line.lower().split()
    if not words or words[0][0] not in NODES:
        return False
    count = NODES[words[0][0]][1]
    if len(words) < count+2:
        return False
    if re.fullmatch(r'[a-z]\d+', words[0]):
        return True
    return (bool({'0', 'gnd'} & set(words[1:count+1]))
            and any(NUMBER.fullmatch(word) for word in words[count+1:]))


def node_names(elements):
    """App nodes start with a letter. Plain numbers become n1, n2, ..."""
    names = {'0': '0', 'gnd': '0'}
    every = [node for element in elements for node in element['nodes']]
    for node in every:
        if re.fullmatch(r'[a-z][a-z0-9_]{0,30}', node) and node != 'gnd':
            names[node] = node
    used = set(names.values())
    for node in every:
        if node in names:
            continue
        if not re.fullmatch(r'\d{1,20}', node):
            raise ValueError(f'Unsupported node name "{node}": use letters, digits and _')
        candidate, extra = 'n'+node, 1
        while candidate in used:
            extra += 1
            candidate = f'n{node}_{extra}'
        names[node] = candidate
        used.add(candidate)
    return names


def part_ids(elements):
    """Keep R1, C2...; give a free number to names such as Rload or E1."""
    taken, ids = set(), []
    for element in elements:
        kind, name = element['kind'], element['name']
        wanted = kind+name[1:]
        keep = name[0].upper() == kind and re.fullmatch(kind+'[1-9][0-9]{0,5}', wanted)
        ids.append(wanted if keep else None)
        if keep:
            taken.add(wanted)
    for index, element in enumerate(elements):
        if ids[index] is None:
            serial = 1
            while element['kind']+str(serial) in taken:
                serial += 1
            ids[index] = element['kind']+str(serial)
            taken.add(ids[index])
    return ids


def read_model(line, where):
    match = re.fullmatch(r'\.model\s+([\w.+-]+)\s+([a-z]+)\s*(?:\((.*)\)|(.*))', line, re.ASCII)
    if not match:
        raise ValueError(f'{where}: expected .model NAME TYPE(key=value ...)')
    name, family, inside, bare = match.groups()
    body = (inside if inside is not None else bare).strip()
    if '(' in body or ')' in body:
        raise ValueError(f'{where}: unsupported model syntax')
    return name, family, body


def read_element(line, where):
    words = line.split()
    name = words[0]
    letter = name[0].lower()
    if letter not in NODES:
        raise ValueError(f'{where}: element "{name}" is not supported. '
                         'Supported: R C L V I D Q J M E')
    kind, count = NODES[letter]
    if len(words) < count+1:
        raise ValueError(f'{where}: missing nodes')
    return dict(kind=kind, name=name, where=where, line=where.split()[1],
                nodes=[w.lower() for w in words[1:count+1]],
                rest=' '.join(words[count+1:]).lower())


def fill(element, part, models, title, warnings):
    """Turn the words after the nodes into value, model and provenance."""
    kind, rest, where = element['kind'], element['rest'], element['where']
    words = rest.split()
    if kind in 'VI':
        stimulus = STIMULUS.search(rest)
        if stimulus:
            warnings.append(f'{where}: {stimulus[1].upper()} stimulus of {element["name"]} '
                            'not imported. Set it in the analysis setup')
            words = rest[:stimulus.start()].split()
            # SPICE also allows the DC value after the stimulus.
            later = re.search(r'\bdc\s+([^\s()]+)', rest[stimulus.start():])
            if later and not words:
                words = [later[1]]
        if words[:1] == ['dc']:
            words = words[1:]
        if len(words) > 1:
            raise ValueError(f'{where}: unsupported source fields "{rest}"')
        part['value'] = number(words[0], where) if words else 0.0
    elif kind in FAMILIES:
        if not 1 <= len(words) <= 2:
            raise ValueError(f'{where}: expected a model name and an optional area')
        reference = words[0]
        part['value'] = number(words[1], where) if len(words) == 2 else 1.0
        if reference in models:
            family, body = models[reference]
            part['model'] = f'.model {reference} {family}({body})'
            part['provenance'] = ('Imported netlist: '+title)[:1024]
        elif reference in GENERIC.get(kind, {}) or (kind == 'Q' and reference in DC):
            part['model'] = reference
        else:
            raise ValueError(f'{where}: model "{reference}" has no .model line in the netlist')
    else:
        if len(words) != 1:
            raise ValueError(f'{where}: expected one value and no other fields')
        part['value'] = number(words[0], where)
        if kind == 'C' and re.fullmatch(r'[\d.]+f', words[0]):
            warnings.append(f'{where}: "{words[0]}" means femtofarads in SPICE, not farads')


def parse(text):
    """Return (Circuit, report). Raise ValueError with the offending line."""
    if not isinstance(text, str) or not text.strip():
        raise ValueError('Expected netlist text')
    if len(text.encode()) > MAX_BYTES:
        raise ValueError(f'Netlist exceeds {MAX_BYTES} bytes')
    title, lines = logical_lines(text)
    if looks_like_element(title):
        raise ValueError('The first line of a SPICE netlist is its title. '
                         'Add a title line above the components')
    title = title.lstrip('*').strip() or 'untitled'
    elements, models, warnings, names = [], {}, [], set()
    for index, line in lines:
        where = f'Line {index}'
        lower = line.lower()
        word = lower.split()[0]
        if word == '.end':
            break
        if word == '.model':
            name, family, body = read_model(lower, where)
            if name in models:
                raise ValueError(f'{where}: model "{name}" is defined twice')
            models[name] = (family, body)
        elif word in IGNORED:
            warnings.append(f'{where}: {word} not run. Choose the analysis in the app')
        elif word.startswith('.'):
            raise ValueError(f'{where}: directive {word} is not supported')
        else:
            element = read_element(line, where)
            if element['name'].lower() in names:
                raise ValueError(f'{where}: "{element["name"]}" is used twice')
            names.add(element['name'].lower())
            elements.append(element)
    if not elements:
        raise ValueError('No supported component in the netlist')

    mapping = node_names(elements)
    ids = part_ids(elements)
    parts, renamed = [], {}
    for index, (element, identifier) in enumerate(zip(elements, ids)):
        kind, where = element['kind'], element['where']
        pins = [mapping[node] for node in element['nodes']]
        if kind == 'M':
            if pins[3] != pins[2]:
                raise ValueError(f'{where}: only a MOSFET with bulk tied to source is supported')
            pins = pins[:3]
        elif kind == 'U':
            out_plus, out_minus, in_plus, in_minus = pins
            if out_minus != '0':
                raise ValueError(f'{where}: the output of a controlled source must return to ground')
            pins = [in_plus, in_minus, out_plus]
        part = dict(zip('abc', pins), id=identifier, x=120+200*(index % 6),
                    y=120+160*(index//6), vertical=len(pins) == 2 and '0' in pins)
        fill(element, part, models, title, warnings)
        if identifier.lower() != element['name'].lower():
            renamed[element['name']] = identifier
        try:
            parts.append(Part(**part))
        except ValueError as error:
            reason = getattr(error, 'errors', None)
            text_of = reason()[0]['msg'] if reason else str(error)
            text_of = text_of.removeprefix('Value error, ')
            raise ValueError(f'Line {element["line"]}: {text_of}') from error
    if len(parts) > MAX_PARTS:
        raise ValueError(f'A project holds at most {MAX_PARTS} components')
    circuit = Circuit(parts=parts, notes=('Imported netlist: '+title)[:4096])
    return circuit, dict(title=title, components=len(parts), renamed=renamed,
                         warnings=warnings[:100])
