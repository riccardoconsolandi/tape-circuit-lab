import os
import secrets
import tempfile

import pytest
from starlette.testclient import TestClient

tmp = tempfile.TemporaryDirectory()
os.environ.setdefault('TAPE_DATA', tmp.name)
os.environ.setdefault('TAPE_TOKEN', secrets.token_hex())
from app.core import Circuit, Part, lowpass
from app.demos import NAMES, demo
from app.main import app, token
from app.presentation import Presentation, signal_path


def emitter_stage():
    return Circuit(parts=[Part(**p) for p in (
        dict(id='V1', a='in', b='0', value=.1),
        dict(id='V2', a='vcc', b='0', value=9),
        dict(id='C1', a='in', b='base', value=1e-6),
        dict(id='R1', a='vcc', b='base', value=1e5),
        dict(id='R2', a='base', b='0', value=1e4),
        dict(id='Q1', a='col', b='base', c='emit', value=1),
        dict(id='R3', a='vcc', b='col', value=4700),
        dict(id='R4', a='emit', b='0', value=1000),
        dict(id='C2', a='col', b='out', value=1e-6),
        dict(id='R5', a='out', b='0', value=1e5),
        dict(id='R6', a='col', b='stub', value=10))])


def test_the_path_skips_ground_supply_and_dead_ends():
    assert signal_path(lowpass(), 'out') == ['V1', 'R1']
    assert signal_path(emitter_stage(), 'out') == ['V1', 'C1', 'Q1', 'C2']
    assert signal_path(emitter_stage(), 'in') == ['V1']


def test_parallel_and_feedback_branches_are_both_on_the_path():
    circuit = Circuit(parts=[Part(**p) for p in (
        dict(id='V1', a='in', b='0', value=1),
        dict(id='R1', a='in', b='x', value=1), dict(id='R2', a='x', b='out', value=1),
        dict(id='C1', a='in', b='out', value=1e-9), dict(id='R3', a='out', b='0', value=1))])
    assert signal_path(circuit, 'out') == ['V1', 'R1', 'R2', 'C1']


@pytest.mark.parametrize('name', list(NAMES))
def test_every_example_gives_a_path_or_a_clear_refusal(name):
    circuit = demo(name)
    for probe in circuit.nodes():
        try:
            found = signal_path(circuit, probe)
        except ValueError as error:
            assert 'signal' in str(error).lower() or 'source' in str(error).lower() or 'Probe' in str(error)
        else:
            assert len(found) == len(set(found))


def test_commands_change_only_what_is_shown():
    shown, circuit = Presentation(), lowpass()
    state, changed = shown.command('highlight_signal_path', dict(probe='out'), circuit)
    assert changed and state['parts'] == ['V1', 'R1'] and state['seq'] == 1
    assert shown.command('show_equations', {}, circuit)[0]['show'] == 'equations'
    assert shown.command('highlight_net', dict(net='out'), circuit)[0]['net'] == 'out'
    assert shown.command('get_presentation', {}, circuit)[1] is False
    state = shown.command('set_presentation_mode', dict(active=False), circuit)[0]
    assert state['parts'] == [] and state['net'] is None and state['show'] is None
    with pytest.raises(ValueError, match='Unknown component'):
        shown.command('highlight_component', dict(id='R9'), circuit)
    shown.command('highlight_component', dict(id='R1'), circuit)
    assert shown.view(Circuit(parts=[]))['parts'] == [], 'a removed part is not reported'


def test_the_api_announces_a_command_without_a_new_revision(tmp_path, monkeypatch):
    from app import main
    from app.persistence import Store
    monkeypatch.setattr(main, 'store', Store(tmp_path))
    monkeypatch.setattr(main, 'presentation', Presentation())
    with TestClient(app, headers={'Authorization': 'Bearer '+token}) as client:
        before = client.post('/api/state', json={}).json()
        rev = before['revision']
        with client.websocket_connect('/ws/events', headers={'Authorization': 'Bearer '+token}) as ws:
            assert ws.receive_json() == {'revision': rev}
            done = client.post('/api/highlight_component', json={'revision': rev, 'id': 'R1'})
            assert done.status_code == 200, done.text
            assert ws.receive_json()['event'] == 'presentation.updated'
        read = client.post('/api/get_presentation', json={'revision': rev}).json()
        assert read['presentation']['parts'] == ['R1']
        stale = client.post('/api/highlight_net', json={'revision': rev+1, 'net': 'out'})
        assert stale.status_code == 409
        assert client.post('/api/state', json={}).json() == before


def test_the_editor_stream_is_told_about_a_presentation_change(tmp_path, monkeypatch):
    from app import main
    from app.persistence import Store
    monkeypatch.setattr(main, 'store', Store(tmp_path))
    monkeypatch.setattr(main, 'presentation', Presentation())
    with TestClient(app, headers={'Authorization': 'Bearer '+token}) as client:
        rev = client.post('/api/state', json={}).json()['revision']
        with client.websocket_connect('/events', headers={'Authorization': 'Bearer '+token}) as ws:
            assert ws.receive_json() == {'revision': rev}
            client.post('/api/highlight_net', json={'revision': rev, 'net': 'out'})
            assert ws.receive_json() == {'revision': rev, 'event': 'presentation.updated'}
        assert client.post('/api/get_presentation', json={'revision': rev}).json()['presentation']['last'] == 'highlight_net'


def test_highlights_go_with_undo_and_with_the_access(tmp_path, monkeypatch):
    from app import main
    from app.access import ExternalAccess
    from app.persistence import Store
    monkeypatch.setattr(main, 'store', Store(tmp_path))
    monkeypatch.setattr(main, 'presentation', Presentation())
    monkeypatch.setattr(main, 'access', ExternalAccess(main.TOOLS, tmp_path/'external'))
    with TestClient(app, headers={'Authorization': 'Bearer '+token}) as client:
        def call(op, **body):
            reply = client.post('/api/'+op, json=body)
            assert reply.status_code == 200, reply.text
            return reply.json()

        rev = call('state')['revision']
        rev = call('value', revision=rev, id='R1', value=2000)['revision']

        def shown():
            return call('get_presentation', revision=call('state')['revision'])['presentation']

        call('highlight_component', revision=rev, id='R1')
        rev = call('undo', revision=rev)['revision']
        assert shown()['parts'] == [] and shown()['last'] == 'clear'

        for action in ('enable', 'disable'):
            call('highlight_net', revision=rev, net='out')
            call('external_access', action=action)
            assert shown()['net'] is None, action
        call('highlight_net', revision=rev, net='out')
        call('external_access', action='status')
        assert shown()['net'] == 'out', 'asking the status changes nothing'


def test_a_new_drawing_drops_the_highlight_and_a_new_value_keeps_it(tmp_path, monkeypatch):
    from app import main
    from app.persistence import Store
    monkeypatch.setattr(main, 'store', Store(tmp_path))
    monkeypatch.setattr(main, 'presentation', Presentation())
    with TestClient(app, headers={'Authorization': 'Bearer '+token}) as client:
        def call(op, **body):
            reply = client.post('/api/'+op, json=body)
            assert reply.status_code == 200, reply.text
            return reply.json()

        def revision():
            return call('state')['revision']

        def ask():
            call('highlight_component', revision=revision(), id='R1')

        def shown():
            return call('get_presentation', revision=revision())['presentation']['parts']

        call('example', revision=revision(), name='rc')
        ask()
        call('value', revision=revision(), id='R1', value=2200)
        assert shown() == ['R1'], 'a value leaves the drawing as it is'
        for op, body in (('example', dict(name='rc')), ('create', {}),
                         ('import_netlist', dict(text='t\nV1 in 0 1\nR1 in 0 1k\n'))):
            if op == 'create':
                ask()
                call(op, revision=revision())
            else:
                call('example', revision=revision(), name='rc')
                ask()
                call(op, revision=revision(), **body)
            assert call('get_presentation', revision=revision())['presentation']['parts'] == [], op
        call('example', revision=revision(), name='rc')
        ask()
        call('transaction', revision=revision(), edits=[
            dict(op='add', part=dict(id='R7', a='out', b='0', value=1000))])
        assert shown() == [], 'new wiring is another drawing'


def test_a_view_is_opened_only_when_it_exists():
    shown, circuit = Presentation(), lowpass()
    assert shown.command('open_view', dict(view='simulation'), circuit)[0]['view'] == 'simulation'
    for view in ('breadboard', 'assembly'):
        with pytest.raises(ValueError, match='make one first'):
            shown.command('open_view', dict(view=view), circuit)
    with pytest.raises(ValueError, match='Unknown view'):
        shown.command('open_view', dict(view='settings'), circuit)
    board = circuit.model_copy(update={'layouts': {'breadboard': {}}})
    assert shown.command('open_view', dict(view='breadboard'), board)[0]['view'] == 'breadboard'
    assert shown.command('show_plot', {}, circuit)[0]['view'] is None


def test_the_plot_of_a_job_belongs_to_the_current_revision(tmp_path, monkeypatch):
    from app import main
    from app.persistence import Store
    monkeypatch.setattr(main, 'store', Store(tmp_path))
    monkeypatch.setattr(main, 'presentation', Presentation())
    with TestClient(app, headers={'Authorization': 'Bearer '+token}) as client:
        def send(op, **body):
            return client.post('/api/'+op, json=body)
        rev = send('state').json()['revision']
        done = send('simulate', revision=rev, mode='ac', probe='out').json()
        assert send('job', job=done['job']).json()['result']['rows'] == done['rows']
        state = send('show_plot', revision=rev, job=done['job']).json()['presentation']
        assert state['job'] == done['job'] and state['show'] == 'plot'
        assert send('show_plot', revision=rev).json()['presentation']['job'] is None
        for wrong in ('0'*32, 7):
            assert send('show_plot', revision=rev, job=wrong).status_code == 422
        symbolic = send('simulate', revision=rev, mode='symbolic', probe='out').json()['job']
        assert send('show_plot', revision=rev, job=symbolic).status_code == 422
        rev = send('value', revision=rev, id='R1', value=2000).json()['revision']
        late = send('show_plot', revision=rev, job=done['job'])
        assert late.status_code == 422 and 'again' in late.json()['error']
