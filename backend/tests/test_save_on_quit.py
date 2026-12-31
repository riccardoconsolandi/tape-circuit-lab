"""What closing the window has to ask about, and the project file in a chosen folder."""
import base64
import io
import json
import zipfile

from starlette.testclient import TestClient

from app.main import app, token


def test_draft_status_and_project_file(tmp_path, monkeypatch):
    from app import main
    from app.persistence import Store
    monkeypatch.setattr(main, 'store', Store(tmp_path / 'data'))
    folder = tmp_path / 'scelta'
    folder.mkdir()
    monkeypatch.setenv('TAPE_PROJECT_FOLDER', str(tmp_path / 'predefinita'))
    with TestClient(app, headers={'Authorization': 'Bearer ' + token}) as client:
        def call(op, code=200, **payload):
            response = client.post('/api/v1/' + op, json=payload)
            assert response.status_code == code, response.text
            return response.json()

        def status():
            found = call('draft_status')
            return found['name'], found['changed']

        def value_in(path):
            with zipfile.ZipFile(path) as archive:
                parts = json.loads(archive.read('circuit.json'))['parts']
            return next(p['value'] for p in parts if p['id'] == 'R1')

        # An untouched start is not work; an edit is.
        assert status() == (None, False)
        rev = call('value', revision=0, id='R1', value=2200)['revision']
        assert status() == (None, True)

        # A save that cannot write its file saves nothing.
        call('save', 422, revision=rev, name='filtro', folder=str(tmp_path / 'manca'))
        assert call('list') == [] and status() == (None, True)

        call('save', revision=rev, name='filtro', folder=str(folder))
        assert status() == ('filtro', False) and value_in(folder / 'filtro.zip') == 2200

        rev = call('value', revision=rev, id='R1', value=3300)['revision']
        assert status() == ('filtro', True) and value_in(folder / 'filtro.zip') == 2200
        rev = call('undo', revision=rev)['revision']
        assert status() == ('filtro', False)
        rev = call('redo', revision=rev)['revision']

        # Later saves rewrite the file without being told the folder again.
        call('save', revision=rev, name='filtro', overwrite=True)
        assert status() == ('filtro', False) and value_in(folder / 'filtro.zip') == 3300
        assert [p.name for p in folder.iterdir()] == ['filtro.zip']

        # The file in the folder can be imported again.
        archive = base64.b64encode((folder / 'filtro.zip').read_bytes()).decode()
        rev = call('import', revision=rev, archive=archive)['revision']
        assert status() == (None, False)

        # Undo goes back to the project the circuit belonged to, not to the current one.
        rev = call('open', revision=rev, name='filtro')['revision']
        rev = call('create', revision=rev)['revision']
        assert status() == (None, False)
        rev = call('undo', revision=rev)['revision']
        assert status() == ('filtro', False)

        # Somebody else's file is not replaced without a yes.
        (folder / 'altro.zip').write_bytes(b'mio')
        call('save', 422, revision=rev, name='altro', folder=str(folder))
        assert (folder / 'altro.zip').read_bytes() == b'mio'
        call('save', revision=rev, name='altro', folder=str(folder), overwrite=True)
        assert value_in(folder / 'altro.zip') == 3300

        # The default folder is made on first use.
        call('save', revision=rev, name='nuovo', folder=str(tmp_path / 'predefinita'))
        assert (tmp_path / 'predefinita' / 'nuovo.zip').is_file()

        # Imported JSON is another circuit: it must not be saved over the open project.
        circuit = call('state')['circuit']
        call('replace', revision=rev, circuit=circuit, detached=True)
        assert status() == (None, False)


def test_an_older_draft_finds_its_saved_project(tmp_path):
    from app.persistence import Store
    store = Store(tmp_path)
    rev, circuit = store.read()
    store.change(rev, 'save', {'name': 'vecchio'}, circuit)
    with store.write():
        store.db.execute('DELETE FROM origins')
    assert Store(tmp_path).unsaved() == ('vecchio', False)
