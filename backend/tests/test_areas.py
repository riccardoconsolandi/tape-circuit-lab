"""Areas group the drawing: saved with the project, without electrical meaning."""
import test_api  # noqa: F401  prepares the private session environment
from app.areas import holds, members
from app.arrange import arrange
from app.core import Circuit

from test_external_access import client, post, turn_on  # noqa: F401


def test_areas_are_made_read_and_removed(client):  # noqa: F811
    _, token = turn_on(client)
    state = post(client, 'state').json()
    assert 'areas' not in state['circuit']
    made = post(client, 'set_area', token=token, revision=0, name='Filtro', parts=['R1', 'C1'], color='green')
    assert made.status_code == 200, made.text
    listed = post(client, 'list_areas', token=token).json()['areas']
    assert listed[0]['name'] == 'Filtro' and {'R1', 'C1'} <= set(listed[0]['parts'])
    assert 'out' in listed[0]['nets']
    rev = made.json()['revision']
    changed = post(client, 'set_area', token=token, revision=rev, name='Filtro', border='dashed',
                   rename_to='Passa-basso').json()
    area = changed['circuit']['areas'][0]
    assert (area['name'], area['border'], area['color']) == ('Passa-basso', 'dashed', 'green')
    rev = changed['revision']
    assert post(client, 'set_area', token=token, revision=rev, name='Vuota').status_code == 422
    assert post(client, 'remove_area', token=token, revision=rev, name='no').status_code == 422
    gone = post(client, 'remove_area', token=token, revision=rev, name='Passa-basso').json()
    assert 'areas' not in gone['circuit']


def test_tidying_keeps_the_parts_of_an_area_together():
    def part(id, a, b, x, y):
        return dict(id=id, a=a, b=b, value=1000, x=x, y=y)
    circuit = Circuit(parts=[part('V1', 'in', '0', 100, 100), part('R1', 'in', 'mid', 900, 100),
                             part('R2', 'mid', 'out', 120, 500), part('R3', 'out', '0', 700, 520)],
                      areas=[dict(name='a', x=20, y=20, width=200, height=600),
                             dict(name='b', x=620, y=20, width=400, height=600)])
    before = {a['name']: set(a['parts']) for a in members(circuit)}
    after = arrange(circuit)
    assert {a['name']: set(a['parts']) for a in members(after)} == before
    first, second = after.areas
    assert first.x+first.width <= second.x or second.x+second.width <= first.x
    assert all(holds(first, p) or holds(second, p) for p in after.parts)
