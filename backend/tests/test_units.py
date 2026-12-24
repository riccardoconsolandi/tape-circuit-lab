import pytest
from app.core import Part, lowpass
from app.commands import Transaction
from app.spice import simulate


@pytest.mark.parametrize('kind,value,expected',[
    ('R','10k',1e4),('R','4.7kΩ',4700),('R','1Meg',1e6),('R','1M',1e-3),
    ('C','100n',1e-7),('C','220pF',220e-12),('C','47µF',47e-6),('C','1F',1),
    ('C','1f',1e-15),('L','2.2mH',.0022),('V','9V',9),('I','-3mA',-.003)])
def test_units(kind,value,expected):
    part = Part(id=kind+'1', a='out', b='0', value=value)
    assert part.value == pytest.approx(expected,rel=1e-14,abs=0)


@pytest.mark.parametrize('value',['10kV','1Megs','NaN','1.2.3','1\n.quit',True,'1e400'])
def test_bad_unit(value):
    with pytest.raises(ValueError):
        Part(id='R1',a='out',b='0',value=value)


def test_typed_transaction():
    circuit=Transaction(edits=[dict(op='value',id='R1',value='20k')]).apply(lowpass())
    assert circuit.parts[1].value == 20000
    assert simulate(circuit)['rows'][600][1] == pytest.approx(.0793267,abs=1e-6)
