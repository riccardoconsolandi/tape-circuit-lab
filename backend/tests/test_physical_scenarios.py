"""Physical release scenarios B through G. Use actual partitions and ngspice."""
import pytest
from app.analysis import measure
from app.demos import demo
from app.lab import analyze
from app.models import component
from app.physical import execute, extracted_circuit
from app.physical.packages import CATALOG
from app.spice import simulate
from app.workbench import command


def layout(c,kind='breadboard',**options):
    board=execute(c,{},'generate_'+kind+'_layout',options)
    assert board['validation']['valid']
    assert extracted_circuit(c,board).parts==c.parts
    return board


def bias(c):
    result=simulate(c,'op')
    return dict(zip(result['nodes'],result['rows'][0][1:],strict=True))


def cutoff(c):
    rows=simulate(c,'ac')['rows']
    for a,b in zip(rows,rows[1:]):
        if a[1]>=2**-.5>b[1]:
            t=(a[1]-2**-.5)/(a[1]-b[1])
            return a[0]*(b[0]/a[0])**t
    raise AssertionError('No -3 dB crossing')


def test_a():
    from app.commands import Transaction
    c=demo('rc')
    assert next(p for p in c.parts if p.id=='R1').value==10000
    boards={k:layout(c,k) for k in ('breadboard','perfboard','stripboard')}
    assert all(execute(c,b,'compare_physical_and_schematic',{}) for b in boards.values())
    before=cutoff(c)
    assert before==pytest.approx(159.155,rel=.01)
    edited=Transaction(edits=[dict(op='value',id='R1',value=20000)]).apply(c)
    assert next(p for p in edited.parts if p.id=='R1').value==20000
    board=boards['breadboard']
    assert execute(edited,board,'validate_physical_layout',{})['valid']
    assert extracted_circuit(edited,board).parts==edited.parts
    after=cutoff(edited)
    assert after==pytest.approx(79.577,rel=.01)
    print('A. cutoff',before,after)


def test_b():
    c=demo('bjt')
    b=layout(c)
    assert b['placements']['Q1']['pin_order']==['c','b','a']
    v=bias(c)
    assert v['emit'] < v['base'] < v['out'] < 9
    current=measure(c,'power','out')['source_A']['V2']
    assert 0<current<.01
    next(p for p in c.parts if p.id=='R3').value=3900
    modified=bias(c)['out']
    assert modified>v['out']
    next(p for p in c.parts if p.id=='Q1').model='2n2222'
    assert not execute(c,b,'validate_physical_layout',{})['valid']
    other=layout(c)
    assert other['placements']['Q1']['pin_order']==['c','b','a']
    alternative=bias(c)['out']
    assert abs(alternative-modified)>.01
    print('B. Vcollector, supply A, Vcollector 3k9, PN2222A proxy', v['out'], current, modified, alternative)


def test_c():
    c=demo('clip')
    readings=[]
    for alternative in (False,True):
        diodes=[p for p in c.parts if p.id.startswith('D')]
        assert diodes[0].a==diodes[1].b and diodes[0].b==diodes[1].a
        if alternative:
            for d in diodes:
                d.model='.model D1N4148 D(IS=0.1p RS=16 CJO=2p TT=12n BV=100 IBV=0.1p)'
                d.provenance='https://office.ibfriedrich.com/download/simulation/spice_ref.pdf p.6'
        b=layout(c)
        for d in diodes:
            assert b['placements'][d.id]['pin_order']==['a','b']
        actual=extracted_circuit(c,b)
        trace=simulate(actual,'tran',options={'waveform':'sine','amplitude':2})['rows']
        peak=max(v for _,v in trace)
        result=analyze(actual,'fft','out',dict(amplitude=2))
        assert .5<peak<.85 and result['cycle_drift']<.001
        readings.append((peak,result['thd_percent']))
    assert abs(readings[0][1]-readings[1][1])>.01
    print('C. peak V and THD %, idealized and D1N4148',readings)


def test_d():
    c=demo('feedback_fuzz')
    for kind in ('breadboard','stripboard'):
        b=layout(c,kind,packages={'V1':'jack-ts','V2':'battery'})
        for ref in ('V1','V2','P1','P2'):
            assert b['placements'][ref]['external']
        assert b['placements']['V1']['package']=='jack-ts'
        if kind=='stripboard':
            assert b['cuts']
        print('D.',kind,'cost',b['cost'])
    actual=extracted_circuit(c,b)
    result=analyze(actual,'fft','out',dict(warmup_cycles=384,amplitude=.1,frequency=1000))
    print('D. THD %, drift, H1 Vpk',result['thd_percent'],result['cycle_drift'],result['harmonics'][0])
    assert result['cycle_drift']<.001 and result['thd_percent']>1
    from app.manufacturing import dispatch
    items=dispatch(c,b,'generate_bill_of_materials',{})['items']
    steps=dispatch(c,b,'generate_assembly_instructions',{})['steps']
    assert items and len(steps)>len(c.parts)
    print('D. BOM rows, steps',len(items),len(steps))


def test_e():
    c=demo('pot')
    assert layout(c)['placements']['P1']['pin_order']==list('acb')
    for law, fraction in [('linear',.5),('log',.1),('reverse-log',.9)]:
        for x,f in [(0,0),(.5,fraction),(1,1)]:
            c=command(c,'set_potentiometer_position',dict(id='P1',position=x,law=law))
            r1,r2=[float(r.split()[-1]) for r in component(c.parts[1])]
            assert (r1,r2)==pytest.approx((max(1e-6,f*1e4),max(1e-6,(1-f)*1e4)))
            lower=1/(1/r2+1e-6)
            gain=simulate(c,'ac')['rows'][600][1]
            assert gain==pytest.approx(lower/(r1+lower),abs=1e-6)
            print('E.',law,x,r1,r2,gain)


def test_f():
    c=demo('rc')
    b=layout(c)
    a,d=[b['placements']['V1']['pins'][k] for k in 'ab']
    used={h for p in b['placements'].values() for h in p['pins'].values()} | {h for edge in b['jumpers'] for h in edge}
    def free(h):
        return next(x for group in b['groups'] if h in group for x in group if x not in used)
    for board,op,pair in [(b,'jumper',[free(a),free(d)]),
                          (layout(c,'stripboard'),'track_cut',None)]:
        if pair is None:
            pair=board['cuts'][0]
        cmd={'from':pair[0],'to':pair[1]}
        broken=execute(c,board,('add_' if op=='jumper' else 'remove_')+op,cmd)
        assert not broken['validation']['valid'] and 'Short' in str(broken['validation']['errors'])
        fixed=execute(c,broken,('remove_' if op=='jumper' else 'add_')+op,cmd)
        assert fixed['validation']['valid']
        print('F.',op,pair,broken['validation']['errors'],'restored',fixed['validation']['valid'])


def test_g():
    c=demo('tube')
    assert 100<bias(c)['out']<250
    for key in ('ecc83s','noval'):
        pins=CATALOG[key]['pins']
        assert len(pins)==9 and [p['label'] for p in pins[:3]]==['Plate1','Grid1','Cathode1']
    with pytest.raises(ValueError,match='Breadboard excluded'):
        execute(c,{},'generate_breadboard_layout',{})
    report=execute(c,{},'generate_perfboard_layout',{})['validation']
    assert report['valid'] and len(report['hazards'])>=3, report
    print('G. Plate V, ECC83S / noval nine pins, soldered study layout with hazards',bias(c)['out'])


@pytest.mark.parametrize('kind', ['breadboard', 'perfboard', 'stripboard'])
def test_exported_names_are_drawn_above_every_wire(kind):
    from app.manufacturing.render import BASE, scene
    c = demo('bjt')
    board = layout(c, kind)
    assert board['jumpers']
    prims = scene(board, 'components')[2]
    last_wire = max(i for i, p in enumerate(prims) if p[0] == 'line' and p[5] in (BASE['jumper'], BASE['solder']))
    names = [i for i, p in enumerate(prims) if p[0] == 'text' and p[3] in board['placements']]
    assert {prims[i][3] for i in names} >= {'R1', 'R2', 'R3', 'R4', 'C1', 'Q1'}
    assert min(names) > last_wire
    assert max(i for i, p in enumerate(prims) if p[0] == 'rect') < min(names)
