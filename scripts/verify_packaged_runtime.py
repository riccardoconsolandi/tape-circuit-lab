"""Exercise a relocated signed bundle using its real launcher and backend.

The copy and all session/project files are disposable. No development
checkout paths supply application Python modules or the editor.
"""
import argparse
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

    def __init__(self, command, cwd, env, sandbox):
        # The published client settings must work with nothing but the user's home.
        self.env = {k: env[k] for k in ('PATH', 'HOME')}
        self.process = subprocess.Popen([*sandbox, '/bin/sh', '-c', command], cwd=cwd, env=self.env, text=True,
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


def external(call, tmp, env, session_root, sandbox):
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
    client = Adapter(line, tmp, env, sandbox)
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


def sandbox_command():
    sandbox = Path('/usr/bin/sandbox-exec')
    if not sandbox.is_file():
        print('SKIP: sandbox-exec unavailable; running with a clean environment')
        return []
    forbidden = [
        Path('/opt/homebrew'), Path('/usr/local'), Path('/Library/Frameworks'),
        ROOT / 'build/deps', ROOT / 'backend/.venv',
        ROOT.parents[2] / 'Runtime',
    ]
    paths = sorted({str(path) for directory in forbidden for path in (directory, directory.resolve())})
    rules = ' '.join(f'(subpath {json.dumps(path)})' for path in paths)
    prefix = [str(sandbox), '-p', f'(version 1)(allow default)(deny file-read* {rules})']
    probe = subprocess.run([*prefix, '/usr/bin/true'], capture_output=True, text=True)
    if probe.returncode:
        raise SystemExit(f'Cannot run the packaged isolation check: {probe.stderr.strip()}')
    return prefix


def probe_runtime(runtime, tmp, env, sandbox):
    python_home = runtime / 'Python.framework/Versions/3.13'
    python = python_home / 'bin/python3.13'
    ngspice = runtime / 'ngspice/bin/ngspice'
    spice_dir = runtime / 'ngspice/share/ngspice'
    probe_env = dict(env, PYTHONHOME=str(python_home), PYTHONNOUSERSITE='1',
                     PYTHONDONTWRITEBYTECODE='1', TAPE_NGSPICE=str(ngspice),
                     SPICE_LIB_DIR=str(spice_dir), SPICE_SCRIPTS=str(spice_dir/'scripts'))
    # Load native scientific and data dependencies under the same restriction.
    subprocess.run([*sandbox, str(python), '-c', """
import math
import sys
from pathlib import Path
from app.demos import demo
from app.engine import simulator
from app.spice import simulate
import ssl, sqlite3, lzma, decimal, numpy, scipy.linalg, soundfile, sympy
from cryptography.hazmat.bindings import _rust
assert Path(sys.executable).resolve() == Path(sys.argv[1]).resolve()
assert Path(simulator()).resolve() == Path(sys.argv[2]).resolve()
assert scipy.linalg.det(numpy.diag([2., 3.])) == 6.
assert soundfile.available_formats()['WAV']
for mod in (numpy, scipy, soundfile, sympy, _rust):
    assert Path(mod.__file__).resolve().is_relative_to(Path(sys.prefix).resolve()), mod
frequency, gain, _ = simulate(demo('rc'), 'ac')['rows'][600]
assert math.isclose(frequency, 1000, rel_tol=1e-10), frequency
assert math.isclose(gain, 1 / math.hypot(1, 2 * math.pi * frequency * 10_000 * 1e-7),
                    rel_tol=1e-7), gain
""", str(python), str(ngspice)], cwd=runtime/'backend', env=probe_env, check=True, timeout=30)
    # This fixed fixture is independent of projects and exercises the installed
    # startup file: without analog.cm the gain model has no implementation.
    deck = Path(tmp)/'xspice.cir'
    deck.write_text("""XSPICE gain
V1 in 0 1
A1 in out gain_model
.model gain_model gain(gain=2)
R1 out 0 1k
.op
.control
run
print v(out)
quit
.endc
.end
""")
    result = subprocess.run([*sandbox, str(ngspice), '-n', '-b', str(deck)], cwd=tmp,
                            env=probe_env, text=True, capture_output=True, check=True, timeout=30)
    assert 'v(out) = 2.000000e+00' in result.stdout, result.stdout + result.stderr
    assert not result.stderr.strip(), result.stderr
    print('PASS: bundled Python, scientific packages, analytic RC gain and XSPICE (1 V × 2 = 2 V)')


def assert_python_process(owner, runtime, env):
    home = runtime / 'Python.framework/Versions/3.13'
    # A framework build re-launches itself through the Python.app inside the framework.
    pythons = (str(home/'bin/python3.13'), str(home/'Resources/Python.app/Contents/MacOS/Python'))
    snapshot = subprocess.check_output(['/bin/ps', '-axww', '-o', 'pid=,ppid=,command='],
                                       text=True, env=env)
    processes = {}
    for line in snapshot.splitlines():
        pid, parent, command = line.strip().split(maxsplit=2)
        processes.setdefault(int(parent), []).append((int(pid), command))
    owners = [pid for pid, command in processes.get(owner.pid, [])
              if command.startswith(tuple(f'{p} scripts/start.py --headless' for p in pythons))]
    assert len(owners) == 1, 'Launcher did not start its bundled Python'
    assert any(command.startswith(tuple(f'{p} -m uvicorn ' for p in pythons))
               for _, command in processes.get(owners[0], [])), 'Backend did not use bundled Python'


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('app', type=Path)
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(prefix='tape-release-') as tmp:
        target = Path(tmp).resolve() / 'Moved TAPE Circuit Lab.app'
        shutil.copytree(args.app.resolve(), target, symlinks=True)
        session_root = Path(tmp)/'session'
        home = Path(tmp)/'home'
        home.mkdir()
        env = dict(PATH='/usr/bin:/bin:/usr/sbin:/sbin', HOME=str(home), TMPDIR=tmp,
                   TAPE_SESSION_ROOT=str(session_root), TAPE_DATA=str(session_root/'projects'),
                   TAPE_PORT='0')
        runtime = target/'Contents/Resources/Runtime'
        sandbox = sandbox_command()
        probe_runtime(runtime, tmp, env, sandbox)
        # An application launched from a shell must also ignore hostile Python settings.
        launch_env = dict(env, PYTHONHOME='/unavailable', PYTHONPATH='/unavailable',
                          PYTHONPYCACHEPREFIX='/unavailable')
        launcher = target/'Contents/MacOS/TapeLauncher'
        owner = subprocess.Popen([*sandbox, str(launcher), '--headless'], cwd=tmp, env=launch_env)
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
            assert_python_process(owner, runtime, env)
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
            sdk = subprocess.run([*sandbox, str(runtime/'Start.command'), '--check-rc'],
                                 cwd=tmp, env=env, text=True, capture_output=True, timeout=60)
            if sdk.returncode:
                raise RuntimeError(sdk.stdout + sdk.stderr)
            assert 'PASS.' in sdk.stdout, f'RC MCP stdout={sdk.stdout!r}; stderr={sdk.stderr!r}'
            state = call('state', {})
            assert next(p['value'] for p in state['circuit']['parts'] if p['id']=='R1')==20000
            external(call, tmp, env, session_root, sandbox)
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
