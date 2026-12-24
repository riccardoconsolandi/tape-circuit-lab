"""Electrical multipin teaching models and preservation of old JSON and edits."""
import pytest
from app.core import Circuit, Part, lowpass
from app.commands import Edit, Transaction
from app.models import component
from app.spice import simulate


def p(id,a,b,value=1,**kwargs):
    return Part(id=id,a=a,b=b,value=value,**kwargs)


def op(c,probe):
    result=simulate(c,'op',probe)
    return dict(zip(result['nodes'],result['rows'][0][1:],strict=True))


@pytest.mark.parametrize('kind,count',[('spst',2),('spdt',3),('dpdt',6),('3pdt',9)])
@pytest.mark.parametrize('state',[0.,1.])
def test_switch(kind,count,state):
    terminals={k:f'n{j+1}' for j,k in enumerate('abcdefghi'[:count])}
    switch=Part(id='S1',value=.1,model=kind,position=state,**terminals)
    circuit=Circuit(parts=[switch])
    for pole,start in enumerate(range(1,count+1,2 if count==2 else 3)):
        circuit.parts.extend([p(f'V{pole+1}',f'n{start}','0',1+pole),
                              p(f'R{start}',f'n{start+1}','0',1000)])
        if count>2:
            circuit.parts.append(p(f'R{start+1}',f'n{start+2}','0',1000))
    volts=op(circuit,'n2')
    for pole,start in enumerate(range(1,count+1,2 if count==2 else 3)):
        high=(1+pole)*1000/1000.1
        low=(1+pole)*1000/(1e12+1000)
        if count==2:
            assert volts['n2']==pytest.approx(high if state else low,abs=1e-8)
        else:
            assert volts[f'n{start+1}']==pytest.approx(low if state else high,abs=1e-8)
            assert volts[f'n{start+2}']==pytest.approx(high if state else low,abs=1e-8)


def test_dual_opamp():
    dual=p('A1','out1','out1',10000,c='in1',d='0',e='in2',f='out2',g='out2',h='rail',model='dual-opamp')
    circuit=Circuit(parts=[p('V1','in1','0',2),p('V2','in2','0',7),
                           p('V3','rail','0',9),p('R1','out1','0',10000),p('R2','out2','0',10000),dual])
    # Unity followers, input within 0..9 V. finite DC gain and load.
    volts=op(circuit,'out1')
    for output,nominal in [('out1',2),('out2',7)]:
        expected=(10000*nominal+4.5)/(10000+1+.01)
        assert volts[output]==pytest.approx(expected,abs=1e-5)
    gain=simulate(circuit,'ac','out1',{'start':100,'stop':1000})['rows']
    assert gain[0][1]==pytest.approx(10000/(10000+1+.01),rel=1e-3)
    # Force bipolar target above rail with a saturated follower.
    circuit.parts[0].value=15
    assert 8.8 < op(circuit,'out1')['out1'] < 9.001


def test_connector_independent_ports():
    circuit=lowpass()
    circuit.parts.append(p('K1','vin','out',c='0',model='trs'))
    baseline=simulate(lowpass(),'ac','out')['rows']
    assert simulate(circuit,'ac','out')['rows']==baseline
    assert not component(circuit.parts[-1])
    circuit.parts[-1].c='unknown'
    with pytest.raises(ValueError,match='floating'):
        circuit.validate_network()


def test_terminal_schema_and_edits():
    old=lowpass()
    assert Circuit.model_validate_json(old.model_dump_json())==old
    switch=p('S1','c1','t1',.1,c='t2',d='c2',e='t3',f='t4',model='dpdt')
    circuit=Circuit(parts=[switch,p('R1','in','0',1000)])
    edited=Transaction(edits=[Edit(op='connect',id='S1',pin='f',other='R1',terminal='a'),
                              Edit(op='rename',old='t3',new='wire')]).apply(circuit)
    assert edited.parts[0].terminal_items()==(('a','c1'),('b','t1'),('c','t2'),('d','c2'),('e','wire'),('f','in'))
    for data in ({'id':'S2','a':'a','b':'b','d':'d','model':'spdt','value':.1},
                 {'id':'K2','a':'a','b':'b','c':'c','model':'ts','value':1},
                 {'id':'A2','a':'a','b':'b','c':'c','model':'dual-opamp','value':100000},
                 {'id':'R2','a':'a','b':'b','c':'c','value':1}):
        with pytest.raises(ValueError,match='terminals'):
            Part(**data)


def test_transformer_transfer_and_galvanic_isolation():
    import math
    transformer=p('F1','vin','0',1,c='out',d='0',turns_ratio=2,coupling=.99,primary_ohms=1,secondary_ohms=1)
    c=Circuit(parts=[p('V1','vin','0',0),transformer,p('R1','out','0',100000)])
    rows=simulate(c,'ac','out',{'start':1000,'stop':10000})['rows']
    omega=2*math.pi*rows[0][0]
    mutual=.99*2
    expected=1j*omega*mutual*100000/((1+1j*omega)*(100001+1j*omega*4)+(omega*mutual)**2)
    assert rows[0][1]==pytest.approx(abs(expected),rel=1e-6)
    assert op(c,'out')['out']==pytest.approx(0,abs=1e-12)
    c.parts[1].d='isolated'
    c.parts[2].b='isolated'
    with pytest.raises(ValueError,match='floating'):
        c.validate_network()


def test_dual_triode_heater_parallel_and_series():
    # Plate and grid drive kept inside an explicit ideal virtual circuit.
    h=p('H1','plate1','0',1,c='0',d='heat',e='heat',f='plate2',g='0',h='0',i='0',model='dual-triode')
    parts=[p('V1','heat','0',6.3),p('V2','plate1','0',100),p('V3','plate2','0',100),h]
    c=Circuit(parts=parts)
    deck=simulate(c,'op','plate1')
    assert deck['rows']
    # Measure source input impedance on the 6.3 V supply, parallel 42Ω halves.
    rows=simulate(c,'impedance','heat')['rows']
    assert rows[0][1]==pytest.approx(21)
    # Series mode: center tap is an electrically modeled floating junction at 6.3 V.
    c.parts[0].value=12.6
    c.parts[-1].e='0'
    c.parts[-1].i='tap'
    assert op(c,'tap')['tap']==pytest.approx(6.3)
    assert simulate(c,'impedance','heat')['rows'][0][1]==pytest.approx(84)


def test_pentode_explicit_suppressor_and_heater():
    h=p('H1','plate','0',1,c='screen',d='0',e='0',f='heat',g='0',model='pentode',heater_ohms=10)
    c=Circuit(parts=[p('V1','heat','0',6.3),p('V2','plate','0',150),p('V3','screen','0',50),h])
    assert op(c,'plate')['plate']==pytest.approx(150)
    assert simulate(c,'impedance','heat')['rows'][0][1]==pytest.approx(10)
    data=h.model_dump()
    data['d']='suppress'
    with pytest.raises(ValueError,match='suppressor'):
        Part.model_validate(data)
