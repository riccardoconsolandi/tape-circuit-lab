"""Launcher acceptance uses real processes, a private database and ephemeral TCP."""
import os
from pathlib import Path
import shutil
import socket
import subprocess
import sys
import time

import httpx
import pytest


@pytest.mark.skipif(os.name != 'posix', reason='POSIX inherited socket launcher')
def test_owned_session(tmp_path):
    root = Path(__file__).resolve().parents[2]
    (tmp_path/'scripts').mkdir()
    (tmp_path/'frontend').mkdir()
    shutil.copyfile(root/'scripts/start.py', tmp_path/'scripts/start.py')
    shutil.copytree(root/'backend/app', tmp_path/'backend/app', ignore=shutil.ignore_patterns('__pycache__'))
    env = dict(os.environ, TAPE_PORT='0', TAPE_DATA=str(tmp_path/'data'))
    args = [sys.executable, 'scripts/start.py', '--headless']
    file = tmp_path/'.session'
    with socket.socket() as probe:
        try:
            probe.bind(('127.0.0.1', 0))
        except PermissionError:
            pytest.skip('Requires local TCP bind permission. Re-run outside restricted sandbox.')
        old = str(probe.getsockname()[1]) + '\n' + 'a'*64
    file.write_text(old)
    file.chmod(0o600)
    owner = subprocess.Popen(args, cwd=tmp_path, env=env)
    try:
        for _ in range(150):
            assert owner.poll() is None
            if file.exists() and file.read_text() not in ('', old):
                break
            time.sleep(.1)
        else:
            pytest.fail('Session not published')
        assert next(tmp_path.glob('.session.stale-*')).read_text() == old
        port, token = file.read_text().splitlines()
        assert file.stat().st_mode & 0o077 == 0
        second = subprocess.run(args, cwd=tmp_path, env=env, timeout=5)
        assert second.returncode != 0
        assert file.read_text().splitlines() == [port, token]
        with httpx.Client(trust_env=False) as client:
            response = client.post(f'http://127.0.0.1:{port}/api/health', json={},
                                   headers={'Authorization':'Bearer '+token})
            assert response.json()['engine'] == 'FastAPI'
    finally:
        owner.terminate()
        owner.wait(timeout=10)
    assert owner.returncode == 0 and not file.exists()
    with socket.socket() as client:
        assert client.connect_ex(('127.0.0.1', int(port))) != 0
    if sys.platform == 'darwin':
        # No editor in the isolated checkout. Failure must release the backend.
        broken = subprocess.run(args[:-1], cwd=tmp_path, env=env, timeout=15)
        assert broken.returncode != 0 and not file.exists()


@pytest.mark.skipif(os.name != 'posix', reason='POSIX inherited socket launcher')
def test_backend_ends_with_a_force_quit_launcher(tmp_path):
    root = Path(__file__).resolve().parents[2]
    (tmp_path/'scripts').mkdir()
    shutil.copyfile(root/'scripts/start.py', tmp_path/'scripts/start.py')
    shutil.copytree(root/'backend/app', tmp_path/'backend/app', ignore=shutil.ignore_patterns('__pycache__'))
    env = dict(os.environ, TAPE_PORT='0', TAPE_DATA=str(tmp_path/'data'),
               TAPE_SESSION_ROOT=str(tmp_path), HOME=str(tmp_path))
    owner = subprocess.Popen([sys.executable, 'scripts/start.py', '--headless'], cwd=tmp_path, env=env)
    file = tmp_path/'.session'
    try:
        for _ in range(150):
            assert owner.poll() is None
            if file.exists() and '\n' in file.read_text():
                break
            time.sleep(.1)
        else:
            pytest.fail('Session not published')
        port, token = file.read_text().splitlines()
        with httpx.Client(trust_env=False) as client:
            granted = client.post(f'http://127.0.0.1:{port}/api/external_access', json={'action': 'enable'},
                                  headers={'Authorization': 'Bearer '+token})
            assert granted.status_code == 200, granted.text
        assert (tmp_path/'.external-access').exists()
    finally:
        owner.kill()
        owner.wait(timeout=10)
    for _ in range(80):
        with socket.socket() as client:
            if client.connect_ex(('127.0.0.1', int(port))) != 0:
                break
        time.sleep(.1)
    else:
        pytest.fail('Backend outlived its force-quit launcher')
    for _ in range(30):
        if not (tmp_path/'.external-access').exists():
            break
        time.sleep(.1)
    assert not (tmp_path/'.external-access').exists()
