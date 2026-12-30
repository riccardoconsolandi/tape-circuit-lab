"""Model files chosen by the user are listed, checked and never executed."""
import pytest
from app.core import Circuit, Part
from app.model_files import read
from app.models import PARAMS
from app.spice import simulate

FILE = '''* made up for this test, not a real device
.model TESTNPN NPN(Is=10f Bf=200
+ Vaf=80 Cje=5pF Cjc=4p Itf=.3 Vtf=3 Xtf=2 mfg=Nobody Vceo=40)
.MODEL TESTD D (IS=2.5n RS=.6 N=1.8 BV=100V)
.model BIG VDMOS(Rg=3 Vto=2)
.model ODD NPN(Is=1f Secret=4)
.include /etc/passwd
.control
.subckt rcnet in out gnd
R1x in out 1000
C1x out gnd 1e-9
.ends rcnet
.subckt amp a b c d e
R1x a b 1
.ends
'''


def test_models_are_listed_with_the_reason_when_unusable():
    result = read(dict(text=FILE, name='/somewhere/private/parts.lib'))
    rows = {row['name'].lower(): row for row in result['models']}
    assert result['name'] == 'parts.lib' and 'private' not in result['provenance']
    assert result['sha256'] in result['provenance']
    assert rows['testnpn']['problem'] == '' and rows['testnpn']['skipped'] == ['mfg', 'vceo']
    assert rows['testd']['problem'] == '' and rows['testd']['kind'] == 'D'
    assert 'vdmos' in rows['big']['problem'] and 'secret' in rows['odd']['problem']
    assert rows['rcnet']['problem'] == '' and rows['amp']['pins'] == ['a', 'b', 'c', 'd', 'e']
    assert {'.include', '.control'} <= set(result['ignored'])


def test_imported_models_give_the_same_numbers_as_ngspice_parameters():
    result = read(dict(text=FILE, name='parts.lib'))
    npn = next(r for r in result['models'] if r['name'] == 'TESTNPN')
    c = Circuit(parts=[Part(id='V1', a='vcc', b='0', value=10), Part(id='I1', a='0', b='base', value=1e-5),
                       Part(id='R1', a='vcc', b='out', value=1000),
                       Part(id='Q1', a='out', b='base', c='0', value=1, model=npn['model'],
                            provenance=result['provenance'])])
    row = simulate(c, 'op', 'out')
    volts = row['rows'][0][1+c.nodes().index('out')]
    # Forward active: Ic = Bf Ib (1 + Vcb/Vaf), Vce near 8 V.
    current = (10-volts)/1000
    assert current == pytest.approx(200*1e-5*(1+(volts-.67)/80), rel=.01)


@pytest.mark.parametrize('kind', 'DQJM')
def test_ngspice_knows_every_accepted_parameter(kind):
    # Neutral values: this checks the names, which ngspice reports when unknown.
    family = dict(D='d', Q='npn', J='njf', M='nmos')[kind]
    small = {'is': 1e-14, 'cjo': 1e-12, 'tt': 1e-9, 'tf': 1e-9, 'tr': 1e-8, 'kf': 0, 'fc': .5, 'kp': 1e-4,
             'bv': 100, 'ibv': 1e-3, 'beta': 1e-3, 'vto': 1 if kind == 'M' else -2, 'lambda': .01, 'xcjc': .5}
    zero = ('gamma', 'ptf', 'itf', 'xtf', 'ise', 'isc', 'js', 'xtb')
    for name in PARAMS[kind].split():
        value = small.get(name, 0 if name in zero else 1e-12 if name.startswith('c') else .5 if name.startswith('mj') or name == 'm' else 1)
        pins = dict(a='out', b='0') if kind == 'D' else dict(a='out', b='drive', c='0')
        c = Circuit(parts=[Part(id='V1', a='vcc', b='0', value=5), Part(id='R1', a='vcc', b='out', value=1000),
                           Part(id=kind+'1', **pins, value=1, model=f'.model T {family}({name}={value})', provenance='test'),
                           *([] if kind == 'D' else [Part(id='R2', a='drive', b='0', value=1e5)])])
        assert simulate(c, 'op', 'out')['rows'], name


@pytest.mark.parametrize('data', [{}, dict(text=' '), dict(text='R1 a b 1'), dict(text=4), dict(text='x'*1000001)])
def test_unusable_files_are_refused(data):
    with pytest.raises(ValueError):
        read(data)
