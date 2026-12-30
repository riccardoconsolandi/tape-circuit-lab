"""Reproduce the scientific workflow over stdio MCP + TCP + WebSocket, isolated."""
import asyncio
import base64
import hashlib
import io
import json
import math
import os
from pathlib import Path
import secrets
import socket
import struct
import subprocess
import sys
import tempfile
import wave
import zipfile

if not sys.flags.safe_path:
    raise SystemExit("Use Start.command --live-check to prevent module shadowing")

import httpx
from mcp import ClientSession, StdioServerParameters
from mcp.client.stdio import stdio_client
from websockets.asyncio.client import connect


def sine():
    buf = io.BytesIO()
    with wave.open(buf, 'wb') as wav:
        wav.setparams((1, 2, 48000, 4800, 'NONE', ''))
        wav.writeframes(struct.pack('<4800h', *(round(16000*math.sin(math.tau*i/48))
                                                for i in range(4800))))
    return base64.b64encode(buf.getvalue()).decode()


PHYSICAL = None


async def verify(client, ws):
    global PHYSICAL
    PHYSICAL = {tool.name for tool in (await client.list_tools()).tools} - {'circuit'}
    rev = 0

    async def call(op, **payload):
        nonlocal rev
        body = dict(payload, revision=rev)
        if op in PHYSICAL:
            response = await client.call_tool(op, {'payload': body, 'detail': 'full'})
        else:
            response = await client.call_tool('circuit', {'operation': op, 'payload': body, 'detail': 'full'})
        assert not response.isError, response.content[0].text[:400]
        message = json.loads(response.content[0].text)
        assert message['status'] == 200, str(message)[:400]
        data = message['data']
        if 'revision' in data and data['revision'] != rev:
            assert data['revision'] == rev + 1
            rev += 1
            async with asyncio.timeout(3):
                while json.loads(await ws.recv())['revision'] != rev:
                    pass
        return data

    async def run(mode, **options):
        return await call('simulate', mode=mode, probe='out', options=options)

    async def bias():
        result = await run('op')
        return dict(zip(result['nodes'], result['rows'][0][1:], strict=True))

    assert (await call('health'))['engine'] == 'FastAPI'
    assert (await call('state'))['revision'] == 0
    assert json.loads(await ws.recv())['revision'] == 0
    await call('create')
    parts = [dict(id='V1', a='vin', b='0', value=1),
             dict(id='R1', a='vin', b='out', value=10000),
             dict(id='C1', a='out', b='0', value=1e-7)]
    await call('transaction', edits=[dict(op='add', part=p) for p in parts])
    for ohms in (10000, 20000):
        if ohms == 20000:
            await call('value', id='R1', value=ohms)
        ac = await run('ac')
        rows = ac['rows']
        threshold = math.sqrt(.5)
        (x,a,p), (y,b,q) = next((l,r) for l,r in zip(rows, rows[1:])
                                 if l[1] >= threshold >= r[1])
        k = (threshold-a)/(b-a)
        fc = x+k*(y-x)
        phase = p+k*(q-p)
        assert abs(fc*math.tau*ohms*1e-7-1) < 3e-5 and abs(phase+45) < .001
        print(f'RC {ohms} ohm: {fc:.6f} Hz, {phase:.6f} deg')
    fc = 1 / (math.tau * 20000 * 1e-7)
    transfer = await run('ac_transfer', input_node='vin', scale='linear',
                         start=fc/2, stop=fc*1.5, points=3)
    assert transfer['revision'] == rev and transfer['input_node'] == 'vin'
    assert abs(transfer['rows'][1][5] - math.sqrt(.5)) < 2e-6
    assert abs(transfer['rows'][1][7] + 45) < .001
    print(f'Smart Probe AC rev {rev}: {fc:.6f} Hz, gain {transfer["rows"][1][5]:.8f}')
    await call('save', name='rc20k')
    await call('example', name='bjt')
    a = await bias()
    assert a['emit'] < a['base'] < a['out'] < 9
    await call('transaction', edits=[dict(op='update', id='Q1', fields={'model':'2n2222'})])
    b = await bias()
    assert b['emit'] < b['base'] < b['out'] < 9 and abs(a['out']-b['out']) > 1e-6
    print('BJT collectors 2N3904 / 2N2222 (V)', a['out'], b['out'])
    await call('example', name='clip')
    rows = (await run('dc'))['rows']
    assert .3 < rows[-1][1] < 1 and abs(rows[-1][1]+rows[0][1]) < 1e-5
    print('Clipper at ±2 V', rows[0][1], rows[-1][1])
    fft = await run('fft', frequency=1000, amplitude=2)
    assert 1 < fft['thd_percent'] < 100
    print('Clipper THD (%)', fft['thd_percent'])
    await call('example', name='fuzz')
    fuzz = await run('fft', frequency=1000, amplitude=1, warmup_cycles=384)
    assert fuzz['cycle_drift'] < 1e-5
    print('Fuzz last-cycle relative drift', fuzz['cycle_drift'])
    assert fuzz['thd_percent'] > 1
    print('Fuzz THD (%)', fuzz['thd_percent'])
    await call('example', name='tube')
    tube = await bias()
    assert tube['bias'] > 0 and tube['bias'] < tube['out'] < 250
    assert abs(tube['bias']/1500 - (250-tube['out'])/1e5) < 1e-8
    print('Triode plate / cathode (V)', tube['out'], tube['bias'])
    await call('open', name='rc20k')
    assert (await run('ac'))['rows'] == ac['rows']
    symbolic = await run("symbolic")
    assert symbolic["max_complex_error"] < 1e-5
    print("Symbolic H(s)", symbolic["expression"], symbolic["max_complex_error"])
    audio = await run('audio', wav=sine())
    import soundfile as sf
    wet, rate = sf.read(io.BytesIO(base64.b64decode(audio['wet'])))
    dry, dry_rate = sf.read(io.BytesIO(base64.b64decode(audio["dry"])))
    assert dry_rate == rate and len(dry) == len(wet)
    assert abs(max(abs(dry)) - audio["gain"]*16000/32768) < 2e-7
    assert rate == 48000 and len(wet) == 4800
    # Compare complete cycles after 25 time constants. Allow 2% for PWL interpolation.
    gain = math.sqrt(sum(float(x)**2 for x in wet[2400:])/sum(float(x)**2 for x in dry[2400:]))
    assert abs(gain*math.hypot(1, math.tau*1000*.002)-1) < .02, gain
    print('RC at 1 kHz exported WAV gain', gain)
    # Durable WAV and configuration through real MCP, revision events and ZIP.
    source_wav = sine()
    digest = hashlib.sha256(base64.b64decode(source_wav)).hexdigest()
    attached = await call('attach_audio', wav=source_wav,
                          options=dict(amplitude=.5, source='V1'))
    assert attached['circuit']['audio']['digest'] == digest
    replay = await run('audio')
    assert replay['frames'] == 4800 and replay['source'] == 'V1'
    assert replay['options']['amplitude'] == .5 and 'wav' not in replay['options']
    await call('save', name='rc_audio')
    await call('value', id='R1', value=10000)
    modified = await run('audio')
    assert replay['sha256'] != modified['sha256']
    rms = lambda r: math.sqrt(sum(v*v for _,v in r['rows'][2400:])/2400)
    assert 1.8 < rms(modified)/rms(replay) < 2.2
    assert (await call('get_audio'))['options']['wav'] == source_wav
    await call('clear_audio')
    await call('undo')
    assert (await call('get_audio'))['digest'] == digest
    await call('open', name='rc_audio')
    assert (await run('audio'))['rows'] == replay['rows']
    archive = (await call('export', include=['op','ac']))['archive']
    with zipfile.ZipFile(io.BytesIO(base64.b64decode(archive))) as z:
        assert z.read('media/source.wav') == base64.b64decode(source_wav)
        assert json.loads(z.read('manifest.json'))['files']['media/source.wav'] == digest
    await call('create')
    await call('import', archive=archive)
    assert (await call('get_audio'))['options']['wav'] == source_wav
    assert (await run('audio'))['rows'] == replay['rows']
    print('Audio persistence: retained source SHA256', digest,
          're-render RMS ratio', rms(modified)/rms(replay),
          'clear/undo/open/import reproduced source and waveform')
    # Physical prototyping through the same MCP tools, revisions and WebSocket.
    await call('example', name='rc')
    for kind in ('breadboard', 'perfboard', 'stripboard', 'turretboard'):
        made = await call('generate_' + kind + '_layout', kind=kind)
        board = made['circuit']['layouts'][kind]
        checked = await call('validate_physical_layout', kind=kind)
        assert checked['valid'] and not checked.get('errors'), checked
        same = await call('compare_physical_and_schematic', kind=kind)
        assert not json.dumps(same).count('Missing'), same
        if kind == 'turretboard':
            closer = await call('set_turret_clearance', kind=kind, clearance_mm=100)
            report = closer['circuit']['layouts'][kind]['validation']
            assert not report['valid'] and report['errors'][0].startswith('Turrets '), report
            await call('set_turret_clearance', kind=kind, clearance_mm=2)
            for layer, fmt in (('drill', 'csv'), ('drill', 'svg'), ('project', 'pdf')):
                assert (await call('export_physical_layout', kind=kind, layer=layer, format=fmt))['bytes']
        elif kind != 'breadboard':
            before = await call('state')
            stale = await client.call_tool('add_jumper', {'payload': {
                'revision': before['revision'] - 1,
                'kind': kind,
                'from': next(iter(board['holes'])),
                'to': next(iter(list(board['holes'])[1:])),
            }})
            assert not stale.isError, stale.content[0].text[:400]
            assert json.loads(stale.content[0].text)['status'] == 409
            assert (await call('state')) == before
            estimate = await call('get_occupied_board_area', kind=kind)
            assert estimate['empty'] is False
            assert estimate['revision'] == before['revision']
            pitch = board['pitch_mm']
            assert math.isclose(estimate['centre_span_mm'][0],
                                (estimate['hole_columns'] - 1) * pitch, abs_tol=1e-9)
            assert math.isclose(estimate['centre_span_mm'][1],
                                (estimate['hole_rows'] - 1) * pitch, abs_tol=1e-9)
            assert (await call('state')) == before
            print('Physical MCP occupied-area estimate', kind,
                  estimate['hole_columns'], 'x', estimate['hole_rows'],
                  'holes; revision unchanged')
        print('Physical', kind, 'valid, parts placed', sorted(board['placements']))
    pinout = await call('get_component_pinout', id='R1', kind='breadboard')
    assert pinout['pins'] and pinout['verification_status']
    bom = await call('generate_bill_of_materials', kind='breadboard')
    assert bom['items'] and sum(row['quantity'] for row in bom['items']) == 3, bom
    steps = await call('generate_assembly_instructions', kind='breadboard')
    assert len(steps['steps']) >= 3 and 'safety' in json.dumps(steps).lower()
    board = (await call('get_board_connectivity', kind='breadboard', hole='A3'))
    assert board
    for layer, fmt, magic in (('project', 'pdf', b'%PDF'), ('components', 'svg', b'<svg'),
                              ('bom', 'csv', b'category'), ('assembly', 'md', b'# Breadboard')):
        exported = await call('export_physical_layout', kind='breadboard', layer=layer, format=fmt)
        raw = base64.b64decode(exported['bytes'])
        assert raw.lstrip()[:len(magic)] == magic or magic in raw[:400], (layer, raw[:60])
        print('Physical export', exported['name'], len(raw), 'bytes')
    # Wrong jumper between two groups used by different nets must be reported, then removed.
    layout = (await call('generate_breadboard_layout', kind='breadboard'))['circuit']['layouts']['breadboard']
    used = {h for pl in layout['placements'].values() for h in pl['pins'].values()}
    a, z = [pl['pins'][k] for pl in [layout['placements']['V1']] for k in 'ab']
    def free(h):
        return next(x for g in layout['groups'] if h in g for x in g if x not in used)
    wrong = await call('add_jumper', kind='breadboard', **{'from': free(a), 'to': free(z)})
    bad = await call('validate_physical_layout', kind='breadboard')
    assert not bad['valid'] and 'Short' in json.dumps(bad), bad
    jumper = wrong['circuit']['layouts']['breadboard']['jumpers'][-1]
    await call('remove_jumper', kind='breadboard', **{'from': jumper[0], 'to': jumper[1]})
    assert (await call('validate_physical_layout', kind='breadboard'))['valid']
    wired = await call('simulate_physical', kind='breadboard', mode='op', probe='out')
    print('Physical MCP: BOM rows', len(bom['items']), 'assembly steps', len(steps['steps']),
          'wrong jumper detected, repaired, as-wired OP', wired['rows'][0])
    await scenarios(call)
    await extended(call)
    print(f'PASS: {rev} observed revisions via real WebSocket. Flutter not involved.')


async def extended(call):
    """Newer analyses, reached exactly as an external client reaches them."""
    await call('example', name='rc')
    assert (await call('check'))['findings'] == []
    many = await call('simulate', mode='family', probe='out',
                      options=dict(part='R1', values=[1000, 10000], start=1, stop=100000))
    assert many['series'] and len(many['rows'][0]) == 3
    edge = await call('simulate', mode='tran', probe='out', options=dict(stop=.02, maxstep=1e-5))
    values = {p['id']: p['value'] for p in (await call('state'))['circuit']['parts']}
    rise = edge['waveform_features']['out']['transition_10_90_s']
    assert abs(rise/(math.log(9)*values['R1']*values['C1'])-1) < 2e-3
    symbolic = await call('simulate', mode='symbolic', probe='out', options={})
    assert abs(symbolic['poles'][0]['hz']*2*math.pi*values['R1']*values['C1']-1) < 1e-9
    await call('example', name='bjt')
    details = await call('simulate', mode='op', probe='out', options=dict(details=True))
    assert details['operating_point_details']['components']['Q1']['region'] == 'active'
    curves = await call('simulate', mode='curves', probe='out', options=dict(part='Q1'))
    volts, amps = curves['operating_point']
    nearest = min(curves['load_line'], key=lambda p: abs(p[1]-amps))
    assert curves['load_line'][0][0] > volts > 0 and nearest
    print('Extended analyses: check, family, edges, poles, region and device curves agree')


async def scenarios(call):
    """Schematic, solver, board, cut and assembly agree for the required circuits."""
    count = 0
    for name in ('rc', 'bjt', 'clip', 'fuzz', 'pot', 'tube_screamer_powered'):
        await call('example', name=name)
        reference = await call('simulate', mode='op', probe='out', options={})
        for kind in ('perfboard', 'stripboard', 'turretboard'):
            if kind == 'turretboard' and name == 'tube_screamer_powered':
                continue  # An eight-lead body does not fit between turrets.
            await call(f'generate_{kind}_layout', kind=kind, timeout=10)
            assert (await call('validate_physical_layout', kind=kind))['valid'], (name, kind)
            wired = await call('simulate_physical', kind=kind, mode='op', probe='out')
            expected = dict(zip(reference['nodes'], reference['rows'][0][1:], strict=True))
            found = dict(zip(wired['nodes'], wired['rows'][0][1:], strict=True))
            assert all(abs(found[n]-v) < 1e-6*max(1, abs(v)) for n, v in expected.items()), (name, kind)
            plan = {} if kind == 'turretboard' else await call('propose_board_cut', kind=kind)
            assert not plan or plan['hole_columns'] and plan['warnings']
            if plan.get('cut_needed'):
                cut = await call('apply_board_cut', kind=kind, keep=plan['keep'], confirm=True)
                board = cut['circuit']['layouts'][kind]
                assert [board['cols'], board['rows']] == [plan['finished_columns'], plan['finished_rows']]
                assert (await call('validate_physical_layout', kind=kind))['valid']
                await call('undo')
                await call('redo')
            assert (await call('generate_assembly_instructions', kind=kind))['steps']
            assert (await call('generate_bill_of_materials', kind=kind))
            count += 1
    print(f'Scenarios: {count} circuit/board pairs agree with the schematic after cutting')


async def exercise(directory, listener):
    port = listener.getsockname()[1]
    token = secrets.token_hex(32)
    env = dict(os.environ, TAPE_PORT=str(port), TAPE_TOKEN=token, TAPE_DATA=directory)
    base = f'127.0.0.1:{port}'
    headers = {'Authorization': 'Bearer '+token}
    server = subprocess.Popen([sys.executable, '-m', 'uvicorn', 'app.main:app',
                               '--fd', str(listener.fileno()), '--log-level', 'warning'],
                              pass_fds=(listener.fileno(),), env=env)
    try:
        async with httpx.AsyncClient(trust_env=False, timeout=.5) as http:
            for _ in range(100):
                assert server.poll() is None, 'Isolated server exited'
                try:
                    r = await http.post('http://'+base+'/api/health', headers=headers, json={})
                    r.raise_for_status()
                    break
                except httpx.TransportError:
                    await asyncio.sleep(.1)
            else:
                raise TimeoutError('Backend unavailable')
        params = StdioServerParameters(command=sys.executable, args=['-m', 'app.bridge'],
                                       env={k:env[k] for k in ('TAPE_PORT', 'TAPE_TOKEN',
                                           'PYTHONPATH', 'PYTHONDONTWRITEBYTECODE', 'PATH')})
        async with connect('ws://'+base+'/events', additional_headers=headers, proxy=None) as ws:
            async with stdio_client(params) as streams:
                async with ClientSession(*streams) as client:
                    await client.initialize()
                    await verify(client, ws)
    finally:
        server.terminate()
        try:
            server.wait(5)
        except subprocess.TimeoutExpired:
            server.kill()
            server.wait()


if __name__ == '__main__':
    if sys.argv[1:] != ['--isolated'] or not __debug__:
        raise SystemExit('Use Start.command --live-check with assertions enabled')
    os.chdir(Path(__file__).resolve().parents[1] / 'backend')
    with tempfile.TemporaryDirectory(prefix='tape-test-', dir=Path.cwd()) as temp:
        with socket.socket() as sock:
            sock.bind(('127.0.0.1', 0))
            asyncio.run(exercise(temp, sock))
