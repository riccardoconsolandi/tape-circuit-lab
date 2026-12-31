"""Behavioural models of comparators, the LM13700, the 555 and linear regulators.

Written by this project from typical datasheet figures (see library/components); none is a
vendor model. Each chip states what it leaves out and what it supposes where the figures
collected give nothing. They add no noise of their own.
"""

from . import devices

_SMOOTH = 1e-3  # Volts over which a comparison flips: smooth enough to solve.


def _chip(pins, package, ground, source, note, spare=()):
    """`pins` in the order of the package; `ground` is the pin the others return to."""
    return dict(kind='W', terminals=tuple(pins), package=package, ground=ground, source=source,
                level=2, note=note, spare=spare)


_TI = 'https://www.ti.com/lit/gpn/'
_555 = ('GND', 'TRIG', 'OUT', 'RESET', 'CONT', 'THRES', 'DISCH', 'VCC')

CATALOG = {
    'lm393': _chip(('OUT1', 'IN1-', 'IN1+', 'GND', 'IN2+', 'IN2-', 'OUT2', 'VCC'), 'dip', 3, _TI+'lm393',
                   'Dual open collector comparator: needs a pull-up. Sinks at most 6 mA (the datasheet '
                   'minimum). No offset, bias current or input range.'),
    'lm311': _chip(('EMIT', 'IN+', 'IN-', 'V-', 'BAL', 'STRB', 'COL', 'V+'), 'dip', 3, _TI+'lm311',
                   'Comparator with free collector and emitter. 30 ohm and 50 mA on the output are supposed. '
                   'Balance and strobe do nothing.', spare=(4, 5)),
    'lm13700': _chip(('IABC1', 'DIODE1', 'IN1+', 'IN1-', 'OUT1', 'V-', 'BUFIN1', 'BUFOUT1', 'BUFOUT2', 'BUFIN2',
                      'V+', 'OUT2', 'IN2-', 'IN2+', 'DIODE2', 'IABC2'), 'dip', 5, _TI+'lm13700',
                     'Dual transconductance amplifier: output current = Iabc x tanh(v / 52 mV). The linearizing '
                     'diodes, input current and bandwidth are not modelled.'),
    'ne555': _chip(_555, 'dip', 0, _TI+'ne555',
                   'Bipolar timer. No propagation data beyond 100 ns, no supply spikes.'),
    'tlc555': _chip(_555, 'dip', 0, _TI+'tlc555',
                    'CMOS timer. A 100 kohm divider and 20 mA output are supposed.'),
    **{name: _chip(('IN', 'GND', 'OUT'), 'to-220', 1, _TI+'lm7800',
                   'Fixed positive regulator. 1.5 A limit, 2 V dropout, 20 mohm output. No thermal '
                   'protection, ripple rejection or noise.') for name in ('7805', '7812', '7815', '7824')},
    **{name: _chip(('GND', 'IN', 'OUT'), 'to-220', 0, _TI+'lm79',
                   'Fixed negative regulator. 1.5 A limit, 1.1 V dropout, 20 mohm output. No thermal '
                   'protection, ripple rejection or noise.') for name in ('7905', '7912', '7915')},
    '78l05': _chip(('OUT', 'GND', 'IN'), 'to-92', 1, _TI+'ua78l',
                   'Fixed 5 V regulator, 100 mA limit, 1.7 V dropout.'),
    'lm317': _chip(('ADJ', 'OUT', 'IN'), 'to-220', 1, _TI+'lm317',
                   'Adjustable regulator, 1.25 V from ADJ to OUT, 2.2 A limit. 2 V dropout is supposed; '
                   'the minimum load current is not modelled.'),
    'lm337': _chip(('ADJ', 'IN', 'OUT'), 'to-220', 2, _TI+'lm337',
                   'Negative adjustable regulator, -1.25 V from ADJ to OUT, 2.2 A limit. 2 V dropout is '
                   'supposed; the minimum load current is not modelled.'),
    'tl431': _chip(('CATHODE', 'ANODE', 'REF'), 'to-92', 1, _TI+'tl431',
                   'Shunt reference, 2.495 V, 0.2 ohm, at most 100 mA. It regulates at any current: the '
                   'minimum cathode current and the frequency response are not modelled.'),
}

# Output volts, dropout, quiescent amperes, current limit.
_FIXED = {'7805': (5, 2, 4.2e-3, 1.5), '7812': (12, 2, 4.3e-3, 1.5), '7815': (15, 2, 4.4e-3, 1.5),
          '7824': (24, 2, 4.6e-3, 1.5), '78l05': (5, 1.7, 3.8e-3, .1), '7905': (-5, 1.1, 1e-3, 1.5),
          '7912': (-12, 1.1, 1.5e-3, 1.5), '7915': (-15, 1.1, 1.5e-3, 1.5)}


def _above(x, width=_SMOOTH):
    """0 to 1 as x goes through zero."""
    return f'(0.5+0.5*tanh(({x})/{width}))'


def _sink(a, b, limit, ohms, on='1'):
    """A switch to b that carries at most `limit`."""
    return f'{limit}*tanh(max(v({a},{b}),0)/{limit * ohms:.6g})*{on}'


def _pass(high, low):
    """A series element carries nothing backwards."""
    return f'tanh(max(v({high},{low}),0)/0.1)'


def _comparator(ref, n, plus, minus, collector, emitter, limit, ohms, seconds):
    node = f'{ref}_cmp{n}'.lower()
    return [f'B{ref}cmp{n} 0 {node} I=({_above(f"v({minus},{plus})", 1e-4)}-v({node}))/1k',
            f'R{ref}cmp{n} {node} 0 1G', f'C{ref}cmp{n} {node} 0 {seconds / 1e3:.6g}',
            f'B{ref}out{n} {collector} {emitter} I={_sink(collector, emitter, limit, ohms, f"v({node})")}']


def _lm393(ref, p):
    out1, m1, p1, gnd, p2, m2, out2, vcc = p
    return [f'B{ref}supply {vcc} {gnd} I=0.45m*tanh(max(v({vcc},{gnd}),0))',
            *_comparator(ref, 1, p1, m1, out1, gnd, .006, 32.5, 1e-6),
            *_comparator(ref, 2, p2, m2, out2, gnd, .006, 32.5, 1e-6)]


def _lm311(ref, p):
    emitter, plus, minus, low, _, _, collector, high = p
    return [f'B{ref}supply {high} {low} I=5m*tanh(max(v({high},{low}),0))',
            *_comparator(ref, 1, plus, minus, collector, emitter, .05, 30, 1.65e-7)]


def _lm13700(ref, p):
    low, high = p[5], p[10]
    lines = [f'B{ref}supply {high} {low} I=2.6m*tanh(max(v({high},{low}),0))']
    halves = ((1, p[0], p[2], p[3], p[4], p[6], p[7]), (2, p[15], p[13], p[12], p[11], p[9], p[8]))
    for n, bias, plus, minus, out, buffer_in, buffer_out in halves:
        inner = f'{ref}_abc{n}'.lower()
        # The bias pin sits two diode drops above V-; its current sets the gain.
        lines += [f'V{ref}abc{n} {bias} {inner} 0',
                  f'B{ref}abc{n} {inner} {low} I=max(v({inner},{low})-1.2,0)/100']
        current = f'max(i(V{ref}abc{n}),0)*tanh(v({plus},{minus})/0.0517)'
        lines += [f'B{ref}up{n} {high} {out} I=max({current},0)*tanh(max(v({high},{out})-0.8,0)/0.2)',
                  f'B{ref}down{n} {out} {low} I=max(-({current}),0)*tanh(max(v({out},{low})-0.8,0)/0.2)',
                  f'B{ref}buffer{n} {high} {buffer_out} I=20m*tanh(max(v({buffer_in},{buffer_out})-1.2,0)/0.02)'
                  f'*tanh(max(v({high},{buffer_out}),0))']
    return lines


def _timer(ref, p, name):
    gnd, trig, out, reset, cont, thres, disch, vcc = p
    cmos = name == 'tlc555'
    divider = 100e3 if cmos else 5e3
    low_tap = f'{ref}_third'.lower()
    q = f'{ref}_q'.lower()
    held_off = _above(f'0.7-v({reset},{gnd})', .01)
    setting = _above(f'v({low_tap},{gnd})-v({trig},{gnd})')
    clearing = _above(f'v({thres},{gnd})-v({cont},{gnd})')
    keep = f'{_above(f"v({q})-0.5", .1)}-v({q})'
    # The memory (keep) is always there: a comparator must overcome it, and then it runs to the other end.
    change = f'{setting}*(1-v({q}))+(1-{setting})*(({keep})-{clearing}*v({q}))'
    on = _above(f'v({q})-0.5', .02)
    drop, source_ohms, limit, supply = (0, 30, .02, 170e-6) if cmos else (.7, 10, .2, 10e-3)
    target = f'v({gnd})+{on}*max(v({vcc},{gnd})-{drop},0)'
    current = f'{limit}*tanh(({target}-v({out}))/{limit * (source_ohms if cmos else 10):.6g})'
    magnitude = f'sqrt(({current})^2+1e-12)'
    lines = [f'C{ref}out {out} {gnd} 100p', f'R{ref}top {vcc} {cont} {divider:g}', f'R{ref}mid {cont} {low_tap} {divider:g}',
             f'R{ref}low {low_tap} {gnd} {divider:g}',
             f'B{ref}latch 0 {q} I=0.01*((1-{held_off})*({change})-{held_off}*v({q}))',
             f'C{ref}latch {q} 0 1n', f'R{ref}latch {q} 0 1G',
             f'B{ref}supply {vcc} {gnd} I={supply}*tanh(max(v({vcc},{gnd}),0))']
    if out != vcc:
        lines.append(f'B{ref}up {vcc} {out} I=({current}+{magnitude})/2')
    if out != gnd:
        lines.append(f'B{ref}down {out} {gnd} I=({magnitude}-{current})/2')
    # A resistance that switches, with the pin capacitance: easier to solve than a current source.
    lines += [f'B{ref}disch {disch} {gnd} I=v({disch},{gnd})*(1e-9+(1-{on})/10)', f'C{ref}disch {disch} {gnd} 20p']
    return lines


def _fixed(ref, p, name):
    volts, dropout, quiescent, limit = _FIXED[name]
    ohms = .02
    if volts > 0:
        source, gnd, out = (p[2], p[1], p[0]) if name == '78l05' else (p[0], p[1], p[2])
        target = f'min({volts},max(v({source},{gnd})-{dropout},0))'
        current = f'{limit}*tanh(max({target}-v({out},{gnd}),0)/{limit * ohms:.6g})'
        return [f'B{ref}supply {source} {gnd} I={quiescent}*tanh(max(v({source},{gnd}),0))',
                f'B{ref}out {source} {out} I={current}*{_pass(source, out)}', f'R{ref}out {out} {gnd} 10Meg']
    gnd, source, out = p
    target = f'max({volts},min(v({source},{gnd})+{dropout},0))'
    current = f'{limit}*tanh(max(v({out},{gnd})-{target},0)/{limit * ohms:.6g})'
    return [f'B{ref}supply {gnd} {source} I={quiescent}*tanh(max(v({gnd},{source}),0))',
            f'B{ref}out {out} {source} I={current}*{_pass(out, source)}', f'R{ref}out {out} {gnd} 10Meg']


def _lm317(ref, p):
    adjust, out, source = p
    target = f'min(v({adjust})+1.25,v({source})-2)'
    current = f'2.2*tanh(max({target}-v({out}),0)/0.044)'
    return [f'B{ref}out {source} {out} I={current}*{_pass(source, out)}',
            f'B{ref}adj {source} {adjust} I=50u*tanh(max(v({source},{adjust}),0))']


def _lm337(ref, p):
    adjust, source, out = p
    target = f'max(v({adjust})-1.25,v({source})+2)'
    current = f'2.2*tanh(max(v({out})-{target},0)/0.044)'
    return [f'B{ref}out {out} {source} I={current}*{_pass(out, source)}',
            f'B{ref}adj {adjust} {source} I=65u*tanh(max(v({adjust},{source}),0))']


def _tl431(ref, p):
    cathode, anode, reference = p
    over = f'(v({reference},{anode})-2.495)'
    drive = f'(({over}+sqrt({over}^2+1e-10))/2)'
    return [f'B{ref}shunt {cathode} {anode} I=0.1*tanh(5*{drive}/0.1)*tanh(max(v({cathode},{anode}),0)/0.3)',
            f'B{ref}sense {reference} {anode} I=2u*tanh(max(v({reference},{anode}),0))']


CATALOG.update(devices.CATALOG)


def base(model):
    """The catalog name of a part's model: a cable carries its figures after it."""
    text = model.strip().lower()
    return 'cable' if devices.cable_numbers(text) else text


def netlist(part):
    name = base(part.model)
    pins, chip, ref = part.pins(), CATALOG[name], part.id
    low = pins[chip['ground']]
    # Every pin keeps a DC path back to the chip.
    lines = [f'R{ref}pin{n} {node} {low} 1G' for n, node in enumerate(pins, 1) if node != low]
    if name in devices.CATALOG:
        return lines + devices.netlist(name, ref, pins, part.value, part.model)
    if name in _FIXED:
        return lines + _fixed(ref, pins, name)
    if name in ('ne555', 'tlc555'):
        return lines + _timer(ref, pins, name)
    model = dict(lm393=_lm393, lm311=_lm311, lm13700=_lm13700, lm317=_lm317, lm337=_lm337, tl431=_tl431)[name]
    return lines + model(ref, pins)
