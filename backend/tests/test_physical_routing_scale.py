"""Reproducible 21/49-part passive RC ladder routing and ngspice equivalence."""
from time import perf_counter

import pytest

from app.core import Circuit, Part
from app.demos import demo
from app.physical import execute, extracted_circuit, routing
from app.spice import simulate


def rc_ladder(stages):
    parts=[Part(id='V1',a='vin',b='0',value=1)]
    for i in range(1,stages+1):
        a='vin' if i==1 else f'n{i-1}'
        b=f'n{i}'
        parts.extend([Part(id=f'R{i}',a=a,b=b,value=1000),
                      Part(id=f'C{i}',a=b,b='0',value=1e-7)])
    return Circuit(parts=parts)


@pytest.mark.parametrize('kind',['breadboard','perfboard','stripboard'])
@pytest.mark.parametrize('stages',[10,24])
def test_route_scale(kind,stages):
    c=rc_ladder(stages)
    options={'timeout':10}
    op=f'generate_{kind}_layout'
    start=perf_counter()
    b=execute(c,{},op,options)
    elapsed=perf_counter()-start
    assert b['validation']['valid']
    assert execute(c,{},op,options)==b
    actual=extracted_circuit(c,b)
    # Pin identities and names must survive physical extraction.
    assert actual.parts==c.parts
    probe=f'n{stages}'
    assert simulate(actual,'ac',probe)['rows']==simulate(c,'ac',probe)['rows']
    assert elapsed<10
    print(f'{len(c.parts)} parts {kind} {elapsed:.4f}s {b["rows"]}x{b["cols"]} {b["cost"]}')


def test_tube_screamer_placement_scope():
    c=demo('tube_screamer')
    assert len(c.parts)==39
    # The current ideal op-amp has no supply pins. A DIP with silently absent
    # supply or second-channel terminals would give unsafe assembly instructions.
    with pytest.raises(ValueError,match='unavailable or incompatible package'):
        execute(c,{},'generate_perfboard_layout',{'timeout':10})


def test_breadboard_generation_checks_local_bodies(monkeypatch):
    circuit = rc_ladder(72)
    checks = {'overlap': 0, 'through': 0}

    def count_calls(name):
        original = getattr(routing, name)

        def counted(*args):
            checks[name] += 1
            return original(*args)

        monkeypatch.setattr(routing, name, counted)

    for name in checks:
        count_calls(name)
    board = execute(circuit, {}, 'generate_breadboard_layout', {})
    assert board['validation']['valid']
    assert extracted_circuit(circuit, board).parts == circuit.parts
    # Count exact geometry checks so scheduler contention cannot affect the budget.
    assert checks['overlap'] < 40_000
    assert checks['through'] < 45_000
