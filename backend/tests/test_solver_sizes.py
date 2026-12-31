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


def test_dynamic_microphone_with_coil_inductance():
    from app.audio_parts import microphone
    plain = Part(id='G1', a='0', b='hot', c='cold', value=1, model='dynamic(z=150 sens=2e-3)')
    coil = plain.model_copy(update=dict(model='dynamic(z=150 sens=2e-3 le=0.02)'))
    assert 'le' not in microphone(plain)[1] and microphone(coil)[1]['le'] == .02
    gain = {}
    for name, part in (('plain', plain), ('coil', coil)):
        circuit = Circuit(parts=[part, Part(id='R1', a='hot', b='0', value=150),
                                 Part(id='R2', a='cold', b='0', value=150)])
        rows = simulate(circuit, 'ac', 'hot', {'start': 10, 'stop': 20000})['rows']
        gain[name] = rows[0][1], rows[-1][1]
    assert gain['plain'][1] == pytest.approx(gain['plain'][0], rel=1e-3)
    # 20 mH against 450 ohm in the loop: the corner is near 3.6 kHz.
    assert gain['coil'][1] < .25 * gain['coil'][0]


def test_smpte_intermodulation_on_a_linear_divider():
    from app.lab import analyze
    circuit = ladder(1)
    result = analyze(circuit, 'imd', 'n1', {'source': 'V1', 'frequency1': 60, 'frequency2': 7000,
                                            'amplitude': .4, 'amplitude2': .1})
    low, high = result['tones']
    assert high['amplitude'] / low['amplitude'] == pytest.approx(.25, rel=.01)
    assert result['imd_percent'] < .01
