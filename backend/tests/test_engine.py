"""Physical invariants, not experimental model validation."""
import math
from threading import Event

import pytest

from app.core import Part
from app.demos import demo
from app.spice import simulate


def op(c):
    result = simulate(c, 'op')
    return dict(zip(result['nodes'],result['rows'][0][1:],strict=True))


@pytest.mark.parametrize('name','rc bjt pnp fuzz clip tube jfet mosfet opamp divider highpass pot rl rlc'.split())
def test_example(name):
    circuit = demo(name)
    assert 'out' in op(circuit)
    assert simulate(circuit,'ac')['rows'][600][0] == pytest.approx(1000)
    assert simulate(circuit,'tran')['rows'][-1][0] == pytest.approx(.01)


def test_bjt_bias():
    c = demo('bjt')
    outputs = []
    for model in ('2n3904','2n2222'):
        q = next(p for p in c.parts if p.id == 'Q1')
        q.model = model
        v = op(c)
        assert v['emit'] < v['base'] < v['out'] < 9
        assert .5 < v['base']-v['emit'] < .8
        ib = (9-v['base'])/47000 - v['base']/10000
        ic = (9-v['out'])/4700
        # Absolute 1 nA covers convergence residual on mA-scale currents.
        assert ib+ic == pytest.approx(v['emit']/1000,abs=1e-9)
        outputs.append(v['out'])
    assert abs(outputs[0]-outputs[1]) > .05
    print('Reduced DC models, collector V:',outputs)


def test_fuzz_and_clipper():
    c = demo('fuzz')
    ac = simulate(c,'ac')['rows'][600][1]
    peak = max(abs(v-op_bias) for op_bias in [op(c)['out']] for _,v in simulate(c,'tran')['rows'])
    assert 2 < peak < 9 < ac
    c = demo('clip')
    rows = simulate(c,'dc')['rows']
    assert .5 < rows[-1][1] < .8
    # Symmetry limited by forward/reverse DC solver history at 1 µV scale.
    assert rows[-1][1] == pytest.approx(-rows[0][1],abs=1e-6)
    thermal = simulate(c,'temperature')['rows']
    assert thermal[0][1] > thermal[-1][1]
    print('Fuzz peak V, clip V, temperature endpoints:',peak, rows[-1], thermal[0], thermal[-1])


def test_triode_law():
    v = op(demo('tube'))
    ip = .001*max(0,(v['out']-v['bias'])/100-v['bias'])**1.5
    assert (250-v['out'])/100000 == pytest.approx(ip,abs=1e-9)
    assert ip == pytest.approx(v['bias']/1500,abs=1e-9)
    print('Triode bias:',v)


def test_linear_units():
    c = demo('divider')
    assert simulate(c,'current')['rows'][-1][1] == pytest.approx(-.001)
    assert simulate(c,'impedance')['rows'][600][1] == pytest.approx(2000)
    # Parallel 1k resistors at 27 °C. 0.01% allows for legacy Boltzmann constant.
    noise = math.sqrt(4*1.380649e-23*300.15*500)
    assert simulate(c,'noise')['rows'][600][1] == pytest.approx(noise,rel=1e-4)
    for r,v in simulate(c,'parameter')['rows']:
        assert v == pytest.approx(2000/(r+1000))
    a = simulate(c,'monte',options={'seed':12})
    assert a['rows'] == simulate(c,'monte',options={'seed':12})['rows']
    for r,(_,v) in zip(a['values'],a['rows'],strict=True):
        assert 950 <= r <= 1050
        assert v == pytest.approx(2000/(r+1000))


def test_import():
    c = demo('clip')
    c.parts[-2].model = '.model check D(Is=10f N=1)'
    c.parts[-2].provenance = 'test'
    assert op(c)['out'] == pytest.approx(.662637,abs=1e-5)
    c.parts[-2].model += '\n.control\nquit'
    with pytest.raises(ValueError):
        simulate(c)
    c = demo('divider')
    c.parts[-1] = Part(id='X1',a='out',b='0',c='vin',value=1,
                        model='.subckt div o g i\nR1 o g 1000\nR2 i o 1000\n.ends div',
                        provenance='test')
    assert op(c)['out'] == pytest.approx(4/3)
    c.parts[-1].model = '.subckt div o g i\n.include file\n.ends'
    with pytest.raises(ValueError):
        simulate(c)


def test_limits():
    c = demo('rc')
    stop = Event()
    stop.set()
    with pytest.raises(ValueError,match='cancelled'):
        simulate(c,cancel=stop)
    with pytest.raises(ValueError):
        simulate(c,'dc',options={'steps':5002})
    c.parts.append(Part(id='V2',a='0',b='vin',value=1))
    with pytest.raises(ValueError,match='loop'):
        simulate(c)


def test_ac_configuration():
    c = demo('rc')
    sweep = dict(start=20, stop=20000, points_per_decade=50)
    rows = simulate(c, 'ac', options=sweep)['rows']
    assert len(rows) == 151
    assert rows[0][0] == pytest.approx(20)
    assert rows[-1][0] == pytest.approx(20000)
    for f, gain, phase in rows:
        x = math.tau*f*.001
        assert gain == pytest.approx(1/math.hypot(1, x), rel=1e-10)
        assert phase == pytest.approx(-math.degrees(math.atan(x)), abs=1e-9)


def test_transient_configuration():
    c = demo('divider')
    result = simulate(c, 'tran')
    assert 'tran 2u 10m\n' in result['netlist']
    assert 'PULSE(0 2 1u 1n 1n 100m 200m)' in result['netlist']
    cfg = dict(waveform='sine', frequency=1250, amplitude=.7, offset=-.25,
               stop=.0024, maxstep=1e-5)
    rows = simulate(c, 'tran', options=cfg)['rows']
    assert rows[-1][0] == pytest.approx(cfg['stop'])
    assert max(b[0]-a[0] for a,b in zip(rows, rows[1:])) <= cfg['maxstep']*(1+1e-9)
    for t, v in rows:
        # Ideal divider is memoryless. Compare at the adaptive sample times.
        assert v == pytest.approx((-.25+.7*math.sin(math.tau*1250*t))/2, abs=1e-10)
    cfg.update(waveform='step', stop=.21, maxstep=.001)
    rows = simulate(c, 'tran', options=cfg)['rows']
    assert rows[0][1] == pytest.approx(-.125)
    assert rows[-1][1] == pytest.approx(.225)


@pytest.mark.parametrize('mode,options', [
    ('ac', dict(start=0)), ('ac', dict(points_per_decade=3000)),
    ('ac', dict(start=1e-6, stop=1e12, points_per_decade=2000)),
    ('tran', dict(waveform='sine', frequency=1e6)), ('tran', dict(maxstep=1e-12)),
    ('tran', dict(waveform='PWL')), ('tran', dict(offset=math.nan)),
])
def test_bounded_options(mode, options):
    with pytest.raises(ValueError):
        simulate(demo('rc'), mode, options=options)
