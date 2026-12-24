"""Portable, revision-bound audio with real ngspice rendering."""
import base64
import hashlib
import io
import json
import os
import secrets
import zipfile

import numpy as np
import pytest
from app.lab import encode
from app.persistence import Store
from starlette.testclient import TestClient


def wav():
    x = .4*np.sin(np.arange(4800)*2*np.pi*1000/48000)
    return encode(x, 48000)


def test_audio_roundtrip_and_recovery(tmp_path, monkeypatch):
    monkeypatch.setenv('TAPE_TOKEN', os.environ.get('TAPE_TOKEN',secrets.token_hex(32)))
    monkeypatch.setenv('TAPE_DATA', str(tmp_path/'initial'))
    from app import main
    monkeypatch.setattr(main, 'store', Store(tmp_path/'first'))
    payload = wav()
    digest = hashlib.sha256(base64.b64decode(payload)).hexdigest()
    with TestClient(main.app, headers={'Authorization':'Bearer '+main.token}) as client:
        def call(op, status=200, **kw):
            response = client.post('/api/'+op, json=kw)
            assert response.status_code == status, response.text
            return response.json()

        with client.websocket_connect('/events') as ws:
            assert ws.receive_json()['revision'] == 0
            initial = call('attach_audio', revision=0, wav=payload, options=dict(amplitude=.5))
            assert ws.receive_json()['revision'] == 1
        assert initial['revision'] == 1
        assert initial['circuit']['audio']['digest'] == digest
        assert 'wav' not in initial['circuit']['audio']['options']
        before = call('simulate', revision=1, mode='audio',probe='out')
        assert before['frames'] == 4800
        assert before['options']['amplitude'] == .5
        assert 'wav' not in before['options']
        call('value', revision=1, id='R1', value=20000)
        after = call('simulate', revision=2, mode='audio',probe='out')
        assert before['sha256'] != after['sha256']
        assert np.linalg.norm(np.asarray(after['rows'])[:,1]) < np.linalg.norm(np.asarray(before['rows'])[:,1])
        assert call('get_audio', revision=2)['options']['wav'] == payload
        call('attach_audio',status=409,revision=1,wav=payload,options={})
        call('attach_audio',status=422,revision=2,wav='abc',options={})
        # Identical bytes on a new revision still occupy one blob.
        call('attach_audio',revision=2,options=dict(amplitude=.25))
        assert main.store.db.execute('SELECT count(*) FROM audio_media').fetchone()[0] == 1
        call('save',revision=3,name='audio_project')
        archive = call('export',revision=3,include=['op','ac'])['archive']
        with zipfile.ZipFile(io.BytesIO(base64.b64decode(archive))) as z:
            assert z.read('media/source.wav') == base64.b64decode(payload)
            assert json.loads(z.read('manifest.json'))['files']['media/source.wav'] == digest
            members = {n:z.read(n) for n in z.namelist()}
        call('clear_audio',revision=3)
        call('get_audio',status=422,revision=4)
        call('undo',revision=4)
        assert call('get_audio',revision=5)['options']['amplitude'] == .25
        main.store.db.close()
        main.store = Store(tmp_path/'first')
        assert call('get_audio',revision=5)['digest'] == digest
        call('redo',revision=5)
        call('open',revision=6,name='audio_project')
        assert call('get_audio',revision=7)['options']['wav'] == payload
        call('recover',revision=7,target=1)
        assert call('get_audio',revision=8)['options']['amplitude'] == .5
        main.store.db.close()
        main.store = Store(tmp_path/'second')
        call('import',revision=0,archive=archive)
        assert call('get_audio',revision=1)['options']['wav'] == payload
        portable=call('simulate',revision=1,mode='audio',probe='out')
        assert portable['options']['amplitude'] == .25
        # Tampering must preserve both revision and original attachment.
        members['media/source.wav'] += b'0'
        buf=io.BytesIO()
        with zipfile.ZipFile(buf,'w') as z:
            for n,raw in members.items():
                z.writestr(n,raw)
        call('import',status=422,revision=1,archive=base64.b64encode(buf.getvalue()).decode())
        assert call('state')['revision'] == 1
        assert call('get_audio',revision=1)['digest'] == digest
    main.store.db.close()


def test_audio_rejects_missing_media_and_unbounded_settings(tmp_path,monkeypatch):
    monkeypatch.setenv('TAPE_TOKEN', os.environ.get('TAPE_TOKEN',secrets.token_hex(32)))
    monkeypatch.setenv('TAPE_DATA', str(tmp_path/'initial'))
    from app import main
    monkeypatch.setattr(main,'store',Store(tmp_path))
    with TestClient(main.app,headers={'Authorization':'Bearer '+main.token}) as client:
        for encoded,options in ((wav(),dict(frames=48001)),
                                (wav(),dict(channel='right')),
                                (base64.b64encode(b'0'*5_000_001).decode(),{})):
            resp=client.post('/api/attach_audio',json=dict(revision=0,wav=encoded,options=options))
            assert resp.status_code == 422, resp.text
        c=client.post('/api/state',json={}).json()['circuit']
        c['audio']=dict(digest='0'*64,options={})
        assert client.post('/api/replace',json=dict(revision=0,circuit=c)).status_code == 422
        assert client.post('/api/state',json={}).json()['revision'] == 0
        assert main.store.db.execute('SELECT count(*) FROM audio_media').fetchone()[0] == 0
    main.store.db.close()


def test_attach_race_does_not_store_or_overwrite(tmp_path,monkeypatch):
    import threading
    monkeypatch.setenv('TAPE_TOKEN', os.environ.get('TAPE_TOKEN',secrets.token_hex(32)))
    monkeypatch.setenv('TAPE_DATA', str(tmp_path/'initial'))
    from app import main
    monkeypatch.setattr(main,'store',Store(tmp_path))
    original = main.checked_attachment
    started, resume = threading.Event(),threading.Event()

    def delayed(*args):
        checked = original(*args)
        started.set()
        assert resume.wait(5)
        return checked

    monkeypatch.setattr(main,'checked_attachment', delayed)
    with TestClient(main.app,headers={'Authorization':'Bearer '+main.token}) as client:
        responses=[]
        worker=threading.Thread(target=lambda: responses.append(client.post(
            '/api/attach_audio',json=dict(revision=0,wav=wav(),options={}))))
        worker.start()
        try:
            assert started.wait(5)
            response=client.post('/api/value',json=dict(revision=0,id='R1',value=33000))
            assert response.status_code == 200,response.text
        finally:
            resume.set()
            worker.join(5)
        assert not worker.is_alive()
        assert responses[0].status_code == 409, responses[0].text
        state=client.post('/api/state',json={}).json()
        assert state['revision'] == 1
        assert state['circuit']['audio'] is None
        assert state['circuit']['parts'][1]['value'] == 33000
        assert main.store.db.execute('SELECT count(*) FROM audio_media').fetchone()[0] == 0
    main.store.db.close()
