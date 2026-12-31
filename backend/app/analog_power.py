"""Audio power amplifiers at nominal electrical operating points."""

import math

from .analog import CATALOG, TI, _amplify, _output, register
from .devices import _Lines, _above

ST = 'https://www.st.com/resource/en/datasheet/'
_LIMITS = ('Output swing and drive are reduced models at the datasheet test load. '
           'Crossover distortion, stability with reactive loads, safe operating area, '
           'heat and protection behaviour are omitted.')


def _lm386(ref, nets):
    gain1, minus, plus, low, out, high, bypass, gain8 = nets
    chip = _Lines(ref, nets, ())
    differential = f'v({plus},{minus})'
    # The internal 1.35 kΩ gain resistor is in parallel with the external
    # network. The remaining 150 Ω gives a 20..200 V/V gain range.
    drive = f'{ref.lower()}_gain'
    chip.lines += [f'B{ref}gain {drive} {low} V={differential}',
                   f'R{ref}tap {drive} {gain1} 1u',
                   f'R{ref}gain {gain1} {gain8} 1.35k', f'R{ref}return {gain8} {low} 150',
                   f'R{ref}plus {plus} {low} 50k', f'R{ref}minus {minus} {low} 50k']
    chip.source(high, low, f'4m*{_above(f"v({high},{low})-4", .05)}')
    centre = f'0.5*(v({high})+v({low}))'
    # Equivalent sine swing from the guaranteed 250 mW into 8 Ω at 6 V.
    _amplify(chip, out, high, low, centre, f'200*v({gain8},{low})', 300e3,
             3 - math.sqrt(2 * .25 * 8), .01)
    return chip.lines


def _lm380(ref, nets):
    bypass, plus, g3, g4, g5, minus, low, out, _, g10, g11, g12, _, high = nets
    chip = _Lines(ref, nets, ())
    chip.lines += [f'R{ref}bp1 {high} {bypass} 25k', f'R{ref}bp2 {bypass} {low} 25k',
                   f'R{ref}pi {plus} {low} 150k', f'R{ref}mi {minus} {low} 150k']
    for n, ground in enumerate((g3, g4, g5, g10, g11, g12), 1):
        if ground != low:
            chip.lines.append(f'R{ref}g{n} {ground} {low} 1u')
    chip.source(high, low, f'7m*{_above(f"v({high},{low})-10", .05)}')
    _amplify(chip, out, high, low, f'v({bypass})', f'50*v({plus},{minus})', 100e3, 2, .5, 1.3)
    return chip.lines


register('lm386', 'GAIN1 IN- IN+ GND OUT VCC BYPASS GAIN8', 'GND', TI + 'lm386.pdf',
         _lm386, 'LM386N-1. The network between GAIN1 and GAIN8 controls gain. ' + _LIMITS, 'power_amp')
register('lm380', 'BYPASS IN+ GND3 GND4 GND5 IN- GND OUT NC1 GND10 GND11 GND12 NC2 VCC', 'GND',
         TI + 'lm380.pdf', _lm380, 'LM380N with fixed gain and midrail bypass. ' + _LIMITS, 'power_amp')


def _feedback_stage(chip, plus, minus, out, high, low, centre, enabled, *,
                    gain_db, bandwidth, slew, dropout, peak):
    """External negative feedback closes the power amplifier's voltage loop."""
    gain = 10 ** (gain_db / 20)
    ref = chip.ref
    pole = f'{ref.lower()}_pole'
    resistance = 1e6
    current = f'{gain / resistance:g}*({enabled})*v({plus},{minus})'
    if bandwidth:
        cap = gain / (2 * math.pi * bandwidth * resistance)
        chip.lines.append(f'C{ref}pole {pole} 0 {cap:g}')
        if slew:
            limit = cap * slew
            current = f'{limit:g}*tanh(({current})/{limit:g})'
    upper, lower = dropout if isinstance(dropout, tuple) else (dropout, dropout)
    chip.lines += [f'R{ref}pole {pole} 0 {resistance:g}',
                   f'B{ref}gm 0 {pole} I={current}',
                   f'B{ref}clip {pole} 0 I=max(v({pole})+({centre})-v({high})+{upper:g},0)'
                   f'-max(v({low})+{lower:g}-({centre})-v({pole}),0)']
    current = f'(({centre})+v({pole})-v({out}))/0.03'
    # Feed excess output current back into the voltage stage. This preserves
    # a linear output-port Jacobian during operating point iteration.
    chip.lines.append(f'B{ref}ilim {pole} 0 I=0.1*(max(({current})-{peak:g},0)-max(-({current})-{peak:g},0))')
    _output(chip, out, high, low, f'({centre})+v({pole})', .03)


_PENT = 'IN+ IN- V- OUT V+'
# gain dB, gain-bandwidth or derived noise-gain × closed-loop pole, slew rate,
# peak current, quiescent current, minimum supply span, swing test (rail, W, Ω).
_SPLIT = {
    'lm1875': (90, 5.5e6, 8e6, 4, .070, 16, (25, 25, 8), TI + 'lm1875.pdf'),
    'tda2030': (90, None, None, 3.5, .040, 12, (14, 14, 4), ST + 'tda2030.pdf'),
    'tda2040': (80, None, None, 4, .040, 8, (17, 25, 4), ST + 'cd00000130.pdf'),
    'tda2050': (80, 80e3 * 10 ** (30.5 / 20), 8e6, 5, .055, 9, (22, 25, 8), ST + 'tda2050.pdf'),
}


def _split_amplifier(config):
    gain, bw, slew, peak, iq, minimum, (rail, power, load), _ = config
    dropout = max(rail - math.sqrt(2 * power * load), 0)

    def build(ref, nets):
        plus, minus, low, out, high = nets
        chip = _Lines(ref, nets, ())
        centre = f'0.5*(v({high})+v({low}))'
        enabled = _above(f'v({high},{low})-{minimum:g}', .05)
        chip.source(high, low, f'{iq:g}*{enabled}')
        _feedback_stage(chip, plus, minus, out, high, low, centre, enabled,
                        gain_db=gain, bandwidth=bw, slew=slew, dropout=dropout, peak=peak)
        return chip.lines

    return build


for name, config in _SPLIT.items():
    text = 'External feedback sets the voltage gain. ' + _LIMITS
    if config[1] is None:
        text += ' The model is quasi-static; bandwidth and slew are omitted.'
    register(name, _PENT, 'V-', config[-1], _split_amplifier(config), text, 'power_amp')
    CATALOG[name]['package'] = 'sip'


def _lm3886(ref, nets):
    high, _, out, low, high2, _, ground, mute, minus, plus, _ = nets
    chip = _Lines(ref, nets, ())
    if high != high2:
        chip.lines.append(f'R{ref}rail {high2} {high} 1u')
    mute_sense = f'V{ref}mute'
    internal = f'{ref.lower()}_mute'
    chip.lines += [f'{mute_sense} {internal} {mute} 0',
                   f'B{ref}mute {ground} {internal} I=max(v({ground},{internal})-2.6,0)*1Meg']
    power = _above(f'v({ground},{low})-9', .03)
    enabled = f'{power}*{_above(f"i({mute_sense})-0.0005", .00001)}'
    chip.source(high, low, f'.05*{power}')
    _feedback_stage(chip, plus, minus, out, high, low, f'v({ground})', enabled,
                    gain_db=115, bandwidth=8e6, slew=19e6, dropout=(1.6, 2), peak=11.5)
    return chip.lines


register('lm3886', 'V1+ NC1 OUT V- V2+ NC2 GND MUTE IN- IN+ NC3', 'GND', TI + 'lm3886.pdf',
         _lm3886, 'External feedback and current-controlled mute. ' + _LIMITS, 'power_amp')
CATALOG['lm3886']['package'] = 'sip'


def _tda7052(ref, nets):
    high, signal, ground, _, out1, low, _, out2 = nets
    chip = _Lines(ref, nets, ())
    chip.lines.append(f'R{ref}in {signal} {ground} 100k')
    if low != ground:
        chip.lines.append(f'R{ref}g {low} {ground} 1u')
    powered = _above(f'v({high},{low})-3', .03)
    chip.source(high, low, f'4m*{powered}')
    centre = f'0.5*(v({high})+v({low}))'
    # BTL: each leg contributes half the differential voltage.
    swing = math.sqrt(2 * 1.2 * 8) / 2
    for out, sign in ((out1, 1), (out2, -1)):
        target = f'{sign * 10 ** (39 / 20) / 2:g}*{powered}*v({signal},{ground})'
        _amplify(chip, out, high, low, centre, target, 20e3, 3 - swing, .01)
    return chip.lines


register('tda7052', 'VCC IN GND NC1 OUT+ PGND NC2 OUT-', 'GND',
         'https://www.circuitspecialists.com/pdf/Kit_27.pdf', _tda7052,
         'Class-AB bridge output with fixed differential gain. ' + _LIMITS, 'power_amp')


def _tda2822(ref, nets):
    p1, _, m1, g4, g5, o1, _, high, _, _, o2, g12, low, m2, _, p2 = nets
    chip = _Lines(ref, nets, ())
    enabled = _above(f'v({high},{low})-3', .03)
    centre = f'v({low})+v({high},{low})*2.7/6'
    chip.source(high, low, f'6m*{enabled}')
    for n, ground in enumerate((g4, g5, g12), 1):
        if ground != low:
            chip.lines.append(f'R{ref}g{n} {ground} {low} 1u')
    # Stereo test circuit: both inverted inputs have bypass capacitors.
    # An AC ground at either inverted input establishes the specified gain.
    gain = 10 ** (39 / 20)
    swing = math.sqrt(2 * .65 * 4)
    for n, (plus, minus, out) in enumerate(((p1, m1, o1), (p2, m2, o2)), 1):
        chip.lines += [f'R{ref}in{n} {plus} {low} 100k']
        target = f'({centre})+min(max({gain:g}*{enabled}*v({plus},{minus}),-{swing:g}),{swing:g})'
        _output(chip, out, high, low, target, .03)
    return chip.lines


register('tda2822', 'IN1+ NC1 IN1- GND4 GND5 OUT1 NC2 VCC NC3 NC4 OUT2 GND12 GND IN2- NC5 IN2+',
         'GND', ST + 'tda2822.pdf', _tda2822, '16-pin stereo model at 6 V. Bridge-mode behaviour is omitted. ' +
         _LIMITS, 'power_amp')


def _pam8403(ref, nets):
    lp, lg, lm, lh, mute, high, lin, reference, _, rin, ground, shutdown, rh, rm, rg, rp = nets
    chip = _Lines(ref, nets, ())
    # The internal pull-ups are represented only as a DC path for an unconnected control.
    chip.lines += [f'R{ref}mute {high} {mute} 1Meg', f'R{ref}sd {high} {shutdown} 1Meg']
    if reference != ground:
        chip.lines.append(f'B{ref}ref {reference} {ground} V=0.5*v({high},{ground})')
    powered = _above(f'v({high},{ground})-2.5', .02)
    enabled = f'{powered}*{_above(f"v({shutdown},{ground})-1.5", .02)}'
    audible = f'{enabled}*{_above(f"v({mute},{ground})-1.5", .02)}'
    chip.source(high, ground, f'3.5m*({enabled})+12.5m*({audible})')
    for supply, low, signal, plus, minus in ((lh, lg, lin, lp, lm), (rh, rg, rin, rp, rm)):
        span = f'v({supply},{low})'
        centre = f'0.5*(v({supply})+v({low}))'
        gain = 10 ** (24 / 20) / 2
        diff = f'{gain:g}*v({signal},{reference})'
        for out, sign in ((plus, 1), (minus, -1)):
            target = f'({centre})+max(-{span}/2,min({span}/2,{sign}*({diff})))'
            error = f'({target}-v({out}))'
            chip.source(supply, out, f'{audible}*max({error},0)/0.18')
            chip.source(out, low, f'{audible}*max(-({error}),0)/0.14')
    return chip.lines


register('pam8403', 'L+ PGND1 L- PVDD1 MUTE VCC INL REF NC INR GND SHDN PVDD2 R- PGND2 R+',
         'GND', 'https://www.diodes.com/datasheet/download/PAM8403.pdf', _pam8403,
         'Averaged stereo Class-D bridge output with mute and shutdown. Simulates audio-band differential '
         'gain and loaded swing. Switching ripple, EMI and protection behaviour are omitted.', 'power_amp')


def _lm3875(ref, nets):
    high, _, out, low, _, _, plus, minus, _, _, _ = nets
    chip = _Lines(ref, nets, ())
    power = _above(f'v({high},{low})-20', .03)
    chip.source(high, low, f'.03*{power}')
    _feedback_stage(chip, plus, minus, out, high, low, f'0.5*(v({high})+v({low}))', power,
                    gain_db=120, bandwidth=8e6, slew=11e6, dropout=(1.6, 2.7), peak=6)
    return chip.lines


register('lm3875', 'V+ NC1 OUT V- NC2 NC3 IN+ IN- NC4 NC5 NC6', 'V-',
         'https://radio-hobby.org/uploads/datasheet/35/lm38/lm3875.pdf',
         _lm3875, 'External feedback sets the voltage gain. ' + _LIMITS, 'power_amp')
CATALOG['lm3875']['package'] = 'sip'


def _single_supply_power(minimum, idle, bias_voltage, watts, bandwidth):
    swing = math.sqrt(2 * watts * 4)
    dropout = max(14.4 - bias_voltage - swing, 0), max(bias_voltage - swing, 0)

    def build(ref, nets):
        plus, minus, low, out, high = nets
        chip = _Lines(ref, nets, ())
        span = f'v({high},{low})'
        enabled = _above(f'{span}-{minimum:g}', .03)
        centre = f'v({low})+{bias_voltage / 14.4:g}*{span}'
        bias = f'{ref.lower()}_bias'
        chip.lines += [f'B{ref}bias {bias} 0 V={centre}', f'R{ref}in {plus} {bias} 150k']
        chip.source(high, low, f'{idle:g}*{enabled}')
        _feedback_stage(chip, plus, minus, out, high, low, centre, enabled,
                        gain_db=80, bandwidth=bandwidth, slew=None, dropout=dropout, peak=3.5)
        return chip.lines

    return build


for name, source, config in (
    ('lm383', 'https://media.digikey.com/pdf/Data%20Sheets/National%20Semiconductor%20PDFs/LM383%28A%29.pdf',
     (5, .045, 7.2, 5.5, 3e6)),
    ('tda2002', 'https://admin.techshopbd.com/uploads/product_document/TDA2002.pdf',
     (8, .045, 7.2, 5.2, 1.5e6)),
    ('tda2003', 'https://www.audiovalvole.it/pdf/tda2003_st.pdf', (8, .044, 6.9, 6, None)),
):
    # LM383: National Audio/Radio Handbook §4.11, 3 MHz unity crossover.
    # TDA2002: 15 kHz upper -3 dB point at 40 dB closed-loop gain.
    scope = ('Bandwidth fitted to the 40 dB datasheet test. ' if config[-1] else 'The model is quasi-static. ')
    register(name, 'IN+ IN- GND OUT VCC', 'GND', source, _single_supply_power(*config),
             'External feedback and AC-coupled input. ' + scope + _LIMITS, 'power_amp')
    CATALOG[name]['package'] = 'sip'


def _tda729x(minimum, idle, standby, peak, rail, watts, load, *, svr=False):
    dropout = rail - math.sqrt(2 * watts * load)

    def build(ref, nets):
        control_ground, minus, plus, ground, _, _, signal_high, signal_low, stand, mute, _, _, high, out, low = nets
        chip = _Lines(ref, nets, ())
        signal_power = _above(f'v({signal_high},{signal_low})-{minimum:g}', .03)
        output_power = _above(f'v({high},{low})-{minimum:g}', .03)
        on = f'{signal_power}*{_above(f"v({stand},{control_ground})-3.5", .03)}'
        play = f'{on}*{output_power}*{_above(f"v({mute},{control_ground})-3.5", .03)}'
        chip.source(signal_high, signal_low, f'{idle:g}*({on})+{standby:g}*({signal_power}-{on})')
        centre = f'0.5*(v({high})+v({low}))' if svr else f'v({ground})'
        input_return = control_ground if svr else ground
        chip.lines.append(f'R{ref}in {plus} {input_return} 100k')
        _feedback_stage(chip, plus, minus, out, high, low, centre, play,
                        gain_db=80, bandwidth=None, slew=None, dropout=dropout, peak=peak)
        return chip.lines

    return build


_TDA729X = 'STGND IN- IN+ {pin4} {pin5} BOOT SV+ SV- STBY MUTE {pins11_12} PV+ OUT PV-'
for name, pins, config in (
    ('tda7293', _TDA729X.format(pin4='SGND', pin5='CLIP', pins11_12='BUFFER BOOTLOAD'), (24, .05, .0005, 6.5, 29, 80, 4)),
    ('tda7294', _TDA729X.format(pin4='SVR', pin5='NC1', pins11_12='NC2 NC3'), (20, .03, .001, 10, 35, 70, 8)),
):
    register(name, pins, 'STGND', ST + name + '.pdf', _tda729x(*config, svr=name == 'tda7294'),
             'Single-device audio model with external feedback, mute and standby thresholds. '
             'Bootstrap, clip reporting, parallel mode and frequency response are omitted. ' + _LIMITS, 'power_amp')
    CATALOG[name]['package'] = 'sip'
