import pytest
from app.analysis import measure
from app.demos import demo


def test_balance():
    d=demo('divider')
    d.parts[1].watts=.0001
    r=measure(d,'power','out',dict(load='R2',battery='V1',capacity_mAh=500))
    assert r['warnings'] and r['metrics']['efficiency']==pytest.approx(.5)
    assert r['metrics']['absorbed_W']==pytest.approx(.002,rel=.001)
    assert r['metrics']['ideal_hours']==pytest.approx(500,rel=.001)
    assert abs(r['metrics']['balance_W'])<1e-12
    assert measure(d,'zout','out')['rows'][600][1]==pytest.approx(500)
    assert measure(d,'headroom','out',dict(low=-2,high=2))['metrics']['minimum_margin_V']==pytest.approx(1)


def test_energy():
    r=measure(demo('rc'),'energy','out')
    c=r['components']['C1']
    assert c['final_stored_J']==pytest.approx(5e-8,rel=.001)
    assert c['delta_stored_J']==pytest.approx(c['energy_J'],rel=.001)
    assert r['rows'][-1][1]==pytest.approx(1e-7,rel=.001)
    for name in ['bjt','clip','pot','feedback_fuzz','tube']:
        r=measure(demo(name),'power','out')
        print(name,r['source_A'],r['metrics']['balance_W'])
        assert abs(r['metrics']['balance_W'])<1e-7


def test_current_source_and_three_terminal_ratings():
    from app.core import Circuit, Part
    fixture = Circuit(parts=[
        Part(id='I1', a='0', b='out', value=.001),
        Part(id='R1', a='out', b='0', value=1000),
    ])
    report = measure(fixture,'power','out')
    assert report['metrics']['supplied_W'] == pytest.approx(.001,rel=.001)
    assert report['metrics']['absorbed_W'] == pytest.approx(.001,rel=.001)
    assert abs(report['metrics']['balance_W']) < 1e-12
    c=demo('bjt')
    report=measure(c,'power','out')
    q=report['components']['Q1']
    # Compare external collector and emitter branch currents derived
    # independently from the resistor voltage drops at operating point.
    from app.spice import simulate
    op=simulate(c,'op','out')
    v=dict(zip(op['nodes'],op['rows'][0][1:],strict=True))
    ie=v['emit']/1000
    assert q['peak_A'] >= .95*ie
    assert q['peak_V'] >= abs(v['out']-v['emit'])-.1
