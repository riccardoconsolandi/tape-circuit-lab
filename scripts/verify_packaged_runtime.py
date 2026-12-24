"""Exercise a relocated signed bundle using its real launcher and backend.

The copy and all session/project files are disposable. No development
checkout paths supply application Python modules or the editor.
"""
import json
import os
from pathlib import Path
import shutil
import signal
import socket
import subprocess
import tempfile
import time
from urllib.request import build_opener, ProxyHandler, Request

ROOT = Path(__file__).resolve().parents[1]


class Adapter:
    """Minimal MCP stdio client speaking to the packaged adapter, as an AI client does."""

    def __init__(self, command, cwd, env):
        # The published client settings must work with nothing but the user's home.
        self.env = {k: env[k] for k in ('PATH', 'HOME')}
        self.process = subprocess.Popen(['/bin/sh', '-c', command], cwd=cwd, env=self.env, text=True,
                                        stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                        stderr=subprocess.DEVNULL)
        self.number = 0
        self.request('initialize', dict(protocolVersion='2024-11-05', capabilities={},
                                        clientInfo=dict(name='release-check', version='1')))
        self.write(dict(jsonrpc='2.0', method='notifications/initialized'))

    def write(self, message):
        self.process.stdin.write(json.dumps(message)+'\n')
        self.process.stdin.flush()

    def request(self, method, params):
        self.number += 1
        self.write(dict(jsonrpc='2.0', id=self.number, method=method, params=params))
        while True:
            line = self.process.stdout.readline()
            if not line:
                raise RuntimeError('Packaged MCP adapter closed')
            reply = json.loads(line)
            if reply.get('id') == self.number:
                assert 'error' not in reply, reply
                return reply['result']

    def call(self, op, **payload):
        result = self.request('tools/call', dict(name='circuit', arguments=dict(operation=op, payload=payload)))
        reply = json.loads(result['content'][0]['text'])
        return reply['status'], reply['data']

    def close(self):
        self.process.terminate()
        self.process.wait(timeout=10)


def external(call, runtime, tmp, env, session_root):
    """Off, read, edit, conflict and revocation with the packaged adapter."""
    credential = session_root/'.external-access'
    line = call('external_access', dict(action='status'))['adapter']
    assert str(tmp) not in line and '/Users/' not in line and '$HOME' in line
    launcher = Path(env['HOME'])/'Library/Application Support/TAPE Circuit Lab/mcp'
    assert not launcher.exists()
    # Turning access on once publishes the launcher; then start from the off state.
    call('external_access', dict(action='enable', mode='read'))
    assert launcher.stat().st_mode & 0o777 == 0o700
    assert json.loads(credential.read_text())['token'] not in launcher.read_text()
    call('external_access', dict(action='disable'))
    client = Adapter(line, tmp, env)
    try:
        assert client.call('state')[0] == 401 and not credential.exists()
        call('external_access', dict(action='enable', mode='read'))
        assert credential.stat().st_mode & 0o077 == 0
        first = json.loads(credential.read_text())['token']
        status, state = client.call('state')
        assert status == 200
        revision = state['revision']
        assert client.call('simulate', revision=revision, mode='op', probe='out')[0] == 200
        assert client.call('value', revision=revision, id='R1', value=12000)[0] == 403
        call('external_access', dict(action='enable', mode='edit'))
        assert json.loads(credential.read_text())['token'] != first
        assert client.call('value', revision=revision, id='R1', value=12000)[0] == 200
        assert client.call('value', revision=revision, id='R1', value=1)[0] == 409
        assert call('state', {})['revision'] == revision+1
        view = call('external_access', dict(action='status'))
        assert view['calls'] >= 2 and first not in json.dumps(view)
        call('undo', dict(revision=revision+1))
        call('external_access', dict(action='disable'))
        assert not credential.exists() and client.call('state')[0] == 401
        assert call('state', {})['revision'] == revision+2
    finally:
        client.close()
    print('PASS: packaged external access off, read, edit, conflict, undo and revocation')


def main():
    with tempfile.TemporaryDirectory(prefix='tape-release-') as tmp:
        target = Path(tmp) / 'Moved TAPE Circuit Lab.app'
        shutil.copytree(ROOT/'TAPE Circuit Lab.app', target, symlinks=True)
        session_root = Path(tmp)/'session'
        home = Path(tmp)/'home'
        home.mkdir()
        env = dict(os.environ, HOME=str(home), TAPE_SESSION_ROOT=str(session_root),
                   TAPE_DATA=str(session_root/'projects'), TAPE_PORT='0')
        launcher = target/'Contents/MacOS/TapeLauncher'
        owner = subprocess.Popen([str(launcher), '--headless'], cwd=tmp, env=env)
        session = session_root/'.session'
        try:
            for _ in range(150):
                if owner.poll() is not None:
                    raise RuntimeError(f'Packaged launcher exited {owner.returncode}')
                if session.exists() and len(session.read_text().splitlines()) == 2:
                    break
                time.sleep(.1)
            else:
                raise TimeoutError('No packaged session after 15 seconds')
            assert session.stat().st_mode & 0o077 == 0
            port, token = session.read_text().splitlines()
            opener = build_opener(ProxyHandler({}))

            def call(op, payload):
                url = f'http://127.0.0.1:{port}/api/v1/{op}'
                req = Request(url, json.dumps(payload).encode(),
                              headers={'Content-Type':'application/json',
                                       'Authorization':'Bearer '+token})
                with opener.open(req, timeout=30) as f:
                    return json.load(f)
            health = call('health', {})
            assert health['engine'] == 'FastAPI' and health['ngspice']
            state = call('state', {})
            revision = state['revision']
            # Fresh state loads the known reference RC. A real package catalog
            # and physical solver prove that the copied library is visible.
            result = call('simulate', dict(revision=revision, mode='op', probe='out'))
            assert all(abs(v-1)<1e-8 for v in result['rows'][0][1:])
            # Uses the bundled symbolic package.
            symbolic = call('simulate', dict(revision=revision, mode='symbolic', probe='out'))
            assert 's' in json.dumps(symbolic)
            board = call('generate_breadboard_layout', dict(revision=revision, kind='breadboard'))
            assert board['circuit']['layouts']['breadboard']['validation']['valid']
            runtime = target/'Contents/Resources/Runtime'
            sdk = subprocess.run([str(runtime/'Start.command'), '--check-rc'],
                                 cwd=tmp, env=env, text=True, capture_output=True, timeout=60)
            if sdk.returncode:
                raise RuntimeError(sdk.stdout + sdk.stderr)
            assert 'PASS.' in sdk.stdout, f'RC MCP stdout={sdk.stdout!r}; stderr={sdk.stderr!r}'
            state = call('state', {})
            assert next(p['value'] for p in state['circuit']['parts'] if p['id']=='R1')==20000
            external(call, runtime, tmp, env, session_root)
            print('PASS: relocated package FastAPI, MCP stdio, ngspice OP/AC and breadboard catalog')
            print(sdk.stdout)

        finally:
            if owner.poll() is None:
                owner.send_signal(signal.SIGTERM)
                owner.wait(timeout=20)
        assert not session.exists()
        with socket.socket() as test:
            assert test.connect_ex(('127.0.0.1', int(port))) != 0
        print('PASS: relocated package session and loopback port closed')


if __name__ == '__main__':
    main()
