"""Loudspeakers, microphones, meters and audio connectors.

Every model is a small linear or smooth network written by this project. The
numbers of the named devices come from the source recorded in audio.json.
"""
import json
import math
import re
from pathlib import Path

LIBRARY = json.loads(Path(__file__).with_name('audio.json').read_text())
SPEAKERS, MICROPHONES = LIBRARY['speakers'], LIBRARY['microphones']
# Accepted range of each number, in SI units.
SPEAKER = dict(re=(.1, 1e4), le=(1e-7, 1), fs=(1, 2e4), qms=(.05, 100), qes=(.05, 100))
MICROPHONE = {
    'dynamic': dict(z=(1, 1e5), sens=(1e-6, 1)),
    'condenser': dict(z=(1, 1e5), sens=(1e-6, 1), iq=(1e-5, .01)),
    'electret': dict(rl=(100, 1e5), sens=(1e-6, 1), idc=(1e-5, .01)),
}
METERS = ('voltmeter', 'ammeter', 'vu')
# Terminals of each connector: 6.35 mm, 3.5 mm, XLR (1 shield, 2 hot, 3 cold), RCA.
CONNECTORS = {'ts': 2, 'trs': 3, 'ts-3.5': 2, 'trs-3.5': 3, 'trrs-3.5': 4, 'xlr3': 3, 'rca': 2}
PHANTOM_V = (44, 52)          # P48: 48 V ± 4 V
WAKE_V = 20                   # illustrative: below this the condenser stage goes silent
COUPLING_F = 100e-6           # DC blocking of the condenser output stage
VU_REFERENCE_V = math.sqrt(1e-3*600)*10**(4/20)   # +4 dBu, 1.228 V RMS


def _numbers(ref, text, limits, optional=None):
    from .model_text import parameters
    optional = optional or {}
    values = parameters(text, (*limits, *optional))
    limits = {**limits, **{key: span for key, span in optional.items() if key in values}}
    if set(values) != set(limits):
        raise ValueError(ref+': expected the parameters '+', '.join(limits))
    for key, (low, high) in limits.items():
        if not low <= values[key] <= high:
            raise ValueError(f'{ref}: {key} must be within {low:g} and {high:g}')
    return values


def _call(text):
    name, bracket, rest = text.partition('(')
    return name.strip(), rest[:-1] if bracket and rest.endswith(')') else None


def speaker(part):
    """Preset name, or speaker(re= le= fs= qms= qes=) with the numbers of a datasheet."""
    text = part.model.strip().lower()
    if text in SPEAKERS:
        return {key: SPEAKERS[text][key] for key in SPEAKER}
    name, inner = _call(text)
    if name != 'speaker' or inner is None:
        raise ValueError(part.id+': unknown loudspeaker. Use a catalog name or speaker(re= le= fs= qms= qes=)')
    return _numbers(part.id, inner, SPEAKER)


def microphone(part):
    """(type, numbers) of a preset or of dynamic(...), condenser(...), electret(...)."""
    text = part.model.strip().lower()
    if text in MICROPHONES:
        entry = MICROPHONES[text]
        return entry['type'], {key: entry[key] for key in MICROPHONE[entry['type']]}
    name, inner = _call(text)
    if name not in MICROPHONE or inner is None:
        raise ValueError(part.id+': unknown microphone. Use a catalog name, dynamic(z= sens=), '
                         'condenser(z= sens= iq=) or electret(rl= sens= idc=)')
    return name, _numbers(part.id, inner, MICROPHONE[name],
                          {'le': (1e-7, 1)} if name == 'dynamic' else None)


def source_of(part):
    """Where the numbers of a preset come from, '' for a custom or illustrative model."""
    entry = {'Y': SPEAKERS, 'G': MICROPHONES}[part.id[0]].get(part.model.strip().lower(), {})
    return entry.get('source', '')


SOURCES = {e['source'] for group in (SPEAKERS, MICROPHONES) for e in group.values() if 'source' in e}


def check(part):
    """Validate one part and return its number of terminals."""
    kind, name = part.id[0], part.model.strip().lower()
    if kind == 'Y':
        speaker(part)
        if part.value != 1:
            raise ValueError(part.id+': a loudspeaker has value 1')
        return 2
    if kind == 'G':
        if not 0 < part.value <= 1000:
            raise ValueError(part.id+': sound pressure must be >0 and <=1000 Pa')
        return 2 if microphone(part)[0] == 'electret' else 3
    if name not in METERS:
        raise ValueError(part.id+': expected voltmeter, ammeter or vu')
    if not 0 < part.value <= 1e12:
        raise ValueError(part.id+': meter resistance must be >0 and <=1 Tohm')
    return 2


def edges(part):
    """DC paths inside the part. The coil of a dynamic microphone floats from pin 1."""
    if part.id[0] != 'G' or part.c is None:
        return [{part.a, part.b}]
    if microphone(part)[0] == 'dynamic':
        return [{part.b, part.c}]
    return [{part.a, part.b}, {part.a, part.c}]


def stimulus(part):
    """(element, plus, minus) an analysis drives. For a microphone 1 V stands for 1 Pa."""
    if part.id[0] == 'G':
        # A net entered by the user starts with a letter: this one cannot collide.
        return 'Vmic'+part.id, '_pa_'+part.id.lower(), '0'
    return part.id, part.a, part.b


def rest(part):
    """DC level of a source when no signal is applied."""
    return 0. if part.id[0] == 'G' else part.value


SUPPLY_NETS = re.compile(r'(vcc|vdd|vee|vss|vbat|vbb|bplus|hv|[+-]?\d+v\d*)', re.IGNORECASE)


def default_drive(parts):
    """The source that carries the signal when none is chosen.

    The sound at a microphone first, then a source left at 0 V, then one that does
    not feed a supply rail, and only then the first of the list.
    """
    sources = [p for p in parts if p.id[0] in 'VIG']
    for wanted in (lambda p: p.id[0] == 'G',
                   lambda p: p.value == 0,
                   lambda p: not any(SUPPLY_NETS.fullmatch(net) for net in (p.a, p.b))):
        found = next((p for p in sources if wanted(p)), None)
        if found is not None:
            return found
    return sources[0] if sources else None


def component(part):
    ref, kind = part.id, part.id[0]
    if kind == 'N':
        return [f'R{ref}meter {part.a} {part.b} {part.value:.17g}']
    if kind == 'Y':
        # Motional branch of the moving-coil driver in free air, seen through the
        # coil: Res = Re Qms/Qes, Cmes = Qes/(2 pi fs Re), Lces = Re/(2 pi fs Qes).
        d = speaker(part)
        omega = 2*math.pi*d['fs']
        return [f'.subckt driver{ref} p m',
                f'Rcoil p x {d["re"]:.17g}', f'Lcoil x y {d["le"]:.17g}',
                f'Rmotion y m {d["re"]*d["qms"]/d["qes"]:.17g}',
                f'Lmotion y m {d["re"]/(omega*d["qes"]):.17g}',
                f'Cmotion y m {d["qes"]/(omega*d["re"]):.17g}',
                f'.ends driver{ref}', f'X{ref} {part.a} {part.b} driver{ref}']
    name, d = microphone(part)
    sound = stimulus(part)[1]
    sens = f'{d["sens"]:.17g}'
    if name == 'electret':
        # Capsule with a JFET: a current sink modulated by the sound. The rated
        # sensitivity is reached with the datasheet load rl. Silent without bias.
        return [f'B{ref}fet {part.a} {part.b} '
                f'I=({d["idc"]:.17g}-{d["sens"]/d["rl"]:.17g}*v({sound}))*tanh(v({part.a},{part.b})/0.2)']
    half = f'{d["z"]/2:.17g}'
    if name == 'dynamic':
        # Pin 1 is the shield only. The coil is balanced because it floats. `le` is the
        # inductance of the coil, when the person gives one.
        coil = d.get('le')
        lines = [f'.subckt capsule{ref} pa hot cold', f'Ecoil h c pa 0 {sens}',
                 f'Rhot h {"h1" if coil else "hot"} {half}', f'Rcold c {"c1" if coil else "cold"} {half}']
        if coil:
            lines += [f'Lhot h1 hot {coil/2:.17g}', f'Lcold c1 cold {coil/2:.17g}']
        return lines+[f'.ends capsule{ref}', f'X{ref} {sound} {part.b} {part.c} capsule{ref}']
    # Two opposite outputs referred to pin 1, supplied through pins 2 and 3.
    awake = f'(1+tanh(((v(hot,sh)+v(cold,sh))/2-{WAKE_V})/2))/2'
    lines = [f'.subckt capsule{ref} pa sh hot cold']
    for leg, sign in (('hot', ''), ('cold', '-')):
        lines += [f'Bamp{leg} {leg}1 sh V={sign}{sens}/2*v(pa)*{awake}',
                  f'Rout{leg} {leg}1 {leg}2 {half}', f'Cout{leg} {leg}2 {leg} {COUPLING_F:g}',
                  f'Bfeed{leg} {leg} sh I={d["iq"]/2:.17g}*tanh(v({leg},sh)/3)']
    return lines+[f'.ends capsule{ref}',
                  f'X{ref} {sound} {part.a} {part.b} {part.c} capsule{ref}']


def reading(part, mean, rms=None, rectified=None):
    """What the instrument shows. VU ballistics are not modelled: steady value only."""
    kind = part.model.strip().lower()
    unit = 'A' if kind == 'ammeter' else 'V'
    shown = {'mean_'+unit: mean}
    if rms is not None:
        shown['rms_'+unit] = rms
    if kind == 'vu' and rectified is not None:
        # Average-responding movement calibrated on a sine wave.
        level = rectified*math.pi/(2*math.sqrt(2))
        shown['vu'] = 20*math.log10(level/VU_REFERENCE_V) if level > 1e-9 else None
    return shown


def meters(circuit, volts):
    '''Reading of every meter from the node voltages of an operating point.'''
    volts = {'0': 0., **volts}
    shown = {}
    for p in circuit.parts:
        if p.id[0] == 'N':
            across = volts[p.a]-volts[p.b]
            shown[p.id] = reading(p, across/p.value if p.model.lower() == 'ammeter' else across)
    return shown


def findings(circuit):
    """Audio wiring mistakes: (severity, code, parts, nets, detail)."""
    pins, supplies = {}, {}
    for p in circuit.parts:
        for net in p.pins():
            pins.setdefault(net, []).append(p)
        if p.id[0] == 'V' and '0' in (p.a, p.b):
            supplies[p.b if p.a == '0' else p.a] = p.value*(-1 if p.a == '0' else 1)
    for p in circuit.parts:
        kind, name = p.id[0], p.model.strip().lower()
        if kind == 'D' and name.startswith('led'):
            if any(q.id[0] == 'V' and {q.a, q.b} == {p.a, p.b} for q in pins.get(p.a, [])):
                yield 'warning', 'led_unlimited', [p.id], [p.a, p.b], ''
            continue
        if kind == 'G' and p.c is None:
            if not any(q.id != p.id and q.id[0] in 'RPL' for q in pins[p.a]):
                yield 'warning', 'no_bias', [p.id], [p.a], ''
            continue
        if not (kind == 'G' or kind == 'K' and name == 'xlr3'):
            continue
        if p.a != '0':
            yield 'warning', 'shield_open', [p.id], [p.a], ''
        if p.b == p.c:
            yield 'warning', 'balanced_tied', [p.id], [p.b], ''
        elif p.a in (p.b, p.c):
            yield 'info', 'balanced_grounded', [p.id], [p.a], ''
        if kind == 'G' and microphone(p)[0] == 'condenser':
            feeds = []
            for leg in (p.b, p.c):
                found = [q.value for q in pins[leg] if q.id[0] == 'R' and
                         PHANTOM_V[0] <= supplies.get(q.b if q.a == leg else q.a, 0) <= PHANTOM_V[1]]
                feeds.append(found[0] if found else None)
            if None in feeds:
                yield 'warning', 'no_phantom', [p.id], [p.b, p.c], ''
            elif abs(feeds[0]-feeds[1]) > .01*max(feeds):
                yield 'warning', 'phantom_unequal', [p.id], [p.b, p.c], ''
