"""Own a private loopback backend and, optionally, the Flutter client."""
from contextlib import contextmanager
import os
from pathlib import Path
import re
import secrets
import signal
import socket
import stat
import subprocess
import sys
import time

import httpx

root = Path(__file__).resolve().parents[1]
state_root = Path(os.environ.get('TAPE_SESSION_ROOT', str(root))).expanduser().resolve()
session = state_root / '.session'
external = state_root / '.external-access'
stopping = False


def stop_requested(*_):
    global stopping
    stopping = True


def checked_session():
    info = session.lstat()
    if (not stat.S_ISREG(info.st_mode) or info.st_size > 80 or info.st_nlink != 1
            or info.st_uid != os.getuid() or info.st_mode & 0o077):
        raise SystemExit('Unsafe .session file. Left untouched.')
    # A desktop session publishes only its port: the token stays with its own processes.
    match = re.fullmatch(r'([1-9][0-9]{0,4})\n(?:([a-f0-9]{64})\n?)?', session.read_text())
    if not match or int(match[1]) > 65535:
        raise SystemExit('Unrecognized .session file. Left untouched.')
    return match[1], match[2]


@contextmanager
def ownership():
    import fcntl
    # Serialize launches even when two instances request different ports.
    state_root.mkdir(parents=True, exist_ok=True, mode=0o700)
    # A stable writable lock coordinates the development and bundled launchers.
    fd = os.open(state_root / '.session.lock',
                 os.O_RDWR | os.O_CREAT | os.O_NOFOLLOW, 0o600)
    with os.fdopen(fd, 'rb') as lock:
        info = os.fstat(fd)
        if not stat.S_ISREG(info.st_mode) or info.st_uid != os.getuid() or info.st_mode & 0o077:
            raise SystemExit('Unsafe session lock.')
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            raise SystemExit('Session exists. Use --app for a running backend.')
        if os.path.lexists(session):
            old_port, _ = checked_session()
            with socket.socket() as test:
                test.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
                try:
                    test.bind(('127.0.0.1', int(old_port)))
                    test.listen()
                except OSError:
                    raise SystemExit('Session port in use. Existing .session left untouched.')
            # Keep the prior file, never replace an existing archive.
            archive = state_root / ('.session.stale-' + secrets.token_hex(12))
            os.link(session, archive, follow_symlinks=False)
            session.unlink()
        # Access granted to external clients never outlives the session that granted it.
        external.unlink(missing_ok=True)
        try:
            yield
        finally:
            external.unlink(missing_ok=True)


@contextmanager
def published(port, token):
    fd = os.open(session, os.O_CREAT | os.O_EXCL | os.O_WRONLY, 0o600)
    with os.fdopen(fd, 'w') as stream:
        try:
            stream.write(f'{port}\n{token}')
            stream.flush()
            yield
        finally:
            try:
                if os.path.samestat(os.fstat(fd), session.lstat()):
                    session.unlink()
            except FileNotFoundError:
                pass


def shutdown(process):
    if process.poll() is None:
        process.terminate()
        try:
            process.wait(5)
        except subprocess.TimeoutExpired:
            process.kill()
            process.wait()


def desktop(env, server=None):
    if env.get('TAPE_EDITOR_BUNDLE'):
        bundle = Path(env['TAPE_EDITOR_BUNDLE'])
    elif env.get('TAPE_DESKTOP') == '1':
        bundle = root / 'TAPE Circuit Lab.app/Contents/Resources/Editor.app'
    else:
        bundle = root / 'frontend/build/macos/Build/Products/Release/tape_circuit_lab.app'
    cmd = ([str(bundle / 'Contents/MacOS/tape_circuit_lab'), '-ApplePersistenceIgnoreState', 'YES']
           if sys.platform == 'darwin'
           else ['flutter', 'run', '--no-pub', '-d', {'win32':'windows','linux':'linux'}[sys.platform]])
    client = subprocess.Popen(cmd, cwd=root/'frontend' if (root/'frontend').is_dir() else root, env=env)
    try:
        while not stopping and client.poll() is None:
            if server and server.poll() is not None:
                raise SystemExit('Backend exited unexpectedly')
            time.sleep(.1)
        return client.poll() or 0
    finally:
        shutdown(client)


def main():
    for sig in (signal.SIGTERM, signal.SIGHUP, signal.SIGINT):
        signal.signal(sig, stop_requested)
    env = dict(os.environ, TAPE_DATA=os.getenv('TAPE_DATA', str(state_root/'projects')))
    if '--app' in sys.argv:
        if not session.exists():
            raise SystemExit('Start ./Start.command --headless first.')
        port, token = checked_session()
        if not token:
            raise SystemExit('This session already owns its window. --app attaches to a --headless one.')
        env['TAPE_PORT'], env['TAPE_TOKEN'] = port, token
        return desktop(env)

    with ownership(), socket.socket() as listener:
        listener.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        listener.bind(('127.0.0.1', int(os.getenv('TAPE_PORT', '8765'))))
        listener.listen()
        port = listener.getsockname()[1]
        token = secrets.token_hex(32)
        headless = '--headless' in sys.argv
        env.update(TAPE_PORT=str(port), TAPE_TOKEN=token, TAPE_EXTERNAL_FILE=str(external),
                   TAPE_MCP_COMMAND=str(root/'Start.command'),
                   TAPE_SESSION_ROOT=str(state_root), TAPE_OWNER_PID=str(os.getpid()))
        fd = listener.fileno()
        server = subprocess.Popen([sys.executable, '-m', 'uvicorn', 'app.main:app',
                                   '--fd', str(fd), '--no-access-log'],
                                  pass_fds=(fd,), cwd=root/'backend', env=env)
        try:
            url = f'http://127.0.0.1:{port}/api/health'
            with httpx.Client(trust_env=False, timeout=.5) as client:
                deadline = time.monotonic() + 15
                while time.monotonic() < deadline:
                    if stopping:
                        return 0
                    if server.poll() is not None:
                        raise SystemExit('Backend exited at startup')
                    try:
                        response = client.post(url, json={}, headers={'Authorization':'Bearer '+token})
                        response.raise_for_status()
                        if response.json().get('engine') == 'FastAPI':
                            break
                    except httpx.TransportError:
                        pass
                    time.sleep(.1)
                else:
                    raise SystemExit('Backend did not start')
            with published(port, token if headless else ''):
                print(f'TAPE ready on 127.0.0.1:{port}', flush=True)
                if not headless:
                    return desktop(env, server)
                while not stopping and server.poll() is None:
                    time.sleep(.1)
                return 0 if stopping else 1
        finally:
            shutdown(server)


if __name__ == '__main__':
    sys.exit(main())
