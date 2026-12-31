"""Project-written section 13 macromodels. Sources are in the component library."""

import math

from .devices import _Lines, _above

CATALOG = {}
TI = 'https://www.ti.com/lit/ds/symlink/'
MICROCHIP = 'https://ww1.microchip.com/downloads/cn/DeviceDoc/cn540574.pdf'


def register(name, pins, ground, url, build, note, family):
    terminals = tuple(pins.split())
    CATALOG[name] = dict(kind='W', terminals=terminals, package='dip',
                         ground=terminals.index(ground), source=url, build=build,
                         level=2, note=note, group=family,
                         spare=tuple(i for i, pin in enumerate(terminals) if pin.startswith('NC')))


_OPEN = ('Open collector; use an external pull-up. Delay and output drive approximate the specified '
         'test conditions. No offset distribution, temperature effects or out-of-range input behaviour.')
_PUSH = ('Push-pull comparator with hysteresis and finite output drive. Timing approximates the datasheet '
         'test conditions. No offset distribution, temperature effects or input protection.')


def comparator(name, pins, source, channels, *, supply_current, minimum_supply,
               fall, rise, low_point, limit=None, high_point=None, hysteresis=0,
               low_drop=0, shutdown=False):
    names = pins.split()

    def build(ref, nets):
        chip = _Lines(ref, nets, names)
        low, high = (chip.pin[n] for n in ('GND', 'VCC'))
        span = f'v({high},{low})'
        powered = _above(f'{span}-{minimum_supply:g}', .02)
        enabled = powered
        if shutdown:
            enabled = f'{powered}*{_above(f"v({high},{chip.pin['SHDN']})-1.7", .02)}'
        idle = f'{enabled}*{supply_current:g}'
        if shutdown:
            idle += f'+({powered}-{enabled})*2u'
        chip.source(high, low, idle)
        for channel in channels:
            plus, minus, out = (chip.pin[n] for n in channel)
            # Account for the previous state when the part has internal hysteresis.
            state = f'v({ref.lower()}_s{chip.count + 1})'
            delta = f'v({plus},{minus})'
            if hysteresis:
                delta += f'+{hysteresis:g}*({_above(f"{state}-0.5", .02)}-0.5)'
            desired = _above(delta, 0.0001)
            delay = f'({fall:g}+({rise:g}-{fall:g})*{desired})/{math.log(2):g}'
            state = chip.state(desired, delay)
            on = _above(f'{state}-0.5', .04)

            def drive(volts, point):
                voltage, amps = point
                # A numerical curve through the specified loaded voltage and current.
                if limit is None:
                    return f'max({volts},0)*{amps / voltage:g}'
                scale = voltage / math.atanh(amps / limit)
                return f'{limit:g}*tanh(max({volts},0)/{scale:g})'

            chip.source(out, low, f'{enabled}*(1-{on})*{drive(f"v({out},{low})-{low_drop:g}", low_point)}')
            if high_point:
                chip.source(high, out, f'{enabled}*{on}*{drive(f"v({high},{out})", high_point)}')
        return chip.lines

    register(name, pins, 'GND', source, build, _PUSH if high_point else _OPEN, 'comparator')


_SINGLE = 'IN1+ GND IN1- OUT1 VCC'
_DUAL = 'OUT1 IN1- IN1+ GND IN2+ IN2- OUT2 VCC'
_QUAD = 'OUT2 OUT1 VCC IN1- IN1+ IN2- IN2+ IN3- IN3+ IN4- IN4+ GND OUT4 OUT3'
_CHANNELS = tuple((f'IN{i}+', f'IN{i}-', f'OUT{i}') for i in range(1, 5))

for name, pins, count, source, iq, vol, limit in (
    ('lm393', _DUAL, 2, 'lm393', .45e-3, .13, .006),
    ('lm2903', _DUAL, 2, 'lm393', .8e-3, .15, .006),
    ('lm339', _QUAD, 4, 'lm339', .8e-3, .15, .016),
    ('lm2901', _QUAD, 4, 'lm339', .8e-3, .15, .016),
):
    comparator(name, pins, TI + source + '.pdf', _CHANNELS[:count], supply_current=iq,
               minimum_supply=2, fall=1.3e-6, rise=1.3e-6, low_point=(vol, .004), limit=limit)

for name, pins, count, iq in (('lmv331', _SINGLE, 1, 26e-6), ('lmv393', _DUAL, 2, 50e-6)):
    comparator(name, pins, TI + 'lmv331.pdf', _CHANNELS[:count], supply_current=iq,
               minimum_supply=2.7, fall=200e-9, rise=300e-9, low_point=(.15, .004))

for name, pins, count in (('tlv1701', _SINGLE, 1), ('tlv1702', _DUAL, 2), ('tlv1704', _QUAD, 4)):
    comparator(name, pins, TI + 'tlv1701.pdf', _CHANNELS[:count], supply_current=count * 55e-6,
               minimum_supply=2.2, fall=460e-9, rise=560e-9, low_point=(.3, .004),
               low_drop=.6, limit=.02)

comparator('tlv3501', 'NC1 IN1- IN1+ GND NC2 OUT1 VCC SHDN', TI + 'tlv3501.pdf', _CHANNELS[:1],
           supply_current=.0032, minimum_supply=2.7, fall=4.5e-9, rise=4.5e-9,
           low_point=(.03, .001), high_point=(.03, .001), limit=.074, hysteresis=.006, shutdown=True)

for name, pins, count in (('mcp6561', 'OUT1 GND IN1+ IN1- VCC', 1), ('mcp6562', _DUAL, 2)):
    comparator(name, pins, MICROCHIP, _CHANNELS[:count], supply_current=count * 100e-6,
               minimum_supply=1.8, fall=34e-9, rise=47e-9, low_point=(.6, .008),
               high_point=(.7, .008), limit=.03, hysteresis=.001)


def _output(chip, out, high, low, target, ohms, limit=None):
    """Rail-fed output stage with a finite slope and optional current limit."""
    error = f'({target}-v({out}))/{ohms:g}'
    drive = f'{limit:g}*tanh(({error})/{limit:g})' if limit else f'({error})'
    if high != out:
        chip.source(high, out, f'max({drive},0)')
    if low != out:
        chip.source(out, low, f'max(-({drive}),0)')


def _amplify(chip, out, high, low, centre, target, bandwidth, dropout, ohms, limit=None, slew=None):
    goal = f'min(max(({target}),v({low})+{dropout:g}-({centre})),v({high})-{dropout:g}-({centre}))'
    tau = 1 / (2 * math.pi * bandwidth)
    if slew is not None:
        node = f'v({chip.ref.lower()}_s{chip.count + 1})'
        goal = f'{node}+{slew * tau:g}*tanh(({goal}-{node})/{slew * tau:g})'
    signal = chip.state(goal, tau)
    _output(chip, out, high, low, f'({centre})+{signal}', ohms, limit)


def _ad633(ref, nets):
    x1, x2, y1, y2, low, z, out, high = nets
    chip = _Lines(ref, nets, ())
    centre = f'0.5*(v({high})+v({low}))'
    chip.source(high, low, f'4m*{_above(f"v({high},{low})-16", .1)}')
    chip.lines += [f'R{ref}x {x1} {x2} 10Meg', f'R{ref}y {y1} {y2} 10Meg']
    _amplify(chip, out, high, low, centre, f'v({x1},{x2})*v({y1},{y2})/10+v({z})-({centre})',
             1e6, 4, .1, .03, 20e6)
    return chip.lines


def _mpy634(ref, nets):
    x1, x2, _, sf, _, y1, y2, low, _, z2, z1, out, _, high = nets
    chip = _Lines(ref, nets, ())
    centre = f'0.5*(v({high})+v({low}))'
    # The published scale-factor resistor equation is a divider with a 5.4 kΩ upper arm.
    internal = f'{ref.lower()}_scale'
    chip.lines += [f'B{ref}scale {internal} {low} V=10', f'R{ref}scale {internal} {sf} 5.4k']
    scale = f'max(v({sf},{low}),3)'
    gain = 10 ** (85 / 20)
    chip.source(high, low, f'4m*{_above(f"v({high},{low})-16", .1)}')
    error = f'(v({x1},{x2})*v({y1},{y2})/({scale})-v({z1},{z2}))'
    # Keep the integrator's feedback inside the dominant pole. Clamp its state after the pole.
    state = chip.state(f'{gain:g}*{error}', gain / (2 * math.pi * 10e6))
    clipped = f'min(max(({centre})+{state},v({low})+3),v({high})-3)'
    _output(chip, out, high, low, clipped, .1)
    return chip.lines


_MULT = ('Four-quadrant multiplier with a 10 V nominal scale, finite bandwidth and output swing. '
         'No multiplier errors, temperature effects or output noise.')
register('ad633', 'X1 X2 Y1 Y2 V- Z OUT V+', 'V-',
         'https://www.analog.com/media/en/technical-documentation/data-sheets/ad633.pdf',
         _ad633, _MULT, 'multiplier')
register('mpy634', 'X1 X2 NC1 SF NC2 Y1 Y2 V- NC3 Z2 Z1 OUT NC4 V+', 'V-',
         TI + 'mpy634.pdf', _mpy634, _MULT, 'multiplier')


# At 27 °C a resistor R gives current noise of sqrt(4 k T / R).
FOUR_KT = 1.6576e-20
# Typical THAT 2180 series figures, document 600029 Rev 02.
_BLACKMER = dict(volts_per_db=.0061, idle=2.4e-3, noise=5e-12, input_ohms=10., v_minus=-2.85)


def blackmer_vca(ref, pins, *, with_noise=True):
    """Current-mode VCA with the nominal THAT 2180/2181 gain law."""
    d = _BLACKMER
    signal, plus, minus, symmetry, bias, ground, high, out = pins
    exponent = f'(v({plus},{minus})*{2.302585092994046 / (20 * d["volts_per_db"]):.17g})'
    gain = f'exp(max(min({exponent},8),-8))'
    current = f'{d["idle"]}*tanh({gain}*v({signal},{ground})/{d["input_ohms"] * d["idle"]:.17g})'
    # A source avoids adding a thermal noise contribution from the input impedance.
    lines = [f'B{ref}in {signal} {ground} I=v({signal},{ground})/{d["input_ohms"]:.17g}',
             # Pin 5 rests near -2.85 V: the external resistor to V- sets the supply current.
             f'B{ref}bias {high} {bias} I=0.05*max({d["v_minus"]}-v({bias},{ground}),0)']
    if with_noise:
        noise = d['noise'] ** -2 * FOUR_KT
        name = f'{ref}_noise'.lower()
        lines.append(f'R{ref}noise {name} 0 {noise:.17g}')
        current += f'+v({name})/{noise:.17g}'
    lines.append(f'B{ref}out {out} {ground} I={current}')
    for n, node in enumerate((plus, minus, symmetry), 1):
        if node != ground:
            lines.append(f'R{ref}ctl{n} {node} {ground} 10Meg')
    return lines


def _that_vca(ref, pins):
    # The 2180/2181 grades share the nominal gain law. Their distortion and
    # symmetry trim differences are outside the scope of this model.
    return blackmer_vca(ref, pins, with_noise=False)


register('that2181', 'IN EC+ EC- SYM V- GND V+ OUT', 'GND',
         'https://www.thatcorp.com/datashts/2181data.pdf', _that_vca,
         'Current-in, current-out VCA with 6.1 mV/dB control. Noise, symmetry trim, distortion '
         'and changes with temperature are omitted.', 'vca')
CATALOG['that2181']['package'] = 'sip'


def _v2164(ref, nets):
    ground, low, high = nets[7], nets[8], nets[15]
    chip = _Lines(ref, nets, ())
    powered = f'{_above(f"v({high},{ground})-4", .05)}*{_above(f"v({ground},{low})-4", .05)}'
    chip.source(high, low, f'6m*{powered}')
    for channel, (signal, control, out) in enumerate(
            (nets[1:4], nets[4:7][::-1], nets[9:12], nets[12:15][::-1]), 1):
        chip.lines.append(f'R{ref}vc{channel} {control} {ground} 5k')
        if signal == ground:
            continue
        sense = f'V{ref}in{channel}'
        chip.lines.append(f'{sense} {signal} {ground} 0')
        db = f'min(max(-v({control},{ground})/0.033,-100),20)'
        gain = f'exp(({db})*{math.log(10)/20:g})'
        current = chip.state(f'i({sense})*{gain}', 1 / (2 * math.pi * 500e3))
        chip.source(ground, out, f'{powered}*{current}')
    return chip.lines


for name, url in (
    ('ssm2164', 'https://www.analog.com/media/en/technical-documentation/data-sheets/ssm2164.pdf'),
    ('v2164', 'https://www.coolaudio.com/docs/COOLAUDIO_V2164MD_DATASHEET.pdf'),
):
    register(name, 'MODE IN1 VC1 OUT1 OUT2 VC2 IN2 GND V- IN3 VC3 OUT3 OUT4 VC4 IN4 V+', 'GND',
             url, _v2164, 'Current-mode VCA; terminate each output at a virtual ground within its compliance. '
             'Class AB gain law only; MODE, temperature, distortion and noise are not modelled.', 'vca')


def _ota(chip, suffix, plus, minus, bias, out, high, low, *, ratio, slope, bandwidth,
         bias_drop=None, headroom=None):
    """Finite-bandwidth differential pair with bias-controlled peak current."""
    ref = chip.ref + suffix
    inner = f'{ref.lower()}_bias'
    if bias_drop is None:
        chip.lines.append(f'V{ref}bias {bias} {low} 0')
    else:
        chip.lines += [f'V{ref}bias {bias} {inner} 0',
                       f'B{ref}bias {inner} {low} I=max(v({inner},{low})-{bias_drop:g},0)*1Meg']
    amps = f'max(i(V{ref}bias),0)'
    signal = chip.state(f'{ratio:g}*{amps}*tanh(v({plus},{minus})*{slope / ratio:g})',
                        1 / (2 * math.pi * bandwidth))
    upper, lower = headroom or (0, 0)
    chip.source(high, out, f'max({signal},0)*{_above(f"v({high},{out})-{upper:g}", .02)}')
    chip.source(out, low, f'max(-{signal},0)*{_above(f"v({out},{low})-{lower:g}", .02)}')
    return amps


def _ca3080(ref, nets):
    _, minus, plus, low, bias, out, high, _ = nets
    chip = _Lines(ref, nets, ())
    amps = _ota(chip, 'a', plus, minus, bias, out, high, low, ratio=1, slope=19.2, bandwidth=2e6,
                bias_drop=.71, headroom=(1.5, .6))
    chip.source(high, low, f'2*{amps}')
    if out != low:
        chip.lines += [f'R{ref}out {out} {ref.lower()}_mid 15Meg', f'B{ref}mid {ref.lower()}_mid 0 V=0.5*(v({high})+v({low}))', f'C{ref}out {out} {low} 5.6p']
    return chip.lines


def _ca3280(ref, nets):
    _, _, b1, low, _, b2, _, _, p2, m2, h2, o2, o1, h1, m1, p1 = nets
    chip = _Lines(ref, nets, ())
    for index, (plus, minus, bias, out, high) in enumerate(
            ((p1, m1, b1, o1, h1), (p2, m2, b2, o2, h2)), 1):
        amps = _ota(chip, str(index), plus, minus, bias, out, high, low, ratio=.82, slope=16, bandwidth=9e6,
                    bias_drop=1.2, headroom=(1.3, .7))
        chip.source(high, low, f'4*{amps}')
        if out != low:
            chip.lines.append(f'C{ref}out{index} {out} {low} 7.5p')
    return chip.lines


_OTA_NOTE = ('Bias-controlled transconductance with a current limit and nominal bandwidth. '
             'Offsets, temperature effects and detailed bias and diode characteristics are omitted.')
register('ca3080', 'NC1 IN- IN+ V- IABC OUT V+ NC2', 'V-',
         'https://www.mouser.com/catalog/specsheets/intersil_fn475.pdf', _ca3080, _OTA_NOTE, 'ota')
register('ca3280', 'DIODE1 EMIT1 IABC1 V- NC1 IABC2 EMIT2 DIODE2 IN2+ IN2- V2+ OUT2 OUT1 V1+ IN1- IN1+',
         'V-', 'https://media.digikey.com/pdf/Data%20Sheets/Intersil%20PDFs/CA3280.pdf',
         _ca3280, _OTA_NOTE + ' The separate linearizing diode ports are omitted.', 'ota')


def _compandor(ref, nets):
    c1, r1, g1, low, inv1, fb1, out1, _, _, out2, fb2, inv2, high, g2, r2, c2 = nets
    chip = _Lines(ref, nets, ())
    reference = f'{ref.lower()}_ref'
    chip.lines.append(f'B{ref}ref {reference} {low} V=1.8*{_above(f"v({high},{low})-6", .05)}')
    chip.source(high, low, f'3.2m*{_above(f"v({high},{low})-6", .05)}')
    for n, (cap, rect, cell, inv, feedback, out) in enumerate(
            ((c1, r1, g1, inv1, fb1, out1), (c2, r2, g2, inv2, fb2, out2)), 1):
        chip.lines += [f'R{ref}ri{n} {rect} {reference} 10k', f'R{ref}gi{n} {cell} {reference} 20k',
                       f'R{ref}rect{n} {cap} {low} 10k', f'R{ref}fb{n} {feedback} {inv} 20k',
                       f'R{ref}dc{n} {inv} {low} 30k']
        chip.source(reference, cap, f'abs(v({rect},{reference}))/10k')
        # The detector mirror doubles rectified current before it reaches the gain cell.
        chip.source(reference, inv, f'v({cell},{reference})/20k*2*max(v({cap},{low}),0)/1.4')
        target = f'min(max(v({reference})+100k*v({reference},{inv}),v({low})),v({high}))'
        _output(chip, out, high, low, target, 1)
    return chip.lines


for name in ('ne570', 'ne571', 'sa571'):
    register(name, 'RECTCAP1 RECTIN1 CELLIN1 GND INV1 FB1 OUT1 TRIM1 TRIM2 OUT2 FB2 INV2 VCC CELLIN2 RECTIN2 RECTCAP2',
             'GND', 'https://aionfx.com/app/files/datasheets/philips-ne570-ne571-sa571.pdf', _compandor,
             'Full-wave averaging, external envelope capacitor and a linear current gain cell. '
             'Trim, noise, recovery from overload and op-amp frequency response are omitted.', 'compandor')
