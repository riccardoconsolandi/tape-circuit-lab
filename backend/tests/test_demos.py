"""Teaching networks, measured with the batch simulator and real JSON files."""
import cmath
import math
from pathlib import Path

import pytest

from app.core import Circuit
from app.demos import LESSONS, NAMES, demo
from app.hum import analyze as hum
from app.spice import simulate


@pytest.mark.parametrize('name', NAMES)
def test_portable_example(name):
    file = Path(__file__).resolve().parents[2]/'examples'/'teaching'/f'{name}.json'
    assert Circuit.model_validate_json(file.read_bytes()) == demo(name)


@pytest.mark.parametrize('name', LESSONS)
def test_teaching_network(name):
    c = demo(name)
    op = simulate(c, 'op')
    volts = dict(zip(op['nodes'], op['rows'][0][1:], strict=True))
    ac = simulate(c, 'ac')['rows']
    assert len(ac) == 1201 and ac[600][0] == pytest.approx(1000)
    opts = {'waveform': 'sine'}
    if name in ('common_base','cathode_follower'):
        opts['amplitude'] = .01
    if name == 'common_collector':
        opts.update(offset=2, amplitude=.01)
    transient = simulate(c, 'tran', options=opts)['rows']
    assert transient[-1][0] == pytest.approx(.01)
    peak = max(v for _, v in transient)
    trough = min(v for _, v in transient)
    v = volts['out']
    assert peak > trough
    if name == 'ohm':
        assert simulate(c, 'current')['rows'][-1][1] == pytest.approx(-.005)
    elif name == 'diode':
        assert .5 < v < .8 and trough < -1.99
    elif name in ('halfwave','fullwave'):
        # 2 µs sampling resolves each peak to better than 1 mV.
        a, b = [min(transient, key=lambda row: abs(row[0]-t))[1] for t in (.00925,.00975)]
        assert trough >= -1e-6
        assert a == pytest.approx(v, abs=.001)
        if name == 'halfwave':
            assert 4 < a < 4.5 and abs(b) < 1e-6
        else:
            assert 3 < a < 4 and b == pytest.approx(a, abs=.001)
    elif name in ('noninverting', 'active_lpf', 'active_hpf', 'pickup'):
        for freq, magnitude, phase in ac[::100]:
            s = 2j*math.pi*freq
            expected = 2/(1+2/100000)
            if name == 'active_lpf':
                expected /= 1+s*.0001
            if name == 'active_hpf':
                expected *= s*.0001/(1+s*.0001)
            if name == 'pickup':
                expected = 1/(1+(6000+2.5*s)*(1/250000+500e-12*s))
            assert cmath.rect(magnitude, math.radians(phase)) == pytest.approx(expected, abs=1e-8)
    elif name == 'differential':
        assert v == pytest.approx(1.5/(1+3/100000))
    elif name == 'buffer':
        assert v == pytest.approx(100000/100001)
    elif name in ('common_collector','common_base','cathode_follower'):
        assert 0 < ac[600][1] < (5 if name=='common_base' else 1)
        # 10 mV incremental input, allow 1% large-signal curvature.
        assert (peak-trough)/.02 == pytest.approx(ac[600][1],rel=.01)
        if name == 'common_collector':
            assert .55 < 2-v < .8
        elif name == 'common_base':
            assert 1.5 < v < 9
        else:
            assert v/4700 == pytest.approx(.001*((250-v)/100-v)**1.5, abs=1e-9)
    elif name == 'treble':
        assert ac[800][1] > 5*ac[400][1]
    elif name == 'tone':
        assert ac[800][1] < ac[200][1]
        c.parts[2].position = .1
        assert simulate(c,'ac')['rows'][800][1] < ac[800][1]
    elif name == 'asymmetric':
        assert .5 < peak < .8 and 1.8 < -trough/peak < 2.1
    elif name == 'overdrive':
        assert .5 < peak < .8 and abs(peak+trough)<1e-5
        c.parts[0].value = 0
        assert 9.9 < simulate(c,'ac')['rows'][600][1] < 10
    elif name == 'tube_clip':
        assert peak == pytest.approx(250,abs=.001) and 0 < trough < 100
    elif name == 'mains_preamp':
        # R1 and R2 divide the rectified 9 V, Ib lowers the base slightly.
        assert volts['base'] == pytest.approx(volts['rail']*10/57, rel=.05)
        assert volts['rail']-v == pytest.approx(4700/1000*volts['emit'], rel=.02)
    elif name == 'tube_amp':
        # Each cathode resistor carries the current of its plate resistor.
        assert volts['k1']/1500 == pytest.approx((volts['hv2']-volts['p1'])/1e5, rel=1e-3)
        assert v == pytest.approx(0, abs=1e-6)
        assert ac[600][1] > 50


@pytest.mark.parametrize('name, rms', [('mains_preamp', 9), ('tube_amp', 200)])
def test_mains_examples_hum(name, rms):
    # The examples of the lesson: ripple at twice the mains, none on a battery.
    c = demo(name)
    grounds = [f'{p.id}.{k}' for p in c.parts for k in 'abcd' if getattr(p, k) == '0']
    terminals = {g: g.lower().replace('.', '_') for g in grounds}
    options = dict(frequency=50, terminals=terminals, wires=[
        dict(a=t, b='star', length_mm=50, area_mm2=.5) for t in terminals.values()])
    mains = hum(c, 'out', dict(options, mains={'V2': dict(rms=rms)}))
    assert mains['resolved'] and mains['causes'][0]['cause'] == 'supply'
    lines = {row[0]: row[1] for row in mains['rows']}
    assert max(lines, key=lines.get) == 100
    battery = hum(c, 'out', options)
    assert battery['hum_V'] < 1e-6*mains['hum_V']


# The audio and tube examples of specification section 19. Every reference
# below is calculated here, without the simulator.

def _volts(c):
    op = simulate(c, 'op')
    return dict(zip(op['nodes'], op['rows'][0][1:], strict=True))


def _part(c, ref):
    return next(p for p in c.parts if p.id == ref)


def _triode(supply, load, cathode, perveance):
    """Current of the documented generic triode, solved by bisection."""
    low, high = 0.0, supply/(load+cathode)
    for _ in range(100):
        current = (low+high)/2
        drive = -cathode*current + (supply-load*current-cathode*current)/100
        model = .001*perveance*max(drive, 0)**1.5
        low, high = (current, high) if model > current else (low, current)
    return current


def _pot(a, b, wiper, value, position):
    return [(a, wiper, 1/max(1e-6, value*position)), (wiper, b, 1/max(1e-6, value*(1-position)))]


def _baxandall(frequency, bass, treble, gain=1e5):
    """Nodal equations of the tone control around a finite-gain op amp."""
    s = 2j*math.pi*frequency
    names = ['bl', 'br', 'bw', 'tl', 'tr', 'tw', 'sum', 'out']
    branches = [('vin', 'bl', 1/10000), ('br', 'out', 1/10000), ('bw', 'sum', 1/10000),
                ('tw', 'sum', 1/3300), ('bl', 'bw', s*47e-9), ('bw', 'br', s*47e-9),
                ('vin', 'tl', s*3.3e-9), ('tr', 'out', s*3.3e-9),
                *_pot('bl', 'br', 'bw', 100000, bass), *_pot('tl', 'tr', 'tw', 100000, treble)]
    index = {n: i for i, n in enumerate(names)}
    rows = [[0j]*(len(names)+1) for _ in names]
    for a, b, admittance in branches:
        for node, other in ((a, b), (b, a)):
            if node == 'vin' or node == 'out':
                continue  # fixed by the source and by the op amp
            rows[index[node]][index[node]] += admittance
            if other == 'vin':
                rows[index[node]][-1] += admittance
            else:
                rows[index[node]][index[other]] -= admittance
    rows[index['out']][index['out']] = 1
    rows[index['out']][index['sum']] = gain
    for column in range(len(names)):
        pivot = max(range(column, len(names)), key=lambda r: abs(rows[r][column]))
        rows[column], rows[pivot] = rows[pivot], rows[column]
        for r in range(len(names)):
            if r != column:
                factor = rows[r][column]/rows[column][column]
                rows[r] = [x-factor*y for x, y in zip(rows[r], rows[column])]
    return rows[index['out']][-1]/rows[index['out']][index['out']]


@pytest.mark.parametrize('bass, treble', [(.5, .5), (0, .5), (1, .5), (.5, 0), (.5, 1)])
def test_baxandall_matches_its_nodal_equations(bass, treble):
    c = demo('baxandall')
    _part(c, 'P1').position, _part(c, 'P2').position = bass, treble
    rows = simulate(c, 'ac')['rows']
    for frequency, magnitude, phase in rows[::100]:
        expected = _baxandall(frequency, bass, treble)
        assert cmath.rect(magnitude, math.radians(phase)) == pytest.approx(expected, rel=1e-5)
    low, high = rows[0][1], rows[860][1]  # 1 Hz and about 20 kHz
    if (bass, treble) == (.5, .5):
        assert all(row[1] == pytest.approx(1, abs=1e-4) for row in rows)
    elif treble == .5:
        assert low > 5 if bass == 0 else low < .2
    else:
        assert high > 4 if treble == 0 else high < .25


def test_germanium_fuzz_bias_follows_the_junction_equation():
    v = _volts(demo('germanium_fuzz'))
    # Q1 takes what R1 delivers except the small base current of Q2.
    first = (v['link']-v['rail'])/33000
    assert -v['base'] == pytest.approx(.025865*math.log(first/1e-8), rel=.03)
    assert -1.2 < v['link'] < -.5 and -6 < v['collect'] < -3
    # Q2 has beta 80: its emitter carries 81/80 of the collector current.
    collector = (v['collect']-v['rail'])/(470+8200)
    emitter = -v['emit']/1000
    assert emitter == pytest.approx(collector*81/80, rel=.02)
    assert v['out'] == pytest.approx(0, abs=1e-6)


def test_big_muff_stages_clip_at_one_diode_drop():
    c = demo('big_muff')
    v = _volts(c)
    for n in '123':
        # Kirchhoff on the whole stage: what enters through the collector
        # resistor leaves by the emitter and by the 100 k base resistor.
        supplied = (9-v['c'+n])/10000
        if n == '3':  # the tone network draws direct current through R17
            supplied -= v['hp']/22000
        assert v['e'+n]/100 + v['b'+n]/100000 == pytest.approx(supplied, rel=1e-4)
        assert 3 < v['c'+n] < 7
    options = {'waveform': 'sine', 'amplitude': .05, 'frequency': 1000}
    for feedback, base in (('f2', 'b2'), ('f3', 'b3')):
        anode = simulate(c, 'tran', probe=feedback, options=options)['rows']
        cathode = simulate(c, 'tran', probe=base, options=options)['rows']
        other = dict(cathode)
        across = [value-other[t] for t, value in anode if t in other and t > .005]
        assert len(across) > 100 and .35 < max(map(abs, across)) < .8


def test_rat_gain_and_clipping():
    c = demo('rat')
    for frequency, magnitude, phase in simulate(c, 'ac', probe='amp')['rows'][::100]:
        s = 2j*math.pi*frequency
        high_pass = s*22e-9*1e6/(1+s*22e-9*1e6)
        feedback = 1/(1/50000 + s*100e-12)
        ground = 560 + 1/(s*4.7e-6)
        noise_gain = 1 + feedback/ground
        expected = high_pass*noise_gain/(1+noise_gain/1e5)
        assert cmath.rect(magnitude, math.radians(phase)) == pytest.approx(expected, rel=1e-4)
    clip = simulate(c, 'tran', probe='clip', options={'waveform': 'sine', 'amplitude': .1})['rows']
    peak = max(abs(value) for t, value in clip if t > .005)
    assert .4 < peak < .8


def test_triode_load_line_matches_the_bias_equation():
    c = demo('triode_load_line')
    current = _triode(250, 100000, 1500, 1)
    v = _volts(c)
    assert v['out'] == pytest.approx(250-100000*current, rel=1e-6)
    assert v['bias'] == pytest.approx(1500*current, rel=1e-6)
    curves = simulate(c, 'curves', options={'part': 'T1'})
    voltage, amps = curves['operating_point']
    assert amps == pytest.approx(current, rel=1e-4)
    assert voltage == pytest.approx(250-101500*current, rel=1e-4)
    assert curves.get('load_line') and not curves.get('load_line_unavailable')


def test_single_ended_stage_bias_and_gain():
    c = demo('single_ended')
    current = _triode(250, 300, 39, 20)
    assert current == pytest.approx(.02886, rel=.001)
    v = _volts(c)
    assert v['plate'] == pytest.approx(250-300*current, rel=1e-6)
    assert v['cathode'] == pytest.approx(39*current, rel=1e-6)
    # Small signal at 1 kHz: mu = 100, rp = mu/gm, load reflected by the ratio.
    s = 2j*math.pi*1000
    drive = -39*current + (250-339*current)/100
    plate_resistance = 100/(1.5*.02*math.sqrt(drive))
    reflected = (8+.5)/.04**2
    load = 1/(1/reflected + 1/(s*10))
    gain = abs(100*load/(plate_resistance+300+load))*.04*.99*8/8.5
    assert simulate(c, 'ac')['rows'][600][1] == pytest.approx(gain, rel=.02)
