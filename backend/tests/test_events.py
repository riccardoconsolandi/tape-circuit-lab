"""The minimum events of specification section 15 on the detailed stream."""
import os
import secrets
import tempfile

from fastapi.testclient import TestClient

tmp = tempfile.TemporaryDirectory()
os.environ.setdefault('TAPE_DATA', tmp.name)
os.environ.setdefault('TAPE_TOKEN', secrets.token_hex())

from app.change_events import DETAIL_ONLY, changes  # noqa: E402
from app.core import Circuit, lowpass  # noqa: E402
from app.main import app, token  # noqa: E402
from app.persistence import Store  # noqa: E402

NETLIST = '''Clipper
V1 in 0 1
R1 in out 1k
D1 out 0 mine
.model mine D(is=1e-9 n=1.6)
.end
'''


def drain(ws, last):
    """Read messages up to and including the event `last`."""
    seen = []
    while True:
        seen.append(ws.receive_json())
        if seen[-1].get('event') == last:
            return seen


def test_differences_name_the_parts():
    before = lowpass()
    data = before.model_dump()
    data['parts'] = [data['parts'][0], dict(data['parts'][1], value=22000),
                     dict(id='R7', a='out', b='0', value=5)]
    events = dict(changes(before, Circuit.model_validate(data), 'replace'))
    assert events['component.added'] == {'components': ['R7']}
    assert events['component.updated'] == {'components': ['R1']}
    assert events['component.removed'] == {'components': ['C1']}
    assert 'model.imported' not in events
    assert changes(before, before, 'value') == [('circuit.revision.created', {})]


def test_every_listed_event_reaches_the_detailed_stream(tmp_path, monkeypatch):
    from app import main
    monkeypatch.setattr(main, 'store', Store(tmp_path))
    with TestClient(app, headers={'Authorization': 'Bearer '+token}) as client:
        def call(op, **payload):
            response = client.post('/api/'+op, json=payload)
            assert response.status_code == 200, response.text
            return response.json()

        with client.websocket_connect('/ws/events') as ws, client.websocket_connect('/events') as plain:
            assert ws.receive_json()['revision'] == 0 and plain.receive_json()['revision'] == 0

            call('import_netlist', revision=0, text=NETLIST)
            seen = drain(ws, 'model.imported')
            names = [m['event'] for m in seen]
            assert names[:2] == ['circuit.updated', 'circuit.revision.created']
            assert {'component.added', 'component.updated', 'component.removed'} <= set(names)
            assert seen[-1]['components'] == ['D1'] and seen[-1]['revision'] == 1
            # The editor's stream stays one short message for one change.
            assert plain.receive_json() == {'revision': 1}

            call('undo', revision=1)
            names = [m['event'] for m in drain(ws, 'component.removed')]
            assert 'model.imported' not in names
            call('redo', revision=2)
            drain(ws, 'component.removed')

            call('simulate', revision=3, mode='zout', probe='out')
            names = [m['event'] for m in drain(ws, 'analysis.completed')]
            assert names == ['simulation.started', 'simulation.completed', 'analysis.completed']

            # A single solve ends with simulation.completed alone.
            call('simulate', revision=3, mode='op', probe='out')
            call('value', revision=3, id='R1', value=2000)
            names = [m['event'] for m in drain(ws, 'component.updated')]
            assert names == ['simulation.started', 'simulation.completed', 'circuit.updated',
                             'circuit.revision.created', 'component.updated']
    assert 'analysis.completed' in DETAIL_ONLY
