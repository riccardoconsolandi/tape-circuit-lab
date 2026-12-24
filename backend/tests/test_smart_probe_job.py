"""Real API/job checks for the future simultaneous-node Smart Probe mode."""
import asyncio
import math
import os
import secrets

import httpx
import pytest


@pytest.fixture
def service(tmp_path, monkeypatch):
    monkeypatch.setenv('TAPE_TOKEN', os.environ.get('TAPE_TOKEN', secrets.token_hex(32)))
    monkeypatch.setenv('TAPE_DATA', str(tmp_path / 'initial'))
    from app import main
    from app.jobs import Jobs
    from app.persistence import Store
    store = Store(tmp_path / 'test')
    monkeypatch.setattr(main, 'store', store)
    monkeypatch.setattr(main, 'jobs', Jobs(main.notify))
    yield main
    store.db.close()


def test_transfer_simulation_through_api_and_revision_provenance(service):
    async def run():
        async with httpx.AsyncClient(
                transport=httpx.ASGITransport(app=service.app),
                base_url='http://127.0.0.1',
                headers={'Authorization': 'Bearer ' + service.token}) as client:
            fc = 1 / (2 * math.pi * 10000 * 1e-7)
            options = dict(input_node='vin', source='V1', scale='linear',
                           start=fc / 2, stop=fc * 1.5, points=3)
            result = await client.post('/api/simulate', json={
                'revision': 0, 'mode': 'ac_transfer', 'probe': 'out', 'options': options})
            assert result.status_code == 200, result.text
            value = result.json()
            assert value['revision'] == 0
            assert value['input_node'] == 'vin' and value['output_node'] == 'out'
            assert value['options'] == options
            assert value['rows'][1][5] == pytest.approx(2 ** -.5, rel=2e-6)
            change = await client.post('/api/value', json={
                'revision': 0, 'id': 'R1', 'value': 20000})
            assert change.status_code == 200, change.text
            stale = await client.post('/api/simulate', json={
                'revision': 0, 'mode': 'ac_transfer', 'probe': 'out', 'options': options})
            assert stale.status_code == 409
            fresh = await client.post('/api/simulate', json={
                'revision': 1, 'mode': 'ac_transfer', 'probe': 'out', 'options': options})
            assert fresh.status_code == 200, fresh.text
            assert fresh.json()['revision'] == 1
            assert fresh.json()['rows'][1][5] == pytest.approx(1 / math.sqrt(5), rel=2e-6)
            assert value['rows'][1][5] == pytest.approx(2 ** -.5, rel=2e-6)
    asyncio.run(run())


def test_transfer_missing_or_invalid_input_is_a_failed_job(service):
    async def run():
        async with httpx.AsyncClient(
                transport=httpx.ASGITransport(app=service.app),
                base_url='http://127.0.0.1',
                headers={'Authorization': 'Bearer ' + service.token}) as client:
            for options in ({}, {'input_node': 'missing'}, {'input_node': 'vin)\nquit'}):
                result = await client.post('/api/simulate', json={
                    'revision': 0, 'mode': 'ac_transfer', 'probe': 'out', 'options': options})
                assert result.status_code == 422, result.text
    asyncio.run(run())


def test_transfer_cancel_waits_for_worker_and_clears_result(monkeypatch):
    import threading
    from app import smart_probe_ac
    from app.core import lowpass
    from app.jobs import Jobs
    original = smart_probe_ac.simulate_ac_transfer
    started, stopped = threading.Event(), threading.Event()
    events = []

    def delayed(circuit, input_node, output_node, options, stop):
        started.set()
        try:
            assert stop.wait(5), 'cancellation did not reach worker'
            return original(circuit, input_node, output_node, options, stop)
        finally:
            stopped.set()

    monkeypatch.setattr(smart_probe_ac, 'simulate_ac_transfer', delayed)

    async def run():
        registry = Jobs(lambda event, job: events.append(event))
        job = registry.start(4, lowpass(), 'ac_transfer', 'out', {'input_node': 'vin'})
        assert await asyncio.wait_for(asyncio.to_thread(started.wait, 4), timeout=5)
        job.task.cancel()
        with pytest.raises(asyncio.CancelledError):
            await asyncio.wait_for(job.task, timeout=5)
        assert stopped.is_set() and job.stop.is_set()
        assert job.status == 'cancelled' and job.result is None and job.error is None
        assert events == ['simulation.started', 'simulation.cancelled']
    asyncio.run(run())
