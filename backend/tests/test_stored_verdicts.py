"""A project saved by an earlier version opens with the verdicts of this one."""
import asyncio
import os
import secrets

import httpx
import pytest

from app.core import Circuit, Part
from app.persistence import Store
from app.physical import execute
from app.workbench import refresh_layouts


@pytest.fixture
def service(tmp_path, monkeypatch):
    monkeypatch.setenv('TAPE_TOKEN', os.environ.get('TAPE_TOKEN', secrets.token_hex(32)))
    monkeypatch.setenv('TAPE_DATA', str(tmp_path / 'initial'))
    from app import main
    store = Store(tmp_path / 'test')
    monkeypatch.setattr(main, 'store', store)
    yield main
    store.db.close()


def dangerous():
    """Two 20 V sources in series on a perfboard; the saved verdict hides the danger."""
    c = Circuit(parts=[Part(id='V1', a='a', b='0', value=20), Part(id='V2', a='b', b='a', value=20),
                       Part(id='R1', a='b', b='0', value=1e5)])
    board = execute(c, {}, 'generate_perfboard_layout', dict(timeout=10, kind='perfboard'))
    c = c.model_copy(update=dict(layouts=dict(perfboard=board)))
    return refresh_layouts(c)


def aged(c):
    c = c.model_copy(deep=True)
    board = c.layouts['perfboard']
    board['validation'] = dict(board['validation'], valid=True, hazards=[], warnings=[])
    return c


def calls(main, *requests):
    async def run():
        async with httpx.AsyncClient(transport=httpx.ASGITransport(app=main.app),
                                     base_url='http://127.0.0.1',
                                     headers={'Authorization': 'Bearer ' + main.token}) as client:
            answers = []
            for op, body in requests:
                answer = await client.post('/api/' + op, json=body)
                assert answer.is_success, answer.text
                answers.append(answer.json())
            return answers
    return asyncio.run(run())


def verdict(answer):
    return answer['circuit']['layouts']['perfboard']['validation']


def test_open_recover_undo_and_redo_check_the_board_again(service):
    fresh = dangerous()
    right = fresh.layouts['perfboard']['validation']
    assert right['hazards'], 'the example must be dangerous'
    store = service.store
    store.change(0, 'replace', {}, aged(fresh))
    store.change(1, 'save', {'name': 'old'}, aged(fresh))
    store.change(1, 'create', {}, Circuit(parts=[]))
    undone, redone, recovered, opened = calls(
        service, ('undo', {'revision': 2}), ('redo', {'revision': 3}),
        ('recover', {'revision': 4, 'target': 1}), ('open', {'revision': 5, 'name': 'old'}))
    assert redone['circuit']['parts'] == []
    for answer in (undone, recovered, opened):
        assert verdict(answer) == right


def test_the_draft_is_checked_when_the_program_starts(service):
    fresh = dangerous()
    service.store.change(0, 'replace', {}, aged(fresh))
    first, second = calls(service, ('state', {}), ('state', {}))
    assert first['revision'] == second['revision'] == 1, 'a check is not an edit'
    assert verdict(first) == fresh.layouts['perfboard']['validation']
    assert service.store.version(1).layouts == fresh.layouts


def test_an_unreadable_board_is_marked_and_still_opens(service):
    broken = dangerous()
    broken.layouts['perfboard']['holes'].popitem()
    service.store.change(0, 'replace', {}, broken)
    state, = calls(service, ('state', {}))
    assert not verdict(state)['valid'] and verdict(state)['errors'] and verdict(state)['hazards']


def test_checking_again_keeps_the_assembly_progress():
    c = dangerous()
    c.layouts['perfboard']['completed'] = [0]
    again = refresh_layouts(c)
    assert again == c
