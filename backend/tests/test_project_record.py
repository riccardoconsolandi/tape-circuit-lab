"""Saving a project keeps its analyses; the archive carries them and the window's images."""
import base64
import io
import zipfile

from starlette.testclient import TestClient

from app.main import app, token

PNG = base64.b64encode(b'\x89PNG\r\n\x1a\n' + b'x' * 32).decode()


def members(archive):
    with zipfile.ZipFile(io.BytesIO(base64.b64decode(archive))) as opened:
        return set(opened.namelist())


def test_analyses_and_images_travel_with_the_project(tmp_path, monkeypatch):
    from app import main
    from app.persistence import Store
    monkeypatch.setattr(main, 'store', Store(tmp_path))
    with TestClient(app, headers={'Authorization': 'Bearer ' + token}) as client:
        def call(op, **payload):
            response = client.post('/api/v1/' + op, json=payload)
            assert response.status_code == 200, response.text
            return response.json()

        assert call('analyses', revision=0)['analyses'] == {}
        for mode in ('op', 'ac'):
            call('simulate', revision=0, mode=mode, probe='out')
        kept = call('analyses', revision=0)['analyses']
        assert set(kept) == {'op', 'ac'} and not kept['ac']['stale']
        call('save', revision=0, name='filtro')

        archive = call('export', revision=0, images={'schematic': PNG})['archive']
        assert {'circuit.json', 'manifest.json', 'images/schematic.png', 'results/ac.json',
                'results/ac.csv', 'netlists/ac.cir', 'results/op.json'} <= members(archive)

        # Another project starts with none, and the saved one brings its own back.
        empty = call('create', revision=0)
        assert call('analyses', revision=empty['revision'])['analyses'] == {}
        opened = call('open', revision=empty['revision'], name='filtro')
        assert call('analyses', revision=opened['revision'])['analyses'] == kept

        # A changed value keeps the result and says it is out of date, also after a round trip.
        changed = call('value', revision=opened['revision'], id='R1', value=22000)
        assert call('analyses', revision=changed['revision'])['analyses']['ac']['stale']
        old = call('export', revision=changed['revision'])['archive']
        gone = call('create', revision=changed['revision'])
        now = call('import', revision=gone['revision'], archive=old)['revision']
        back = call('analyses', revision=now)['analyses']
        assert back['ac']['stale'] and back['ac']['result']['rows'] == kept['ac']['result']['rows']

        fresh = call('import', revision=now, archive=archive)
        assert not call('analyses', revision=fresh['revision'])['analyses']['ac']['stale']

        for images in ({'../x': PNG}, {'schematic': base64.b64encode(b'GIF89a').decode()}):
            refused = client.post('/api/v1/export',
                                  json=dict(revision=fresh['revision'], images=images))
            assert refused.status_code == 422, refused.text


def test_a_run_that_ends_after_another_project_opened_is_not_filed(tmp_path, monkeypatch):
    from types import SimpleNamespace

    from app import main, record
    from app.core import lowpass
    from app.persistence import Store
    store = Store(tmp_path)
    monkeypatch.setattr(main, 'store', store)
    job = SimpleNamespace(project=store.project, result={'mode': 'op', 'rows': []})
    main.keep_result(lowpass(), job)
    assert set(record.analyses(store, lowpass())) == {'op'}

    # An edit keeps the same project; a new one takes its place.
    revision = store.read()[0]
    store.change(revision, 'create', {}, lowpass())
    main.keep_result(lowpass(), job)
    assert record.analyses(store, lowpass()) == {}
