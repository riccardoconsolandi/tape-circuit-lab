"""Libraries of the person: conversions, pin mapping, includes and what is refused."""
import pytest

from app.core import Circuit, Part
from app.model_files import read
from app.spice import simulate

LETTERS = 'abcdefghijklmnopqr'

AMP = '''* made up for this test
.include "diodes.inc"
.param gain=1000
.subckt stage inp inn out vcc vee
rin inp inn 1meg
e1 mid 0 value={limit(v(inp,inn)*gain, -10, 10)}
ro mid out 100
d1 out vcc clamp
d2 vee out clamp
.ends stage
.subckt follower in out vcc vee
x1 in out out vcc vee stage
.ends
'''
DIODES = '.model clamp d(is=1e-14)\n'


def part(id, nets, **fields):
    return Part(id=id, **dict(zip(LETTERS, nets)), **fields)


def rows(text, **more):
    return {r['name']: r for r in read(dict(text=text, name='made.lib', **more))['models']}


def output(model, nets):
    circuit = Circuit(parts=[part('V1', ('in', '0'), value=1), part('V2', ('vcc', '0'), value=12),
                             part('V3', ('0', 'vee'), value=12), part('R1', ('out', '0'), value=10000),
                             part('X1', nets, value=1, model=model, provenance='test')])
    op = simulate(circuit, 'op', 'out')
    return dict(zip(op['nodes'], op['rows'][0][1:]))['out']


def test_dependencies_are_bundled_and_the_model_solves():
    follower = rows(AMP, files={'diodes.inc': DIODES})['follower']
    assert follower['problem'] == '' and follower['pins'] == ['in', 'out', 'vcc', 'vee']
    assert '.subckt stage' in follower['model'] and '.model clamp' in follower['model']
    assert any('LIMIT' in c for c in follower['changes'])
    assert output(follower['model'], ('in', 'out', 'vcc', 'vee')) == pytest.approx(1, abs=.01)


def test_pins_can_be_put_in_another_order():
    found = rows(AMP, files={'diodes.inc': DIODES}, pins={'follower': ['out', 'vee', 'vcc', 'in']})['follower']
    assert found['pins'] == ['out', 'vee', 'vcc', 'in']
    assert output(found['model'], ('out', 'vee', 'vcc', 'in')) == pytest.approx(1, abs=.01)
    wrong = rows(AMP, files={'diodes.inc': DIODES}, pins={'follower': ['out']})['follower']
    assert 'each pin once' in wrong['problem']


def test_a_missing_include_is_named_and_never_read_from_disk():
    result = read(dict(text=AMP.replace('diodes.inc', '/nowhere/absent.inc'), name='made.lib'))
    assert result['missing'] == ['absent.inc']
    assert all('Missing .model' in r['problem'] for r in result['models'])


def test_tables_and_switches_are_converted():
    text = '''.subckt gate in out
e1 out 0 table {v(in)} = (0,0) (1,5) (2,5)
s1 out 0 in 0 sw1
.model sw1 vswitch(ron=1meg roff=100meg von=5 voff=4)
.ends
'''
    found = rows(text)['gate']
    assert found['problem'] == '' and len(found['changes']) == 2
    assert output(found['model'], ('in', 'out')) == pytest.approx(5, abs=.01)


@pytest.mark.parametrize('line, reason', [
    ('a1 in out filesource', 'Element not supported: A'),
    ('v1 in 0 pwl file="points.dat"', 'reads a file'),
    ('.model m1 filesource(x=1)\nd1 in out m1', 'Model type not supported'),
    ('x1 in out gone', 'Missing subcircuit'),
])
def test_what_is_refused(line, reason):
    text = f'.subckt bad in out\nr1 in out 1k\n{line}\n.ends'
    assert reason in rows(text)['bad']['problem']
    with pytest.raises(ValueError):
        part('X1', ('in', 'out'), value=1, model=text, provenance='t')


def test_control_blocks_never_reach_the_model():
    text = '.control\necho marker\n.endc\n.subckt ok in out\nd1 in out d\n.model d d()\n.ends\n'
    result = read(dict(text=text, name='x.lib'))
    assert '.control' in result['ignored'] and 'marker' not in str(result['models'])


@pytest.mark.parametrize('text', ['* LTspice Encrypted File\n00 11 22', '.subckt a 1 2\n$CDNENCSTART\nxx\n$CDNENCFINISH',
                                  '.prot\nabc\n.unprot'])
def test_encrypted_files_are_refused(text):
    with pytest.raises(ValueError, match='encrypted'):
        read(dict(text=text, name='x.lib'))


def test_a_model_ngspice_rejects_is_reported():
    assert 'ngspice' in rows('.subckt odd in out\nr1 in out {nothing}\n.ends\n')['odd']['problem']
