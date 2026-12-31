"""Section 13 checks against manufacturer transfer laws and test conditions."""

import re
from pathlib import Path

import pytest

from app import analog
from test_devices import op, part
from test_integrated import chip


def analog_part(name, nets):
    return chip(name, *(nets.get(n, f'pin{i}') for i, n in enumerate(analog.CATALOG[name]['terminals'])))


def test_schematic_symbols_and_board_packages_match_model_pin_order():
    from app.physical.packages import CATALOG

    frontend = Path(__file__).resolve().parents[2] / 'frontend/lib/part_types.dart'
    dart_pins = dict(re.findall(r"^  '([^']+)': \[([^\]]*)\]", frontend.read_text(), re.M))
    for model, spec in analog.CATALOG.items():
        pins = list(spec['terminals'])
        assert re.findall(r"'([^']+)'", dart_pins[model].replace('−', '-')) == pins
        physical_pins = CATALOG[f'chip-{model}']['pins']
        assert [(pin['number'], pin['label'].replace('−', '-')) for pin in physical_pins] == list(enumerate(pins, 1))


def test_library_links_section_models_by_pin_order_and_explains_consultation():
    from app import library

    timer = chip('ne555', *'abcdefgh')
    p = library.get('section13-lmc555', None)
    fields, report = library.link(timer, p)
    assert fields['model'] == 'lmc555'
    assert report['assumed'] == [analog.CATALOG['lmc555']['note']]
    with pytest.raises(ValueError, match='place that integrated circuit'):
        library.link(timer, library.get('section13-xr2206', None))
    with pytest.raises(ValueError, match='verified package pinout'):
        library.link(timer, library.get('section13-mn3205', None))


@pytest.mark.parametrize('name, low_voltage, channels', [
    ('lm393', .13, 2), ('lm2903', .15, 2), ('lm339', .15, 4), ('lm2901', .15, 4),
    ('lmv331', .15, 1), ('lmv393', .15, 2),
    ('tlv1701', .9, 1), ('tlv1702', .9, 2), ('tlv1704', .9, 4),
])
def test_open_collectors(name, low_voltage, channels):
    supply = 36 if name.startswith('tlv') else 5
    for positive in (False, True):
        nets = {'VCC': 'vcc', 'GND': '0'}
        loads = []
        for i in range(1, channels + 1):
            nets.update({f'IN{i}+': 'p' if positive else 'm', f'IN{i}-': 'm' if positive else 'p',
                         f'OUT{i}': f'out{i}'})
            loads.append(part(f'R{i}', (supply - low_voltage) / .004, 'vcc', f'out{i}'))
        found = op([part('V2', 2, 'p', '0'), part('V3', 1, 'm', '0'), analog_part(name, nets), *loads], supply)
        for i in range(1, channels + 1):
            assert found[f'out{i}'] == pytest.approx(supply if positive else low_voltage, abs=.005)


@pytest.mark.parametrize('name, drop_low, drop_high, amps', [
    ('tlv3501', .03, .03, .001), ('mcp6561', .6, .7, .008), ('mcp6562', .6, .7, .008),
])
def test_push_pull_drives_both_directions(name, drop_low, drop_high, amps):
    for positive in (False, True):
        supply = 5.5
        terminals = {'VCC': 'vcc', 'GND': '0', 'IN1+': 'p' if positive else 'm',
                     'IN1-': 'm' if positive else 'p', 'OUT1': 'out'}
        if name == 'tlv3501':
            terminals['SHDN'] = '0'
        target = supply - drop_high if positive else drop_low
        pull = target if positive else supply - target
        found = op([part('V2', 2, 'p', '0'), part('V3', 1, 'm', '0'), analog_part(name, terminals),
                    part('R1', pull / amps, 'out', '0' if positive else 'vcc')], supply)
        assert found['out'] == pytest.approx(target, abs=.005)


@pytest.mark.parametrize('name', ['ad633', 'mpy634'])
def test_multiplier_quadrants_and_summing(name):
    for x, y in ((2, 4), (-2, 4), (2, -4), (-2, -4)):
        terminals = {'V+': 'vcc', 'V-': 'vn', 'X1': 'x', 'X2': '0',
                     'Y1': 'y', 'Y2': '0', 'OUT': 'out'}
        terminals |= {'Z': 'sum'} if name == 'ad633' else {'Z1': 'out', 'Z2': 'sum'}
        found = op([part('V2', -15, 'vn', '0'), part('V3', x, 'x', '0'), part('V4', y, 'y', '0'),
                    part('V5', .6, 'sum', '0'), analog_part(name, terminals),
                    part('R1', 2000, 'out', '0')], 15)
        assert found['out'] == pytest.approx(x * y / 10 + .6, abs=.002)


@pytest.mark.parametrize('name', ['ssm2164', 'v2164'])
def test_quad_vca_control_slope(name):
    # 660 mV is 20 dB attenuation; equal 30 kΩ I/V resistances then give 0.1 V/V.
    terminals = {'V+': 'vcc', 'V-': 'vn', 'GND': '0'}
    loads = []
    for i in range(1, 5):
        terminals |= {f'IN{i}': f'in{i}', f'VC{i}': 'ctl', f'OUT{i}': f'out{i}'}
        loads.extend((part(f'R{i}', 30000, 'sig', f'in{i}'), part(f'R{i+4}', 100, f'out{i}', '0')))
    found = op([part('V2', -15, 'vn', '0'), part('V3', .66, 'ctl', '0'), part('V4', .75, 'sig', '0'),
                analog_part(name, terminals), *loads], 15)
    for i in range(1, 5):
        assert found[f'out{i}'] == pytest.approx(.75 / 30000 * .1 * 100, rel=.005)
    disabled = terminals | {'IN4': '0'}
    found = op([part('V2', -15, 'vn', '0'), part('V3', .66, 'ctl', '0'), part('V4', .75, 'sig', '0'),
                analog_part(name, disabled), *loads], 15)
    assert found['out4'] == pytest.approx(0, abs=1e-8)


@pytest.mark.parametrize('name, peak, gm', [('ca3080', 500e-6, .0096), ('ca3280', 410e-6, .008)])
def test_ota_bias_sets_small_signal_and_peak_current(name, peak, gm):
    suffix = '' if name == 'ca3080' else '1'
    terminals = {'V-': 'vn', ('V+' if name == 'ca3080' else 'V1+'): 'vcc',
                 f'IN{suffix}+': 'sig', f'IN{suffix}-': '0', f'IABC{suffix}': 'bias',
                 f'OUT{suffix}': 'out'}
    for signal, expected in ((.001, gm * .001), (.5, peak)):
        found = op([part('V2', -15, 'vn', '0'), part('V3', signal, 'sig', '0'),
                    part('I1', 500e-6, '0', 'bias'), analog_part(name, terminals),
                    part('R1', 1000, 'out', '0')], 15)
        assert found['out'] == pytest.approx(expected * 1000, rel=.015)


@pytest.mark.parametrize('name', ['ne570', 'ne571', 'sa571'])
def test_compandor_detector_and_current_gain(name):
    # 0.7 V above the 1.8 V reference gives 70 µA at the rectifier, or unity cell gain.
    terminals = {'VCC': 'vcc', 'GND': '0', 'RECTIN1': 'rect', 'CELLIN1': 'sig',
                 'RECTCAP1': 'env', 'INV1': 'inv', 'FB1': 'out', 'OUT1': 'out'}
    found = op([part('V2', 2.5, 'rect', '0'), part('V3', 2.0, 'sig', '0'),
                analog_part(name, terminals), part('R1', 10000, 'out', '0')], 12)
    assert found['env'] == pytest.approx(.7, abs=.002)
    assert found['out'] == pytest.approx(3 - .2, abs=.005)


@pytest.mark.parametrize('name, vdd, delay, model_value', [
    ('mn3005', -15, .0512, 40000), ('mn3007', -15, .0128, 40000),
    ('mn3207', 5, .0128, 40000), ('v3205', 5, .0512, 40000), ('v3207', 5, .0128, 40000),
    ('pt2399', 5, .068, 68),
])
def test_delay_time(name, vdd, delay, model_value):
    from app.core import Circuit, Part
    from app.spice import simulate

    digital = name == 'pt2399'
    terminals = ({'VCC': 'vcc', 'AGND': '0', 'DGND': '0', 'LPF1IN': 'in', 'LPF2OUT': 'out'} if digital
                 else {'VDD': 'vcc', 'GND': '0', 'IN': 'in', 'OUT1': 'out'})
    delay_chip = analog_part(name, terminals)
    delay_chip = Part.model_validate(delay_chip.model_dump() | {'value': model_value})
    circuit = Circuit(parts=[part('V1', vdd, 'vcc', '0'), part('V2', 0, 'in', '0'), delay_chip,
                             part('R1', 100000, 'out', '0')])
    rows = simulate(circuit, 'tran', 'out', {'source': 'V2', 'waveform': 'step', 'amplitude': .1,
                                           'stop': delay + .004, 'maxstep': 5e-6})['rows']
    assert rows[-1][1] == pytest.approx(.1, abs=.002)
    edge = next(time for time, voltage, *_ in rows if voltage > .05)
    assert edge == pytest.approx(delay, abs=1e-4)


@pytest.mark.parametrize('name, vdd, corner', [
    ('mn3005', -15, 10000), ('mn3007', -15, 12000), ('mn3207', 5, 10000),
    ('v3205', 5, 6000), ('v3207', 5, 10000),
])
def test_bbd_attenuation_at_40khz_clock(name, vdd, corner):
    from app.core import Circuit
    from app.spice import simulate

    c = Circuit(parts=[part('V1', vdd, 'vcc', '0'), part('V2', 0, 'in', '0'),
                       part('R1', 100000, 'out', '0'),
                       analog_part(name, {'VDD': 'vcc', 'GND': '0', 'IN': 'in', 'OUT1': 'out'})])
    opts = {'source': 'V2', 'start': 1000, 'stop': 20000, 'points_per_decade': 100}
    rows = simulate(c, 'ac', 'out', opts)['rows']
    at_corner = min(rows, key=lambda row: abs(row[0] - corner))
    assert rows[0][1] == pytest.approx(1, abs=.015)
    assert at_corner[1] == pytest.approx(2 ** -.5, abs=.01)


@pytest.mark.parametrize('name', ['lm555', 'lmc555', 'icm7555', 'ne556'])
def test_new_timer_astable(name):
    import math
    from app.core import Circuit
    from app.spice import simulate

    suffix = '1' if name == 'ne556' else ''
    supply = 5
    terminals = {'GND': '0', 'VCC': 'vcc', f'TRIG{suffix}': 't', f'THRES{suffix}': 't',
                 f'OUT{suffix}': 'out', f'DISCH{suffix}': 'dis', f'RESET{suffix}': 'vcc'}
    if suffix:
        terminals['RESET2'] = '0'
    ra, rb, c = 10000, 100000, 10e-9
    period = math.log(2) * (ra + 2 * rb) * c
    circuit = Circuit(parts=[part('V1', supply, 'vcc', '0'), part('R1', ra, 'vcc', 'dis'),
                             part('R2', rb, 'dis', 't'), part('C1', c, 't', '0'),
                             part('R3', 100000, 'out', '0'), analog_part(name, terminals)])
    rows = simulate(circuit, 'tran', 'out', {'source': 'V1', 'waveform': 'step', 'amplitude': supply,
                                           'stop': 5 * period, 'maxstep': 1e-6})['rows']
    edges = [b[0] for a, b in zip(rows, rows[1:]) if a[1] < 2.5 <= b[1]]
    assert edges[-1] - edges[-2] == pytest.approx(period, rel=.05)


def test_lm13600_transconductance():
    found = op([part('V2', -15, 'vn', '0'), part('V3', .001, 'sig', '0'),
                part('I1', 500e-6, '0', 'bias'), part('R1', 1000, 'out', '0'),
                analog_part('lm13600', {'V+': 'vcc', 'V-': 'vn', 'IABC1': 'bias',
                                        'IN1+': 'sig', 'IN1-': '0', 'OUT1': 'out'})], 15)
    assert found['out'] == pytest.approx(.0096, rel=.025)


def test_that2181_gain():
    found = op([part('V2', -15, 'vn', '0'), part('V3', -.122, 'ctl', '0'),
                part('V4', 1, 'sig', '0'), part('R1', 20000, 'sig', 'in'),
                part('R2', 100, 'out', '0'), part('R3', 5100, 'bias', 'vn'),
                analog_part('that2181', {'V+': 'vcc', 'V-': 'bias', 'GND': '0', 'IN': 'in',
                                        'EC+': 'ctl', 'EC-': '0', 'OUT': 'out'})], 15)
    assert found['out'] == pytest.approx(-.0005, rel=.005)


@pytest.mark.parametrize('name, vcc, gain', [('lm386', 6, 20), ('lm380', 18, 50)])
def test_fixed_power_amplifier_gain(name, vcc, gain):
    found = op([part('V2', .01, 'sig', '0'),
                analog_part(name, {'VCC': 'vcc', 'GND': '0', 'IN+': 'sig', 'IN-': '0', 'OUT': 'out'}),
                part('R1', 100000, 'out', '0')], vcc)
    assert found['out'] == pytest.approx(vcc / 2 + gain * .01, abs=.015)


@pytest.mark.parametrize('name', ['lm1875', 'tda2030', 'tda2040', 'tda2050', 'lm3886', 'lm3875'])
def test_external_feedback_power_amplifier(name):
    terminals = {'V+': 'vcc', 'V-': 'vn', 'IN+': 'sig', 'IN-': 'inv', 'OUT': 'out'}
    extra = []
    if name == 'lm3886':
        terminals.pop('V+')
        terminals |= {'V1+': 'vcc', 'V2+': 'vcc', 'GND': '0', 'MUTE': 'mute'}
        extra.append(part('R4', 10000, 'mute', 'vn'))
    found = op([part('V2', -18, 'vn', '0'), part('V3', .1, 'sig', '0'),
                analog_part(name, terminals), part('R1', 8, 'out', '0'),
                part('R2', 30000, 'out', 'inv'), part('R3', 1000, 'inv', '0'), *extra], 18)
    assert found['out'] == pytest.approx(3.1, abs=.03)


def test_tda7052_differential_gain():
    found = op([part('V2', .01, 'sig', '0'), part('R1', 8, 'p', 'm'),
                analog_part('tda7052', {'VCC': 'vcc', 'GND': '0', 'PGND': '0', 'IN': 'sig',
                                       'OUT+': 'p', 'OUT-': 'm'})], 6)
    assert found['p'] - found['m'] == pytest.approx(.01 * 10 ** (39 / 20), rel=.015)


def test_tda2822_stereo_gain():
    found = op([part('V2', .01, 'sig', '0'), part('R1', 100000, 'out', '0'),
                analog_part('tda2822', {'VCC': 'vcc', 'GND': '0', 'IN1+': 'sig', 'IN1-': '0',
                                       'IN2+': '0', 'IN2-': '0', 'OUT1': 'out', 'OUT2': 'right'})], 6)
    assert found['out'] - found['right'] == pytest.approx(.01 * 10 ** (39 / 20), rel=.015)
    assert found['right'] == pytest.approx(2.7, abs=.005)


def test_pam8403_differential_gain_and_shutdown():
    terminals = {'VCC': 'vcc', 'GND': '0', 'PGND1': '0', 'PGND2': '0', 'PVDD1': 'vcc', 'PVDD2': 'vcc',
                 'INL': 'sig', 'INR': 'ref', 'REF': 'ref', 'L+': 'p', 'L-': 'm', 'MUTE': 'vcc'}
    for active in (True, False):
        found = op([part('V2', 2.6, 'sig', '0'), part('R1', 8, 'p', 'm'),
                    analog_part('pam8403', terminals | {'SHDN': 'vcc' if active else '0'})])
        expected = .1 * 10 ** (24 / 20) * 8 / (8 + .18 + .14)
        assert found['p'] - found['m'] == pytest.approx(expected if active else 0, abs=.005)


def test_tda2003_closed_loop_gain():
    for input_ in (6.92, 7):
        found = op([part('V2', input_, 'sig', '0'), part('V3', 6.9, 'ref', '0'),
                    part('R1', 99000, 'out', 'inv'), part('R2', 1000, 'inv', 'ref'), part('R3', 4, 'out', 'ref'),
                    analog_part('tda2003', {'VCC': 'vcc', 'GND': '0', 'IN+': 'sig', 'IN-': 'inv', 'OUT': 'out'})], 14.4)
        # 6 W into 4 Ω corresponds to about 6.9 V peak.
        expected = 1.98 if input_ == 6.92 else (2 * 6 * 4) ** .5
        assert found['out'] - 6.9 == pytest.approx(expected, abs=.08)


@pytest.mark.parametrize('name, corner, watts', [('lm383', 30000, 5.5), ('tda2002', 15000, 5.2)])
def test_single_supply_audio_gain_bandwidth_and_swing(name, corner, watts):
    from app.core import Circuit
    from app.spice import simulate

    feedback = [
        part('V3', 7.2, 'ref', '0'), part('R1', 99000, 'out', 'inv'),
        part('R2', 1000, 'inv', 'ref'), part('R3', 4, 'out', 'ref'),
        analog_part(name, {'VCC': 'vcc', 'GND': '0', 'IN+': 'sig', 'IN-': 'inv', 'OUT': 'out'}),
    ]
    assert op([part('V2', 7.4, 'sig', '0'), *feedback], 14.4)['out'] - 7.2 == pytest.approx(
        (2 * watts * 4) ** .5, abs=.08)
    circuit = Circuit(parts=[part('V1', 14.4, 'vcc', '0'), part('V2', 7.2, 'sig', '0'), *feedback])
    opts = {'source': 'V2', 'start': 1000, 'stop': 100000, 'points_per_decade': 100}
    rows = simulate(circuit, 'ac', 'out', opts)['rows']
    at_corner = min(rows, key=lambda row: abs(row[0] - corner))
    assert rows[0][1] == pytest.approx(100, rel=.04)
    assert at_corner[1] / rows[0][1] == pytest.approx(2 ** -.5, abs=.04)


@pytest.mark.parametrize('name, vdd', [('mn3101', -15), ('mn3102', 5)])
def test_bbd_clock_driver_divides_and_biases(name, vdd):
    from app.core import Circuit
    from app.spice import simulate

    c = Circuit(parts=[part('V1', vdd, 'vcc', '0'), part('V2', min(vdd, 0), 'clk', '0'),
                       part('R1', 100000, 'out1', '0'), part('R2', 100000, 'out2', '0'),
                       analog_part(name, {'VDD': 'vcc', 'GND': '0', 'OX1': 'clk',
                                          'CP1': 'out1', 'CP2': 'out2', 'VGG': 'bias'})])
    opts = {'source': 'V2', 'waveform': 'square', 'amplitude': abs(vdd), 'offset': min(vdd, 0),
            'frequency': 80000, 'stop': .00012, 'maxstep': 5e-8}
    a, b = [simulate(c, 'tran', port, opts)['rows'] for port in ('out1', 'out2')]
    level = vdd / 2
    edges = [r[0] for q, r in zip(a, a[1:]) if q[1] < level <= r[1]]
    assert edges[-1] - edges[-2] == pytest.approx(1/40000, abs=2e-7)
    for t in (19e-6, 32e-6, 44e-6, 57e-6):
        assert sum(min(series, key=lambda row: abs(row[0] - t))[1] for series in (a, b)) == pytest.approx(vdd, abs=.05)
    assert simulate(c, 'tran', 'bias', opts)['rows'][-1][1] == pytest.approx(vdd * 14/15, abs=.001)


def test_icl8038_external_rc_and_output_swing():
    from app.core import Circuit
    from app.spice import simulate

    c = Circuit(parts=[part('V1', 20, 'vcc', '0'), part('R1', 10000, 'vcc', 'ra'),
                       part('R2', 10000, 'vcc', 'rb'), part('C1', 3.3e-9, 't', '0'),
                       part('R3', 4700, 'vcc', 'sq'), part('R4', 100000, 'tri', '0'),
                       analog_part('icl8038', {'V+': 'vcc', 'V-': '0', 'RA': 'ra', 'RB': 'rb',
                                                'CAP': 't', 'SQUARE': 'sq', 'TRI': 'tri',
                                                'FMSWEEP': 'fm', 'FMBIAS': 'fm'})])
    opts = {'source': 'V1', 'waveform': 'step', 'amplitude': 20, 'stop': .0006, 'maxstep': 4e-7}
    rows = simulate(c, 'tran', 'sq', opts)['rows']
    edges = [r[0] for q, r in zip(rows, rows[1:]) if q[1] < 10 <= r[1]]
    assert edges[-1] - edges[-2] == pytest.approx(10000 * 3.3e-9 / .33, rel=.04)
    tri = [r[1] for r in simulate(c, 'tran', 'tri', opts)['rows'] if r[0] > .0002]
    assert max(tri) - min(tri) == pytest.approx(20 / 3, rel=.04)


@pytest.mark.parametrize('name', ['tda7293', 'tda7294'])
def test_tda729x_mute_and_external_gain(name):
    for on in (False, True):
        found = op([part('V2', -25, 'vn', '0'), part('V3', .1, 'sig', '0'), part('V4', 5, 'ctl', '0'),
                    part('R1', 8, 'out', '0'), part('R2', 30000, 'out', 'inv'), part('R3', 1000, 'inv', '0'),
                    analog_part(name, {'SV+': 'vcc', 'SV-': 'vn', 'PV+': 'vcc', 'PV-': 'vn', 'STGND': '0',
                                       ('SVR' if name == 'tda7294' else 'SGND'): '0', 'IN+': 'sig', 'IN-': 'inv', 'OUT': 'out',
                                       'STBY': 'ctl', 'MUTE': 'ctl' if on else '0'})], 25)
        assert found['out'] == pytest.approx(3.1 if on else 0, abs=.02)


@pytest.mark.parametrize('voltage, amps, expected', [(4.5, .008, .23), (30, .05, .75)])
def test_lm311_loaded_output(voltage, amps, expected):
    found = op([part('V2', 1, 'p', '0'), part('V3', 2, 'm', '0'),
                part('R1', (voltage - expected) / amps, 'vcc', 'out'),
                chip('lm311', '0', 'p', 'm', '0', 'b', 's', 'out', 'vcc')], voltage)
    assert found['out'] == pytest.approx(expected, abs=.005)


@pytest.mark.parametrize('which, freq', [(1, 2000), (0, 1000)])
def test_xr2206_rc_frequency_and_fsk(which, freq):
    from app.core import Circuit
    from app.spice import simulate

    c = Circuit(parts=[part('V1', 12, 'vcc', '0'), part('V2', 6, 'mid', '0'),
                       part('R1', 50000, 'r1', '0'), part('R2', 100000, 'r2', '0'),
                       part('C1', 10e-9, 't1', 't2'), part('R3', 25000, 'level', 'mid'),
                       part('R4', 10000, 'vcc', 'sync'), part('R5', 100000, 'out', '0'),
                       analog_part('xr2206', {'VCC': 'vcc', 'GND': '0', 'TR1': 'r1', 'TR2': 'r2',
                                             'TC1': 't1', 'TC2': 't2', 'FSK': 'vcc' if which else '0',
                                             'WAVE1': 'wave', 'WAVE2': 'wave', 'LEVEL': 'level',
                                             'OUT': 'out', 'SYNC': 'sync'})])
    opts = {'source': 'V1', 'waveform': 'step', 'amplitude': 12, 'stop': .005, 'maxstep': 1e-6}
    rows = simulate(c, 'tran', 'sync', opts)['rows']
    edges = [r[0] for q, r in zip(rows, rows[1:]) if q[1] < 6 <= r[1]]
    assert edges[-1] - edges[-2] == pytest.approx(1 / freq, rel=.04)
    sine = [r[1] for r in simulate(c, 'tran', 'out', opts)['rows'] if r[0] > .002]
    assert (max(sine) - min(sine)) / 2 == pytest.approx(25 * .06, rel=.04)


@pytest.mark.parametrize('voltage, frequency', [(1.25, 5000), (2.5, 10000), (3.75, 15000)])
def test_cd4046_vco_from_ti_fm_application(voltage, frequency):
    from app.core import Circuit
    from app.spice import simulate

    c = Circuit(parts=[part('V1', 5, 'vcc', '0'), part('V2', voltage, 'tune', '0'),
                       part('R1', 100000, 'r', '0'), part('C1', 500e-12, 'a', 'b'),
                       analog_part('cd4046', {'VDD': 'vcc', 'VSS': '0', 'INH': '0', 'VCOIN': 'tune',
                                              'R1': 'r', 'C1A': 'a', 'C1B': 'b', 'VCOOUT': 'out',
                                              'SIG': '0', 'COMP': '0'})])
    opts = {'source': 'V1', 'waveform': 'step', 'amplitude': 5, 'stop': .0008, 'maxstep': 4e-7}
    rows = simulate(c, 'tran', 'out', opts)['rows']
    edges = [r[0] for q, r in zip(rows, rows[1:]) if q[1] < 2.5 <= r[1]]
    assert edges[-1] - edges[-2] == pytest.approx(1 / frequency, rel=.06)


@pytest.mark.parametrize('first, level', [('SIG', 5), ('COMP', 0)])
def test_cd4046_phase_detectors(first, level):
    from app.core import Circuit
    from app.spice import simulate

    second = 'COMP' if first == 'SIG' else 'SIG'
    c = Circuit(parts=[part('V1', 5, 'vcc', '0'), part('V2', 0, 'clock', '0'),
                       part('V3', 2.5, 'mid', '0'), part('R1', 100000, 'pc2', 'mid'),
                       analog_part('cd4046', {'VDD': 'vcc', 'VSS': '0', 'INH': 'vcc', 'VCOIN': '0',
                                              first: 'clock', second: '0',
                                              'PC1': 'pc1', 'PC2': 'pc2', 'PULSE': 'pulse'})])
    opts = {'source': 'V2', 'waveform': 'square', 'amplitude': 5, 'frequency': 10000,
            'stop': .000135, 'maxstep': 4e-7}
    def at(port, time):
        rows = simulate(c, 'tran', port, opts)['rows']
        return min(rows, key=lambda row: abs(row[0] - time))[1]

    assert at('pc2', 25e-6) == pytest.approx(level, abs=.05)
    assert at('pc2', 75e-6) == pytest.approx(level, abs=.05)
    assert at('pc1', 25e-6) == pytest.approx(5, abs=.05)
    assert at('pc1', 75e-6) == pytest.approx(0, abs=.05)
    assert at('pulse', 25e-6) == pytest.approx(0, abs=.05)
