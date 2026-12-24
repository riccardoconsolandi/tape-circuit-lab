"""Loudspeakers, microphones, meters, connectors and LEDs against hand calculations."""
import cmath
import math

import pytest

from app.analysis import measure, operating_point_details
from app.audio_parts import (CONNECTORS, LIBRARY, MICROPHONES, PHANTOM_V, SPEAKERS,
                             VU_REFERENCE_V, default_drive)
from app.core import Circuit, Part
from app.demos import demo
from app.erc import check
from app.lab import analyze
from app.models import GENERIC
from app.physical.packages import package_for
from app.spice import deck, metric_result, simulate


def part(ref, *nets, value=1, **fields):
    return Part(id=ref, value=value, **dict(zip('abcdefghi', nets)), **fields)


def codes(c):
    return {f['code'] for f in check(c)}


def speaker_z(d, f):
    """Thiele-Small impedance written with mechanical Q factors, not with the RLC of the deck."""
    x = 1j*(f/d['fs']-d['fs']/f)
    motional = d['re']/d['qes']/(1/d['qms']+x)
    return d['re']+2j*math.pi*f*d['le']+motional


def across(c, node, f, **options):
    r = simulate(c, 'ac', node, dict(scale='linear', start=f, stop=2*f, points=3, **options))
    return r['rows'][0][1]


@pytest.mark.parametrize('name', SPEAKERS)
def test_speaker_impedance_follows_the_datasheet_parameters(name):
    d = SPEAKERS[name]
    c = Circuit(parts=[part('V1', 'vin', '0'), part('R1', 'vin', 'out', value=100),
                       part('Y1', 'out', '0', model=name)])
    for f in (d['fs']/4, d['fs'], d['fs']*3, 10000):
        z = speaker_z(d, f)
        assert across(c, 'out', f) == pytest.approx(abs(z/(z+100)), rel=1e-4)
    # At DC only the coil resistance is left.
    op = simulate(c, 'op', 'out')['rows'][0][1+c.nodes().index('out')]
    assert op == pytest.approx(d['re']/(d['re']+100), rel=1e-6)


@pytest.mark.parametrize('name', SPEAKERS)
def test_speaker_data_is_plausible(name):
    d = SPEAKERS[name]
    f = [d['fs']*10**(i/50) for i in range(1, 100)]
    lowest = min(abs(speaker_z(d, x)) for x in f)
    # IEC 60268-5 asks for a minimum above 80 % of nominal; makers round further down.
    assert .6*d['nominal_ohm'] < lowest < 1.3*d['nominal_ohm']


def test_named_devices_cite_a_source_and_generic_ones_do_not():
    for group in LIBRARY.values():
        for name, entry in group.items():
            assert (entry['status'] == 'datasheet') == entry.get('source', '').startswith('https://'), name
            assert entry['status'] in ('datasheet', 'illustrative')


def test_custom_speaker_from_a_datasheet():
    text = 'speaker(re=7.2 le=0.9m fs=120 qms=4.85 qes=1.32)'
    c = Circuit(parts=[part('V1', 'vin', '0'), part('R1', 'vin', 'out', value=10), part('Y1', 'out', '0', model=text)])
    z = speaker_z(SPEAKERS['visaton-frs8'], 400)
    assert across(c, 'out', 400) == pytest.approx(abs(z/(z+10)), rel=1e-4)


@pytest.mark.parametrize('ref,model,message', [
    ('Y1', '', 'unknown loudspeaker'), ('Y1', 'speaker(re=8)', 'expected the parameters'),
    ('Y1', 'speaker(re=8 le=1m fs=50 qms=3 qes=0)', 'must be within'),
    ('Y1', 'speaker(re=8 le=1m fs=50 qms=3 qes=1)\n.include x', 'unknown loudspeaker'),
    ('G1', 'laser', 'unknown microphone'), ('G1', 'dynamic(z=200)', 'expected the parameters'),
    ('N1', 'thermometer', 'expected voltmeter'), ('K1', 'usb', 'known connector')])
def test_unknown_models_are_refused(ref, model, message):
    with pytest.raises(ValueError, match=message):
        part(ref, 'a', 'b', model=model)


@pytest.mark.parametrize('name,entry', [(k, v) for k, v in MICROPHONES.items() if v['type'] == 'dynamic'])
def test_dynamic_microphone_is_a_floating_source_with_its_impedance(name, entry):
    c = Circuit(parts=[part('G1', '0', 'hot', 'cold', model=name), part('R1', 'hot', '0', value=1500),
                       part('R2', 'cold', '0', value=1500)])
    leg = entry['sens']/2*3000/(3000+entry['z'])
    assert across(c, 'hot', 1000) == pytest.approx(leg, rel=1e-5)
    assert across(c, 'cold', 1000) == pytest.approx(leg, rel=1e-5)
    # Opposite phase: pin 2 is positive for positive pressure.
    r = {n: simulate(c, 'ac', n)['rows'][0][2] for n in ('hot', 'cold')}
    assert abs(r['hot']) < 1e-6 and abs(abs(r['cold'])-180) < 1e-6
    # Used unbalanced, with the cold leg on the shield, a transformer or coil keeps its full level.
    single = Circuit(parts=[part('G1', '0', 'hot', '0', model=name), part('R1', 'hot', '0', value=3000)])
    assert across(single, 'hot', 1000) == pytest.approx(2*leg, rel=1e-5)
    assert 'balanced_grounded' in codes(single)


def phantom(volts=48, feed=6810, second=None, load=1000):
    return Circuit(parts=[
        part('V1', 'p48', '0', value=volts), part('R1', 'p48', 'hot', value=feed),
        part('R2', 'p48', 'cold', value=second or feed), part('G1', '0', 'hot', 'cold', model='neumann-km184'),
        part('R3', 'hot', 'cold', value=load)])


def test_condenser_microphone_on_phantom_power():
    c = phantom()
    row = simulate(c, 'op', 'hot')['rows'][0]
    volts = dict(zip(c.nodes(), row[1:]))
    # Each leg carries half of the supply current: 48 V - 6.81 kohm * 1.6 mA.
    assert volts['hot'] == pytest.approx(48-6810*1.6e-3, abs=2e-3)
    assert volts['cold'] == pytest.approx(volts['hot'], abs=1e-6)
    # 15 mV/Pa between the pins into the rated 1 kohm; the feeds load it slightly more.
    rl = 1/(1/1000+1/(2*6810))
    assert 2*across(c, 'hot', 1000) == pytest.approx(15.75e-3*rl/(rl+50), rel=1e-3)
    assert 'no_phantom' not in codes(c)


def test_condenser_microphone_needs_phantom_power():
    dead = phantom(volts=5)
    assert across(dead, 'hot', 1000) < 1e-6
    assert 'no_phantom' in codes(dead)
    assert 'phantom_unequal' in codes(phantom(second=7500))
    assert 'phantom_unequal' not in codes(phantom())
    assert PHANTOM_V == (44, 52)


def test_electret_capsule_with_bias_resistor():
    c = demo('electret_mic')
    volts = dict(zip(c.nodes(), simulate(c, 'op', 'capsule')['rows'][0][1:]))
    assert volts['capsule'] == pytest.approx(5-2200*.5e-3, rel=1e-4)
    # Sensitivity is rated with the 2.2 kohm load; R2 is in parallel for the signal.
    assert across(c, 'out', 1000) == pytest.approx(6.31e-3*(1e5/(1e5+2200)), rel=1e-4)
    assert 'no_bias' in codes(Circuit(parts=[part('G1', 'out', '0', model='electret'),
                                             part('C1', 'out', '0', value=1e-6)]))


def test_dynamic_microphone_preamplifier():
    # The loop EMF / (R1 + R3 + Z) flows through R2 and R4.
    assert across(demo('dynamic_mic'), 'out', 1000) == pytest.approx(1.6e-3*300e3/3300, rel=2e-3)
    assert metric_result(demo('dynamic_mic'), 'out', dict(metric='ac_gain'), None)[1] == 'V/Pa'


def test_microphone_drives_every_signal_analysis():
    c = demo('phantom_mic')
    assert default_drive(c.parts).id == 'G1'      # not the 48 V supply that comes later in the list
    assert 'VmicG1 _pa_g1 0 DC 0 AC 1' in deck(c, 'ac', 'out')
    gain = across(c, 'out', 1000)
    fft = analyze(c, 'fft', 'out', dict(amplitude=1, frequency=1000))
    assert fft['harmonics'][0] == pytest.approx(gain, rel=.01)
    peak = max(abs(r[1]) for r in simulate(c, 'tran', 'out', dict(
        waveform='sine', frequency=1000, amplitude=2, stop=.005, maxstep=1e-5))['rows'])
    assert peak == pytest.approx(2*gain, rel=.03)
    assert simulate(c, 'noise', 'out')['rows']
    imd = analyze(c, 'imd', 'out', dict(frequency1=900, frequency2=1000, amplitude=1))
    assert imd['source'] == 'G1'
    with pytest.raises(ValueError, match='voltage source'):
        deck(c, 'impedance', 'out')
    # The supply can still be chosen on purpose.
    assert 'V1 supply 0 DC 48 AC 1' in deck(c, 'ac', 'out', dict(source='V1'))


def test_thermal_noise_of_a_dynamic_microphone():
    c = Circuit(parts=[part('G1', '0', 'hot', '0', model='shure-sm58'), part('R1', 'hot', '0', value=1e9)])
    density = simulate(c, 'noise', 'hot')['rows'][0][1]
    assert density == pytest.approx(math.sqrt(4*1.380649e-23*300.15*300), rel=1e-3)


def test_energy_balance_with_microphone_and_speaker():
    c = Circuit(parts=[part('V1', 'vin', '0', value=2), part('Y1', 'vin', 'mid', model='dayton-rs180-8', watts=.1),
                       part('R1', 'mid', '0', value=1)])
    r = measure(c, 'power', 'vin', dict(waveform='sine', amplitude=2, frequency=1000, stop=.01, maxstep=1e-5))
    assert r['metrics']['balance_W'] == pytest.approx(0, abs=1e-6)
    assert any(w.startswith('Y1 mean_W exceeds') for w in r['warnings'])
    mic = measure(phantom(), 'power', 'hot', dict(waveform='sine', amplitude=1, frequency=1000, stop=.01, maxstep=1e-5))
    assert mic['metrics']['balance_W'] == pytest.approx(0, abs=1e-6)


def test_meters_read_and_load_the_circuit():
    c = demo('led_meter')
    details = operating_point_details(c, 'out', {})['components']
    amps, volts = details['N1']['reading']['mean_A'], details['N2']['reading']['mean_V']
    assert amps == pytest.approx((5-volts)/150.1, rel=1e-4)
    assert 1.8 < volts < 2.2
    loaded = Circuit(parts=[part('V1', 'vin', '0', value=10), part('R1', 'vin', 'out', value=1e7),
                            part('N1', 'out', '0', value=1e7, model='voltmeter')])
    assert operating_point_details(loaded, 'out', {})['components']['N1']['reading']['mean_V'] == pytest.approx(5)
    short = Circuit(parts=[part('V1', 'vin', '0', value=9), part('N1', 'vin', '0', value=.1, model='ammeter')])
    assert 'source_nearly_shorted' in codes(short)


def test_plain_operating_point_carries_the_meter_readings():
    c = demo('led_meter')
    shown = simulate(c, 'op', 'out')['meter_readings']
    details = operating_point_details(c, 'out', {})['components']
    for ref, key in (('N1', 'mean_A'), ('N2', 'mean_V')):
        assert shown[ref][key] == pytest.approx(details[ref]['reading'][key], rel=1e-5)
    assert 'meter_readings' not in simulate(demo('divider'), 'op', 'out')


def test_vu_meter_reads_zero_at_plus_four_dbu():
    assert VU_REFERENCE_V == pytest.approx(1.2277, rel=1e-3)
    c = Circuit(parts=[part('V1', 'vin', '0'), part('N1', 'vin', '0', value=7500, model='vu')])
    for level, expected in ((1, 0), (.1, -20)):
        r = measure(c, 'power', 'vin', dict(waveform='sine', amplitude=VU_REFERENCE_V*math.sqrt(2)*level,
                                            frequency=1000, stop=.01, maxstep=5e-6))
        assert r['components']['N1']['reading']['vu'] == pytest.approx(expected, abs=.02)


@pytest.mark.parametrize('model,count', CONNECTORS.items())
def test_connectors_have_their_contacts_and_a_package(model, count):
    p = part('K1', *('0', 'x', 'y', 'z')[:count], model=model)
    package = package_for(p)
    assert len(package['pin_order']) == count and package['variants'] == [model]
    with pytest.raises(ValueError, match='terminals'):
        part('K1', *('0', 'x', 'y', 'z', 'w')[:count+1], model=model)


def test_xlr_wiring_findings():
    base = [part('V1', 'hot', '0'), part('R1', 'cold', '0', value=1000), part('R2', 'sh', '0', value=1)]
    def xlr(*nets):
        return codes(Circuit(parts=[*base, part('K1', *nets, model='xlr3')]))
    good = xlr('0', 'hot', 'cold')
    assert not good & {'shield_open', 'balanced_tied', 'balanced_grounded'}
    assert 'shield_open' in xlr('sh', 'hot', 'cold')
    assert 'balanced_tied' in xlr('0', 'hot', 'hot')
    assert 'balanced_grounded' in xlr('0', 'hot', '0')


@pytest.mark.parametrize('model,volts,amps,tolerance', [
    # Typical forward voltages printed in Vishay 83012 for 20 mA; blue and white from the usual InGaN 3.2 V.
    ('led-red', 2.0, .02, .05), ('led-yellow', 2.4, .02, .05), ('led-green', 2.4, .02, .05),
    ('led-blue', 3.2, .02, .05), ('led-white', 3.2, .02, .05), ('led-orange', 2.1, .02, .05),
    ('led-infrared', 1.2, .02, .05), ('silicon-signal', .7, .01, .05), ('rectifier', .95, 1, .1),
    ('schottky-power', .42, 1, .1)])
def test_diode_forward_voltage(model, volts, amps, tolerance):
    c = Circuit(parts=[part('I1', '0', 'out', value=amps), part('D1', 'out', '0', model=model)])
    assert simulate(c, 'op', 'out')['rows'][0][1] == pytest.approx(volts, rel=tolerance)


@pytest.mark.parametrize('model', [m for m in GENERIC['D'] if m.startswith('zener')])
def test_zener_voltage_at_five_milliamperes(model):
    nominal = float(model.removeprefix('zener-').removesuffix('v').replace('v', '.'))
    c = Circuit(parts=[part('I1', '0', 'out', value=5e-3), part('D1', '0', 'out', model=model)])
    assert simulate(c, 'op', 'out')['rows'][0][1] == pytest.approx(nominal, rel=.02)


def test_varicap_capacitance_falls_with_reverse_voltage():
    def corner(bias):
        c = Circuit(parts=[part('V1', 'vin', '0', value=bias), part('R1', 'vin', 'out', value=1e5),
                           part('D1', '0', 'out', model='varicap')])
        gain = across(c, 'out', 1e6)
        return math.sqrt(1/gain**2-1)/(2*math.pi*1e6*1e5)
    for bias in (1, 4, 12):
        assert corner(bias) == pytest.approx(45e-12/math.sqrt(1+bias/.75), rel=.01)


def test_led_without_resistor_is_reported():
    assert 'led_unlimited' in codes(Circuit(parts=[part('V1', 'a', '0', value=5), part('D1', 'a', '0', model='led-blue')]))
    assert 'led_unlimited' not in codes(demo('led_meter'))


def test_crossover_splits_the_band():
    c = demo('crossover')
    assert across(c, 'high', 10000) > 10*across(c, 'high', 200)
    assert across(c, 'out', 200) > 1.5*across(c, 'out', 10000)


def test_preset_records_its_source_and_custom_clears_it():
    p = part('Y1', 'a', '0', model='visaton-frs8')
    assert p.provenance.startswith('https://www.visaton.de')
    q = Part(**dict(p.model_dump(), model='speaker(re=8 le=1m fs=50 qms=3 qes=.5)'))
    assert q.provenance == ''
