import pytest
from app.core import lowpass
from app.physical.boards import blank
from app.physical.connectivity import Conductors, connected, compare_electrical_and_physical_topology


def test_manual_breadboard():
    c = lowpass()
    for size in (170,400,830):
        assert len(blank(dict(kind='breadboard', size=size))['holes']) == size
    b = blank(dict(kind='breadboard',copies=2))
    assert connected(c,b,'A1')['holes']==list('ABCDE'[i]+'1' for i in range(5))
    assert 'F1' not in connected(c,b,'E1')['holes']
    assert 'L+26' not in connected(c,b,'L+25')['holes']
    b['jumpers']=[['L+25','L+26'],['L+27','2/A1']]
    assert '2/E1' in connected(c,b,'L+1')['holes']


def test_manual_topology():
    c = lowpass()
    b = blank(dict(kind='perfboard'))
    b['placements'] = dict(V1=dict(pins=dict(a='A1',b='B1')),
                           R1=dict(pins=dict(a='A2',b='B2')),
                           C1=dict(pins=dict(a='A3',b='B3')))
    assert len(Conductors(b).groups())==len(b['holes'])
    b['solders']=[['A1','A2'],['B2','A3'],['B1','B3']]
    assert compare_electrical_and_physical_topology(c,b)['equivalent']
    b['jumpers']=[['B1','A1']]
    assert 'Short' in str(compare_electrical_and_physical_topology(c,b)['errors'])
    b['jumpers']=[]
    b['solders'].pop()
    assert 'Missing connection' in str(compare_electrical_and_physical_topology(c,b)['errors'])


@pytest.mark.parametrize('direction,pair',[('horizontal',['A1','B1']),('vertical',['A1','A2'])])
def test_manual_strip(direction,pair):
    b = blank(dict(kind='stripboard',direction=direction))
    assert pair[1] in connected(lowpass(),b,'A1')['holes']
    b['cuts']=[pair]
    assert connected(lowpass(),b,'A1')['holes']==['A1']
    b['cuts']=[['A1','B2']]
    with pytest.raises(ValueError):
        Conductors(b)

from app.physical import execute, extracted_circuit
from app.demos import demo
from threading import Event


@pytest.mark.parametrize('kind',['breadboard','perfboard','stripboard'])
@pytest.mark.parametrize('name',['rc','clip','bjt','feedback_fuzz','pot'])
def test_layout(kind,name):
    c = demo(name)
    op='generate_'+kind+'_layout'
    b=execute(c,{},op,{})
    assert b['validation']['valid']
    assert execute(c,{},op,{})==b
    assert extracted_circuit(c,b).parts==c.parts
    locked=execute(c,b,'lock_component_position',dict(id='V1'))
    routed=execute(c,locked,'optimize_board_layout',dict(kind=kind,weights={'length':5}))
    assert routed['placements']['V1']==locked['placements']['V1']
    with pytest.raises(ValueError,match='locked'):
        execute(c,locked,'move_component',dict(id='V1',hole='A4'))


def test_mechanics_and_limits():
    c=lowpass()
    b=execute(c,{},'create_physical_layout',dict(kind='breadboard'))
    b=execute(c,b,'place_component',dict(id='R1',hole='A1',rotation=90,span=5))
    assert b['placements']['R1']['pins']=={'a':'A1','b':'A6'}
    assert 'Occupied' in str(execute(c,b,'place_component',dict(id='C1',hole='A1'))['validation'])
    assert 'overlaps' in str(execute(c,b,'place_component',dict(id='C1',hole='A2'))['validation'])
    with pytest.raises(ValueError,match='bounds'):
        execute(c,b,'move_component',dict(id='R1',span=1))
    with pytest.raises(ValueError,match='incompatible'):
        execute(c,b,'place_component',dict(id='C1',package='axial',hole='A2'))
    with pytest.raises(ValueError,match='outside'):
        execute(c,b,'rotate_component',dict(id='R1'))
    with pytest.raises(ValueError,match='Routing failed'):
        execute(c,{},'generate_perfboard_layout',dict(rows=2,cols=2))
    stop=Event()
    stop.set()
    with pytest.raises(ValueError,match='cancelled'):
        execute(c,{},'generate_stripboard_layout',dict(cancel=stop))
    c.mains=True
    with pytest.raises(ValueError,match='Breadboard excluded'):
        execute(c,{},'generate_breadboard_layout',{})
    soldered=execute(c,{},'generate_perfboard_layout',{})['validation']
    assert soldered['valid'] and any('mains' in w for w in soldered['hazards'])
    assert soldered['warnings'][:len(soldered['hazards'])]==soldered['hazards']
    assert soldered['assembly_verified'] is False


def test_polarity_and_strip():
    c=lowpass()
    b=execute(c,{},'generate_stripboard_layout',dict(direction='vertical',packages={'C1':'electrolytic'}))
    p=b['placements']['C1']
    p['pins']['a'],p['pins']['b']=p['pins']['b'],p['pins']['a']
    report=execute(c,b,'validate_physical_layout',{})
    assert not report['valid'] and 'polarity' in str(report['errors'])
    b['groups']=[]
    with pytest.raises(ValueError,match='disagree'):
        execute(c,b,'validate_physical_layout',{})


def test_connect_physical_pins_refuses_full_breadboard_group():
    from copy import deepcopy

    circuit = lowpass()
    board = execute(circuit, {}, 'generate_breadboard_layout', {})
    hole = board['placements']['R1']['pins']['b']
    group = next(group for group in board['groups'] if hole in group)
    board['jumpers'] = [edge for edge in board['jumpers'] if not set(edge).intersection(group)]
    board['unused'] = [other for other in group if other != hole]
    original = deepcopy(board)
    with pytest.raises(ValueError, match=r'No free jumper contact for R1\.b'):
        execute(circuit, board, 'connect_physical_pins', {'from': 'R1.b', 'to': 'C1.a'})
    assert board == original
