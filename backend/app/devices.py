"""Behavioural models of logic, analog switches, sensors, optocouplers and cables.

Written by this project from the datasheet figures kept in library/components; none is a
vendor model. Logic is analogue: an input reads high above half the supply, and an output is
a resistance to one of the two rails after a first order delay.
"""
import math
import re

_TI = 'https://www.ti.com/lit/gpn/'
_STATE = 20e-9  # Time constant of a stored bit.


def _above(x, width=.05):
    return f'(0.5+0.5*tanh(({x})/{width}))'


class _Lines:
    """The lines of one chip and its internal nodes."""

    def __init__(self, ref, pins, names):
        self.ref, self.lines, self.count = ref, [], 0
        self.pin = dict(zip(names, pins))

    def state(self, expression, seconds):
        """A node that follows `expression` with a time constant."""
        self.count += 1
        node = f'{self.ref}_s{self.count}'.lower()
        self.lines += [f'B{self.ref}s{self.count} 0 {node} I=1n*(({expression})-v({node}))/({seconds})',
                       f'C{self.ref}s{self.count} {node} 0 1n', f'R{self.ref}s{self.count} {node} 0 1G']
        return f'v({node})'

    def source(self, a, b, current):
        self.count += 1
        self.lines.append(f'B{self.ref}i{self.count} {a} {b} I={current}')


class _Logic(_Lines):
    def __init__(self, ref, pins, names, family, delay):
        super().__init__(ref, pins, names)
        self.high = self.pin['VDD' if 'VDD' in self.pin else 'VCC']
        self.low = self.pin['VSS' if 'VSS' in self.pin else 'GND']
        self.supply = f'v({self.high},{self.low})'
        self.family, self.delay = family, delay

    def table(self, points):
        """A figure given at several supply voltages."""
        if len(points) == 1:
            return f'{points[0][1]:g}'
        flat = ','.join(f'{x:g},{y:g}' for x, y in points)
        return f'pwl(max(min({self.supply},{points[-1][0]:g}),{points[0][0]:g}),{flat})'

    def read(self, name):
        return _above(f'v({self.pin[name]},{self.low})-0.5*{self.supply}')

    def schmitt(self, name, thresholds):
        """A bit with its own memory: up at one threshold, down at the other."""
        up = self.table([(v, p) for v, p, _ in thresholds])
        down = self.table([(v, n) for v, _, n in thresholds])
        level = f'v({self.pin[name]},{self.low})'
        self.count += 1
        node = f'{self.ref}_s{self.count}'.lower()
        held = _above(f'v({node})-0.5', .02)
        setting = _above(f'{level}-{up}', .02)
        clearing = _above(f'{down}-{level}', .02)
        target = f'{setting}+(1-{setting})*(1-{clearing})*{held}'
        self.lines += [f'B{self.ref}s{self.count} 0 {node} I=1n*(({target})-v({node}))/{_STATE:g}',
                       f'C{self.ref}s{self.count} {node} 0 1n', f'R{self.ref}s{self.count} {node} 0 1G',
                       # An oscillator has only a balanced operating point: a push at 1 us starts it,
                       # where a real one is started by noise.
                       f'I{self.ref}s{self.count} 0 {node} PULSE(0 30m 1u 10n 10n 200n)']
        # Read as a step, so that no half way state can balance a feedback loop.
        return held

    def drive(self, name, bit, enable='1'):
        out = self.pin[name]
        if self.delay:
            bit = self.state(bit, self.table([(v, t / math.log(2)) for v, t in self.delay]))
        ohms = self.table(self.family)
        self.source(self.high, out, f'({enable})*({bit})*v({self.high},{out})/({ohms})')
        self.source(out, self.low, f'({enable})*(1-({bit}))*v({out},{self.low})/({ohms})')

    def flipflop(self, data, clock, set_='0', reset='0'):
        """Rising edge D flip-flop, master and slave, with set and reset on top."""
        def held(node):
            return _above(f'v({node})-0.5')

        def bit(expression):
            self.count += 1
            node = f'{self.ref}_s{self.count}'.lower()
            target = f'({set_})+(1-({set_}))*(1-({reset}))*({expression(held(node))})'
            self.lines.extend([f'B{self.ref}s{self.count} 0 {node} I=1n*(({target})-v({node}))/{_STATE:g}',
                               f'C{self.ref}s{self.count} {node} 0 1n', f'R{self.ref}s{self.count} {node} 0 1G'])
            return node

        # The master closes before the slave opens, whatever the edge of the clock.
        closed, opened = _above(f'{clock}-0.2', .02), _above(f'{clock}-0.8', .02)
        master = bit(lambda own: f'(1-{closed})*({data})+{closed}*{own}')
        return f'v({bit(lambda own: f"{opened}*{held(master)}+(1-{opened})*{own}")})'


# Output ohms at each supply: the typical low level voltage over the sink current.
_CMOS_OHMS = ((5, 400), (10, 192), (15, 221))
_BUFFER_OHMS = ((5, 62.5), (10, 31), (15, 31))
_HC_OHMS = ((4.5, 42.5),)

_NOT = '(1-{0})'


def _all(bits):
    return '*'.join(bits)


def _any(bits):
    return '(1-' + '*'.join(f'(1-{b})' for b in bits) + ')'


def _odd(bits):
    a, b = bits
    return f'({a}+{b}-2*{a}*{b})'


_GATE = {'and': _all, 'nand': lambda b: _NOT.format(_all(b)), 'or': _any,
         'nor': lambda b: _NOT.format(_any(b)), 'xor': _odd, 'xnor': lambda b: _NOT.format(_odd(b)),
         'not': lambda b: _NOT.format(b[0]), 'buffer': lambda b: b[0]}


# Propagation delay in seconds at 5, 10 and 15 V (CD4000) or 2, 4.5 and 6 V (74HC).
def _cmos(*seconds):
    return tuple(zip((5, 10, 15), seconds)) if seconds else ()


def _hc(*seconds):
    return tuple(zip((2, 4.5, 6), seconds)) if seconds else ()


CATALOG = {}


def _device(name, pins, package, ground, source, note, build, group, spare=()):
    CATALOG[name] = dict(kind='W', terminals=tuple(pins), package=package, ground=ground, source=source,
                         level=2, note=note, spare=spare, build=build, group=group)


_LOGIC_NOTE = ('Analogue logic model: inputs switch at half the supply, outputs are a resistance to a rail '
               'after a delay. No input current, supply current or ESD diodes.')


def _logic(name, pins, ground, family, delay, body, note='', group='logic', url=None):
    names = pins.split()

    def build(ref, nets, value):
        chip = _Logic(ref, nets, names, family, delay)
        body(chip)
        return chip.lines

    spare = tuple(i for i, n in enumerate(names) if n.startswith('NC'))
    _device(name, names, 'dip', names.index(ground), url or _TI + name.replace('sn74', 'sn74'),
            (note + ' ' if note else '') + _LOGIC_NOTE, build, group, spare)


def _gates(function, gates, thresholds=None):
    """`gates` is a list of (inputs, output)."""
    def body(chip):
        for inputs, output in gates:
            read = (lambda n: chip.schmitt(n, thresholds)) if thresholds else chip.read
            chip.drive(output, _GATE[function]([read(n) for n in inputs.split()]))
    return body


# The CD4000 pinouts repeat: four pairs, three triples or two quads.
_PAIRS = 'A B J K C D VSS E F L M G H VDD'
_PAIRS_SWAPPED = 'B A J K D C VSS F E L M H G VDD'
_QUADS = 'J A B C D NC1 VSS NC2 E F G H K VDD'
_TRIPLES = 'A B D E F K VSS C J L I H G VDD'
_HEX = 'A G B H C I VSS J D K E L F VDD'
_PAIR_GATES = [('A B', 'J'), ('C D', 'K'), ('E F', 'L'), ('G H', 'M')]
_QUAD_GATES = [('A B C D', 'J'), ('E F G H', 'K')]
_TRIPLE_GATES = [('A B C', 'J'), ('D E F', 'K'), ('G H I', 'L')]
_HEX_GATES = list(zip('ABCDEF', 'GHIJKL'))

for _name, _function, _pins, _list, _delay in (
        ('cd4001b', 'nor', _PAIRS, _PAIR_GATES, _cmos(125e-9, 60e-9, 45e-9)),
        ('cd4011b', 'nand', _PAIRS, _PAIR_GATES, _cmos(125e-9, 60e-9, 45e-9)),
        ('cd4070b', 'xor', _PAIRS, _PAIR_GATES, _cmos(140e-9, 65e-9, 50e-9)),
        ('cd4077b', 'xnor', _PAIRS, _PAIR_GATES, _cmos(140e-9, 65e-9, 50e-9)),
        ('cd4081b', 'and', _PAIRS, _PAIR_GATES, _cmos(125e-9, 60e-9, 45e-9)),
        ('cd4071b', 'or', _PAIRS_SWAPPED, _PAIR_GATES, _cmos(125e-9, 60e-9, 45e-9)),
        ('cd4002b', 'nor', _QUADS, _QUAD_GATES, _cmos(125e-9, 60e-9, 45e-9)),
        ('cd4012b', 'nand', _QUADS, _QUAD_GATES, _cmos(125e-9, 60e-9, 45e-9)),
        ('cd4072b', 'or', _QUADS, _QUAD_GATES, _cmos(125e-9, 60e-9, 45e-9)),
        ('cd4082b', 'and', 'J D C B A NC1 VSS NC2 E F G H K VDD', _QUAD_GATES, _cmos(125e-9, 60e-9, 45e-9)),
        ('cd4023b', 'nand', _TRIPLES, _TRIPLE_GATES, _cmos(125e-9, 60e-9, 45e-9)),
        ('cd4025b', 'nor', _TRIPLES, _TRIPLE_GATES, _cmos(125e-9, 60e-9, 45e-9)),
        ('cd4073b', 'and', _TRIPLES, _TRIPLE_GATES, _cmos(125e-9, 60e-9, 45e-9)),
        ('cd4075b', 'or', 'C B F E D K VSS A J L I H G VDD', _TRIPLE_GATES, _cmos(125e-9, 60e-9, 45e-9)),
        ('cd4069ub', 'not', _HEX, _HEX_GATES, _cmos(55e-9, 30e-9, 25e-9))):
    _logic(_name, _pins, 'VSS', _CMOS_OHMS, _delay, _gates(_function, _list),
           'Not an amplifier: the linear use of an unbuffered inverter is not modelled.'
           if _name.endswith('ub') else '')

for _name, _function in (('cd4049ub', 'not'), ('cd4050b', 'buffer')):
    _logic(_name, 'VCC G A H B I C VSS D J E K NC1 F L NC2', 'VSS', _BUFFER_OHMS, (),
           _gates(_function, _HEX_GATES), 'No delay figure collected, so none is modelled.')

_CD4093 = ((5, 2.9, 1.9), (10, 5.9, 3.9), (15, 8.8, 5.8))
_HC14 = ((2, 1.2, .6), (4.5, 2.5, 1.6), (6, 3.3, 2.0))
_logic('cd4093b', _PAIRS, 'VSS', _CMOS_OHMS, _cmos(190e-9, 90e-9, 65e-9),
       _gates('nand', _PAIR_GATES, _CD4093), 'Schmitt trigger inputs with the typical thresholds.')

_HC_PAIRS = '1A 1B 1Y 2A 2B 2Y GND 3Y 3A 3B 4Y 4A 4B VCC'
_HC_SINGLES = '1A 1Y 2A 2Y 3A 3Y GND 4Y 4A 5Y 5A 6Y 6A VCC'
_HC_FOUR = [(f'{n}A {n}B', f'{n}Y') for n in range(1, 5)]
_HC_SIX = [(f'{n}A', f'{n}Y') for n in range(1, 7)]

for _name, _function, _pins, _list, _delay in (
        ('sn74hc00', 'nand', _HC_PAIRS, _HC_FOUR, _hc(45e-9, 9e-9, 8e-9)),
        ('sn74hc02', 'nor', '1Y 1A 1B 2Y 2A 2B GND 3A 3B 3Y 4A 4B 4Y VCC', _HC_FOUR, _hc(45e-9, 9e-9, 8e-9)),
        ('sn74hc04', 'not', _HC_SINGLES, _HC_SIX, _hc(45e-9, 9e-9, 8e-9)),
        ('sn74hc08', 'and', _HC_PAIRS, _HC_FOUR, _hc(50e-9, 10e-9, 8e-9)),
        ('sn74hc32', 'or', _HC_PAIRS, _HC_FOUR, _hc(50e-9, 10e-9, 8e-9)),
        ('sn74hc86', 'xor', _HC_PAIRS, _HC_FOUR, _hc(40e-9, 12e-9, 10e-9)),
        ('sn74hc10', 'nand', '1A 1B 2A 2B 2C 2Y GND 3Y 3A 3B 3C 1Y 1C VCC',
         [('1A 1B 1C', '1Y'), ('2A 2B 2C', '2Y'), ('3A 3B 3C', '3Y')], _hc(35e-9, 10e-9, 9e-9))):
    _logic(_name, _pins, 'GND', _HC_OHMS, _delay, _gates(_function, _list))

_logic('sn74hc14', _HC_SINGLES, 'GND', _HC_OHMS, _hc(55e-9, 12e-9, 11e-9), _gates('not', _HC_SIX, _HC14),
       'Schmitt trigger inputs with the typical thresholds.')


def _enabled_low(chip, name):
    return _NOT.format(chip.read(name))


def _hc125(chip):
    for n in range(1, 5):
        chip.drive(f'{n}Y', chip.read(f'{n}A'), _enabled_low(chip, f'{n}OE'))


def _select(bits, number):
    return '*'.join(b if number >> i & 1 else _NOT.format(b) for i, b in enumerate(bits))


def _hc138(chip):
    enable = f'{chip.read("G1")}*{_enabled_low(chip, "G2A")}*{_enabled_low(chip, "G2B")}'
    address = [chip.read(n) for n in 'ABC']
    for k in range(8):
        chip.drive(f'Y{k}', _NOT.format(f'{enable}*{_select(address, k)}'))


def _hc139(chip):
    for half in (1, 2):
        enable = _enabled_low(chip, f'{half}G')
        address = [chip.read(f'{half}A'), chip.read(f'{half}B')]
        for k in range(4):
            chip.drive(f'{half}Y{k}', _NOT.format(f'{enable}*{_select(address, k)}'))


def _hc157(chip):
    enable, pick = _enabled_low(chip, 'G'), chip.read('A/B')
    for n in range(1, 5):
        chip.drive(f'{n}Y', f'{enable}*((1-{pick})*{chip.read(f"{n}A")}+{pick}*{chip.read(f"{n}B")})')


for _name, _pins, _delay, _body in (
        ('sn74hc125', '1OE 1A 1Y 2OE 2A 2Y GND 3Y 3A 3OE 4Y 4A 4OE VCC', _hc(47e-9, 14e-9, 11e-9), _hc125),
        ('sn74hc138', 'A B C G2A G2B G1 Y7 GND Y6 Y5 Y4 Y3 Y2 Y1 Y0 VCC', _hc(67e-9, 18e-9, 15e-9), _hc138),
        ('sn74hc139', '1G 1A 1B 1Y0 1Y1 1Y2 1Y3 GND 2Y3 2Y2 2Y1 2Y0 2B 2A 2G VCC', _hc(47e-9, 14e-9, 12e-9),
         _hc139),
        ('sn74hc157', 'A/B 1A 1B 1Y 2A 2B 2Y GND 3Y 3B 3A 4Y 4B 4A G VCC', _hc(63e-9, 13e-9, 11e-9), _hc157)):
    _logic(_name, _pins, 'GND', _HC_OHMS, _delay, _body)


def _cd4013(chip):
    for n in (1, 2):
        # D goes to the output on the rising edge; set and reset act at once.
        q = chip.flipflop(chip.read(f'D{n}'), chip.read(f'CLOCK{n}'), chip.read(f'SET{n}'), chip.read(f'RESET{n}'))
        chip.drive(f'Q{n}', q)
        chip.drive(f'NQ{n}', f'{chip.read(f"SET{n}")}*{chip.read(f"RESET{n}")}+(1-{q})*(1-{chip.read(f"SET{n}")}'
                             f'*{chip.read(f"RESET{n}")})')


def _hc74(chip):
    for n in (1, 2):
        preset, clear = _enabled_low(chip, f'{n}PRE'), _enabled_low(chip, f'{n}CLR')
        q = chip.flipflop(chip.read(f'{n}D'), chip.read(f'{n}CLK'), preset, clear)
        chip.drive(f'{n}Q', q)
        chip.drive(f'{n}NQ', f'{preset}*{clear}+(1-{q})*(1-{preset}*{clear})')


def _ripple(stages):
    def body(chip):
        clock, reset = _NOT.format(chip.read('CLOCK')), chip.read('RESET')
        for n in range(1, stages + 1):
            # Each stage halves the one before and steps as that one falls.
            q = _toggle(chip, clock, reset)
            if f'Q{n}' in chip.pin:
                chip.drive(f'Q{n}', q)
            clock = _NOT.format(_above(f'{q}-0.5'))
    return body


def _toggle(chip, clock, reset):
    """A flip-flop fed with its own complement."""
    slave = f'{chip.ref}_s{chip.count + 2}'.lower()
    return chip.flipflop(_NOT.format(_above(f'v({slave})-0.5')), clock, '0', reset)


def _cd4017(chip):
    clock = f'{chip.read("CLOCK")}*{_enabled_low(chip, "CLOCK INHIBIT")}'
    reset = chip.read('RESET')
    # A five stage Johnson counter; the last stage is fed back inverted.
    first = chip.count + 2
    stages = [first + 2 * i for i in range(5)]
    q = []
    for i in range(5):
        data = _NOT.format(_above(f'v({chip.ref.lower()}_s{stages[4]})-0.5')) if i == 0 else _above(f'{q[-1]}-0.5')
        q.append(chip.flipflop(data, clock, '0', reset))
    bits = [_above(f'{node}-0.5') for node in q]
    off = [_NOT.format(b) for b in bits]
    decoded = [f'{off[0]}*{off[4]}', *(f'{bits[i]}*{off[i + 1]}' for i in range(4)), f'{bits[0]}*{bits[4]}',
               *(f'{off[i]}*{bits[i + 1]}' for i in range(4))]
    for k, value in enumerate(decoded):
        chip.drive(f'Q{k}', value)
    chip.drive('CARRY OUT', off[4])


def _hc164(chip):
    clock, reset = chip.read('CLK'), _enabled_low(chip, 'CLR')
    data = f'{chip.read("A")}*{chip.read("B")}'
    for letter in 'ABCDEFGH':
        q = chip.flipflop(data, clock, '0', reset)
        chip.drive(f'Q{letter}', q)
        data = _above(f'{q}-0.5')


def _hc595(chip):
    shift, store, reset = chip.read('SRCLK'), chip.read('RCLK'), _enabled_low(chip, 'SRCLR')
    enable, data = _enabled_low(chip, 'OE'), chip.read('SER')
    for letter in 'ABCDEFGH':
        q = chip.flipflop(data, shift, '0', reset)
        data = _above(f'{q}-0.5')
        chip.drive(f'Q{letter}', chip.flipflop(data, store), enable)
    chip.drive("QH'", data)


for _name, _pins, _ground, _family, _delay, _body in (
        ('cd4013b', 'Q1|NQ1|CLOCK1|RESET1|D1|SET1|VSS|SET2|D2|RESET2|CLOCK2|NQ2|Q2|VDD', 'VSS', _CMOS_OHMS,
         _cmos(150e-9, 65e-9, 45e-9), _cd4013),
        ('cd4017b', 'Q5|Q1|Q0|Q2|Q6|Q7|Q3|VSS|Q8|Q4|Q9|CARRY OUT|CLOCK INHIBIT|CLOCK|RESET|VDD', 'VSS',
         _CMOS_OHMS, (), _cd4017),
        ('cd4020b', 'Q12|Q13|Q14|Q6|Q5|Q7|Q4|VSS|Q1|CLOCK|RESET|Q9|Q8|Q10|Q11|VDD', 'VSS', _CMOS_OHMS, (),
         _ripple(14)),
        ('cd4024b', 'CLOCK|RESET|Q7|Q6|Q5|Q4|VSS|NC1|Q3|NC2|Q2|Q1|NC3|VDD', 'VSS', _CMOS_OHMS, (), _ripple(7)),
        ('cd4040b', 'Q12|Q6|Q5|Q7|Q4|Q3|Q2|VSS|Q1|CLOCK|RESET|Q9|Q8|Q10|Q11|VDD', 'VSS', _CMOS_OHMS, (),
         _ripple(12)),
        ('sn74hc74', '1CLR|1D|1CLK|1PRE|1Q|1NQ|GND|2NQ|2Q|2PRE|2CLK|2D|2CLR|VCC', 'GND', _HC_OHMS, (), _hc74),
        ('sn74hc164', 'A|B|QA|QB|QC|QD|GND|CLK|CLR|QE|QF|QG|QH|VCC', 'GND', _HC_OHMS, (), _hc164),
        ('sn74hc595', "QB|QC|QD|QE|QF|QG|QH|GND|QH'|SRCLR|SRCLK|RCLK|OE|SER|QA|VCC", 'GND', _HC_OHMS, (), _hc595)):
    _names = _pins.split('|')

    def _build(ref, nets, value, names=_names, family=_family, delay=_delay, body=_body):
        chip = _Logic(ref, nets, names, family, delay)
        body(chip)
        return chip.lines

    _device(_name, _names, 'dip', _names.index(_ground), _TI + _name,
            'Edge triggered bits as analogue latches; they start cleared in most circuits, as the solver finds '
            'them: use reset where the start matters. ' + ('' if _delay else 'No delay figure collected. ')
            + _LOGIC_NOTE, _build, 'logic', tuple(i for i, n in enumerate(_names) if n.startswith('NC')))


# Analog switches. On resistance at 5, 10 and 15 V, typical.
_ON = ((5, 470), (10, 180), (15, 125))


class _Switches(_Logic):
    def __init__(self, ref, pins, names, delay):
        super().__init__(ref, pins, names, _ON, delay)
        self.span = f'v({self.high},{self.pin.get("VEE", self.low)})'

    def switch(self, a, b, control):
        bit = self.state(control, self.table([(v, t / math.log(2)) for v, t in self.delay]))
        flat = ','.join(f'{x:g},{y:g}' for x, y in _ON)
        ohms = f'pwl(max(min({self.span},15),5),{flat})'
        x, y = self.pin[a], self.pin[b]
        self.source(x, y, f'v({x},{y})*(1e-10+({bit})/({ohms}))')


def _cd4066(chip):
    for letter in 'ABCD':
        chip.switch(f'{letter}1', f'{letter}2', chip.read(f'CONTROL {letter}'))


def _cd4051(chip):
    enable, address = _enabled_low(chip, 'INH'), [chip.read(n) for n in 'ABC']
    for k in range(8):
        chip.switch(f'CH{k}', 'COM', f'{enable}*{_select(address, k)}')


def _cd4052(chip):
    enable, address = _enabled_low(chip, 'INH'), [chip.read('A'), chip.read('B')]
    for k in range(4):
        for side in 'XY':
            chip.switch(f'{side}{k}', f'{side}COM', f'{enable}*{_select(address, k)}')


def _cd4053(chip):
    enable = _enabled_low(chip, 'INH')
    for letter in 'ABC':
        pick = chip.read(letter)
        chip.switch(f'{letter}X', f'{letter}COM', f'{enable}*(1-{pick})')
        chip.switch(f'{letter}Y', f'{letter}COM', f'{enable}*{pick}')


for _name, _pins, _delay, _body, _note in (
        ('cd4066b', 'A1|A2|B2|B1|CONTROL B|CONTROL C|VSS|C1|C2|D2|D1|CONTROL D|CONTROL A|VDD',
         _cmos(20e-9, 10e-9, 7e-9), _cd4066, ''),
        ('cd4051b', 'CH4|CH6|COM|CH7|CH5|INH|VEE|VSS|C|B|A|CH3|CH0|CH1|CH2|VDD',
         _cmos(450e-9, 160e-9, 120e-9), _cd4051, 'Controls are read from VSS; signals may go down to VEE. '),
        ('cd4052b', 'Y0|Y2|YCOM|Y3|Y1|INH|VEE|VSS|B|A|X3|X0|XCOM|X1|X2|VDD',
         _cmos(450e-9, 160e-9, 120e-9), _cd4052, 'Controls are read from VSS; signals may go down to VEE. '),
        ('cd4053b', 'BY|BX|CY|CCOM|CX|INH|VEE|VSS|C|B|A|AX|AY|ACOM|BCOM|VDD',
         _cmos(450e-9, 160e-9, 120e-9), _cd4053, 'Controls are read from VSS; signals may go down to VEE. ')):
    _names = _pins.split('|')

    def _build(ref, nets, value, names=_names, delay=_delay, body=_body):
        chip = _Switches(ref, nets, names, delay)
        body(chip)
        return chip.lines

    _device(_name, _names, 'dip', _names.index('VSS'), _TI + _name,
            _note + 'A resistance that is switched on by a control above half the supply. No charge injection, '
            'capacitance, distortion from a changing resistance, or limit at the rails.', _build, 'switch')


# Temperature sensors. The value of the part is the temperature in degrees Celsius.
def _lm35(ref, p, celsius):
    supply, out, ground = p
    target = f'min({max(.01 * celsius, 0):.6g},max(v({supply},{ground}),0))'
    return [f'B{ref}out {supply} {out} I=({target}-v({out},{ground}))/1',
            f'B{ref}supply {supply} {ground} I=56u*tanh(max(v({supply},{ground}),0))']


def _tmp235(ref, p, celsius):
    supply, out, ground = p
    target = f'min({max(.5 + .01 * celsius, 0):.6g},max(v({supply},{ground}),0))'
    return [f'B{ref}out {supply} {out} I=({target}-v({out},{ground}))/20',
            f'B{ref}supply {supply} {ground} I=9u*tanh(max(v({supply},{ground}),0))']


def _lm335(ref, p, celsius):
    _, plus, minus = p
    over = f'(v({plus},{minus})-{2.98 + .01 * (celsius - 25):.6g})'
    return [f'B{ref}shunt {plus} {minus} I=({over}+sqrt({over}^2+1e-8))/1.2']


SENSORS = ('lm35', 'lm335', 'tmp235')
for _name, _pins, _ground, _model, _url, _note in (
        ('lm35', ('+VS', 'VOUT', 'GND'), 2, _lm35, _TI + 'lm35',
         '10 mV per degree. The part value is the temperature. Below 0 degrees the output stays at zero.'),
        ('tmp235', ('VDD', 'VOUT', 'GND'), 2, _tmp235, _TI + 'tmp235',
         '500 mV plus 10 mV per degree, 20 ohm output. The part value is the temperature. The real part is '
         'surface mount: on a board it stands for a three lead adapter.'),
        ('lm335', ('ADJ', '+', '-'), 2, _lm335, _TI + 'lm335',
         'Shunt sensor, 2.98 V at 25 degrees plus 10 mV per degree. The part value is the temperature. '
         'ADJ does nothing.')):
    _device(_name, _pins, 'to-92', _ground, _url, _note, _model, 'sensor', (0,) if _name == 'lm335' else ())


# Optocouplers: current transfer ratio, seconds, LED capacitance, dark current.
_OPTOS = {'4n25': (.5, 2e-6, 2.5e-11, 5e-9), '4n26': (.5, 2e-6, 2.5e-11, 5e-9), '4n27': (.3, 2e-6, 2.5e-11, 5e-9),
          '4n28': (.3, 2e-6, 2.5e-11, 1e-8), '4n35': (1.0, 1e-5, 5e-11, 5e-9), '4n36': (1.0, 1e-5, 5e-11, 5e-9),
          '4n37': (1.0, 1e-5, 5e-11, 5e-9)}
_LED_N = 1.7  # Supposed; the saturation current gives 1.3 V at 10 mA.

for _name, (_ratio, _seconds, _farads, _dark) in _OPTOS.items():
    def _build(ref, p, value, ratio=_ratio, seconds=_seconds, farads=_farads, dark=_dark):
        anode, cathode, _, emitter, collector, _ = p
        chip = _Lines(ref, p, ('A', 'K', 'NC', 'E', 'C', 'B'))
        inner = f'{ref}_led'.lower()
        saturation = .01 / math.exp(1.3 / (_LED_N * .025852))
        chip.lines += [f'.model {ref}opto D(is={saturation:.6g} n={_LED_N} rs=1 cjo={farads:g})',
                       f'V{ref}led {anode} {inner} 0', f'D{ref}led {inner} {cathode} {ref}opto']
        current = chip.state(f'i(V{ref}led)*1000', seconds / 2.2)
        chip.source(collector, emitter, f'({ratio}*max({current},0)/1000+{dark})'
                                        f'*tanh(max(v({collector},{emitter}),0)/0.15)')
        return chip.lines

    _device(_name, ('ANODE', 'CATHODE', 'NC', 'EMITTER', 'COLLECTOR', 'BASE'), 'dip', 3,
            f'https://www.vishay.com/docs/{_name}', f'LED and phototransistor with a constant current transfer '
            f'ratio of {_ratio:g} and one time constant. The base pin does nothing; the ratio does not change '
            'with current or temperature.', _build, 'opto', (2, 5))


# Cables. The part value is the length in metres; the numbers are per metre.
CABLE = dict(r=(1e-5, 100), rs=(0, 100), c=(0, 1e-8), l=(0, 1e-4))
# Mogami W2524, the cable of a generic part.
_GENERIC_CABLE = dict(r=.033, rs=.014, c=1.3e-10, l=2e-7)


def cable_numbers(model):
    """The per metre figures of a `cable` or `cable(r=... c=...)` model, or None."""
    text = model.strip().lower()
    if text == 'cable':
        return dict(_GENERIC_CABLE)
    found = re.fullmatch(r'cable\(([^()]{1,200})\)', text)
    if not found:
        return None
    numbers = {}
    for word in found[1].split():
        key, _, number = word.partition('=')
        try:
            value = float(number)
        except ValueError:
            return None
        if key not in CABLE or key in numbers or not CABLE[key][0] <= value <= CABLE[key][1]:
            return None
        numbers[key] = value
    return numbers if 'r' in numbers else None


def _cable(ref, p, metres, model='cable'):
    signal, back, out, out_back = p
    numbers = cable_numbers(model)
    ohms, shield = numbers['r'] * metres, (numbers.get('rs') or numbers['r']) * metres
    farads, henries = numbers.get('c', 0) * metres, numbers.get('l', 0) * metres
    middle = f'{ref}_mid'.lower()
    lines = [f'R{ref}signal {signal} {middle if henries else out} {ohms:.12g}',
             f'R{ref}return {back} {out_back} {shield:.12g}']
    if henries:
        lines.append(f'L{ref}signal {middle} {out} {henries:.12g}')
    if farads:
        lines += [f'C{ref}near {signal} {back} {farads / 2:.12g}', f'C{ref}far {out} {out_back} {farads / 2:.12g}']
    return lines


_device('cable', ('IN', 'IN RETURN', 'OUT', 'OUT RETURN'), 'leads', 1,
        'https://www.mogamicable.com/category/bulk/', 'A length of cable: resistance and inductance in series, '
        'half of the capacitance at each end. The part value is the length in metres. No skin effect, '
        'dielectric loss or reflections.', _cable, 'cable')


def netlist(name, ref, pins, value, model):
    """The lines of one device."""
    build = CATALOG[name]['build']
    if name == 'cable':
        return build(ref, pins, value, model)
    return build(ref, pins, value)
