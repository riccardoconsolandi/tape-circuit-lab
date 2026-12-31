"""Bounded in-process job registry. Each submission captures its own revision."""
import asyncio
from dataclasses import dataclass, field
import json
import re
import secrets
from threading import Event
import time

from starlette.concurrency import run_in_threadpool
from . import conditions
from .change_events import SOLVES
from .logs import log
from .spice import simulate


async def cancellable_worker(execute, stop):
    """Wait for a cooperative solver worker to stop even on task cancellation.

    An asyncio cancellation must not orphan the ngspice subprocess. Keep the
    worker shielded while signaling the threading.Event consumed by run_deck.
    """
    task = asyncio.create_task(run_in_threadpool(execute))
    try:
        return await asyncio.shield(task)
    except asyncio.CancelledError:
        stop.set()
        try:
            await asyncio.shield(task)
        except Exception:
            pass  # The worker may report the requested cancellation as an error.
        raise


@dataclass
class Job:
    revision: int
    id: str = field(default_factory=lambda: secrets.token_hex(16))
    stop: Event = field(default_factory=Event)
    status: str = 'running'
    result: dict | None = None
    error: str | None = None
    task: asyncio.Task | None = None

    progress: tuple[int, int] | None = None
    project: int = 0

    def advance(self, completed, total):
        self.progress = completed, total

    def view(self):
        data = dict(job=self.id, status=self.status, revision=self.revision)
        if self.progress is not None:
            completed, total = self.progress
            data['progress'] = dict(completed=completed, total=total)
        if self.error:
            data['error'] = self.error
        if self.result is not None:
            data['result'] = self.result
        return data


class Jobs:
    def __init__(self, notify):
        self.records = {}
        self.notify = notify
        self.on_done = None

    def start(self, revision, circuit, mode, probe, options):
        if not isinstance(options, dict):
            raise ValueError('Expected options object')
        if sum(j.status == 'running' for j in self.records.values()) >= 3:
            raise ValueError('All simulation slots busy')
        if len(self.records) >= 12:
            oldest = next(k for k, j in self.records.items() if j.status != 'running')
            del self.records[oldest]
        job = Job(revision)
        self.records[job.id] = job
        job.task = asyncio.create_task(self.run(job, circuit, mode, probe, options))
        self.notify('simulation.started', job.id)
        return job

    async def run(self, job, circuit, mode, probe, options):
        started = time.monotonic()
        try:
            runner = simulate
            if mode in ('power','energy','headroom','zout'):
                from .analysis import measure
                runner = measure
            if mode in ('audio', 'fft', 'imd', 'symbolic'):
                from .lab import analyze
                runner = analyze
            if mode in ('noise', 'spectrum') or mode == 'ac' and 'hum' in options:
                from .noise import analyze as noise_report
                runner = noise_report
            if mode in ('scope', 'scope_floor'):
                from .scope import analyze as watch
                runner = watch
            if mode == 'hum':
                from .hum import analyze as analyze_hum

                def runner(circuit, _, probe, options, stop):
                    return analyze_hum(circuit, probe, options, stop)
            if mode == 'hum_advice':
                from .hum_advice import analyze as advise

                def runner(circuit, _, probe, options, stop):
                    return advise(circuit, probe, options, stop)
            if mode == 'real':
                from .hum import picture

                def runner(circuit, _, probe, options, stop):
                    return picture(circuit, probe, options, stop)
            if mode == 'hum_board':
                from .hum_board import analyze as analyze_board

                def runner(circuit, _, probe, options, stop):
                    return analyze_board(circuit, probe, options, stop)
            if mode == 'dynamic_transfer':
                from .dynamics import measure as transfer

                def runner(circuit, _, probe, options, stop):
                    return transfer(circuit, probe, options, stop, job.advance)
            if mode == 'ac_transfer':
                from .smart_probe_ac import simulate_ac_transfer
                input_node = options.get('input_node')
                if not isinstance(input_node, str) or not input_node.strip():
                    raise ValueError('Invalid input node')

                def execute():
                    value = simulate_ac_transfer(circuit, input_node, probe, options, job.stop)
                    json.dumps(value, allow_nan=False)
                    return dict(value, revision=job.revision,
                                options={k: v for k, v in options.items() if k != 'wav'})
            else:
                def execute():
                    fed, given = conditions.prepare(circuit, mode, options)
                    value = runner(fed, mode, probe, given, job.stop)
                    value = conditions.report(circuit, mode, probe, options, value)
                    json.dumps(value, allow_nan=False)
                    return dict(value, revision=job.revision,
                                options={k: v for k, v in options.items() if k != 'wav'})

            if not job.stop.is_set():
                job.result = await cancellable_worker(execute, job.stop)
            job.status = 'done'
            if self.on_done is not None and job.result is not None and not job.stop.is_set():
                try:
                    self.on_done(circuit, job)
                except Exception as exc:  # A finished analysis stays finished if it cannot be filed.
                    log.warning('analysis not kept: %s', type(exc).__name__)
        except asyncio.CancelledError:
            job.stop.set()
            raise
        except Exception as exc:
            job.status = 'failed'
            job.error = str(exc)[:3000] or type(exc).__name__
        finally:
            if job.stop.is_set():
                job.status, job.error, job.result = 'cancelled', None, None
            # The mode is whatever the request held: only a name is copied.
            kind = mode if isinstance(mode, str) and re.fullmatch('[a-z_]{1,32}', mode) else 'invalid'
            log('job', id=job.id, mode=kind, revision=job.revision, status=job.status,
                ms=int((time.monotonic()-started)*1000))
            self.notify('simulation.' + ('completed' if job.status == 'done' else job.status), job.id)
            if job.status == 'done' and mode not in SOLVES:
                self.notify('analysis.completed', job.id)

    async def close(self):
        pending = [j for j in self.records.values() if j.status == 'running']
        for job in pending:
            job.stop.set()
        if pending:
            await asyncio.gather(*(j.task for j in pending), return_exceptions=True)
