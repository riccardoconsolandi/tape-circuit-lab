"""Relaxation oscillators driven by the fitted timing components."""

import math

from .analog import register
from .devices import _CMOS_OHMS, _Lines, _Logic, _above, _odd


def _relax(chip, voltage, upper, lower, seconds):
    """The charging latch changes state at the two comparator thresholds."""
    # Unlike a fixed waveform source, the capacitor is part of the solved
    # network and can be affected by external modulation or loading.
    node = f'v({chip.ref.lower()}_s{chip.count + 1})'
    held = _above(f'{node}-0.5', .025)
    up = _above(f'{lower}-({voltage})', .0001)
    down = _above(f'({voltage})-{upper}', .0001)
    state = chip.state(f'{up}+(1-{up})*(1-{down})*{held}', seconds)
    return _above(f'{state}-0.5', .025)


def _icl8038(ref, nets):
    _, sine, triangle, ra, rb, high, bias, sweep, square, cap, low, _, _, _ = nets
    chip = _Lines(ref, nets, ())
    span = f'v({high},{low})'
    # Datasheet equation (6): nominal current is 0.22 of the supply across
    # each timing resistor. Pin 8 can raise the resistor voltage toward V+.
    if bias != low:
        chip.lines.append(f'B{ref}bias {bias} {low} V=.78*{span}')
    if sweep not in (bias, low):
        chip.lines.append(f'R{ref}fm {sweep} {bias} 1G')
    for pin, suffix in ((ra, 'a'), (rb, 'b')):
        sense = f'{ref.lower()}_{suffix}'
        chip.lines += [f'V{ref}{suffix} {pin} {sense} 0',
                       f'E{ref}{suffix} {sense} {low} {sweep} {low} 1']
    voltage = f'v({cap},{low})'
    rising = _relax(chip, voltage, f'2*{span}/3', f'{span}/3', 40e-9)
    powered = _above(f'{span}-10', .03)
    ia = f'max(i(V{ref}a),0)'
    ib = f'max(i(V{ref}b),0)'
    chip.source(low, cap, f'{powered}*({ia}-2*{ib}*(1-{rising}))')
    chip.source(high, low, f'.012*{powered}')
    chip.source(square, low, f'{powered}*(1-{rising})*max(v({square},{low}),0)/100')
    centre = f'0.5*{span}'
    shape = f'sin({3*math.pi:g}*({voltage}-{centre})/max({span},1))'
    if triangle != low:
        chip.source(low, triangle, f'({voltage}-v({triangle},{low}))/200')
    if sine != low:
        chip.source(low, sine, f'(({centre})+0.11*{span}*{shape}-v({sine},{low}))/1000')
    return chip.lines


register('icl8038', 'ADJ1 SINE TRI RA RB V+ FMBIAS FMSWEEP SQUARE CAP V- ADJ2 NC1 NC2', 'V-',
         'https://www.renesas.com/en/document/dst/icl8038-datasheet', _icl8038,
         'External RA, RB and timing capacitor set frequency and duty cycle. Square requires a pull-up. '
         'Triangle and sine are reduced waveforms; distortion trim, temperature effects and noise are omitted.',
         'oscillator')


def _xr2206(ref, nets):
    am, out, set_level, high, cap1, cap2, r1, r2, fsk, bias, sync, low, wave1, wave2, _, _ = nets
    chip = _Lines(ref, nets, ())
    span = f'v({high},{low})'
    enabled = _above(f'{span}-10', .03)
    centre = f'0.5*{span}'
    # Timing terminals sit at the documented 3 V reference. Their current
    # determines the ramp rate; the capacitor voltage is normalized to 1 V.
    for n, pin in enumerate((r1, r2), 1):
        inside = f'{ref.lower()}_rs{n}'
        chip.lines += [f'V{ref}rs{n} {inside} {pin} 0', f'B{ref}rs{n} {inside} {low} V=3*{enabled}']
    if cap2 != low:
        chip.lines.append(f'R{ref}capref {cap2} {low} 1')
    if bias != low:
        chip.lines += [f'B{ref}bias {ref.lower()}_bias {low} V=3*{enabled}',
                       f'R{ref}bias {ref.lower()}_bias {bias} 1']
    chip.lines.append(f'R{ref}fsk {fsk} {ref.lower()}_rs1 1Meg')
    choice = _above(f'v({fsk},{low})-1.5', .03)
    timing = f'max(0,i(V{ref}rs1)*{choice}+i(V{ref}rs2)*(1-{choice}))'
    ramp = f'v({cap1},{cap2})'
    rising = _relax(chip, ramp, '1', '0', 50e-9)
    chip.source(cap2, cap1, f'{enabled}*{timing}/1.5*(2*{rising}-1)')
    chip.source(sync, low, f'{enabled}*(1-{rising})*max(v({sync},{low}),0)/100')
    chip.source(high, low, f'.012*{enabled}')

    # Figure 2 uses an amplitude resistor to a midpoint reference. Sense its
    # resistance with a numerical 1 µA bias and the documented mV/kΩ slopes.
    chip.source(high, set_level, f'1u*{enabled}')
    resistance_k = f'max(v({set_level},{low})-{centre},0)*1000'
    chip.lines.append(f'R{ref}am {am} {low} 100k')
    if wave1 == wave2:
        select_sine = '1'
    else:
        chip.lines.append(f'R{ref}shape {wave1} {wave2} 100k')
        chip.source(low, wave1, f'1u*{enabled}')
        chip.source(wave2, low, f'1u*{enabled}')
        select_sine = _above(f'0.0005-abs(v({wave1},{wave2}))', .00005)
    square_level = f'min(max({ramp},0),1)'
    shape = f'{select_sine}*sin({math.pi:g}*({square_level}-0.5))+(1-{select_sine})*(2*{square_level}-1)'
    sensitivity = f'(0.16-0.1*{select_sine})'
    amplitude = f'min({sensitivity}*({resistance_k}),3)'
    chip.source(low, out, f'({centre}+{amplitude}*({shape})-v({out},{low}))/600')
    return chip.lines


register('xr2206', 'AM OUT LEVEL VCC TC1 TC2 TR1 TR2 FSK BIAS SYNC GND WAVE1 WAVE2 SYM1 SYM2',
         'GND', 'https://cdn.sparkfun.com/assets/8/a/b/3/9/XR2206.pdf', _xr2206,
         'RC timing and FSK with open-collector sync. Connect the amplitude resistor to half supply. '
         'Leave WAVE1 and WAVE2 open for triangle or connect them for sine. AM, symmetry trim and '
         'distortion are omitted. The timing capacitor carries a normalized ramp.', 'oscillator')


_PLL_PINS = 'PULSE PC1 COMP VCOOUT INH C1A C1B VSS VCOIN DEMOD R1 R2 PC2 SIG ZENER VDD'


def _cd4046(ref, nets):
    chip = _Logic(ref, nets, _PLL_PINS.split(), _CMOS_OHMS, ())
    low, high, span = chip.low, chip.high, chip.supply
    cap_a, cap_b = (chip.pin[p] for p in ('C1A', 'C1B'))
    timing = f'{ref.lower()}_timing'
    chip.lines += [f'E{ref}timing {timing} {low} {high} {low} 1',
                   f'V{ref}r1 {timing} {chip.pin["R1"]} 0']
    if cap_b != low:
        chip.lines.append(f'R{ref}capref {cap_b} {low} 1')
    enabled = _above(f'{span}-3', .03)
    inhibit = chip.read('INH')
    ramp = f'v({cap_a},{cap_b})'
    charging = _relax(chip, ramp, '1', '0', 40e-9)
    control = f'min(max(v({chip.pin["VCOIN"]},{low})/max({span},1),0),1)'
    # SCHA002A figure 10: 10 kHz at half supply, R1=100 kΩ, C1=500 pF.
    # A two-way normalized 1 V ramp takes 2*C1/I seconds per cycle.
    current = f'2*{control}*max(i(V{ref}r1),0)/max({span},1)'
    chip.source(cap_b, cap_a, f'{enabled}*(1-{inhibit})*{current}*(2*{charging}-1)')
    chip.drive('VCOOUT', f'(1-{inhibit})*{charging}', enabled)

    signal, feedback = (chip.read(p) for p in ('SIG', 'COMP'))
    chip.drive('PC1', _odd((signal, feedback)), enabled)

    # Comparator II arms on the leading rising edge. When both latches
    # have fired, reset long enough that the two outputs return to high Z.
    reset_node = f'{ref.lower()}_reset'
    reset = _above(f'v({reset_node})-0.25', .02)
    armed = [chip.flipflop('1', edge, reset=reset) for edge in (signal, feedback)]
    up, down = (_above(f'{node}-0.5', .025) for node in armed)
    chip.lines.append(f'B{ref}reset {reset_node} 0 V={chip.state(f"{up}*{down}", 80e-9)}')
    chip.drive('PC2', up, f'{enabled}*({up}+{down}-2*{up}*{down})')
    chip.drive('PULSE', f'(1-{up})*(1-{down})', enabled)
    return chip.lines


register('cd4046', _PLL_PINS, 'VSS', 'https://www.ti.com/lit/ds/symlink/cd4046b.pdf', _cd4046,
         'CD4046B rail-level PLL with both phase comparators and an R1/C1 VCO fitted at 5 V. '
         'Leave R2 open. Timing capacitor voltage is normalized. Input AC bias, DEMOD, ZENER and supply-dependent '
         'VCO calibration are omitted.', 'oscillator')
