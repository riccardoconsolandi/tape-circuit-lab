import os, tempfile, secrets
from starlette.testclient import TestClient
tmp=tempfile.TemporaryDirectory()
os.environ.update(TAPE_DATA=tmp.name,TAPE_TOKEN=secrets.token_hex())
from app.main import app,token

def test_occupied_area_api_is_revision_checked_and_read_only(tmp_path, monkeypatch):
    from app import main
    from app.persistence import Store
    monkeypatch.setattr(main, 'store', Store(tmp_path))
    with TestClient(app, headers={'Authorization': 'Bearer '+token}) as client:
        state = client.post('/api/state', json={}).json()
        revision = state['revision']
        made = client.post('/api/create_physical_layout', json={
            'revision': revision, 'kind': 'perfboard', 'rows': 20, 'cols': 20})
        assert made.status_code == 200, made.text
        revision = made.json()['revision']
        wired = client.post('/api/add_jumper', json={
            'revision': revision, 'kind': 'perfboard', 'from': 'C3', 'to': 'L14'})
        assert wired.status_code == 200, wired.text
        before = client.post('/api/state', json={}).json()
        revision = before['revision']
        stale = client.post('/api/get_occupied_board_area', json={
            'revision': revision - 1, 'kind': 'perfboard'})
        assert stale.status_code == 409
        result = client.post('/api/get_occupied_board_area', json={
            'revision': revision, 'kind': 'perfboard'})
        assert result.status_code == 200, result.text
        assert (result.json()['hole_columns'], result.json()['hole_rows']) == (10, 12)
        assert client.post('/api/state', json={}).json() == before

def test_session():
    with TestClient(app) as client:
        def call(op,**kw): return client.post('/api/'+op,json=kw)
        assert call('state').status_code==401
        client.headers['Authorization']='Bearer '+token
        assert call('save',revision=0,name='baseline').is_success
        missing=call('simulate',revision=0,mode='op')
        assert missing.status_code==422 and missing.json()['error']=='Missing or unknown field: probe'
        assert call('value',revision=0,id='R1',value=-1).status_code==422
        assert call('value',revision=0,id='R1',value=20000).is_success
        assert call('example',revision=0).status_code==409
        assert call('simulate',revision=1,mode='ac',probe='out').is_success
        assert call('open',revision=1,name='baseline').json()['circuit']['parts'][1]['value']==10000

def test_mcp(monkeypatch):
    import asyncio,httpx
    from app import bridge
    monkeypatch.setattr(bridge,'transport',httpx.ASGITransport(app=app))
    async def exercise(client):
        async def call(op,**kw):
            result=await client.call_tool('circuit',{'operation':op,'payload':kw,'detail':'full'})
            result=__import__("json").loads(result.content[0].text)
            assert result['status']==200,result
            return result['data']
        r=(await call('state'))['revision']
        for resistance in (10000,20000):
            r=(await call('value',revision=r,id='R1',value=resistance))['revision']
            rows=(await call('simulate',revision=r,mode='ac',probe='out'))['rows']
            f=next(a[0] for a in rows if a[1]<2**-.5)
            assert abs(f*resistance*1e-7*6.283185-1)<.012
        await call('save',revision=r,name='changed')
        await call('example',revision=r)
        assert (await call('open',revision=r+1,name='changed'))['circuit']['parts'][1]['value']==20000
    async def run():
        from mcp.shared.memory import create_connected_server_and_client_session
        async with create_connected_server_and_client_session(bridge.server) as client:
            await exercise(client)
    asyncio.run(run())

def test_subscription():
    with TestClient(app,headers={'Authorization':'Bearer '+token}) as client:
        with client.websocket_connect('/events') as ws:
            rev=ws.receive_json()['revision']
            assert client.post('/api/example',json={'revision':rev}).is_success
            assert ws.receive_json()['revision']==rev+1


def test_revision_archive_and_atomic_commands(tmp_path, monkeypatch):
    from app import main
    from app.persistence import Store
    monkeypatch.setattr(main, 'store', Store(tmp_path))
    with TestClient(app, headers={'Authorization': 'Bearer '+token}) as client:
        def call(op, **payload):
            res = client.post('/api/v1/'+op, json=payload)
            assert res.status_code == 200, res.text
            return res.json()
        assert call('health')['engine'] == 'FastAPI'
        assert client.get('/docs').status_code == 404
        assert client.post('/api/state', json={}, headers={'Origin':'null'}).status_code == 401
        before = call('state')
        panel = dict(component='R1', terminal='b', x=1, y=2, width=280, height=200, time=False)
        assert call('save_probe_layout', panels=[panel])['panels'][0]['component'] == 'R1'
        assert call('probe_layout')['panels'][0]['terminal'] == 'b'
        assert client.post('/api/v1/save_probe_layout', json=dict(panels=[{}])).status_code == 422
        assert call('state') == before                       # no revision, no project change
        archive = call('export', revision=0)['archive']
        full = call('export', revision=0, include=['op', 'ac'])['archive']
        assert len(full) > len(archive)
        assert client.post('/api/v1/export', json=dict(revision=0, include=['noise'])).status_code == 422
        edits = [dict(op='value', id='R1', value=22000),
                 dict(op='rename', old='out', new='ret')]
        assert client.post('/api/transaction', json={
            'revision': 0, 'edits': edits+[dict(op='remove', id='R9')]}).status_code == 422
        assert call('state') == before
        changed = call('transaction', revision=0, edits=edits)
        assert changed['revision'] == 1
        assert call('validate', revision=1)['nodes'] == ['ret', 'vin']
        assert call('undo', revision=1)['circuit'] == before['circuit']
        main.store.db.close()
        main.store = Store(tmp_path)
        assert call('redo', revision=2)['circuit'] == changed['circuit']
        assert call('recover', revision=3, target=0)['circuit'] == before['circuit']
        assert client.post('/api/redo', json={'revision':4}).status_code == 422
        assert call('create', revision=4)['circuit']['parts'] == []
        assert client.post('/api/import', json={'revision':5, 'archive':'bad'}).status_code == 422
        assert call('import', revision=5, archive=archive)['circuit'] == before['circuit']
        assert call('history') == list(range(6, -1, -1))
        assert 'R1 vin out' in call('netlist', revision=6, mode='ac', probe='out')['netlist']


def test_analysis_settings_survive_archive_restart_and_undo(tmp_path, monkeypatch):
    from app import main
    from app.persistence import Store
    monkeypatch.setattr(main, 'store', Store(tmp_path))
    with TestClient(app, headers={'Authorization': 'Bearer '+token}) as client:
        def call(op, **payload):
            response = client.post('/api/'+op, json=payload)
            assert response.status_code == 200, response.text
            return response.json()

        initial = call('state')
        settings = {'ac': {'start': 20, 'stop': 20000, 'points_per_decade': 40}}
        circuit = {**initial['circuit'], 'analysis_settings': settings}
        changed = call('replace', revision=initial['revision'], circuit=circuit)
        archive = call('export', revision=changed['revision'])['archive']
        main.store.db.close()
        main.store = Store(tmp_path)
        assert call('state')['circuit']['analysis_settings'] == settings
        undone = call('undo', revision=changed['revision'])
        assert undone['circuit']['analysis_settings'] == {}
        restored = call('import', revision=undone['revision'], archive=archive)
        assert restored['circuit']['analysis_settings'] == settings
        invalid = {**circuit, 'analysis_settings': {'audio': {'wav': 'embedded'}}}
        response = client.post('/api/replace', json={'revision': restored['revision'], 'circuit': invalid})
        assert response.status_code == 422
        assert call('state')['circuit']['analysis_settings'] == settings


def test_saved_analysis_settings_drive_api_netlist_and_export(tmp_path, monkeypatch):
    import base64
    import csv
    import io
    import zipfile
    from app import main
    from app.persistence import Store
    monkeypatch.setattr(main, 'store', Store(tmp_path))
    with TestClient(app, headers={'Authorization': 'Bearer '+token}) as client:
        def call(op, **payload):
            response = client.post('/api/'+op, json=payload)
            assert response.status_code == 200, response.text
            return response.json()

        state = call('state')
        settings = {'ac': {'scale': 'linear', 'start': 100, 'stop': 1000, 'points': 21}}
        circuit = {**state['circuit'], 'analysis_settings': settings}
        revision = call('replace', revision=state['revision'], circuit=circuit)['revision']
        result = call('simulate', revision=revision, mode='ac', probe='out')
        assert len(result['rows']) == 21
        assert result['rows'][0][0] == 100
        assert result['rows'][-1][0] == 1000
        assert call('netlist', revision=revision, mode='ac', probe='out')['netlist'] == result['netlist']
        overridden = call('simulate', revision=revision, mode='ac', probe='out', options={})
        assert len(overridden['rows']) != 21
        archive = call('export', revision=revision, include=['ac'])['archive']
        with zipfile.ZipFile(io.BytesIO(base64.b64decode(archive))) as bundle:
            assert bundle.read('netlists/ac.cir').decode() == result['netlist']
            rows = list(csv.reader(io.StringIO(bundle.read('results/ac.csv').decode())))
            assert len(rows) == 22
            assert float(rows[1][0]) == 100
            assert float(rows[-1][0]) == 1000


def test_operating_point_details_through_api(tmp_path, monkeypatch):
    from app import main
    from app.persistence import Store
    monkeypatch.setattr(main, 'store', Store(tmp_path))
    with TestClient(app, headers={'Authorization': 'Bearer '+token}) as client:
        response = client.post('/api/simulate', json={
            'revision': 0, 'mode': 'op', 'probe': 'out', 'options': {'details': True},
        })
        assert response.status_code == 200, response.text
        data = response.json()
        assert data['revision'] == 0
        assert data['options']['details'] is True
        assert data['operating_point_details']['components']['R1']['available']
        assert len(data['operating_point_details']['sha256']) == 64


def test_jobs_and_notifications(tmp_path, monkeypatch):
    from app import main
    from app.persistence import Store
    monkeypatch.setattr(main, 'store', Store(tmp_path))
    with TestClient(app, headers={'Authorization': 'Bearer '+token}) as client:
        def call(op, **payload):
            res = client.post('/api/'+op, json=payload)
            assert res.status_code == 200, res.text
            return res.json()
        with client.websocket_connect('/ws/events') as ws:
            assert ws.receive_json()['revision'] == 0
            job = call('start', revision=0, mode='ac', probe='out')['job']
            assert ws.receive_json()['event'] == 'simulation.started'
            assert ws.receive_json()['event'] == 'simulation.completed'
            call('value', revision=0, id='R1', value=20000)
            assert ws.receive_json()['revision'] == 1
            assert ws.receive_json()['event'] == 'circuit.revision.created'
            updated = ws.receive_json()
            assert updated['event'] == 'component.updated' and updated['components'] == ['R1']
            result = call('job', job=job)['result']
            assert result['revision'] == 0 and len(result['rows']) == 1201
            job = call('start', revision=1, mode='monte', probe='out', options={'steps':100})['job']
            assert ws.receive_json()['event'] == 'simulation.started'
            assert call('cancel', job=job)['status'] == 'cancelled'
            assert ws.receive_json()['event'] == 'simulation.cancelled'
            assert 'result' not in call('job', job=job)
            job = call('start', revision=1, mode='ac', probe='nonexistent')['job']
            assert ws.receive_json()['event'] == 'simulation.started'
            assert ws.receive_json()['event'] == 'simulation.failed'
            assert 'probe' in call('job', job=job)['error']


def test_mcp_build_rc_from_blank(tmp_path, monkeypatch):
    import asyncio
    import httpx
    import json
    from mcp.shared.memory import create_connected_server_and_client_session
    from app import bridge, main
    from app.persistence import Store
    monkeypatch.setattr(main, 'store', Store(tmp_path))
    monkeypatch.setattr(bridge, 'transport', httpx.ASGITransport(app=app))

    async def run():
        async with create_connected_server_and_client_session(bridge.server) as client:
            async def call(op, **kw):
                result = await client.call_tool('circuit', {'operation':op, 'payload':kw, 'detail':'full'})
                data = json.loads(result.content[0].text)
                assert data['status'] == 200, data
                return data['data']
            await call('create', revision=0)
            parts = [dict(id='V1', a='vin', b='0', value=1),
                     dict(id='R1', a='vin', b='out', value=10000),
                     dict(id='C1', a='out', b='0', value=1e-7)]
            await call('transaction', revision=1, edits=[dict(op='add', part=p) for p in parts])
            assert (await call('validate', revision=2))['valid']
            rows = (await call('simulate', revision=2, mode='op', probe='out'))['rows']
            assert abs(rows[0][1] - 1) < 1e-9
            added = await call('transaction', revision=2, edits=[{'op': 'add', 'part': {
                'id': 'F1', 'a': 'pri', 'b': '0', 'c': 'sec', 'd': '0', 'value': 1,
            }}])
            linked = await client.call_tool('circuit', {
                'operation': 'use_library_component',
                'payload': {'revision': added['revision'], 'id': 'F1',
                            'component': 'jensen-jt-11-dmpc', 'values': {'value': 2}},
            })
            data = json.loads(linked.content[0].text)
            assert data['status'] == 200, data
            account = data['data']['library']
            assert account['copied']['value']['provenance'] == 'USER_SUPPLIED'
            assert 'core losses are not simulated' in account['simulation']
    asyncio.run(run())


def test_library_and_simulator():
    from app.demos import demo
    with TestClient(app,headers={'Authorization':'Bearer '+token}) as client:
        health=client.post('/api/health',json={}).json()
        assert 'ngspice-47' in health['ngspice']
        catalog=client.post('/api/library',json={}).json()
        assert set(catalog['models'])=={'2n3904','2n2222'}
        assert '12AX7' in catalog['unavailable']
        assert '2N3904' not in catalog['unavailable']
        for name in catalog['examples']:
            demo(name).validate_network()


def test_link_transformer_through_revision_checked_api(tmp_path, monkeypatch):
    from app import main
    from app.persistence import Store
    monkeypatch.setattr(main, 'store', Store(tmp_path))
    with TestClient(app, headers={'Authorization': 'Bearer '+token}) as client:
        def post(op, **payload):
            return client.post('/api/'+op, json=payload)

        revision = post('state').json()['revision']
        added = post('transaction', revision=revision, edits=[{'op': 'add', 'part': {
            'id': 'F1', 'a': 'pri', 'b': '0', 'c': 'sec', 'd': '0', 'value': 1,
        }}])
        assert added.status_code == 200, added.text
        revision = added.json()['revision']
        component = 'jensen-jt-11-dmpc'
        assert post('get_library_component', component=component).json()['missing_values'] == ['value']
        request = dict(revision=revision, id='F1', component=component)
        refused = post('use_library_component', **request)
        assert refused.status_code == 422 and 'Missing transformer values: value' in refused.text
        assert post('state').json()['revision'] == revision
        linked = post('use_library_component', **request, values={'value': 2})
        assert linked.status_code == 200, linked.text
        assert linked.json()['library']['copied']['value'] == {'value': 2, 'provenance': 'USER_SUPPLIED'}
        assert post('use_library_component', **request, values={'value': 3}).status_code == 409
        target = dict(id='F1', revision=linked.json()['revision'])
        found = post('search_library', part=target, query='jt-11-dmpc', limit=1)
        assert found.status_code == 200, found.text
        assert found.json()['components'][0]['id'] == component
        assert found.json()['components'][0]['missing_values'] == ['value']
        assert post('search_library', part=target, query='jt-11-dmpc', offset=1).json()['components'] == []
        details = post('get_library_component', part=target, component=component)
        assert details.status_code == 200, details.text
        assert details.json()['library'] == linked.json()['library']
        assert post('search_library', part=dict(target, revision=revision)).status_code == 409
        generic = post('use_library_component', **target, component=None)
        assert generic.status_code == 200, generic.text
        part = next(p for p in generic.json()['circuit']['parts'] if p['id'] == 'F1')
        assert part.get('device') is None and part['value'] == 2


def test_disconnect_before_body_complete():
    import asyncio
    from starlette.requests import Request
    from app.main import handle

    async def disconnected():
        return {'type': 'http.disconnect'}

    request = Request({'type': 'http', 'method': 'POST',
                       'headers': [(b'authorization', ('Bearer '+token).encode())]},
                      receive=disconnected)
    response = asyncio.run(handle(request))
    assert response.status_code == 499
    assert response.headers['cache-control'] == 'no-store'


def test_saved_copies_and_revisions_over_http(tmp_path, monkeypatch):
    from app import main
    from app.persistence import Store
    monkeypatch.setattr(main, 'store', Store(tmp_path))
    with TestClient(app, headers={'Authorization': 'Bearer '+token}) as client:
        def call(op, **data): return client.post('/api/'+op, json=data)
        assert call('save', revision=0, name='mine').is_success
        assert call('value', revision=0, id='R1', value=20000).json()['revision'] == 1
        refused = call('save', revision=1, name='mine')
        assert refused.status_code == 422 and 'already used' in refused.json()['error']
        assert call('save', revision=1, name='mine', overwrite=True).is_success
        diff = call('compare_revisions', a=0).json()
        assert (diff['a'], diff['b']) == (0, 1)
        assert diff['changed'] == [{'id': 'R1', 'fields': {'value': [10000.0, 20000.0]}}]
        assert call('compare_revisions', a=99).status_code == 422
        assert call('state').json()['revision'] == 1


def test_revision_checked_diode_link_with_a_known_forward_voltage(tmp_path, monkeypatch):
    from app import main
    from app.persistence import Store
    monkeypatch.setattr(main, 'store', Store(tmp_path))
    with TestClient(app, headers={'Authorization': 'Bearer ' + token}) as client:
        def post(op, **payload):
            return client.post('/api/' + op, json=payload)

        revision = post('state').json()['revision']
        added = post('transaction', revision=revision, edits=[{'op': 'add', 'part': {
            'id': 'D1', 'a': 'probe', 'b': '0', 'value': 1,
        }}])
        assert added.status_code == 200, added.text
        target = dict(revision=added.json()['revision'], id='D1')
        name = 'onsemi-bas16l'
        details = post('get_library_component', component=name).json()
        assert details['consult_only'] == 'vf' and details['missing_values'] == ['vf']
        assert details['value_conditions'] == {'vf': {'if_A': .001}}
        found = post('search_library', part=target, query='bas16l').json()['components']
        assert found[0]['missing_values'] == ['vf']
        assert post('use_library_component', **target, component=name).status_code == 422
        assert post('use_library_component', **target, component=name,
                    values={'vf': .65, 'if_A': .001}).status_code == 422
        linked = post('use_library_component', **target, component=name, values={'vf': .65})
        assert linked.status_code == 200, linked.text
        account = linked.json()['library']
        assert account['copied']['vf'] == {'value': .65, 'provenance': 'USER_SUPPLIED'}
        assert post('use_library_component', **target, component=name, values={'vf': .64}).status_code == 409
        target['revision'] = linked.json()['revision']
        assert post('get_library_component', component=name, part=target).json()['library'] == account
        unlinked = post('use_library_component', **target, component=None).json()
        part = next(p for p in unlinked['circuit']['parts'] if p['id'] == 'D1')
        assert part['model'] == 'd' and 'link_values' not in part
        legacy = post('transaction', revision=unlinked['revision'],
                      edits=[dict(op='update', id='D1', fields={'device': name})]).json()
        details = post('get_library_component', component=name,
                       part={'id': 'D1', 'revision': legacy['revision']}).json()
        assert details['relink_required'] and 'library' not in details
