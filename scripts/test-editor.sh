#!/bin/zsh
set -eu
cd "${0:A:h:h}"
export PYTHONPATH="$PWD/backend/.local-packages:$PWD/backend/.venv/lib/python3.13/site-packages"
export PYTHONDONTWRITEBYTECODE=1
export PATH="$HOME/development/flutter/bin:/opt/homebrew/bin:$PATH"
source scripts/python.sh
tape_find_python "$PWD"
export TAPE_PYTHON="$python"
exec "$python" -P - "$@" <<'PY'
import os, secrets, socket, subprocess, sys, tempfile, time
from pathlib import Path
import httpx

if sys.argv[1:] == ['--measure']:
    if os.environ.get('TAPE_EDITOR_TEST')!='isolated':
        raise SystemExit('Not running the isolated test')
    import asyncio, importlib.util
    spec = importlib.util.spec_from_file_location('check_rc','scripts/check_rc.py')
    rc = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(rc)
    async def measure():
        params=rc.StdioServerParameters(command=sys.executable,args=['-m','app.bridge'],
          cwd=str(Path('backend').resolve()),env={k:os.environ[k] for k in (
            'PATH','HOME','PYTHONPATH','PYTHONDONTWRITEBYTECODE','TAPE_PORT','TAPE_TOKEN')})
        async with rc.stdio_client(params) as streams:
            async with rc.ClientSession(*streams) as client:
                await client.initialize()
                await rc.check(client)
    asyncio.run(measure())
    sys.exit()

with tempfile.TemporaryDirectory(dir=Path.cwd()) as data, socket.socket() as sock:
    sock.bind(('127.0.0.1',0))
    port=str(sock.getsockname()[1])
    env=dict(os.environ,TAPE_DATA=data,TAPE_PORT=port,TAPE_TOKEN=secrets.token_hex(32),
             TAPE_EDITOR_TEST='isolated')
    fd=sock.fileno()
    proc=subprocess.Popen([sys.executable,'-m','uvicorn','app.main:app','--fd',str(fd),
                           '--no-access-log'],cwd='backend',pass_fds=(fd,),env=env)
    try:
        with httpx.Client(trust_env=False,timeout=.5) as client:
            for _ in range(100):
                if proc.poll() is not None: raise RuntimeError('Backend exited')
                try:
                    health=client.post(f'http://127.0.0.1:{port}/api/health',json={},
                        headers={'Authorization':'Bearer '+env['TAPE_TOKEN']})
                    health.raise_for_status()
                    assert health.json()['engine']=='FastAPI'
                    break
                except httpx.TransportError: time.sleep(.1)
            else: raise RuntimeError('Backend did not start')
        result=subprocess.run(['flutter','test','--no-pub','--reporter','expanded',
                               os.environ.get('TAPE_EDITOR_TEST_FILE','test/live_test.dart'), *(['--plain-name', os.environ['TAPE_EDITOR_TEST_FILTER']] if os.environ.get('TAPE_EDITOR_TEST_FILTER') else [])],env=env,cwd='frontend')
        sys.exit(result.returncode)
    finally:
        proc.terminate()
        try: proc.wait(5)
        except subprocess.TimeoutExpired:
            proc.kill()
            proc.wait()
PY
