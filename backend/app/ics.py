"""Behavioural models of the named integrated circuits.

Written by this project from the typical figures of the datasheets; none of them is
a vendor model. Each stays smooth so the operating point can be solved, and each
states what it leaves out.
"""

from . import chips

# 4 k T at 27 C: a resistor R has a current noise of sqrt(FOUR_KT/R) A/sqrt(Hz).
FOUR_KT = 1.6576e-20

# TI SLOS080W (July 2025), TL07xH and the current TL07xC/I die, typical values.
TL072 = dict(gain=1.78e6, gbw=5.25e6, slew=20e6, output_ohms=125., limit=.026,
             headroom=.2, common_mode=1.5, noise=37e-9, supply=.94e-3)
TL072_SOURCE = 'https://www.ti.com/lit/gpn/tl072'

# THAT 2180 series datasheet, document 600029 Rev 02, typical values.
THAT2180 = dict(volts_per_db=.0061, idle=2.4e-3, noise=5e-12, input_ohms=10., v_minus=-2.85)
THAT2180_SOURCE = 'https://thatcorp.com/datashts/THAT_2180-Series_Datasheet.pdf'

# TI SNVS761B (March 2013), typical values.
LM3914 = dict(reference=1.28, adjust=75e-6, divider=12e3, ratio=10., limit=.03,
              saturation=.15, width=.002, supply=2.4e-3)
LM3914_SOURCE = 'https://www.ti.com/lit/gpn/lm3914'


_DUAL = ('OUT1', '-IN1', '+IN1', 'V-', '+IN2', '-IN2', 'OUT2', 'V+')
# The real DIP pinouts: a terminal for every pin, in pin order.
_SINGLE = ('NC', '-IN', '+IN', 'V-', 'NC2', 'OUT', 'V+', 'NC3')
_QUAD = ('OUT1', '-IN1', '+IN1', 'V+', '+IN2', '-IN2', 'OUT2', 'OUT3', '-IN3', '+IN3', 'V-', '+IN4', '-IN4', 'OUT4')
# By the number of amplifiers in the package: indexes of (out, -in, +in), of the supplies, of the unused pins.
LAYOUTS = {1: dict(terminals=_SINGLE, stages=((5, 1, 2),), low=3, high=6, spare=(0, 4, 7)),
           2: dict(terminals=_DUAL, stages=((0, 1, 2), (6, 5, 4)), low=3, high=7, spare=()),
           4: dict(terminals=_QUAD, stages=((0, 1, 2), (6, 5, 4), (7, 8, 9), (13, 12, 11)), low=10, high=3,
                   spare=())}
_NAMES = {'single-opamp': 1, 'dual-opamp': 2, 'quad-opamp': 4}
_CARDS = {'opamp1(': 1, 'opamp(': 2, 'opamp4(': 4}


def amplifiers(model):
    """How many amplifiers the package of an A part holds."""
    name = model.strip().lower()
    return _NAMES.get(name) or next((n for start, n in _CARDS.items() if name.startswith(start)), 2)


def layout(part):
    return LAYOUTS[amplifiers(part.model)]


def layout_nets(part):
    """Positive supply, negative supply and the (out, -in, +in) nets of each amplifier."""
    pins, found = part.pins(), layout(part)
    return (pins[found['high']], pins[found['low']],
            [tuple(pins[i] for i in stage) for stage in found['stages']])
_VCA = ('IN', 'EC+', 'EC-', 'SYM', 'V-', 'GND', 'V+', 'OUT')
_BAR = ('LED1', 'V-', 'V+', 'RLO', 'SIG', 'RHI', 'REF OUT', 'REF ADJ', 'MODE',
        *(f'LED{k}' for k in range(10, 1, -1)))

# What a caller has to know to wire the named parts: the terminals are listed
# in the order of the fields a, b, c and so on.
CATALOG = {
    'dual-opamp': dict(kind='A', terminals=_DUAL, source=TL072_SOURCE, level=1,
                       note='Ideal gain set by value, clipped by the supplies.'),
    'single-opamp': dict(kind='A', terminals=_SINGLE, source=TL072_SOURCE, level=1,
                         note='One ideal amplifier in the standard DIP8 pinout. Pins 1, 5 and 8 do nothing.'),
    'quad-opamp': dict(kind='A', terminals=_QUAD, source=TL072_SOURCE, level=1,
                       note='Four ideal amplifiers in the standard DIP14 pinout.'),
    'tl072': dict(kind='A', terminals=_DUAL, source=TL072_SOURCE, level=2,
                  note='Typical datasheet figures, own behavioural model.'),
    'that2180': dict(kind='W', terminals=_VCA, source=THAT2180_SOURCE, level=2,
                     note='Current in, current out, 6.1 mV/dB. Needs at least 4 V on each side of GND. value is 1.'),
    'lm3914': dict(kind='W', terminals=_BAR, source=LM3914_SOURCE, level=2,
                   note='Ten LED sinks. No longer in production at TI. value is 1.'),
    **chips.CATALOG,
    **{f'rotary{n}': dict(kind='S', terminals=('COM', *(str(k) for k in range(1, n+1))),
                          source='', level=1,
                          note='a is the common contact. position from 0 to 1 picks the way.')
       for n in (4, 6, 12)},
}


# What a dual op amp card made from a datasheet states, and the range each number may take.
OPAMP_LIMITS = dict(gain=(10, 1e10), gbw=(1e3, 1e10), slew=(1e3, 1e11), ohms=(.1, 1e5), limit=(1e-4, 10),
                    high=(0, 20), low=(0, 20), noise=(1e-11, 1e-5), supply=(1e-7, 1), load=(50, 1e7))

OPAMP_REQUIRED = frozenset(('gain', 'gbw', 'slew', 'high', 'low'))


def opamp_parameters(model):
    """The numbers of an `opamp(gain=... gbw=...)` card (opamp1 and opamp4 for one or four
    amplifiers), or None when the text is not one."""
    text = model.strip().lower()
    start = next((s for s in _CARDS if text.startswith(s)), None)
    if not (start and text.endswith(')') and len(text) < 400):
        return None
    pairs = [item.split('=') for item in text[len(start):-1].split()]
    if any(len(pair) != 2 for pair in pairs):
        return None
    try:
        found = {k: float(v) for k, v in pairs}
    except ValueError:
        return None
    if (len(found) == len(pairs) and OPAMP_REQUIRED <= found.keys() <= OPAMP_LIMITS.keys()
            and all(OPAMP_LIMITS[k][0] <= v <= OPAMP_LIMITS[k][1] for k, v in found.items())):
        return found
    return None


def opamp(part):
    """An op amp of the library: the TL072 structure with the numbers of its card."""
    d = opamp_parameters(part.model)
    # The datasheet states the headroom into a load, the model aims higher by the drop it will have there.
    drop = 1 + d.get('ohms', 0) / d['load'] if 'load' in d else 1
    return _dual(part, dict(d, output_ohms=d.get('ohms')), d['high'], d['low'], drop)


def tl072(part):
    """Dual op amp: finite gain and bandwidth, slew rate, current limit, rails and input noise.

    Left out: offset, bias current, input common-mode limit, distortion and the 1/f noise.
    """
    return _dual(part, TL072, TL072['headroom'], TL072['headroom'])


def _dual(part, d, headroom_high, headroom_low, drop=1):
    high, low, stages = layout_nets(part)
    spare = [part.pins()[i] for i in layout(part)['spare']]
    ref = part.id
    pole_ohms = 1e6
    farads = d['gain'] / (2 * 3.141592653589793 * d['gbw'] * pole_ohms)
    drive, most = d['gain'] / pole_ohms, d['slew'] * farads
    noisy = d.get('noise', 0) ** 2 / FOUR_KT
    # Holds the clipped node within 20 mV however much current drives it.
    hold = 10 if part.model.strip().lower() == 'tl072' else max(10, float(f'{50 * most:.3g}'))
    lines = [f'I{ref}supply {high} {low} {len(stages) * d["supply"]:.17g}'] if 'supply' in d else []
    lines += [f'R{ref}nc{n} {node} {low} 1T' for n, node in enumerate(spare, 1) if node != low]
    for n, (out, minus, plus) in enumerate(stages, 1):
        for j, node in enumerate((minus, plus), 1):
            if node != low:
                lines.append(f'R{ref}in{n}{j} {node} {low} 1T')
        noise, stage = f'{ref}_noise{n}'.lower(), f'{ref}_pole{n}'.lower()
        swing, floor = (f'(v({high},{low})/2-{h})' if drop == 1 else
                        f'(v({high},{low})/2-{h})*{drop:.17g}'
                        for h in (headroom_high, headroom_low))
        target = f'(v({low})+v({high},{low})/2+v({stage}))'
        differential = f'v({plus},{minus})'
        if noisy:
            lines.append(f'R{ref}noise{n} {noise} 0 {noisy:.17g}')
            differential += f'+v({noise})'
        lines += [f'B{ref}gm{n} 0 {stage} I={most:.17g}*tanh({drive:.17g}*({differential})'
                  f'/{most:.17g})',
                  f'R{ref}pole{n} {stage} 0 {pole_ohms:.17g}',
                  f'C{ref}pole{n} {stage} 0 {farads:.17g}',
                  # Keeps the internal node at the rails, so it recovers at once after clipping.
                  f'B{ref}clip{n} {stage} 0 I={hold}*(max(v({stage})-{swing},0)-max(-{floor}-v({stage}),0))']
        ohms = d['output_ohms']
        if not ohms:
            if out not in (low, high):
                lines.append(f'B{ref}out{n} {out} 0 V={target}')
            continue
        current = (f'{d["limit"]}*tanh(({target}-v({out}))/{ohms * d["limit"]:.17g})'
                   if 'limit' in d else f'({target}-v({out}))/{ohms:.17g}')
        magnitude = f'sqrt(({current})^2+1e-18)'
        # Aiming past the drop must not lift a lightly loaded output beyond its rails.
        if drop != 1 and out not in (low, high):
            lines.append(f'B{ref}rail{n} {out} 0 I=10*(max(v({out},{high}),0)-max(v({low},{out}),0))')
        if out != high:
            lines.append(f'B{ref}up{n} {high} {out} I=({current}+{magnitude})/2')
        if out != low:
            lines.append(f'B{ref}down{n} {out} {low} I=({magnitude}-{current})/2')
    return lines


def that2180(part):
    """Current-in, current-out VCA: IN, EC+, EC-, SYM, V-, GND, V+, OUT.

    IN is a virtual ground; OUT sinks the input current times the gain, so an
    inverting current-to-voltage stage after it gives a non-inverting path.
    Left out: distortion, symmetry trim, temperature drift and bandwidth.
    """
    d = THAT2180
    signal, plus, minus, symmetry, bias, ground, high, out = part.pins()
    ref = part.id
    noise = d['noise'] ** -2 * FOUR_KT
    exponent = f'(v({plus},{minus})*{2.302585092994046 / (20 * d["volts_per_db"]):.17g})'
    gain = f'exp(max(min({exponent},8),-8))'
    current = f'{d["idle"]}*tanh({gain}*v({signal},{ground})/{d["input_ohms"] * d["idle"]:.17g})'
    name = f'{ref}_noise'.lower()
    # A source, not a resistor: the thermal noise of 10 ohms would swamp the datasheet figure.
    lines = [f'B{ref}in {signal} {ground} I=v({signal},{ground})/{d["input_ohms"]:.17g}',
             f'R{ref}noise {name} 0 {noise:.17g}',
             f'B{ref}out {out} {ground} I={current}+v({name})/{noise:.17g}',
             # Pin 5 rests near -2.85 V: the external resistor to V- sets the supply current.
             f'B{ref}bias {high} {bias} I=0.05*max({d["v_minus"]}-v({bias},{ground}),0)']
    for n, node in enumerate((plus, minus, symmetry), 1):
        if node != ground:
            lines.append(f'R{ref}ctl{n} {node} {ground} 10Meg')
    return lines


def lm3914(part):
    """Ten-step dot/bar LED driver: pins 1 to 18 of the DIP package.

    Left out: comparator offsets, input bias current and the chaining of two drivers.
    """
    d = LM3914
    pins = dict(enumerate(part.pins(), 1))
    ref = part.id
    low, high, floor, signal, ceiling, out, adjust, mode = (pins[n] for n in range(2, 10))
    inner, sense = f'{ref}_ref'.lower(), f'{ref}_load'.lower()
    load = f'max(i(V{ref}sense),0)'
    lines = [
        # The reference holds 1.28 V from REF ADJ to REF OUT while the supply allows it.
        f'B{ref}ref {inner} {adjust} V={d["reference"]}*tanh(max(v({high},{low}),0)/1.5)',
        f'R{ref}ref {inner} {sense} 1',
        f'V{ref}sense {sense} {out} 0',
        f'B{ref}adj {high} {adjust} I={d["adjust"]}*tanh(max(v({high},{low}),0))',
        f'B{ref}supply {high} {low} I=({d["supply"]}+{load})*tanh(max(v({high},{low}),0))',
        f'R{ref}mode {mode} {low} 1Meg',
        f'R{ref}signal {signal} {low} 100Meg',
    ]
    taps = [floor] + [f'{ref}_tap{k}'.lower() for k in range(1, 10)] + [ceiling]
    lines += [f'R{ref}step{k} {a} {b} {d["divider"] / 10:.17g}'
              for k, (a, b) in enumerate(zip(taps, taps[1:]), 1)]

    def over(k):
        return f'(0.5+0.5*tanh((v({signal})-v({taps[k]}))/{d["width"]}))'
    bar = f'(0.5+0.5*tanh((v({mode},{high})+0.1)/0.02))'
    for k in range(1, 11):
        led = pins[1] if k == 1 else pins[20 - k]
        on = over(k)
        if k < 10:
            on = f'{on}*(1-(1-{bar})*{over(k + 1)})'
        lines.append(f'B{ref}led{k} {led} {low} I=min({d["ratio"]}*{load},{d["limit"]})*{on}'
                     f'*tanh(max(v({led},{low}),0)/{d["saturation"]})')
    return lines
