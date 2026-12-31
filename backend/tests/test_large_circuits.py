"""Circuits of several sizes solve, and net names that ngspice reads as words stay readable."""
import pytest

from app.core import Circuit, Part
from app.engine import readable, trouble
from app.spice import simulate


def ladder(stages):
    """A source followed by RC stages loaded to ground: every stage adds a net."""
    parts = [Part(id='V1', a='n0', b='0', value=1)]
    for i in range(stages):
        parts += [Part(id=f'R{2*i+1}', a=f'n{i}', b=f'n{i+1}', value=100),
                  Part(id=f'R{2*i+2}', a=f'n{i+1}', b='0', value=1e6),
                  Part(id=f'C{i+1}', a=f'n{i+1}', b='0', value=1e-10)]
    return Circuit(parts=parts)


@pytest.mark.parametrize('stages', [3, 40, 200])
def test_every_size_solves(stages):
    circuit, out = ladder(stages), f'n{stages}'
    op = simulate(circuit, 'op', out)
    volts = dict(zip(op['nodes'], op['rows'][0][1:], strict=True))
    assert 0 < volts[out] < volts['n1'] <= 1
    assert simulate(circuit, 'ac', out, {'start': 10, 'stop': 1000})['rows']
    assert simulate(circuit, 'tran', out, {'stop': 1e-3, 'maxstep': 1e-5})['rows']
    assert simulate(circuit, 'noise', out, {'start': 10, 'stop': 1000})['rows']


@pytest.mark.parametrize('name', ['le', 'lt', 'gt', 'ge', 'eq', 'ne', 'and', 'or', 'not'])
def test_a_net_named_like_an_operator(name):
    circuit = Circuit(parts=[Part(id='V1', a='in', b='0', value=2),
                             Part(id='R1', a='in', b=name, value=1000),
                             Part(id='R2', a=name, b='0', value=1000)])
    op = simulate(circuit, 'op', name)
    assert dict(zip(op['nodes'], op['rows'][0][1:], strict=True))[name] == pytest.approx(1)
    assert simulate(circuit, 'ac', name)['rows'][0][1] == pytest.approx(.5)
    assert simulate(circuit, 'tran', name, {'stop': 1e-4, 'maxstep': 1e-6})['rows']
    # Noise of two equal resistors: the noise card keeps the bare name, quoted it would read zero.
    assert simulate(circuit, 'noise', name)['rows'][0][1] == pytest.approx(2.87e-9, rel=.02)


def test_reserved_and_located_messages():
    assert 'v("le","in")' in readable('t\n.control\nwrdata data v(le,in)\n.endc')
    with pytest.raises(ValueError, match='Rename'):
        readable('t\n.control\nwrdata data v(all)\n.endc')
    assert trouble('doAnalyses: trouble with node "cmp"\n') == ' Trouble at node cmp.'
    assert trouble('nothing here') == ''
