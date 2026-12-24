"""Concurrency regression against the actual authenticated ASGI backend.

Barriers delay production work only to force precise interleavings. Every
validated layout and archived result still uses the real production checks
and ngspice. The full release gate separately exercises the real TCP/MCP
transport, WebSocket notifications and packaged application.
"""
import asyncio
import base64
import io
import os
import secrets
import threading
import time
import zipfile

import httpx
import pytest


@pytest.fixture
def service(tmp_path, monkeypatch):
    monkeypatch.setenv('TAPE_TOKEN', os.environ.get('TAPE_TOKEN', secrets.token_hex(32)))
    monkeypatch.setenv('TAPE_DATA', str(tmp_path / 'initial'))
    from app import main
    from app.persistence import Store
    store = Store(tmp_path / 'test')
    monkeypatch.setattr(main, 'store', store)
    yield main
    store.db.close()


def client_for(service):
    return httpx.AsyncClient(
        transport=httpx.ASGITransport(app=service.app), base_url='http://127.0.0.1',
        headers={'Authorization': 'Bearer ' + service.token},
    )


async def reached(barrier):
    assert await asyncio.wait_for(asyncio.to_thread(barrier.wait, 4), timeout=5)


def test_validation_keeps_api_responsive_and_rejects_stale_candidate(service, monkeypatch):
    main = service
    original = main.validate_layouts
    started, resume = threading.Event(), threading.Event()

    def delayed(candidate, previous):
        value = next(p.value for p in candidate.parts if p.id == 'R1')
        if value == 22000:
            started.set()
            assert resume.wait(6), 'the loopback API blocked behind physical validation'
        return original(candidate, previous)

    monkeypatch.setattr(main, 'validate_layouts', delayed)

    async def run():
        async with client_for(main) as client:
            response = await client.post('/api/generate_breadboard_layout', json={'revision': 0})
            assert response.is_success, response.text
            assert response.json()['circuit']['layouts']['breadboard']['validation']['valid']
            slow = asyncio.create_task(client.post('/api/value', json={
                'revision': 1, 'id': 'R1', 'value': 22000,
            }))
            try:
                await reached(started)
                t0 = time.monotonic()
                health = await asyncio.wait_for(client.post('/api/health', json={}), timeout=2)
                state = await asyncio.wait_for(client.post('/api/state', json={}), timeout=2)
                assert health.is_success and state.is_success
                assert state.json()['revision'] == 1
                assert time.monotonic() - t0 < 2
                assert not slow.done(), 'candidate must remain uncommitted during reads'
                winner = await asyncio.wait_for(client.post('/api/value', json={
                    'revision': 1, 'id': 'R1', 'value': 33000,
                }), timeout=4)
                assert winner.status_code == 200, winner.text
                assert winner.json()['revision'] == 2
                assert winner.json()['circuit']['layouts']['breadboard']['validation']['valid']
            finally:
                resume.set()
            loser = await asyncio.wait_for(slow, timeout=5)
            assert loser.status_code == 409, loser.text
            current = (await client.post('/api/state', json={})).json()
            assert current['revision'] == 2
            assert next(p['value'] for p in current['circuit']['parts'] if p['id'] == 'R1') == 33000
            assert (await client.post('/api/history', json={})).json() == [2, 1, 0]

    asyncio.run(run())


def test_export_runs_off_loop_on_immutable_revision(service, monkeypatch):
    main = service
    original = main.simulate
    started, resume = threading.Event(), threading.Event()

    def delayed(*args, **kwargs):
        started.set()
        assert resume.wait(6), 'archive solve stalled the event loop'
        return original(*args, **kwargs)

    monkeypatch.setattr(main, 'simulate', delayed)

    async def run():
        async with client_for(main) as client:
            task = asyncio.create_task(client.post('/api/export', json={
                'revision': 0, 'include': ['op', 'ac'],
            }))
            try:
                await reached(started)
                assert not task.done()
                response = await asyncio.wait_for(client.post('/api/value', json={
                    'revision': 0, 'id': 'R1', 'value': 20000,
                }), timeout=2)
                assert response.is_success, response.text
                assert response.json()['revision'] == 1
            finally:
                resume.set()
            result = await asyncio.wait_for(task, timeout=8)
            assert result.is_success, result.text
            assert result.json()['revision'] == 0
            with zipfile.ZipFile(io.BytesIO(base64.b64decode(result.json()['archive']))) as archive:
                deck = archive.read('netlists/ac.cir').decode()
                assert 'R1 vin out 10000' in deck
                assert 'results/ac.csv' in archive.namelist()
            assert (await client.post('/api/state', json={})).json()['revision'] == 1

    asyncio.run(run())


def test_geometry_only_edit_keeps_ratings_cached_and_checklist(service):
    from app.physical.ratings import _screen
    _screen.cache_clear()

    async def run():
        async with client_for(service) as client:
            response = await client.post('/api/generate_breadboard_layout', json={'revision': 0})
            assert response.is_success, response.text
            revision = response.json()['revision']
            done = await client.post('/api/mark_step', json={
                'revision': revision, 'kind': 'breadboard', 'index': 0, 'done': True,
            })
            assert done.is_success, done.text
            state = done.json()
            assert state['circuit']['layouts']['breadboard']['completed'] == [0]
            before = _screen.cache_info()
            candidate = state['circuit']
            next(p for p in candidate['parts'] if p['id'] == 'R1')['x'] += 10
            moved = await client.post('/api/replace', json={
                'revision': state['revision'], 'circuit': candidate,
            })
            assert moved.is_success, moved.text
            board = moved.json()['circuit']['layouts']['breadboard']
            assert board['validation']['valid']
            assert board['completed'] == [0]
            after = _screen.cache_info()
            assert after.misses == before.misses, 'schematic geometry provoked a nominal solve'
            assert after.hits > before.hits

    try:
        asyncio.run(run())
    finally:
        _screen.cache_clear()


def test_job_task_cancellation_waits_for_worker_and_clears_result(service, monkeypatch):
    from app import jobs
    from app.core import lowpass
    original = jobs.simulate
    started, stopped = threading.Event(), threading.Event()
    events = []

    def delayed(circuit, mode, probe, options, stop):
        started.set()
        try:
            assert stop.wait(5), 'worker never got its cancellation signal'
            return original(circuit, mode, probe, options, stop)
        finally:
            stopped.set()

    monkeypatch.setattr(jobs, 'simulate', delayed)

    async def run():
        registry = jobs.Jobs(lambda event, job: events.append(event))
        job = registry.start(0, lowpass(), 'ac', 'out', {})
        await reached(started)
        job.task.cancel()
        with pytest.raises(asyncio.CancelledError):
            await asyncio.wait_for(job.task, timeout=5)
        assert stopped.is_set()
        assert job.status == 'cancelled'
        assert job.stop.is_set()
        assert job.result is None and job.error is None
        assert events == ['simulation.started', 'simulation.cancelled']
        await registry.close()

    asyncio.run(run())


def test_synchronous_simulation_request_cancellation_drains_solver(service, monkeypatch):
    from app import jobs
    original = jobs.simulate
    started, stopped = threading.Event(), threading.Event()

    def delayed(circuit, mode, probe, options, stop):
        started.set()
        try:
            assert stop.wait(5), 'request cancellation did not reach the solver'
            return original(circuit, mode, probe, options, stop)
        finally:
            stopped.set()

    monkeypatch.setattr(jobs, 'simulate', delayed)
    registry = jobs.Jobs(lambda *_: None)
    monkeypatch.setattr(service, 'jobs', registry)

    async def run():
        async with client_for(service) as client:
            request = asyncio.create_task(client.post('/api/simulate', json={
                'revision': 0, 'mode': 'ac', 'probe': 'out',
            }))
            await reached(started)
            request.cancel()
            with pytest.raises(asyncio.CancelledError):
                await asyncio.wait_for(request, timeout=5)
            assert stopped.is_set()
            record, = registry.records.values()
            assert record.status == 'cancelled'
            assert record.result is None
            await registry.close()

    asyncio.run(run())
