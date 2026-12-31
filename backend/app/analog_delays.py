"""Fixed operating point delay models made from matched ideal transmission lines."""

from .analog import CATALOG, register
from .devices import _Lines
from .devices import _above

CLOCK = {}
PT_SOURCE = ('https://www.princeton.com.tw/Portals/0/activeforums_Attach/PT2399.pdf'
             '?ver=PZ_kutpQgkUU_Pub3D3xbQ%3D%3D')


def _delay(ref, suffix, expression, seconds):
    """The unit-ohm line is an internal, reflection-free numerical delay."""
    send, receive = (f'{ref.lower()}_{side}{suffix}' for side in ('send', 'receive'))
    lines = [f'B{ref}send{suffix} {send} 0 V={expression}',
             f'T{ref}delay{suffix} {send} 0 {receive} 0 Z0=1 TD={seconds:.12g}',
             f'R{ref}term{suffix} {receive} 0 1']
    return lines, receive


def _bbd(name, pins, source, stages, maximum_clock, minimum_supply, corner, *, polarity=1):
    names = pins.split()
    CLOCK[name] = (10000, maximum_clock)

    def build(ref, nets, value):
        clock = 40000 if value == 1 else value
        chip = _Lines(ref, nets, names)
        supply, ground, signal = (chip.pin[pin] for pin in ('VDD', 'GND', 'IN'))
        powered = _above(f'{polarity}*v({supply},{ground})-{minimum_supply:g}', .02)
        # Fit one pole to the manufacturer's attenuation at the 40 kHz test
        # point. The normalized pole follows clock rate in this reduced model.
        ac = chip.state(f'v({signal},{ground})', 1 / (6.283185307179586 * corner * clock / 40000))
        for index in (1, 2):
            out = chip.pin[f'OUT{index}']
            seconds = (stages + index - 1) / (2 * clock)
            lines, receive = _delay(ref, index, ac, seconds)
            chip.lines.extend(lines)
            if out != ground:
                # A series impedance avoids shorting two ideal sources when the taps are summed.
                target = f'{ref.lower()}_tap{index}'
                chip.lines += [f'B{ref}tap{index} {target} {ground} V={powered}*v({receive})',
                               f'R{ref}tap{index} {target} {out} 1']
        return chip.lines

    register(name, pins, 'GND', source, build,
             'Continuous-time small-signal delay at the clock frequency set in the inspector. '
             'Connect the rated supply and use external filtering. Clock and gate-bias pins do not '
             'drive the delay. Clock feedthrough, bias transfer, modulation, distortion and noise are omitted.', 'bbd')
    CATALOG[name]['value_range'] = CLOCK[name]


_PANA = 'https://s3.amazonaws.com/snapeda/datasheet/MN3007_Panasonic.pdf'
_WIDE = 'GND CP2 OUT1 OUT2 VDD CP1 IN VGG'
_NARROW = 'GND CP1 IN VGG VDD CP2 OUT1 OUT2'
_bbd('mn3005', _WIDE, _PANA, 4096, 100000, 10, 10000, polarity=-1)
_bbd('mn3007', _NARROW, _PANA, 1024, 100000, 10, 12000, polarity=-1)
_bbd('mn3207', _NARROW, 'https://www.experimentalistsanonymous.com/diy/Datasheets/MN3207.pdf',
     1024, 200000, 4, 10000)
_bbd('v3205', _WIDE,
     'https://cdn-media.empowertribe.com/b006ce6f833d4265a439238e101ddf27/COOLAUDIO_V3205SD_DATASHEET_001.pdf',
     4096, 100000, 4, 6000)
_bbd('v3207', _NARROW, 'https://www.coolaudio.com/docs/COOLAUDIO_V3207_DATASHEET.pdf',
     1024, 200000, 4, 10000)


def _pt2399(ref, nets, value):
    high, reference, low, digital_ground, _, _, _, _, _, _, _, _, _, out, _, signal = nets
    chip = _Lines(ref, nets, ())
    delay_ms = 113 if value == 1 else value
    span = f'v({high},{low})'
    enabled = f'{_above(f"{span}-4.5", .02)}*{_above(f"5.5-{span}", .02)}'
    if reference != low:
        chip.lines.append(f'B{ref}ref {reference} {low} V=0.5*{span}')
    if digital_ground != low:
        chip.lines.append(f'R{ref}dgnd {digital_ground} {low} 1G')
    # The internal converter path is represented by its nominal delay.
    lines, receive = _delay(ref, 'audio', f'v({signal},{reference})', delay_ms / 1000)
    chip.lines.extend(lines)
    if out != low:
        chip.lines.append(f'B{ref}audio {out} {low} V=v({reference},{low})+{enabled}*v({receive})')
    return chip.lines


register('pt2399', 'VCC REF AGND DGND CLK VCO CC1 CC0 OP1OUT OP1IN OP2IN OP2OUT LPF2IN LPF2OUT LPF1OUT LPF1IN',
         'AGND', PT_SOURCE, _pt2399,
         'Nominal fixed delay in milliseconds from LPF1IN to LPF2OUT. Use external filters. '
         'Internal op-amps, clock and power-on behaviour, VCO modulation, quantization, distortion and noise are omitted.',
         'digital_delay')
CATALOG['pt2399']['value_range'] = (33.9, 344)


def _clock_driver(ref, nets, *, negative, ohms, iq):
    from .devices import _Logic, _toggle

    supply, cp1, ground, cp2, _, _, oscillator, vgg = nets
    if negative:
        supply, ground = ground, supply
    high, low = (ground, supply) if negative else (supply, ground)
    names = ('VDD', 'CP1', 'VSS', 'CP2', 'OX3', 'OX2', 'OX1', 'VGG')
    driver = _Logic(ref, (high, cp1, low, cp2, *nets[4:]), names, ((5, ohms),), ())
    clock = _toggle(driver, driver.read('OX1'), '0')
    enabled = _above(f'v({high},{low})', .1)
    driver.drive('CP1', clock, enabled)
    driver.drive('CP2', f'(1-{clock})', enabled)
    driver.source(high, low, f'{iq:g}*{enabled}')
    if vgg != ground:
        target = f'{ref.lower()}_vgg'
        driver.lines += [f'B{ref}vgg {target} {ground} V=14/15*v({supply},{ground})',
                         f'R{ref}vgg {target} {vgg} 1']
    return driver.lines


def _mn3101(ref, nets):
    return _clock_driver(ref, nets, negative=True, ohms=100, iq=.003)


def _mn3102(ref, nets):
    return _clock_driver(ref, nets, negative=False, ohms=200, iq=.0005)


_CLOCK_NOTE = ('External excitation only. Apply a rail-to-rail waveform to pin 7; CP1 and CP2 '
               'are complementary at half its frequency. Leave the external RC oscillator pins open. '
               'VGG follows the supply. Timing skew and dynamic supply current are omitted.')
register('mn3101', 'GND CP1 VDD CP2 OX3 OX2 OX1 VGG', 'GND',
         'https://media.digikey.com/pdf/Data%20Sheets/Panasonic%20Semiconductors%20ICs%20PDFs/MN3101.pdf',
         _mn3101, _CLOCK_NOTE, 'bbd_clock')
register('mn3102', 'VDD CP1 GND CP2 OX3 OX2 OX1 VGG', 'GND',
         'https://media.digikey.com/pdf/Data%20Sheets/Panasonic%20Semiconductors%20ICs%20PDFs/MN3102_Rev_Nov_2011.pdf',
         _mn3102, _CLOCK_NOTE, 'bbd_clock')
