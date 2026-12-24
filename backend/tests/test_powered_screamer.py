"""Powered behavioral DIP variant of the existing Tube Screamer teaching circuit."""
from time import perf_counter
import pytest
from app.demos import demo
from app.physical import execute, extracted_circuit
from app.spice import simulate


@pytest.mark.parametrize('kind',['breadboard','perfboard','stripboard'])
def test_powered_screamer_physical(kind):
    c=demo('tube_screamer_powered')
    assert len(c.parts)==38
    assert set(next(p for p in c.parts if p.id=='A1').pin_keys())==set('abcdefgh')
    start=perf_counter()
    board=execute(c,{},'generate_'+kind+'_layout',{})
    elapsed=perf_counter()-start
    assert board['validation']['valid']
    assert execute(c,{},'generate_'+kind+'_layout',{})==board
    actual=extracted_circuit(c,board)
    assert actual.parts==c.parts
    for mode in ('op','ac'):
        assert simulate(actual,mode,'out')['rows']==simulate(c,mode,'out')['rows']
    result=simulate(c,'op','out')
    voltages=dict(zip(result['nodes'],result['rows'][0][1:],strict=True))
    assert 4 < voltages['o1'] < 5 and 4 < voltages['o2'] < 5
    assert elapsed<10
    print(f'{len(c.parts)} {kind} {elapsed:.4f}s {board["cost"]}')
