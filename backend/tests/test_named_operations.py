"""The named operations of specification §13.2, on an RC low-pass with known values."""
import base64
import io
import math
import os
import re
import secrets
import tempfile
import typing
from pathlib import Path

import numpy as np
import pytest
import soundfile
from starlette.testclient import TestClient

os.environ.setdefault('TAPE_DATA', tempfile.mkdtemp())
os.environ.setdefault('TAPE_TOKEN', secrets.token_hex())

from app import agent_api, main  # noqa: E402
from app.bridge import Operation  # noqa: E402
from app.persistence import Store  # noqa: E402
from app.workbench import TOOLS  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
CUTOFF = 1 / (2 * math.pi * 10_000 * 100e-9)


@pytest.fixture
def api(tmp_path, monkeypatch):
    monkeypatch.setattr(main, 'store', Store(tmp_path))
    with TestClient(main.app, headers={'Authorization': 'Bearer ' + main.token}) as client:
        yield Client(client)


class Client:
    def __init__(self, http):
        self.http = http
        self.revision = http.post('/api/state', json={}).json()['revision']

    def __call__(self, op, /, **data):
        made = self.send(op, **data)
        assert made.status_code == 200, (op, made.text)
        body = made.json()
        if 'circuit' in body and 'revision' in body:
            self.revision = body['revision']
        return body

    def edit(self, op, /, **data):
        return self(op, revision=self.revision, **data)

    def send(self, op, /, **data):
        return self.http.post(f'/api/v1/{op}', json=data)

    def part(self, name):
        return next(p for p in self('get_circuit')['circuit']['parts'] if p['id'] == name)

    def wait(self, job):
        while (view := self('get_simulation_results', job=job['job']))['status'] == 'running':
            pass
        assert view['status'] == 'done', view
        return view['result']


def rc(api):
    api.edit('create_project')
    api.edit('add_source', id='V1', positive='vin', negative='0', value=1)
    api.edit('add_component', part={'id': 'R1', 'a': 'vin', 'b': 'out', 'value': '10k'})
    api.edit('add_component', part={'id': 'C1', 'a': 'out', 'b': '0', 'value': '100n'})


def test_every_operation_of_the_specification_exists():
    text = (ROOT / 'docs/specification.md').read_text(encoding='utf-8')
    section = text[text.index('### 13.2'):text.index('### 13.3')]
    named = set(re.findall(r'^-\s+`?([a-z_]+)`?\s*$', section, re.M))
    assert len(named) >= 60
    assert named <= set(typing.get_args(Operation)) | set(TOOLS)
    assert set(agent_api.OPERATIONS) <= set(typing.get_args(Operation))


@pytest.mark.parametrize('kind', ['breadboard', 'perfboard', 'stripboard', 'turretboard'])
def test_connect_physical_pins_restores_rc(api, kind):
    from app.physical.connectivity import Conductors

    rc(api)
    api.edit('set_component_parameter', id='R1', name='value', value=1000)
    options = {'direction': 'vertical'} if kind == 'stripboard' else {}
    board = api.edit(f'generate_{kind}_layout', **options)['circuit']['layouts'][kind]
    r = board['placements']['R1']['pins']['b']
    c = board['placements']['C1']['pins']['a']
    graph = Conductors(board)
    a, b = next(pair for pair in board['jumpers'] if graph.root(pair[0]) == graph.root(r))
    removed = api.edit('remove_jumper', kind=kind, **{'from': a, 'to': b})
    broken = removed['circuit']['layouts'][kind]
    assert not broken['validation']['equivalent']
    before = api.revision

    if kind == 'breadboard':
        refused = api.send('connect_physical_pins', kind=kind, revision=before,
                           **{'from': r, 'to': c})
        assert refused.status_code == 422
        assert 'No free jumper contact' in refused.json()['error']
        state = api('get_circuit')
        assert state['revision'] == before
        assert state['circuit']['layouts'][kind] == broken

    restored = api.edit('connect_physical_pins', kind=kind, **{'from': 'R1.b', 'to': 'C1.a'})
    assert restored['revision'] > before
    repaired = restored['circuit']['layouts'][kind]
    assert repaired['validation']['valid']
    x, y = repaired['jumpers'][-1]
    graph = Conductors(broken)
    assert graph.root(x) == graph.root(r) != graph.root(c) == graph.root(y)
    if kind == 'breadboard':
        used = {h for place in broken['placements'].values() for h in place['pins'].values()}
        used.update(h for edge in broken['jumpers'] for h in edge)
        assert not {x, y} & used
    else:
        assert [x, y] == [r, c]


def test_projects_and_revisions(api):
    rc(api)
    drawn = api.revision
    api.edit('save_project', name='filtro')
    api.edit('duplicate_circuit', name='filtro-copia')
    assert api('list_projects')['projects'][:2] == ['filtro-copia', 'filtro']
    assert api.send('duplicate_circuit', revision=api.revision, name='filtro').status_code == 422
    api.edit('set_component_value', id='R1', value='20k')
    assert drawn in api('list_revisions')['revisions']
    old = api('get_circuit_revision', target=drawn)['circuit']
    assert next(p for p in old['parts'] if p['id'] == 'R1')['value'] == 10_000
    api.edit('open_project', name='filtro')
    assert api.part('R1')['value'] == 10_000
    assert api('get_project')['projects']
    api.edit('create_project', name='vuoto')
    assert api('get_circuit')['circuit']['parts'] == []
    before = api.revision
    assert api.send('create_project', revision=before, name='vuoto').status_code == 422
    assert api.send('create_project', revision=before, name='con spazio').status_code == 422
    assert api('get_circuit')['revision'] == before


def test_parts_sent_without_a_position_are_drawn_apart(api):
    api('create_project', revision=api.revision, name='apart')
    for i in range(1, 9):
        made = api.edit('add_component', part={'id': f'R{i}', 'a': 'n', 'b': '0', 'value': 1000})
    made = api.edit('add_source', id='V1', positive='n', negative='0', value=1)
    spots = [(p['x'], p['y']) for p in made['circuit']['parts']]
    assert spots[0] == (100, 100)
    assert all(abs(a[0]-b[0]) >= 120 or abs(a[1]-b[1]) >= 100
               for k, a in enumerate(spots) for b in spots[:k])
    made = api.edit('add_component', part={'id': 'C1', 'a': 'n', 'b': '0', 'value': 1e-6, 'x': 40, 'y': 60})
    assert [(p['x'], p['y']) for p in made['circuit']['parts'] if p['id'] == 'C1'] == [(40, 60)]
    # A replacement stays where the old part was.
    made = api.edit('replace_component', id='C1', part={'id': 'L1', 'a': 'n', 'b': '0', 'value': 1e-3})
    assert [(p['x'], p['y']) for p in made['circuit']['parts'] if p['id'] == 'L1'] == [(40, 60)]


def test_design_edits(api):
    rc(api)
    api.edit('set_component_parameter', id='R1', name='tolerance', value=.01)
    api.edit('set_component_position', id='R1', x=300, y=200)
    for rotation, flags in ((90, (True, False)), (180, (False, True)), (270, (True, True)),
                            (0, (False, False))):
        api.edit('set_component_rotation', id='R1', rotation=rotation)
        part = api.part('R1')
        assert (part['vertical'], part['reversed']) == flags
    assert (part['x'], part['y'], part['tolerance']) == (300, 200, .01)
    api.edit('add_probe', id='R1', pin='b')
    api.edit('add_probe', id='R1', pin='a')
    assert api.part('R1')['probes'] == 'ab'
    api.edit('rename_net', old='out', new='uscita')
    assert api.part('C1')['a'] == 'uscita'
    api.edit('disconnect_terminals', id='C1', pin='a')
    assert api.part('C1')['a'] != api.part('R1')['b']
    alone = api.send('disconnect_terminals', revision=api.revision, id='C1', pin='a')
    assert alone.status_code == 422
    api.edit('connect_terminals', id='C1', pin='a', other='R1', terminal='b')
    assert api.part('C1')['a'] == api.part('R1')['b']
    api.edit('add_ground', id='V1', pin='b')
    api.edit('create_net', name='nodo', terminals=[{'id': 'R1', 'pin': 'b'}, {'id': 'C1', 'pin': 'a'}])
    assert api.part('R1')['b'] == api.part('C1')['a'] == 'nodo'
    for op, data in (('create_net', {'name': 'vin', 'terminals': [{'id': 'C1', 'pin': 'a'}]}),
                     ('rename_net', {'old': 'nodo', 'new': 'vin'}),
                     ('set_component_parameter', {'id': 'R1', 'name': 'a', 'value': 'x'}),
                     ('remove_component', {'id': 'R9'}),
                     ('add_probe', {'id': 'R1', 'pin': 'c'})):
        assert api.send(op, revision=api.revision, **data).status_code == 422, op
    assert api.send('add_probe', revision=api.revision - 1, id='R1', pin='a').status_code == 409
    api.edit('replace_component', id='R1',
             part={'id': 'R1', 'a': 'vin', 'b': 'nodo', 'value': 4700})
    part = api.part('R1')
    assert (part['value'], part['tolerance'], part['probes']) == (4700, .05, '')
    api.edit('replace_component', id='R1',
             part={'id': 'R7', 'a': 'vin', 'b': 'nodo', 'value': 4700})
    assert {p['id'] for p in api('get_circuit')['circuit']['parts']} == {'V1', 'C1', 'R7'}
    assert api.edit('validate_circuit')['valid']
    api.edit('remove_component', id='C1')
    api.edit('undo')
    assert api.part('C1')


def test_library_and_models(api):
    rc(api)
    everything = api('list_components')['components']
    assert {x['name'] for x in everything} >= {'R', 'Q', '2n3904', 'germanium'}
    found = api('search_components', query='2n39')['components']
    assert [x['name'] for x in found] == ['2n3904']
    assert api('get_component_definition', name='Q')['terminals'] == [
        'collector', 'base', 'emitter']
    assert api('get_component_definition', name='2N3904')['level'] == 2
    api.edit('add_component', part={'id': 'D1', 'a': 'out', 'b': '0', 'value': 1})
    text = '.model prova D(IS=2n N=1.9)\n.model altro NPN(BF=100)\n'
    checked = api('validate_spice_model', text=text, file_name='prova.lib')
    assert checked['valid'] and len(checked['models']) == 2
    wrong = api.send('import_spice_model', revision=api.revision, id='D1', text=text, name='altro')
    assert wrong.status_code == 422 and 'Q part' in wrong.json()['error']
    api.edit('import_spice_model', id='D1', text=text, name='prova', provenance='banco prova')
    model = api.edit('get_component_model', id='D1')
    assert model['model'].startswith('.model prova d(') and model['level'] == 2
    source = api.edit('get_model_provenance', id='D1')
    assert (source['provenance'], source['declared_by_user']) == ('banco prova', True)


def test_analyses_against_the_rc_formulas(api):
    rc(api)
    assert 'R1 vin out 10000' in api.edit('generate_netlist', mode='ac', probe='out')['netlist']
    for op in ('run_dc_operating_point', 'run_ac_analysis', 'run_transient_analysis'):
        assert api.wait(api.edit(op, probe='out'))['rows']
    features = api.edit('calculate_cutoff_frequency', options={
        'start': 1, 'stop': 100_000, 'points': 200})['frequency_features']
    assert features['upper_half_power_hz'] == pytest.approx(CUTOFF, rel=2e-3)
    gain = api.edit('calculate_gain', frequency=CUTOFF)
    assert gain['gain'] == pytest.approx(1 / math.sqrt(2), rel=1e-4)
    assert gain['gain_db'] == pytest.approx(-3.0103, abs=1e-2)
    assert gain['phase_deg'] == pytest.approx(-45, abs=1e-2)
    assert '1' in api.edit('calculate_transfer_function')['expression']
    assert api.edit('calculate_impedance')['rows']
    assert api.edit('calculate_fft')['rows']
    assert api.edit('calculate_thd')['thd_percent'] < .1
    assert api.edit('get_node_voltage', node='vin')['volts'] == pytest.approx(1)
    api.edit('add_component', part={'id': 'R2', 'a': 'out', 'b': '0', 'value': '10k'})
    assert api.edit('get_node_voltage', node='out')['volts'] == pytest.approx(.5)
    assert api.edit('get_component_current', id='R2')['terminal_A']['a'] == pytest.approx(50e-6)
    assert api.edit('get_component_power', id='R2')['absorbed_W'] == pytest.approx(25e-6)


def test_jobs_can_be_followed_compared_and_cancelled(api):
    rc(api)
    first = api.edit('run_ac_analysis', probe='out')
    api.wait(first)
    assert 'result' not in api('get_simulation_status', job=first['job'])
    api.edit('set_component_value', id='R1', value='20k')
    second = api.edit('run_ac_analysis', probe='out')
    api.wait(second)
    change = api('compare_simulations', a=first['job'], b=second['job'])
    assert change['max_difference'] < 0 and change['points'] > 10
    assert api('compare_simulations', a=first['job'], b=first['job'])['max_difference'] == 0
    other = api.edit('run_dc_operating_point', probe='out')
    api.wait(other)
    assert api.send('compare_simulations', a=first['job'], b=other['job']).status_code == 422
    assert api('cancel_simulation', job=other['job'])['status'] == 'done'


def tone(amplitude=.5, rate=48000):
    buffer = io.BytesIO()
    soundfile.write(buffer, amplitude * np.sin(2 * np.pi * 100 * np.arange(rate // 10) / rate),
                    rate, format='WAV', subtype='DOUBLE')
    return base64.b64encode(buffer.getvalue()).decode()


def test_audio_load_simulate_export_compare(api):
    rc(api)
    api.edit('load_audio', wav=tone(), options={'amplitude': 1, 'frames': 4800})
    first = api.edit('simulate_audio', probe='out')
    api.wait(first)
    api.edit('set_component_value', id='R1', value='100k')
    second = api.edit('simulate_audio', probe='out')
    api.wait(second)
    levels = api('compare_audio', a=first['job'], b=second['job'])
    # 0.5 V, 100 Hz for 0.1 s through 100 nF and then 10 kΩ or 100 kΩ. The RMS holds the
    # steady sine and the start-up exponential; their cross term integrates to zero.
    def rc_response(resistance):
        tau, w = resistance * 100e-9, 2 * math.pi * 100
        gain = 1 / math.sqrt(1 + (w * tau) ** 2)
        start = (w * tau * gain) ** 2 * tau / (2 * .1)
        return gain, .5 * gain * math.sqrt(.5 + start)

    for side, resistance in (('a', 1e4), ('b', 1e5)):
        assert levels[side]['rms_V'] == pytest.approx(rc_response(resistance)[1], rel=5e-3)
    expected = [rc_response(1e4)[0]]
    assert levels['difference']['rms_V'] > 0
    out = api('export_audio', job=first['job'], signal='raw')
    samples, rate = soundfile.read(io.BytesIO(base64.b64decode(out['wav'])))
    assert rate == 48000 and np.abs(samples).max() == pytest.approx(.5 * expected[0], rel=.03)


def test_an_external_client_keeps_its_limits(api):
    rc(api)
    mine = api.edit('run_dc_operating_point', probe='out')
    api.wait(mine)
    api('external_access', action='enable', mode='read')
    try:
        outside = {'Authorization': 'Bearer ' + main.access.token}

        def send(op, **data):
            return api.http.post(f'/api/v1/{op}', json=data, headers=outside)

        assert send('list_components').status_code == 200
        assert send('get_node_voltage', revision=api.revision, node='out').status_code == 200
        assert send('add_probe', revision=api.revision, id='R1', pin='a').status_code == 403
        # A job started in the editor is not the client's to read.
        refused = send('get_simulation_results', job=mine['job'])
        assert refused.status_code == 422 and 'Unknown or expired' in refused.text
        assert send('compare_simulations', a=mine['job'], b=mine['job']).status_code == 422
        own = send('run_ac_analysis', revision=api.revision, probe='out').json()
        assert send('get_simulation_status', job=own['job']).status_code == 200
    finally:
        api('external_access', action='disable')


def test_a_real_mcp_client_reaches_every_named_operation(tmp_path, monkeypatch):
    import asyncio
    import json

    import httpx
    from mcp.shared.memory import create_connected_server_and_client_session

    from app import bridge
    monkeypatch.setattr(main, 'store', Store(tmp_path))
    monkeypatch.setattr(bridge, 'transport', httpx.ASGITransport(app=main.app))
    monkeypatch.setenv('TAPE_TOKEN', main.token)
    used = set()

    async def run():
        async with create_connected_server_and_client_session(bridge.server) as client:
            revision = None

            async def call(op, /, **data):
                nonlocal revision
                model = agent_api.OPERATIONS.get(op)
                if model and 'revision' in model.model.model_fields:
                    data = {'revision': revision, **data}
                made = await client.call_tool('circuit', {'operation': op, 'payload': data, 'detail': 'full'})
                reply = json.loads(made.content[0].text)
                assert reply['status'] == 200, (op, reply)
                used.add(op)
                body = reply['data']
                if 'circuit' in body and 'revision' in body:
                    revision = body['revision']
                return body

            async def finish(job):
                while (view := await call('get_simulation_results', job=job['job']))['status'] == 'running':
                    await asyncio.sleep(.01)
                assert view['status'] == 'done', view

            await call('state')
            await call('create_project', name='mcp')
            await call('add_source', id='V1', positive='vin', negative='0', value=1)
            await call('add_component', part={'id': 'R1', 'a': 'vin', 'b': 'out', 'value': '10k'})
            await call('add_component', part={'id': 'C1', 'a': 'out', 'b': '0', 'value': '100n'})
            await call('set_area', name='Filtro', parts=['R1', 'C1'])
            await call('list_areas')
            await call('remove_area', name='Filtro')
            await call('add_component', part={'id': 'D1', 'a': 'out', 'b': '0', 'value': 1})
            await call('replace_component', id='D1', part={'id': 'D2', 'a': 'out', 'b': '0', 'value': 1})
            await call('import_spice_model', id='D2', text='.model prova D(IS=2n)', name='prova',
                       provenance='banco')
            await call('get_component_model', id='D2')
            await call('get_model_provenance', id='D2')
            await call('remove_component', id='D2')
            await call('set_component_value', id='R1', value='22k')
            await call('set_component_parameter', id='R1', name='tolerance', value=.01)
            await call('set_component_position', id='R1', x=320, y=200)
            await call('set_component_rotation', id='R1', rotation=90)
            await call('add_probe', id='R1', pin='b')
            await call('rename_net', old='out', new='uscita')
            await call('disconnect_terminals', id='C1', pin='a')
            await call('connect_terminals', id='C1', pin='a', other='R1', terminal='b')
            await call('create_net', name='out', terminals=[{'id': 'R1', 'pin': 'b'},
                                                            {'id': 'C1', 'pin': 'a'}])
            await call('add_ground', id='V1', pin='b')
            await call('validate_circuit')
            await call('save_project', name='mcp', overwrite=True)
            await call('duplicate_circuit', name='mcp-2')
            await call('get_project')
            await call('list_projects')
            await call('get_circuit')
            await call('list_revisions')
            await call('get_circuit_revision', target=revision)
            await call('open_project', name='mcp')
            await call('add_component', part={'id': 'F1', 'a': 'vin', 'b': '0', 'c': 'sec', 'd': '0',
                                              'value': 1, 'model': 'transformer'})
            await call('save_library_component', record={
                'id': 'mio-trasformatore', 'record_type': 'device', 'kind': 'F', 'category': 'magnetics',
                'name': 'Mio trasformatore', 'origin': 'ai_mcp', 'electrical_characteristics': {
                    'turns_ratio': {'typ': .05, 'unit': '1', 'provenance': 'USER_MEASURED'}}})
            await call('search_library', query='mio')
            record = await call('get_library_component', component='mio-trasformatore')
            assert record['missing_values'] == ['value', 'primary_ohms', 'secondary_ohms']
            linked = await call('use_library_component', id='F1', component='mio-trasformatore',
                                values={'value': 2, 'primary_ohms': 3, 'secondary_ohms': 4})
            assert linked['library']['copied']['value'] == {'value': 2, 'provenance': 'USER_SUPPLIED'}
            await call('remove_library_component', component='mio-trasformatore')
            await call('remove_component', id='F1')
            await call('list_components', kind='Q')
            await call('search_components', query='2n')
            await call('get_component_definition', name='R')
            await call('validate_spice_model', text='.model prova D(IS=2n)')
            await call('generate_netlist', mode='op', probe='out')
            jobs = []
            for op, options in (
                    ('run_dc_operating_point', {}),
                    ('run_dc_sweep', {'start': 0, 'stop': 1, 'points': 5}),
                    ('run_ac_analysis', {}), ('run_transient_analysis', {}),
                    ('run_noise_analysis', {}),
                    ('run_dynamic_transfer', {'source': 'V1', 'min_dbv': -40, 'max_dbv': -20,
                                              'step_db': 10, 'frequency': 1000}),
                    ('run_parameter_sweep', {'component': 'R1', 'start': 1e3, 'stop': 1e4, 'points': 3}),
                    ('run_temperature_sweep', {'start': 0, 'stop': 50, 'points': 3}),
                    ('run_monte_carlo', {'component': 'R1', 'tolerance': .05, 'trials': 3})):
                jobs.append(await call(op, probe='out', options=options))
                await finish(jobs[-1])
            await call('get_simulation_status', job=jobs[0]['job'])
            await call('cancel_simulation', job=jobs[0]['job'])
            await call('compare_simulations', a=jobs[2]['job'], b=jobs[2]['job'])
            for op in ('calculate_fft', 'calculate_thd', 'calculate_impedance',
                       'calculate_transfer_function', 'calculate_cutoff_frequency',
                       'calculate_gain'):
                await call(op, probe='out')
            await call('get_node_voltage', node='out')
            await call('get_component_current', id='R1')
            await call('get_component_power', id='R1')
            await call('load_audio', wav=tone(), options={'amplitude': 1, 'frames': 4800})
            sound = await call('simulate_audio', probe='out')
            await finish(sound)
            await call('export_audio', job=sound['job'])
            await call('compare_audio', a=sound['job'], b=sound['job'])

    asyncio.run(run())
    assert set(agent_api.OPERATIONS) - used == set()


def test_the_activity_list_says_what_was_done_without_the_content_sent(api):
    rc(api)
    api('external_access', action='enable', mode='edit')
    try:
        outside = {'Authorization': 'Bearer ' + main.access.token}

        def send(op, **data):
            return api.http.post(f'/api/v1/{op}', json=data, headers=outside)

        def last(op, **data):
            send(op, **data)
            return api('external_access', action='status')['recent'][0]

        def now():
            return api('get_circuit')['revision']

        added = last('add_component', revision=now(),
                     part={'id': 'R2', 'a': 'out', 'b': '0', 'value': 1000})
        assert (added['operation'], added['status'], added['detail']) == ('add_component', 200, '+R2')
        assert added['time'] > 1_700_000_000
        assert last('value', revision=now(), id='R2', value=2000)['detail'] == '~R2'
        assert last('undo', revision=now())['detail'] == '~R2'
        assert last('save', revision=now(), name='prova')['detail'] == 'prova'
        started = send('start', revision=now(), mode='ac', probe='out').json()
        assert api('external_access', action='status')['recent'][0]['detail'] == 'ac out'
        while send('job', job=started['job']).json()['status'] == 'running':
            pass
        assert api('external_access', action='status')['recent'][0]['detail'] == 'done'
        marked = 'contenuto-riservato-' * 20
        for op, data in (('add_component', {'revision': now(), 'part': {'id': marked}}),
                         ('add_component', {'revision': now(), marked: 1}),
                         ('set_component_value', {'revision': now(), 'id': 'R1', 'value': marked}),
                         ('value', {'revision': now(), 'id': marked, 'value': 1}),
                         ('rename_net', {'revision': now(), 'old': 'vin', 'new': 'out'})):
            row = last(op, **data)
            assert row['status'] == 422 and row['detail'], (op, row)
            assert len(row['detail']) <= 120 and 'riservato' not in row['detail'], (op, row)
        assert main.access.token not in str(api('external_access', action='status'))
        stale = last('value', revision=0, id='R1', value=1)
        assert stale['status'] == 409 and 'Revision conflict' in stale['detail']
        api('external_access', action='enable', mode='read')
        outside = {'Authorization': 'Bearer ' + main.access.token}
        refused = last('value', revision=now(), id='R1', value=1)
        assert (refused['status'], refused['detail']) == (403, 'External access is read-only')
    finally:
        api('external_access', action='disable')


def test_the_endpoint_groups_of_the_specification(api):
    from app.api_groups import GROUPS, groups_of
    text = (ROOT / 'docs/specification.md').read_text(encoding='utf-8')
    section = text[text.index('## 15. API FastAPI'):text.index('## 16.')]
    named = set(re.findall(r'^/api/v1/([a-z]+)$', section, re.M))
    assert len(named) == 16 and named == set(GROUPS)
    every = set(typing.get_args(Operation)) | set(TOOLS)
    assert [op for op in every if not groups_of(op)] == []
    # Nothing is listed that the service does not know.
    assert set().union(*GROUPS.values()) - every <= {'external_access', 'save_file', 'probe_layout',
                                                     'save_probe_layout'}
    rc(api)
    assert api.http.post('/api/v1/circuits/get_circuit', json={}).json()['revision'] == api.revision
    checked = api.http.post('/api/v1/validation/validate_circuit', json={'revision': api.revision})
    assert checked.status_code == 200 and checked.json()['valid']
    assert api.http.post('/api/v1/health', json={}).status_code == 200
    assert api.http.post('/api/v1/audio/get_circuit', json={}).status_code == 404
    assert api.http.post('/api/v1/nowhere/state', json={}).status_code == 404
    stale = api.http.post('/api/v1/commands/undo', json={'revision': 0})
    assert stale.status_code == 409
    for path in ('/api/v1/circuits/state', '/api/v1/audio/state'):
        assert TestClient(main.app).post(path, json={}).status_code == 401


def test_the_older_commands_have_request_models_and_keep_their_wording(api):
    text = (ROOT / 'docs/specification.md').read_text(encoding='utf-8')
    section = text[text.index('### 13.2'):text.index('### 13.3')]
    named = set(re.findall(r'^-\s+`?([a-z_]+)`?\s*$', section, re.M))
    schemas = api('schema')['operations']
    assert named - set(schemas) - set(TOOLS) == set()
    assert schemas['set_presentation_mode']['required'] == ['revision', 'active']
    rc(api)

    def refused(op, **data):
        made = api.send(op, revision=api.revision, **data)
        assert made.status_code == 422, (op, data, made.text)
        return made.json()['error']

    assert refused('highlight_component') == 'Missing or unknown field: id'
    for wrong in ('R9', 5, ['R1']):
        assert refused('highlight_component', id=wrong) == 'Unknown component'
    assert refused('highlight_net') == 'Missing or unknown field: net'
    assert refused('highlight_net', net=1) == 'Unknown net'
    assert refused('highlight_signal_path') == 'Missing or unknown field: probe'
    assert refused('highlight_signal_path', probe=2) == 'Probe node does not exist'
    assert refused('highlight_signal_path', probe='out', source=3) == (
        'Add or choose an input source for the signal path')
    for data in ({}, {'active': 'yes'}, {'active': 1}):
        assert refused('set_presentation_mode', **data) == 'Expected boolean active'
    assert api.send('undo', revision=True).status_code == 409
    assert api.send('show_plot').status_code == 409
    # A field a client adds is still ignored.
    assert api.edit('highlight_component', id='R1', colore='rosso')['presentation']['parts'] == ['R1']
    assert api.edit('set_presentation_mode', active=True)['presentation']['active']
    for op in ('show_equations', 'show_plot', 'show_operating_point'):
        api.edit(op)
    api.edit('set_component_value', id='R1', value='22k')
    api.edit('undo')
    assert api.part('R1')['value'] == 10_000
    api.edit('redo')
    assert api.part('R1')['value'] == 22_000
    api.edit('auto_layout')


def test_importing_a_subcircuit_gives_the_part_its_pins(api):
    rc(api)
    plain = '.subckt div o g i\nr1 o g 1000\nr2 i o 1000\n.ends'
    api.edit('add_component', part={'id': 'X1', 'a': 'out', 'b': '0', 'c': 'vin', 'value': 1, 'model': plain,
                                    'provenance': 'made up'})
    text = '.include "d.inc"\n.subckt four p q r s\nr1 p q 1k\nr2 q r 1k\nd1 r s dm\n.ends\n'
    files = {'d.inc': '.model dm d(is=1e-14)\n'}
    api.edit('import_spice_model', id='X1', text=text, name='four', files=files, pins=['s', 'r', 'q', 'p'])
    part = next(p for p in api('state')['circuit']['parts'] if p['id'] == 'X1')
    assert [part['a'], part['b'], part['c']] == ['out', '0', 'vin'] and part['d'] == 'nx14'
    api.edit('import_spice_model', id='X1', text=plain, name='div')
    part = next(p for p in api('state')['circuit']['parts'] if p['id'] == 'X1')
    assert part.get('d') is None
