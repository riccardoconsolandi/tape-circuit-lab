"""Multi-terminal footprints, independently reconstructed topology and real SPICE."""
import pytest
from app.core import Circuit, Part, lowpass
from app.physical import execute, extracted_circuit
from app.physical.packages import package_for
from app.physical.placement import placement
from app.physical.boards import blank
from app.spice import simulate
from app.analysis import measure
from app.manufacturing import dispatch, wiring


def part(id, a, b, value=1, **kwargs):
    return Part(id=id,a=a,b=b,value=value,**kwargs)


def dual():
    return Circuit(parts=[
        part('V1','in1','0',2),part('V2','in2','0',7),
        part('V3','rail','0',9),part('R1','out1','0',10000),part('R2','out2','0',10000),
        part('A1','out1','out1',10000,c='in1',d='0',e='in2',f='out2',g='out2',h='rail',model='dual-opamp'),
    ])


def triple_switch():
    switch=Part(id='S1',value=.1,model='3pdt',position=1,
                **dict(zip('abcdefghi',[f'n{n}' for n in range(1,10)])))
    circuit=Circuit(parts=[switch])
    for pole,start in enumerate((1,4,7)):
        circuit.parts.extend([part(f'V{pole+1}',f'n{start}','0',1+pole),
                              part(f'R{start}',f'n{start+1}','0',1000),
                              part(f'R{start+1}',f'n{start+2}','0',1000)])
    return circuit


def assert_round_trip(circuit, board, probe):
    assert board['validation']['valid']
    actual=extracted_circuit(circuit,board)
    assert simulate(circuit,'op',probe)['rows']==simulate(actual,'op',probe)['rows']
    assert [p.terminal_items() for p in actual.parts] == [p.terminal_items() for p in circuit.parts]


@pytest.mark.parametrize('kind',['breadboard','perfboard','stripboard'])
def test_dip_layout_and_power(kind):
    c=dual()
    board=execute(c,{},'generate_'+kind+'_layout',{'packages':{'A1':'tl072-pdip8-footprint'}})
    assert_round_trip(c,board,'out1')
    pins=board['placements']['A1']['pins']
    assert len(set(pins.values()))==8
    for a,b in [('a','b'),('b','c'),('c','d'),('e','f'),('f','g'),('g','h')]:
        x,y=board['holes'][pins[a]]
        z,w=board['holes'][pins[b]]
        assert (x-z)**2+(y-w)**2 == 1
    assert board['validation']['rating_screen']['components']['A1']['supply_V']==9
    steps=dispatch(c,board,'generate_assembly_instructions',{})['steps']
    assert any(step['id']=='A1' and set(step['pins'])==set('abcdefgh') for step in steps)
    measured=measure(c,'power','out1',{'waveform':'sine','amplitude':0,'offset':2,'stop':.001,'maxstep':.00001})
    assert abs(measured['metrics']['balance_W'])<1e-8
    assert measured['components']['A1']['peak_A']>0
    assert any('vendor' in w for w in measured['warnings'])


def test_dip_pinout_trench_and_supply():
    c=dual()
    p=c.parts[-1]
    fixture=package_for(p,'tl072-pdip8-footprint')
    assert fixture['offsets']['a']==[0,0]
    assert fixture['offsets']['h']==[3,0]
    b=blank({'kind':'breadboard','size':170})
    with pytest.raises(ValueError,match='groove'):
        placement(p,b,dict(hole='A1',package=fixture['package_id']))
    valid=placement(p,b,dict(hole='E1',package=fixture['package_id']))
    assert valid['pins']==dict(a='E1',b='E2',c='E3',d='E4',e='F4',f='F3',g='F2',h='F1')
    c.parts[2].value=6
    with pytest.raises(ValueError,match='operating minimum'):
        execute(c,{},'generate_perfboard_layout',{'packages':{'A1':fixture['package_id']}})


@pytest.mark.parametrize('kind',['breadboard','perfboard','stripboard'])
def test_switch_nine_external_contacts(kind):
    c=triple_switch()
    board=execute(c,{},'generate_'+kind+'_layout',{'packages':{'S1':'alpha-sf17020f-3pdt-lugs'}})
    assert_round_trip(c,board,'n3')
    assert len(board['placements']['S1']['pins'])==9
    assert {row['start'] for row in wiring(c,board) if row['start'].startswith('S1.')} == {f'S1.{k}' for k in 'abcdefghi'}
    c.parts[1].value=10
    check=execute(c,board,'validate_physical_layout',{})
    assert check['connectivity_valid']
    assert not check['valid']
    assert any('contact DC voltage' in e for e in check['errors'])


def test_trs_distinct_contacts_and_missing_pin():
    c=lowpass()
    c.parts.append(part('K1','vin','out',c='0',model='trs'))
    b=execute(c,{},'generate_perfboard_layout',{'packages':{'K1':'switchcraft-l12b'}})
    assert_round_trip(c,b,'out')
    groups=b['validation']['nets']
    assert all(len(set(g)&{'K1.a','K1.b','K1.c'})==1 for g in groups if set(g)&{'K1.a','K1.b','K1.c'})
    b['placements']['K1']['pins'].pop('c')
    assert not execute(c,b,'validate_physical_layout',{})['valid']


def test_switch_documented_contact_overcurrent():
    c=triple_switch()
    board=execute(c,{},'generate_perfboard_layout',{'packages':{'S1':'alpha-sf17020f-3pdt-lugs'}})
    # Third common drives the third pole right throw, initially a 1 kΩ load.
    next(p for p in c.parts if p.id=='R8').value=1
    check=execute(c,board,'validate_physical_layout',{})
    assert check['connectivity_valid']
    assert not check['valid']
    assert any('contact DC current' in e for e in check['errors'])


def test_multi_terminal_export_svg_labels():
    import base64
    c=triple_switch()
    board=execute(c,{},'generate_perfboard_layout',{})
    encoded=dispatch(c,board,'export_physical_layout',{'format':'svg','layer':'components'})['bytes']
    document=base64.b64decode(encoded).decode()
    for i in range(1,10):
        assert f'>S1.{i}</text>' in document


def test_transformer_four_wire_layout_and_magnetic_energy():
    c=Circuit(parts=[
        part('V1','vin','0',.1),
        part('F1','vin','0',1,c='out',d='0',turns_ratio=2,coupling=.99,primary_ohms=1,secondary_ohms=1),
        part('R1','out','0',100000),
    ])
    b=execute(c,{},'generate_breadboard_layout',{})
    assert_round_trip(c,b,'out')
    actual=extracted_circuit(c,b)
    assert simulate(actual,'ac','out')['rows']==simulate(c,'ac','out')['rows']
    assert len(b['placements']['F1']['pins'])==4
    result=measure(c,'power','out',{'waveform':'sine','amplitude':.1,'frequency':1000,'offset':0,'stop':.001,'maxstep':.000002})
    stats=result['components']['F1']
    assert stats['final_stored_J']>=0
    assert stats['dissipated_J']>=0
    assert abs(stats['energy_J']-stats['delta_stored_J']-stats['dissipated_J'])<1e-10
    c.parts[0].value=12
    c.parts[1].turns_ratio=3
    with pytest.raises(ValueError,match='Breadboard excluded'):
        execute(c,{},'generate_breadboard_layout',{})


def test_heated_valve_is_soldered_with_hazards_never_breadboarded():
    h=part('H1','plate1','0',1,c='0',d='heat',e='heat',f='plate2',g='0',h='0',i='0',model='dual-triode')
    p=[part('V1','heat','0',6.3),part('V2','plate1','0',8),part('V3','plate2','0',8),h]
    c=Circuit(parts=p)
    assert package_for(h)['pin_order']==list('abcdefghi')
    assert package_for(h)['verification_status']=='unverified'
    assert simulate(c,'op','plate1')['rows']
    with pytest.raises(ValueError,match='Breadboard excluded'):
        execute(c,{},'generate_breadboard_layout',{})
    report=execute(c,{},'generate_perfboard_layout',{})['validation']
    assert report['valid'], report['errors']
    assert any('tube circuit' in w for w in report['hazards'])
    assert 'H1: socket pinout and dimensions unverified, check the datasheet' in report['warnings']
