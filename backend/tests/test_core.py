from math import *
import pytest
from app.core import Circuit,Part,lowpass
from app.spice import simulate

def test_divider():
    c=lowpass()
    c.parts[0].value=10
    c.parts[2]=Part(id='R2',a='out',b='0',value=5000)
    assert simulate(c,'op')['rows'][0][1]==pytest.approx(10/3)

@pytest.mark.parametrize('r',[10000,20000])
def test_rc(r):
    c=lowpass()
    c.parts[1].value=r
    ac=simulate(c)['rows']
    assert ac[0][1]==pytest.approx(1,abs=.0001)
    (x,y,p),(u,v,q)=next((a,b) for a,b in zip(ac,ac[1:]) if b[1]<=sqrt(.5))
    k=(sqrt(.5)-y)/(v-y)
    fc=x+k*(u-x)
    print(r,fc,p+k*(q-p),20*log10(y+k*(v-y)))
    assert fc==pytest.approx(1/(2*pi*r*1e-7),rel=.00003)
    assert p+k*(q-p)==pytest.approx(-45,abs=.001)
    t,w=min(simulate(c,'tran')['rows'],key=lambda a:abs(a[0]-1e-6-r*1e-7))
    print(t,w)
    assert w==pytest.approx(1-exp(-(t-1e-6)/(r*1e-7)),abs=.00001)

def test_hp():
    c=lowpass()
    c.parts[1].a='0'
    c.parts[2].b='vin'
    for f,g,p in simulate(c)['rows'][::100]:
        x=2*pi*f*.001
        assert g==pytest.approx(x/hypot(1,x))
        assert p==pytest.approx(degrees(atan(1/x)),abs=1e-7)

def test_rl_and_rlc():
    c=lowpass()
    c.parts[1].value=10
    c.parts[2]=Part(id='L1',a='out',b='0',value=.01)
    t,v=min(simulate(c,'tran')['rows'],key=lambda a:abs(a[0]-.001001))
    assert v==pytest.approx(exp(-(t-1e-6)/.001),abs=1e-5)
    c.parts[2].b='mid'
    c.parts.append(Part(id='C1',a='mid',b='0',value=1e-6))
    for f,g,p in simulate(c,'ac','mid')['rows'][::30]:
        w=2*pi*f
        assert g==pytest.approx(1/hypot(1-w*w*1e-8,w*1e-5))

def test_invalid():
    with pytest.raises(ValueError): Part(id='R1',a='a\n.end',b='0',value=1)
    c=lowpass()
    with pytest.raises(ValueError): Circuit(parts=c.parts*2)
    c.parts[0].b='floating'
    with pytest.raises(ValueError): simulate(c)
