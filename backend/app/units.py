"""Parse component values once, before JSON is persisted or a deck is emitted."""
import math
import re
from .model_text import SCALE

NUMBER = re.compile(r'([+-]?(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?)\s*([a-zA-ZµμΩ]*)')
UNITS = {'R': ('ohm', 'ohms', 'Ω'), 'P': ('ohm', 'ohms', 'Ω'), 'S': ('ohm', 'ohms', 'Ω'), 'C': ('F',),
         'L': ('H',), 'F': ('H',), 'V': ('V',), 'I': ('A',),
         'N': ('ohm', 'ohms', 'Ω'), 'G': ('Pa',)}


def si_value(value, kind):
    if type(value) in (float, int):
        return value
    if not isinstance(value, str) or len(value) > 80:
        raise ValueError('Expected a number with optional SPICE scale and SI unit')
    match = NUMBER.fullmatch(value.strip())
    if not match:
        raise ValueError('Invalid component value')
    suffix = match[2].replace('µ','u').replace('μ','u')
    for unit in UNITS.get(kind, ()):
        if suffix.endswith(unit) or (unit != 'F' and suffix.lower().endswith(unit.lower())):
            suffix = suffix[:-len(unit)]
            break
    if suffix.lower() not in SCALE:
        raise ValueError('Invalid scale or incompatible unit. M means milli. Use Meg for mega.')
    number = float(match[1]) * SCALE[suffix.lower()]
    if not math.isfinite(number):
        raise ValueError('Value outside numerical range')
    return number
