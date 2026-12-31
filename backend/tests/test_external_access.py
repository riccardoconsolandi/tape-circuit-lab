"""The external credential is separate, scoped, revocable and never disclosed."""
import asyncio
import json
import math
import os
import shlex
import time

import httpx
import pytest
from starlette.testclient import TestClient
from starlette.websockets import WebSocketDisconnect

import test_api  # noqa: F401  prepares the private session environment
from app import access as access_module, bridge, main
from app.persistence import Store


@pytest.fixture
def client(tmp_path, monkeypatch):
    monkeypatch.setattr(main, 'store', Store(tmp_path/'data'))
    monkeypatch.setenv('TAPE_PORT', '8765')
    path = tmp_path/'.external-access'
    monkeypatch.setattr(main, 'access', access_module.ExternalAccess(main.TOOLS, path))
    with TestClient(main.app) as c:
        c.path = path
        yield c


def post(client, op, token=main.token, headers=None, **payload):
    return client.post('/api/v1/'+op, json=payload,
                       headers={'Authorization': 'Bearer '+token, **(headers or {})})


def turn_on(client, mode='edit'):
    reply = post(client, 'external_access', action='enable', mode=mode)
    assert reply.status_code == 200, reply.text
    return reply, json.loads(client.path.read_text())['token']


def test_every_named_read_tool_exists():
    # A misspelt name would silently deny a documented read command.
    assert access_module.READ_TOOLS - {'propose_board_cut'} <= set(main.TOOLS) | {
        'get_power_consumption', 'get_component_dissipation', 'simulate_physical'}


def test_off_by_default_and_internal_session_unaffected(client):
    assert post(client, 'external_access').json()['enabled'] is False
    assert not client.path.exists()
    assert post(client, 'state', token='0'*64).status_code == 401
    assert post(client, 'state').status_code == 200


def test_separate_owner_only_credential_is_never_returned(client):
    reply, token = turn_on(client)
    assert token != main.token and token not in reply.text and main.token not in reply.text
    assert client.path.stat().st_mode & 0o777 == 0o600
    assert post(client, 'state', token=token).status_code == 200
    exported = post(client, 'export', revision=0).text + post(client, 'state').text
    assert token not in exported and main.token not in exported


def test_disable_revokes_immediately_and_editor_keeps_working(client):
    _, token = turn_on(client)
    assert post(client, 'external_access', action='disable').json()['enabled'] is False
    assert not client.path.exists()
    assert post(client, 'state', token=token).status_code == 401
    assert post(client, 'value', revision=0, id='R1', value=20000).status_code == 200


def test_enabling_again_rotates_the_credential(client):
    _, old = turn_on(client)
    _, new = turn_on(client)
    assert old != new
    assert post(client, 'state', token=old).status_code == 401
    assert post(client, 'state', token=new).status_code == 200


def test_read_mode_measures_but_cannot_edit(client):
    _, token = turn_on(client, 'read')
    ran = post(client, 'simulate', token=token, revision=0, mode='op', probe='out')
    assert ran.status_code == 200 and abs(ran.json()['rows'][0][1]-1) < 1e-6
    for op, body in [('value', dict(id='R1', value=1)), ('undo', {}), ('save', dict(name='x')),
                     ('create_physical_layout', dict(kind='perfboard')), ('add_jumper', {})]:
        assert post(client, op, token=token, revision=0, **body).status_code == 403, op
    assert post(client, 'state').json()['revision'] == 0


def editor_analysis(client):
    return post(client, 'state', analysis_since='').json().get('external_analysis')


def test_external_analysis_is_automatic_and_private(client, monkeypatch):
    _, credential = turn_on(client, 'read')
    monkeypatch.delenv('TAPE_TOKEN')
    monkeypatch.setenv('TAPE_EXTERNAL_FILE', str(client.path))
    monkeypatch.setattr(bridge, 'transport', httpx.ASGITransport(app=main.app))
    before = post(client, 'state').json()
    answer = asyncio.run(bridge.ask('calculate_gain',
                                   dict(revision=0, probe='out', frequency=1000)))
    assert answer['status'] == 200
    shown = editor_analysis(client)
    expected = 1 / math.hypot(1, 2 * math.pi * 1000 * 10000 * 1e-7)
    assert shown['operation'] == 'calculate_gain'
    assert shown['measurement']['gain'] == pytest.approx(expected, rel=1e-5)
    assert shown['result']['rows'][0][1] == pytest.approx(expected, rel=1e-5)
    assert 'external_analysis' not in post(client, 'state', analysis_since=shown['id']).json()
    assert 'external_analysis_id' not in post(
        client, 'state', token=credential, analysis_since='').json()
    after = post(client, 'state').json()
    assert (after['revision'], after['circuit']) == (before['revision'], before['circuit'])
    assert post(client, 'simulate', revision=0, mode='op', probe='out').status_code == 200
    assert editor_analysis(client)['id'] == shown['id']
    failed = post(client, 'simulate', token=credential, revision=0, mode='ac', probe='missing')
    assert failed.status_code == 422
    assert editor_analysis(client)['error'] == failed.json()['error']
    stale = post(client, 'simulate', token=credential, revision=-1, mode='op', probe='out')
    assert stale.status_code == 409
    assert editor_analysis(client)['error'] == stale.json()['error']
    post(client, 'external_access', action='disable')
    assert editor_analysis(client) is None
    assert post(client, 'simulate', token=credential, revision=0, mode='op', probe='out').status_code == 401
    assert editor_analysis(client) is None


def test_named_background_analysis_appears_without_polling_the_job(client, monkeypatch):
    events = []
    notify = main.notify

    def observe(event, *args, **kwargs):
        events.append(event)
        notify(event, *args, **kwargs)

    monkeypatch.setattr(main, 'notify', observe)
    _, credential = turn_on(client)
    started = post(client, 'run_ac_analysis', token=credential, revision=0, probe='out')
    assert started.status_code == 200, started.text
    for _ in range(100):
        shown = editor_analysis(client)
        if shown:
            break
        time.sleep(.02)
    assert shown and shown['operation'] == 'run_ac_analysis'
    assert shown['result']['mode'] == 'ac'
    assert 'external_analysis.updated' in events
    # Explicit presentation still uses the original permission and job checks.
    reply = post(client, 'show_plot', token=credential, revision=0, job=started.json()['job'])
    assert reply.status_code == 200, reply.text
    assert reply.json()['presentation']['job'] == started.json()['job']
    post(client, 'value', revision=0, id='R1', value=20000)
    assert editor_analysis(client) is None
    failed = post(client, 'run_ac_analysis', token=credential, revision=1, probe='missing')
    assert failed.status_code == 200
    for _ in range(100):
        shown = editor_analysis(client)
        if shown:
            break
        time.sleep(.02)
    assert shown and shown['error'] and shown['result'] is None


def test_as_wired_and_power_analyses_publish_measurements(client):
    _, credential = turn_on(client)
    layout = post(client, 'generate_perfboard_layout', revision=0)
    assert layout.status_code == 200, layout.text
    revision = layout.json()['revision']
    response = post(client, 'simulate_physical', token=credential, revision=revision,
                    kind='perfboard', mode='op', probe='out')
    assert response.status_code == 200, response.text
    shown = editor_analysis(client)
    assert shown['board'] == 'perfboard'
    assert shown['result']['rows'][0][2] == pytest.approx(1)
    response = post(client, 'get_power_consumption', token=credential, revision=revision,
                    probe='out', options=dict(amplitude=1, frequency=1000, stop=.01))
    assert response.status_code == 200, response.text
    shown = editor_analysis(client)
    assert shown['operation'] == 'get_power_consumption'
    assert shown['result']['mode'] == 'power'
    assert shown['result']['metrics'] == response.json()['metrics']


def test_report_without_plot_rows_is_published(client):
    _, credential = turn_on(client, 'read')
    reply = post(client, 'calculate_transfer_function', token=credential,
                 revision=0, probe='out')
    assert reply.status_code == 200, reply.text
    shown = editor_analysis(client)
    assert shown['result']['mode'] == 'symbolic'
    assert shown['result']['expression'] == reply.json()['expression']


@pytest.mark.parametrize('op', ['external_access', 'save_file', 'save_probe_layout', 'probe_layout', 'nonsense'])
def test_external_client_cannot_reach_editor_only_operations(client, op):
    _, token = turn_on(client)
    assert post(client, op, token=token, action='enable', mode='edit').status_code == 403


@pytest.mark.parametrize('headers', [{'Origin': 'http://127.0.0.1'}, {'Host': 'evil.example:8765'}])
def test_browser_origin_and_rebound_host_are_refused(client, headers):
    _, token = turn_on(client)
    assert post(client, 'state', token=token, headers=headers).status_code == 401
    assert post(client, 'state', headers=headers).status_code == 401


def test_revoking_closes_event_streams_of_external_clients_only(client):
    _, token = turn_on(client)
    ext = {'Authorization': 'Bearer '+token}
    own = {'Authorization': 'Bearer '+main.token}
    with client.websocket_connect('/events', headers=own) as inside:
        inside.receive_json()
        with client.websocket_connect('/events', headers=ext) as outside:
            outside.receive_json()
            post(client, 'external_access', action='disable')
            with pytest.raises(WebSocketDisconnect):
                outside.receive_json()
        post(client, 'value', revision=0, id='R1', value=20000)
        assert inside.receive_json()['revision'] == 1
    with pytest.raises(WebSocketDisconnect):
        with client.websocket_connect('/events', headers=ext):
            pass


def test_revoking_stops_jobs_started_by_the_external_client(client):
    _, token = turn_on(client)
    started = post(client, 'start', token=token, revision=0, mode='monte', probe='out',
                   options=dict(part='R1', tolerance=.1, steps=100, seed=1))
    assert started.status_code == 200, started.text
    own = post(client, 'start', revision=0, mode='op', probe='out').json()['job']
    assert post(client, 'job', token=token, job=own).status_code == 422
    post(client, 'external_access', action='disable')
    for _ in range(200):
        status = post(client, 'job', job=started.json()['job']).json()['status']
        if status != 'running':
            break
        time.sleep(.05)
    assert status == 'cancelled'


def test_activity_log_has_no_payload_and_conflicts_are_reported(client):
    _, token = turn_on(client)
    post(client, 'value', token=token, revision=0, id='R1', value=20000)
    assert post(client, 'value', token=token, revision=0, id='R1', value=1).status_code == 409
    recent = post(client, 'external_access').json()['recent']
    assert [(r['operation'], r['status']) for r in recent] == [('value', 409), ('value', 200)]
    assert set(recent[0]) == {'operation', 'status', 'revision', 'detail', 'time'}
    # Which part changed and why a call failed, never the value that was sent.
    assert [r['detail'] for r in recent] == ['Revision conflict. Refresh and retry.', '~R1']
    assert '20000' not in str(recent)


def test_adapter_reads_the_switch_on_every_call(client, monkeypatch):
    monkeypatch.delenv('TAPE_TOKEN')
    monkeypatch.setenv('TAPE_EXTERNAL_FILE', str(client.path))
    monkeypatch.setattr(bridge, 'transport', httpx.ASGITransport(app=main.app))

    def call():
        return asyncio.run(bridge.circuit('state', {}))
    off = call()
    assert off['status'] == 401 and 'External access' in off['data']['error']
    turn_on(client)
    assert call()['status'] == 200
    post(client, 'external_access', action='disable')
    assert call()['status'] == 401


def test_adapter_refuses_links_and_readable_files(tmp_path):
    real = tmp_path/'real'
    real.write_text(json.dumps(dict(port=1, token='a'*64)))
    real.chmod(0o644)
    with pytest.raises(PermissionError):
        access_module.read_credentials(real)
    real.chmod(0o600)
    assert access_module.read_credentials(real) == (1, 'a'*64)
    link = tmp_path/'link'
    os.symlink(real, link)
    with pytest.raises(PermissionError):
        access_module.read_credentials(link)


def test_client_settings_are_the_same_on_every_mac(client, tmp_path, monkeypatch):
    home = tmp_path/"a user's home"
    monkeypatch.setenv('HOME', str(home))
    monkeypatch.setenv('TAPE_MCP_COMMAND', "/Some Place/It's here/Start.command")
    monkeypatch.setenv('TAPE_SESSION_ROOT', '/Some Place/state')
    line = post(client, 'external_access').json()['adapter']
    assert line == 'exec "$HOME/Library/Application Support/TAPE Circuit Lab/mcp"'
    launcher = access_module.client_launcher()
    assert not launcher.exists()  # nothing is written until the user turns access on
    _, token = turn_on(client)
    text = launcher.read_text()
    assert launcher.stat().st_mode & 0o777 == 0o700
    assert token not in text and main.token not in text
    assert shlex.split(text.splitlines()[-1]) == ['exec', "/Some Place/It's here/Start.command", '--mcp']


def working(client):
    return post(client, 'state').json()['assistant_working']


def test_activity_follows_requests_and_the_declaration(client, monkeypatch):
    now = [1000.]
    monkeypatch.setattr(main.access, 'clock', lambda: now[0])
    _, token = turn_on(client, 'read')
    assert working(client) is False
    # A request alone holds the indicator for the quiet time.
    post(client, 'state', token=token)
    now[0] += access_module.QUIET_SECONDS - 1
    assert working(client) is True
    now[0] += 2
    assert working(client) is False
    # A declared task survives a long pause, until the client says it is done.
    assert post(client, 'set_agent_activity', token=token, working=True).status_code == 200
    now[0] += access_module.DECLARED_SECONDS - 1
    assert working(client) is True
    assert post(client, 'set_agent_activity', token=token, working=False).status_code == 200
    assert working(client) is False
    assert post(client, 'set_agent_activity', token=token, working='yes').status_code == 422
    # A client that vanishes is forgotten, and switching access off clears it at once.
    post(client, 'set_agent_activity', token=token, working=True)
    now[0] += access_module.DECLARED_SECONDS + 1
    assert working(client) is False
    post(client, 'set_agent_activity', token=token, working=True)
    post(client, 'external_access', action='disable')
    assert working(client) is False


def test_the_step_is_shown_while_the_client_works(client, monkeypatch):
    now = [1000.]
    monkeypatch.setattr(main.access, 'clock', lambda: now[0])
    _, token = turn_on(client, 'read')

    def say(**data):
        return post(client, 'set_agent_activity', token=token, **data)

    def step():
        return post(client, 'state').json()['assistant_step']
    with client.websocket_connect('/events', headers={'Authorization': 'Bearer '+main.token}) as ws:
        ws.receive_json()
        assert say(working=True, step=' Checking\nthe  bias ', index=2, total=5).status_code == 200
        assert ws.receive_json()['event'] == 'assistant.updated'
    assert step() == {'text': 'Checking the bias', 'index': 2, 'total': 5}
    for wrong in (dict(step='x'*81), dict(step=''), dict(step=3), dict(index=1, total=2), dict(step='a', index=1),
                  dict(step='a', index=3, total=2), dict(step='a', index=True, total=2)):
        assert say(working=True, **wrong).status_code == 422, wrong
    assert step()['text'] == 'Checking the bias', 'a refused call changes nothing'
    # It is free text: it is not copied to the list of requests.
    assert 'bias' not in str(post(client, 'external_access').json())
    now[0] += access_module.DECLARED_SECONDS + 1
    assert step() is None
    say(working=True, step='Again')
    say(working=False)
    assert step() is None
    say(working=True, step='Again')
    post(client, 'external_access', action='disable')
    assert step() is None


def test_second_edit_on_one_revision_is_refused_not_overwritten(client):
    _, token = turn_on(client)
    assert post(client, 'value', token=token, revision=0, id='R1', value=20000).status_code == 200
    assert post(client, 'value', revision=0, id='C1', value=1e-6).status_code == 409
    parts = {p['id']: p['value'] for p in post(client, 'state').json()['circuit']['parts']}
    assert parts['R1'] == 20000 and parts['C1'] == 1e-7


def test_presentation_is_read_without_a_revision(client):
    _, token = turn_on(client, 'read')
    assert post(client, 'get_presentation', token=token).status_code == 200


def test_every_board_tool_says_what_it_accepts():
    from app.tool_fields import FIELDS
    assert set(FIELDS) == set(main.TOOLS)
