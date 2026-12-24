"""The backend writes exports into the folder chosen by the person starting it."""
import base64

import pytest
from app.main import save_export


def payload(name, data=b'x'):
    return dict(name=name, bytes=base64.b64encode(data).decode())


def test_unconfigured_folder_refuses(monkeypatch):
    monkeypatch.delenv('TAPE_EXPORT_DIR', raising=False)
    with pytest.raises(ValueError, match='not configured'):
        save_export(payload('a.png'))


def test_writes_into_configured_folder(monkeypatch, tmp_path):
    monkeypatch.setenv('TAPE_EXPORT_DIR', str(tmp_path / 'deep' / 'er'))
    r = save_export(payload('board.png', b'\x89PNG data'))
    assert (tmp_path / 'deep' / 'er' / 'board.png').read_bytes() == b'\x89PNG data'
    assert r['size'] == 9 and r['path'].endswith('board.png')
    assert not list((tmp_path / 'deep' / 'er').glob('*.part'))


@pytest.mark.parametrize('name', ['../escape.png', '/etc/passwd', 'a/b.png', '.hidden', '', 'x\x00.png'])
def test_rejects_names_that_leave_the_folder(monkeypatch, tmp_path, name):
    monkeypatch.setenv('TAPE_EXPORT_DIR', str(tmp_path))
    with pytest.raises(ValueError):
        save_export(payload(name))
    assert not list(tmp_path.iterdir())


def test_rejects_bad_base64(monkeypatch, tmp_path):
    monkeypatch.setenv('TAPE_EXPORT_DIR', str(tmp_path))
    with pytest.raises(ValueError):
        save_export(dict(name='a.png', bytes='not base64 !!'))


def test_concurrent_exports_preserve_existing_files(monkeypatch, tmp_path):
    from concurrent.futures import ThreadPoolExecutor
    monkeypatch.setenv('TAPE_EXPORT_DIR', str(tmp_path))
    (tmp_path / 'board.png').write_bytes(b'original')
    with ThreadPoolExecutor(max_workers=8) as pool:
        results = list(pool.map(lambda i: save_export(payload('board.png', str(i).encode())), range(12)))
    assert (tmp_path / 'board.png').read_bytes() == b'original'
    paths = [result['path'] for result in results]
    assert len(set(paths)) == 12
    assert {__import__('pathlib').Path(path).read_bytes() for path in paths} == {str(i).encode() for i in range(12)}
    assert not list(tmp_path.glob('.tape-*'))
