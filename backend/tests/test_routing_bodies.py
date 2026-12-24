"""Generated links avoid bodies when another free hole of the net allows it."""
import pytest

from app.demos import demo
from app.physical.connectivity import intended, contacts, Conductors
import app.physical.routing as routing
from app.physical.routing import body, generate, through


def crossings(board):
    areas = {i: body(board, p) for i, p in board['placements'].items() if not p['external']}
    return [(link, i) for link in board['jumpers'] for i, area in areas.items()
            if through(board['holes'][link[0]], board['holes'][link[1]], area)]


def test_through_ignores_contact_with_the_edge():
    area = (0, 0, 2, 2)
    assert through((-1, 1), (3, 1), area)
    assert through((1, 1), (1, 5), area)
    assert not through((-1, 2), (3, 2), area)
    assert not through((0, -1), (0, 3), area)
    assert not through((3, 0), (5, 2), area)


@pytest.mark.parametrize('kind', ['perfboard', 'stripboard', 'breadboard'])
@pytest.mark.parametrize('name', ['rc', 'bjt', 'clip', 'fuzz', 'pot'])
def test_generated_links_keep_the_nets(name, kind):
    circuit = demo(name)
    board = generate(circuit, None, {'kind': kind, 'timeout': 10})
    graph, nets = Conductors(board), intended(circuit)
    found = {}
    for terminal, hole in contacts(board).items():
        found.setdefault(graph.root(hole), set()).add(nets[terminal])
    assert all(len(labels) == 1 for labels in found.values())
    print(name, kind, len(board['jumpers']), crossings(board))


@pytest.mark.parametrize('name', ['bjt', 'fuzz'])
@pytest.mark.parametrize('kind', ['perfboard', 'stripboard'])
def test_fewer_links_cross_a_body(name, kind, monkeypatch):
    clear = len(crossings(generate(demo(name), None, {'kind': kind, 'timeout': 10})))
    monkeypatch.setattr(routing, 'DETOUR', 0)
    direct = len(crossings(generate(demo(name), None, {'kind': kind, 'timeout': 10})))
    print('CROSS', name, kind, direct, '->', clear)
    assert clear <= direct
