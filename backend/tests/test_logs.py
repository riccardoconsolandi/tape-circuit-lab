import json
import os
import tempfile

from starlette.testclient import TestClient

os.environ.setdefault('TAPE_DATA', tempfile.mkdtemp())
os.environ.setdefault('TAPE_TOKEN', 'test-token-for-the-local-service-only')

from app import logs  # noqa: E402
from app.main import app, store  # noqa: E402

AUTH = {'Authorization': 'Bearer ' + os.environ['TAPE_TOKEN']}


def lines(folder):
    for handler in logs.logger.handlers:
        handler.flush()
    path = folder / 'logs' / 'tape.log'
    return [json.loads(line) for line in path.read_text().splitlines()] if path.exists() else []


def test_requests_and_jobs_are_recorded_without_user_content(tmp_path):
    logs.configure(tmp_path)
    try:
        secret = 'SecretProjectName'
        with TestClient(app) as client:
            revision = client.post('/api/state', json={}, headers=AUTH).json()['revision']
            assert lines(tmp_path) == []  # A successful poll leaves no line.
            refused = client.post('/api/open', json={'revision': revision, 'name': secret},
                                  headers=AUTH)
            assert refused.status_code >= 400
            assert client.post('/api/state', json={}).status_code == 401
            job = client.post('/api/start', headers=AUTH, json={
                'revision': revision, 'mode': 'op', 'probe': secret}).json()['job']
            while client.post('/api/job', json={'job': job}, headers=AUTH).json()['status'] == 'running':
                pass
        found = lines(tmp_path)
        text = (tmp_path / 'logs' / 'tape.log').read_text()
        assert secret not in text
        assert os.environ['TAPE_TOKEN'] not in text
        opened = next(x for x in found if x.get('op') == 'open')
        assert opened['status'] == refused.status_code
        assert opened['id'] == refused.headers['x-request-id']
        assert any(x.get('status') == 401 and x.get('caller') == 'rejected' for x in found)
        ran = next(x for x in found if x['event'] == 'job')
        assert ran['id'] == job and ran['mode'] == 'op' and ran['status'] in ('done', 'failed')
    finally:
        logs.configure(store.directory)


def test_the_file_is_bounded(tmp_path, monkeypatch):
    monkeypatch.setattr(logs, 'MAX_BYTES', 2000)
    logs.configure(tmp_path)
    try:
        for number in range(400):
            logs.log('tick', number=number)
        files = sorted(p.name for p in (tmp_path / 'logs').iterdir())
        assert files == ['tape.log', 'tape.log.1', 'tape.log.2', 'tape.log.3']
        assert all(p.stat().st_size <= 2000 for p in (tmp_path / 'logs').iterdir())
    finally:
        monkeypatch.undo()
        logs.configure(store.directory)


def test_a_folder_that_cannot_be_written_does_not_stop_the_service(tmp_path):
    (tmp_path / 'logs').write_text('a file where the folder should be')
    try:
        logs.configure(tmp_path)
        logs.log('tick')
    finally:
        logs.configure(store.directory)
