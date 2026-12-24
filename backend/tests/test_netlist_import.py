import math
import os
import secrets
import tempfile

import pytest
from starlette.testclient import TestClient

tmp = tempfile.TemporaryDirectory()
os.environ.setdefault('TAPE_DATA', tmp.name)
os.environ.setdefault('TAPE_TOKEN', secrets.token_hex())
from app.main import app, token
from app.netlist_import import parse
from app.spice import simulate

RC = """RC low pass
* one pole
V1 in 0 DC 1 AC 1
R1 in out 10k
C1 out 0
+ 100n  ; continued
.ac dec 100 1 1meg
.end
R9 after end 1
"""


def test_rc_netlist_simulates_like_the_analytic_filter():
    circuit, report = parse(RC)
    assert [(p.id, p.a, p.b, p.value) for p in circuit.parts] == [
        ('V1', 'in', '0', 1.0), ('R1', 'in', 'out', 10000.0), ('C1', 'out', '0', pytest.approx(1e-7))]
    assert report['title'] == 'RC low pass' and report['components'] == 3
    assert any('AC stimulus' in w for w in report['warnings'])
    assert any('.ac not run' in w for w in report['warnings'])
    for frequency, gain, _ in simulate(circuit, 'ac', 'out')['rows'][::100]:
        expected = 1/math.sqrt(1+(2*math.pi*frequency*1e-3)**2)
        assert gain == pytest.approx(expected, rel=1e-3)


def test_models_scales_names_and_controlled_source():
    circuit, report = parse("""bias
Vcc 1 0 9
Rbig 1 b 1MEG
Rsmall b 0 2.2m
Q1 c b 0 mine
.model mine NPN(IS=1e-14 BF=100)
RC 1 c 4.7kohm
D1 c 0 1N4148x 2
.model 1N4148x D(is=2e-9 n=1.8)
M1 c b 0 0 sw
.model sw NMOS vto=2 kp=0.1
E1 o 0 c 0 2
""")
    parts = {p.id: p for p in circuit.parts}
    assert parts['V1'].a == 'n1' and parts['V1'].value == 9
    assert parts['R1'].value == 1e6 and parts['R2'].value == pytest.approx(2.2e-3)
    assert report['renamed']['Vcc'] == 'V1' and report['renamed']['Rbig'] == 'R1'
    assert report['renamed']['E1'] == 'U1'
    assert (parts['Q1'].a, parts['Q1'].b, parts['Q1'].c) == ('c', 'b', '0')
    assert parts['Q1'].provenance == 'Imported netlist: bias'
    assert parts['D1'].value == 2 and parts['M1'].pins() == ('c', 'b', '0')
    assert (parts['U1'].a, parts['U1'].b, parts['U1'].c, parts['U1'].value) == ('c', '0', 'o', 2)
    assert parts['R3'].value == 4700


def test_preset_models_need_no_card():
    circuit, _ = parse('t\nV1 a 0 5\nD1 a b led-red\nQ1 b a 0 2n3904\n')
    assert [p.model for p in circuit.parts][1:] == ['led-red', '2n3904']


def test_bare_f_on_a_capacitor_is_femto_and_said_so():
    circuit, report = parse('t\nC1 a 0 1F\n')
    assert circuit.parts[0].value == pytest.approx(1e-15)
    assert 'femtofarads' in report['warnings'][0]


@pytest.mark.parametrize('body, message', [
    ('.include models.lib', 'directive .include is not supported'),
    ('.control\nshell ls\n.endc', 'directive .control is not supported'),
    ('X1 a b sub', 'element "X1" is not supported'),
    ('K1 L1 L2 0.99', 'element "K1" is not supported'),
    ('R1 a 0 {rval}', 'invalid number'),
    ('R1 a 0 4k7', 'invalid number'),
    ('R1 a 0 1k tc=1', 'expected one value'),
    ('R1 a 0 -5', 'Component values must be positive'),
    ('R1 a 0 1k\nr1 a 0 1k', 'is used twice'),
    ('D1 a 0 missing', 'has no .model line'),
    ('D1 a 0 m\n.model m D(level=3)', 'Unsupported or duplicate model parameter'),
    ('M1 d g s b m\n.model m NMOS(vto=1)', 'bulk tied to source'),
    ('R1 a-b 0 1', 'Unsupported node name'),
    ('* nothing', 'No supported component'),
])
def test_anything_outside_the_subset_is_refused(body, message):
    with pytest.raises(ValueError, match=message.replace('.', r'\.')):
        parse('title\n'+body+'\n')


@pytest.mark.parametrize('first', [
    'R1 a 0 1k', 'V1 in 0 9', 'Q1 c b e mine', 'D1 a k 1n4148', 'Rload out 0 1k', 'Vin in 0 dc 9',
])
def test_a_missing_title_is_not_silently_swallowed(first):
    with pytest.raises(ValueError, match='first line'):
        parse(first+'\nC1 a 0 1n\n')


@pytest.mark.parametrize('title', [
    'Common emitter stage 9 V', 'Rc low pass 1', 'R2R ladder network 8 bit',
    'Voltage divider test 2', 'Mike preamp rev 3 of 12 December', '* C:\\circuits\\fuzz.asc',
])
def test_an_ordinary_title_is_accepted(title):
    circuit, report = parse(title+'\nC1 a 0 1n\n')
    assert report['components'] == 1 and report['title']


def test_import_is_revision_checked_and_undoable(tmp_path, monkeypatch):
    from app import main
    from app.persistence import Store
    monkeypatch.setattr(main, 'store', Store(tmp_path))
    with TestClient(app, headers={'Authorization': 'Bearer '+token}) as client:
        before = client.post('/api/state', json={}).json()
        rev = before['revision']
        stale = client.post('/api/import_netlist', json={'revision': rev+1, 'text': RC})
        assert stale.status_code == 409
        bad = client.post('/api/import_netlist', json={'revision': rev, 'text': 't\nX1 a b s\n'})
        assert bad.status_code == 422 and 'Line 2' in bad.json()['error']
        assert client.post('/api/state', json={}).json() == before
        done = client.post('/api/import_netlist', json={'revision': rev, 'text': RC})
        assert done.status_code == 200, done.text
        assert done.json()['report']['components'] == 3
        assert client.post('/api/validate', json={'revision': rev+1}).status_code == 200
        undone = client.post('/api/undo', json={'revision': rev+1})
        assert undone.json()['circuit'] == before['circuit']


def test_the_dc_value_is_kept_wherever_it_is_written():
    for fields in ('DC 5 AC 1', 'AC 1 DC 5', '5 AC 1', 'SIN(0 1 1k) DC 5'):
        circuit, _ = parse(f't\nV1 in 0 {fields}\nR1 in 0 1k\n')
        assert circuit.parts[0].value == 5, fields
    circuit, _ = parse('t\nV1 in 0 AC 1\nR1 in 0 1k\n')
    assert circuit.parts[0].value == 0
