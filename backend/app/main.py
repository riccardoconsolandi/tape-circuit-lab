"""Authenticated loopback adapters for the TAPE Circuit Lab workspace."""
import asyncio
import base64
from contextlib import asynccontextmanager
import json
import os
import re
import signal
from pathlib import Path
import secrets
import sqlite3
import subprocess
import tempfile
import time
from functools import lru_cache, partial
from .models import DC, GENERIC, GENERIC_SOURCE, SOURCE

from starlette.requests import ClientDisconnect, Request
from starlette.responses import JSONResponse
from starlette.routing import Route, WebSocketRoute
from starlette.websockets import WebSocketDisconnect

from .commands import Transaction
from .core import Circuit, lowpass
from .erc import check as electrical_check
from .jobs import Jobs, cancellable_worker
from .netlist_import import parse as parse_netlist
from .arrange import arrange
from .change_events import DETAIL_ONLY, changes
from . import agent_api
from .api_groups import GROUPS
from . import logs
from .logs import log
from .presentation import COMMANDS as PRESENTATION_COMMANDS, Presentation
from .access import ExternalAccess, external_file, activity_detail, reason
from .workbench import TOOLS, command, refresh_layouts, validate_layouts
from threading import Event
routing={}
from .persistence import (
    Conflict, Store, export_zip, import_zip, checked_attachment, decode_media,
    MAX_ARCHIVE_BASE64, archive_analyses,
)
from . import record
from . import probe_layout
from . import project_file
from .spice import deck, simulate

from fastapi import FastAPI

token = os.environ['TAPE_TOKEN']
if len(token) < 24:
    raise RuntimeError('Invalid session token')
store = Store(Path(os.environ.get('TAPE_DATA', 'projects')))
logs.configure(store.directory)
listeners = {}
access = ExternalAccess(TOOLS, external_file())
presentation = Presentation()
external_sockets = set()
ANALYSIS_CALLS = frozenset({
    'simulate', 'start', 'get_power_consumption', 'get_component_dissipation', 'simulate_physical',
    'calculate_fft', 'calculate_thd', 'calculate_impedance', 'calculate_transfer_function',
    'calculate_cutoff_frequency', 'calculate_gain', 'compare_simulations', 'compare_audio',
    'get_node_voltage', 'get_component_current', 'get_component_power',
}) | agent_api.STARTS


def local_host(headers):
    """Only loopback names are served, so a rebound DNS name cannot reach the API."""
    return headers.get('host', '').rsplit(':', 1)[0] in ('', '127.0.0.1', 'localhost', 'testserver')


def caller(headers):
    """'internal' for the editor, 'external' for a client the user allowed, else None."""
    if 'origin' in headers or not local_host(headers):
        return None
    presented = headers.get('authorization', '').encode()
    if secrets.compare_digest(presented, ('Bearer ' + token).encode()):
        return 'internal'
    return 'external' if access.matches(presented) else None


async def stop_external():
    """Revoke the credential, drop its event streams and stop the jobs it started."""
    had_analysis = access.latest_analysis is not None
    access.withdraw()
    if had_analysis:
        notify('external_analysis.updated')
    sockets = list(external_sockets)
    external_sockets.clear()
    for name in access.jobs:
        job = jobs.records.get(name)
        if job and job.status == 'running':
            job.stop.set()
    access.jobs.clear()
    for ws in sockets:
        try:
            await ws.close(code=1008)
        except (RuntimeError, OSError):
            pass  # Already closed by the client.


async def external_access(data):
    action = data.get('action', 'status')
    if action == 'enable':
        await stop_external()
        access.enable(data.get('mode', 'read'))
    elif action == 'disable':
        await stop_external()
    elif action != 'status':
        raise ValueError('Expected status, enable or disable')
    # What a client asked to show goes with its access.
    if action != 'status' and presentation.clear():
        notify('presentation.updated')
    return access.view()


# The editor acts on these; for every other event the revision is enough.
EDITOR_EVENTS = ('presentation.updated', 'assistant.updated', 'external_analysis.updated')


def notify(event, job=None, **extra):
    if not listeners:
        return
    revision = store.read()[0]
    for queue, (detailed, internal) in listeners.items():
        if event == 'external_analysis.updated' and not internal:
            continue
        if not detailed and (job or event == 'project.saved' or event in DETAIL_ONLY):
            continue
        if queue.full():
            queue.get_nowait()
        queue.put_nowait(dict(event=event, revision=revision, job=job, **extra) if detailed
                         else dict(revision=revision, **(
                             {'event': event} if event in EDITOR_EVENTS else {})))


jobs = Jobs(notify)


def keep_result(circuit, job):
    # A long run that ends after another project was opened does not belong to that one.
    if job.project == store.project:
        record.keep(store, circuit, job.result)


jobs.on_done = keep_result


async def follow_owner(pid):
    """A force-quit launcher cannot stop us: end the session, and any external access, with it."""
    while pid:
        await asyncio.sleep(1)
        if os.getppid() != int(pid):
            os.kill(os.getpid(), signal.SIGTERM)
            return



@asynccontextmanager
async def lifespan(app):
    owner = asyncio.create_task(follow_owner(os.environ.get('TAPE_OWNER_PID')))
    yield
    owner.cancel()
    await stop_external()
    await jobs.close()


async def events(ws):
    who = caller(ws.headers)
    if who is None:
        await ws.close(code=1008)
        return
    credential = access.token
    await ws.accept()
    if who == 'external':
        if access.token != credential:
            await ws.close(code=1008)
            return
        external_sockets.add(ws)
    detailed = ws.url.path == '/ws/events'
    queue = asyncio.Queue(maxsize=32 if detailed else 1)
    listeners[queue] = (detailed, who == 'internal')
    disconnected = asyncio.create_task(ws.receive())
    try:
        await ws.send_json({'revision': store.read()[0]})
        while True:
            update = asyncio.create_task(queue.get())
            try:
                await asyncio.wait((update, disconnected), timeout=10,
                                   return_when=asyncio.FIRST_COMPLETED)
                if disconnected.done():
                    if disconnected.result()['type'] != 'websocket.disconnect':
                        await ws.close(code=1008)
                    break
                await ws.send_json(update.result() if update.done()
                                   else {'revision': store.read()[0]})
            finally:
                update.cancel()
    except (WebSocketDisconnect, OSError):
        pass
    except RuntimeError:
        # Revocation may close an external socket while an update is being sent.
        if who != 'external' or ws in external_sockets:
            raise
    finally:
        external_sockets.discard(ws)
        disconnected.cancel()
        listeners.pop(queue, None)


@lru_cache(maxsize=1)
def simulator_version():
    from .spice import simulator
    try:
        version = subprocess.run([simulator() or 'ngspice','-v'], capture_output=True, text=True,
                                 timeout=3, check=True)
        return next(line.strip('* ') for line in version.stdout.splitlines()
                    if 'ngspice-' in line.lower())
    except (OSError, StopIteration, subprocess.SubprocessError):
        return None


def save_export(data):
    """Write an export into the folder named by TAPE_EXPORT_DIR, a choice made by whoever starts the backend.

    The folder is never taken from the request: only a bare file name is accepted, so a client
    cannot write anywhere else. Without TAPE_EXPORT_DIR the caller falls back to the save panel.
    """
    folder = os.environ.get('TAPE_EXPORT_DIR')
    if not folder:
        raise ValueError('Export folder not configured')
    name = str(data.get('name', ''))
    if not name or name != os.path.basename(name) or name.startswith('.') or '\x00' in name:
        raise ValueError('Invalid file name')
    payload = base64.b64decode(data.get('bytes', ''), validate=True)
    target = Path(folder).expanduser()
    target.mkdir(parents=True, exist_ok=True)
    # Publish a complete file without replacing an earlier export, even when
    # several requests choose the same name concurrently.
    with tempfile.NamedTemporaryFile(dir=target, prefix='.tape-', delete=False) as stream:
        tmp = Path(stream.name)
        try:
            stream.write(payload)
            stream.flush()
            stream.close()
            requested = Path(name)
            for index in range(10000):
                candidate = target / (name if index == 0 else
                                      f'{requested.stem} ({index}){requested.suffix}')
                try:
                    os.link(tmp, candidate)
                    break
                except FileExistsError:
                    continue
            else:
                raise ValueError('Too many exports with the same name')
        finally:
            tmp.unlink(missing_ok=True)
    return dict(path=str(candidate), size=len(payload))


def build_export(circuit, modes, probe, attached, cancel, analyses=None, images=None):
    results = {}
    if not isinstance(modes, list):
        raise ValueError('Expected list of archive results')
    for mode in modes:
        if mode not in ('op', 'ac', 'tran'):
            raise ValueError('Archive results support op, ac and tran')
        if mode not in results:
            results[mode] = simulate(circuit, mode, probe,
                                     options=circuit.analysis_settings.get(mode),
                                     cancel=cancel)
    pictures = None
    if images is not None:
        if not isinstance(images, dict):
            raise ValueError('Expected named PNG images')
        pictures = {name: base64.b64decode(raw, validate=True) for name, raw in images.items()}
    return export_zip(circuit, results, media=attached, analyses=analyses, images=pictures)


def searched_layout(circuit, job_id, rev):
    """The board a finished search found, for the circuit it was found on."""
    job = jobs.records.get(job_id)
    layout = job and job.status == 'done' and job.result.get('layout')
    if not layout:
        raise ValueError('This job has no board to apply')
    if job.revision != rev:
        raise Conflict('Revision conflict. Refresh and retry.')
    return Circuit.model_validate(dict(circuit.model_dump(), layouts={**circuit.layouts, layout['kind']: layout}))


draft_check = None


async def check_draft():
    """Once per store: the draft may carry the verdicts of the version that saved it."""
    global draft_check

    async def refresh(owner):
        rev, circuit = owner.read()
        if circuit.layouts:
            fresh = await asyncio.to_thread(refresh_layouts, circuit)
            if fresh != circuit:
                owner.refresh(rev, circuit, fresh)

    if draft_check is None or draft_check[0] is not store or draft_check[1].cancelled():
        draft_check = store, asyncio.create_task(refresh(store))
    await asyncio.shield(draft_check[1])


async def dispatch(op, data, *, on_analysis_job=None):
    if op in agent_api.OPERATIONS:
        call = partial(dispatch, on_analysis_job=on_analysis_job)
        return await agent_api.run(op, data, call, store, jobs)
    if op == 'set_agent_activity':
        if access.declare(data.get('working'), data.get('step'), data.get('index'), data.get('total')):
            notify('assistant.updated')
        return dict(working=access.declared, step=access.step)
    if op == 'health':
        return {'engine': FastAPI.__name__, 'ngspice': await asyncio.to_thread(simulator_version)}
    if op == 'library':
        from .audio_parts import LIBRARY
        from .demos import NAMES
        from .reliability import catalog_levels
        requested = '2N3904 2N3906 2N5088 2N5089 BC108 BC109 BC547 BC549 BC550 BC557 AC128 NKT275 J201 2N5457 BS170 2N7000 1N4148 1N914 1N34A 1N4007 TL071 TL072 TL082 JRC4558 NE5532 LM308 LM741 12AX7 12AU7 12AT7 EL34 EL84 6L6'
        return dict(examples=list(NAMES), source=SOURCE, models=DC,
                    generic=GENERIC, generic_source=GENERIC_SOURCE, audio=LIBRARY,
                    levels=catalog_levels(),
                    unavailable=[m for m in requested.split() if m.lower() not in DC])
    if op == 'save_file':
        return await asyncio.to_thread(save_export, data)
    if op == 'probe_layout':
        return dict(panels=probe_layout.read(store.directory))
    if op == 'save_probe_layout':
        return dict(panels=probe_layout.write(store.directory, data.get('panels')))
    if op == 'list':
        return store.names()
    if op == 'history':
        return store.history()
    if op == 'read_models':
        from .model_files import read
        return await asyncio.to_thread(read, data)
    if op == 'compare_revisions':
        from .revisions import compare
        first, second = data['a'], data['b'] if 'b' in data else store.read()[0]
        return dict(compare(store.version(first), store.version(second)), a=first, b=second)
    if op == 'schema':
        return dict(circuit=Circuit.model_json_schema(), transaction=Transaction.model_json_schema(),
                    operations={name: model.model_json_schema()
                                for name, model in agent_api.request_models().items()})
    if op in ('job', 'cancel'):
        job = jobs.records.get(data['job'])
        if not job:
            raise ValueError('Unknown or expired job')
        if op == 'cancel' and job.status == 'running':
            job.stop.set()
            await asyncio.shield(job.task)
        return job.view()

    await check_draft()
    rev, circuit = store.read()
    previous = circuit
    if op == 'draft_status':
        name, changed = store.unsaved()
        return dict(revision=rev, changed=changed, name=name,
                    folder=store.folder(name) if name else None,
                    default_folder=str(project_file.default_folder()))
    if op == 'state':
        busy = any((job := jobs.records.get(name)) and job.status == 'running' for name in access.jobs)
        return dict(revision=rev, circuit=circuit.model_dump(),
                    assistant_working=(working := access.working(busy)),
                    assistant_step=access.step if working else None)
    if op == 'get_presentation':
        return dict(revision=rev, presentation=presentation.command(op, data, circuit)[0])
    if type(data.get('revision')) is not int or data['revision'] != rev:
        raise Conflict('Revision conflict. Refresh and retry.')
    agent_api.check_command(op, data)
    media = None
    if op == 'get_audio':
        return dict(revision=rev, digest=circuit.audio.digest if circuit.audio else None,
                    options=store.audio_options(circuit))
    if op == 'attach_audio':
        media = await asyncio.to_thread(decode_media, data['wav']) if 'wav' in data else (
            store.media(circuit.audio.digest) if circuit.audio else None)
        if media is None:
            raise ValueError('Provide a WAV source')
        settings = data.get('options', circuit.audio.options if circuit.audio else {})
        attachment = await asyncio.to_thread(checked_attachment, media, settings)
        if attachment.options.source and attachment.options.source not in {p.id for p in circuit.parts}:
            raise ValueError('Unknown voltage drive source')
        circuit = circuit.model_copy(update={'audio': attachment})
    elif op == 'clear_audio':
        circuit = circuit.model_copy(update={'audio': None})
    if op in ('get_power_consumption','get_component_dissipation','simulate_physical'):
        if op=='simulate_physical':
            from .physical import extracted_circuit
            circuit=await asyncio.to_thread(extracted_circuit,circuit,circuit.layouts[data['kind']])
        else:
            data['mode']='power'
        data.setdefault('probe','out' if 'out' in circuit.nodes() else circuit.nodes()[0])
        op='simulate'
    if op in TOOLS:
        if op=='cancel_layout':
            if rev not in routing:
                raise ValueError('No routing operation for this revision')
            routing[rev].set()
            return dict(revision=rev,cancelling=True)
        if op in ('optimize_board_layout','generate_breadboard_layout','generate_perfboard_layout','generate_stripboard_layout',
                  'generate_turretboard_layout'):
            if rev in routing:
                raise ValueError('Routing already active')
            stop = routing[rev] = Event()
            try:
                response = await cancellable_worker(
                    lambda: command(circuit, op, dict(data, cancel=stop)), stop
                )
                if stop.is_set():
                    raise ValueError('Routing cancelled')
            finally:
                routing.pop(rev,None)
        else:
            response=await asyncio.to_thread(command,circuit,op,data)
        if not isinstance(response,Circuit):
            return dict(response,revision=rev)
        circuit=response
        op='physical'
    if op in ('simulate', 'start'):
        options = data.get('options', circuit.analysis_settings.get(data['mode'], {}))
        if not isinstance(options, dict):
            raise ValueError('Expected options object')
        if data['mode'] == 'audio' and 'wav' not in options:
            options = {**store.audio_options(circuit), **options}
        if op == 'simulate' and data['mode'] == 'dynamic_transfer':
            raise ValueError('Start dynamic transfer as a background job')
        job = jobs.start(rev, circuit, data['mode'], data['probe'], options)
        # The job has not run yet: it is filed only if the same project is still open when it ends.
        job.project = store.project
        if on_analysis_job is not None:
            on_analysis_job(job)
        if op == 'start':
            return job.view()
        try:
            await asyncio.shield(job.task)
        except asyncio.CancelledError:
            # Synchronous callers own their request-scoped simulation. A
            # cancelled request must not leave the child solver running.
            job.stop.set()
            await asyncio.shield(job.task)
            raise
        if job.status != 'done':
            raise ValueError(job.error or 'Cancelled')
        return dict(job.result, job=job.id)
    if op in PRESENTATION_COMMANDS:
        result = None
        if op == 'show_plot' and data.get('job') is not None:
            job = jobs.records.get(data['job'])
            if not job or job.status != 'done':
                raise ValueError('Expected a finished job')
            if job.revision != rev:
                raise ValueError('The circuit changed after this job: run the analysis again')
            result = job.result
        state, changed = presentation.command(op, data, circuit, result)
        if changed:
            notify('presentation.updated')
        return dict(revision=rev, presentation=state)
    if op == 'check':
        return dict(revision=rev, findings=await asyncio.to_thread(electrical_check, circuit))
    if op == 'validate':
        circuit.validate_network()
        return dict(revision=rev, nodes=circuit.nodes(), valid=True)
    if op == 'netlist':
        options = data.get('options', circuit.analysis_settings.get(data['mode']))
        return dict(revision=rev, netlist=deck(circuit, data['mode'], data['probe'], options))
    if op == 'export':
        attached = store.media(circuit.audio.digest) if circuit.audio else None
        stop = Event()
        kept = record.analyses(store, circuit)
        archive = await cancellable_worker(
            lambda: build_export(circuit, data.get('include', []),
                                 data.get('probe', 'out'), attached, stop, kept,
                                 data.get('images')),
            stop,
        )
        return dict(revision=rev, archive=archive)
    if op == 'analyses':
        return dict(revision=rev, analyses=record.analyses(store, circuit))
    report = None
    kept = ()
    if op == 'import':
        circuit, media = await asyncio.to_thread(import_zip, data['archive'], with_media=True)
        kept = await asyncio.to_thread(archive_analyses, data['archive'])
    elif op == 'apply_layout':
        circuit = searched_layout(circuit, data['job'], rev)
    elif op == 'auto_layout':
        circuit = arrange(circuit)
    elif op == 'import_netlist':
        circuit, report = await asyncio.to_thread(parse_netlist, data['text'])
    elif op == 'replace':
        circuit = Circuit.model_validate(data['circuit'])
    elif op == 'create':
        circuit = Circuit(parts=[])
    elif op == 'transaction':
        circuit = Transaction.model_validate(data).apply(circuit)
    elif op == 'value':
        circuit = Transaction(edits=[dict(op='value', id=data['id'], value=data['value'])]).apply(circuit)
    elif op == 'example':
        if data.get('name', 'rc') == 'rc':
            circuit = lowpass()
        else:
            from .demos import demo
            circuit = demo(data['name'])
    elif op not in ('physical','save', 'open', 'recover', 'undo', 'redo', 'attach_audio', 'clear_audio'):
        raise ValueError('Unknown operation')
    if circuit.layouts and op not in ('open','undo','redo','recover','save'):
        # The detached candidate and its original prior revision are safe to
        # validate in a worker. Never begin a SQLite transaction in that thread.
        # Another command can commit while the worker runs; Store.change is the
        # final compare-and-swap and rejects the candidate without side effects.
        if store.read()[0] != rev:
            raise Conflict('Revision conflict. Refresh and retry.')
        await asyncio.to_thread(validate_layouts, circuit, previous)
    checked = None
    if op in ('open', 'recover', 'undo', 'redo'):
        stored = store.stored(op, data)
        if stored is not None and stored.layouts:
            checked = stored, await asyncio.to_thread(refresh_layouts, stored)
    change = partial(store.change, rev, op, data, circuit, media=media, checked=checked,
                     analyses=kept)
    if op == 'save':
        rev, circuit = project_file.save(store, circuit, data, change)
    else:
        rev, circuit = change()
    notify({'save': 'project.saved', 'open': 'project.opened'}.get(op, 'circuit.updated'))
    if op != 'save':
        for event, extra in changes(previous, circuit, op):
            notify(event, **extra)
    # A highlight belongs to the drawing it was asked for: it goes when another
    # drawing comes in or the wiring changes. Values and positions keep it.
    wiring = [[(p.id, p.pins()) for p in c.parts] for c in (previous, circuit)]
    replaced = op in ('undo', 'redo', 'open', 'recover', 'example', 'create', 'import',
                      'import_netlist') or wiring[0] != wiring[1]
    if replaced and op != 'save' and presentation.clear():
        notify('presentation.updated')
    result = dict(revision=rev, circuit=circuit.model_dump())
    return result if report is None else dict(result, report=report)


# The editor polls these; a line per successful poll would bury everything else.
POLLED = frozenset({'health', 'state', 'job', 'get_simulation_status'})


async def handle(request: Request):
    started = time.monotonic()
    headers = {'X-Request-ID': secrets.token_hex(12), 'Cache-Control': 'no-store'}
    who = caller(request.headers)
    op = request.path_params.get('op', '')

    def record(status, **extra):
        if status == 200 and op in POLLED:
            return
        # The name comes from the URL: anything that is not shaped like one is not copied.
        name = op if re.fullmatch('[a-z_]{1,48}', op) else 'invalid'
        log('request', id=headers['X-Request-ID'], op=name, caller=who or 'rejected', status=status,
            ms=int((time.monotonic()-started)*1000), **extra)

    try:
        response = await respond(request, who, op, headers)
    except Exception as exc:
        record(500, error=type(exc).__name__)
        raise
    record(response.status_code)
    return response


async def respond(request, who, op, headers):
    if who is None:
        return JSONResponse({'error': 'Unauthorized'}, 401, headers)
    if who == 'internal':
        return await answer(request, op, headers)
    seen = {}
    if access.permitted(op):
        access.running += 1
        try:
            response = await answer(request, op, headers, credential=access.token, seen=seen)
        finally:
            access.running = max(0, access.running - 1)
    else:
        seen['error'] = ('External access is read-only' if access.known(op)
                         else 'Operation not available to external clients')
        response = JSONResponse({'error': seen['error']}, 403, headers)
    known = access.known(op)
    access.record(op if known else 'unknown', response.status_code, store.read()[0],
                  activity_detail(**seen) if known else '')
    return response


async def answer(request, op, headers, credential=None, seen=None):
    """`credential` is set for external callers and must still be valid once the body arrived.
    `seen` collects what the activity list shows about their request."""
    seen = {} if seen is None else seen
    submitted = []
    analysis = credential is not None and op in ANALYSIS_CALLS
    revision = None
    editor_revision = None

    def publish(*, result=None, measurement=None, error=None):
        # A refusal before a job starts belongs to the draft open at submission.
        # Solver completions belong to the revision they measured.
        shown_revision = editor_revision if error and not submitted else revision
        if access.token != credential or shown_revision != store.read()[0]:
            return
        access.latest_analysis = dict(id=secrets.token_hex(16), revision=shown_revision,
                                      operation=op, result=result, measurement=measurement,
                                      error=error, board=data['kind'] if result and op == 'simulate_physical' else None)
        notify('external_analysis.updated')

    def completed(job, measurement=None):
        if job.status == 'done' and job.result is not None:
            publish(result=job.result, measurement=measurement)
        elif job.status == 'failed':
            publish(error=job.error)

    try:
        body = bytearray()
        async for chunk in request.stream():
            if len(body) + len(chunk) > MAX_ARCHIVE_BASE64 + 65536:
                seen['error'] = 'Request too large'
                return JSONResponse({'error': seen['error']}, 413, headers)
            body.extend(chunk)
        data = json.loads(body)
        if not isinstance(data, dict):
            raise ValueError('Expected JSON object')
        if credential is not None and op == 'save' and 'folder' in data:
            # Only the person at the window chooses where files are written.
            raise ValueError('The folder of a project is chosen in the editor')
        if op == 'external_access':
            return JSONResponse(await external_access(data), headers=headers)
        if credential is not None:
            if access.token != credential:
                seen['error'] = 'External access was switched off'
                return JSONResponse({'error': seen['error']}, 401, headers)
            # An external client sees only the jobs it started itself.
            fields = agent_api.JOB_FIELDS.get(
                op, ('job',) if op in ('job', 'cancel', 'apply_layout') else ())
            if any(data.get(key) not in access.jobs for key in fields):
                raise ValueError('Unknown or expired job')
            if 'words' in data:
                # Only the editor translates reports: a client must not reword their warnings.
                raise ValueError('Reports are translated by the editor')
        if credential is not None:
            seen['data'] = data
            if access.changes_project(op):
                seen['before'] = store.read()[1]
        if analysis:
            editor_revision = store.read()[0]
            requested = data.get('revision')
            if type(requested) is int:
                revision = requested
            elif op in ('compare_simulations', 'compare_audio'):
                compared = [jobs.records.get(data[k]) for k in ('a', 'b')]
                if all(j and j.revision == compared[0].revision for j in compared):
                    revision = compared[0].revision
        result = await dispatch(op, data, on_analysis_job=submitted.append if analysis else None)
        seen['result'] = result
        if credential is not None and (op == 'start' or op in agent_api.STARTS):
            access.jobs.add(result['job'])
        if analysis:
            if op == 'start' or op in agent_api.STARTS:
                job = submitted[0]
                job.task.add_done_callback(lambda _: completed(job))
            elif submitted:
                completed(submitted[0], None if 'rows' in result else result)
            else:
                publish(measurement=result)
        if credential is None and op == 'state' and 'analysis_since' in data:
            latest = access.latest_analysis
            if latest and latest['revision'] != result['revision']:
                latest = None
            result['external_analysis_id'] = latest['id'] if latest else None
            if latest and data['analysis_since'] != latest['id']:
                result['external_analysis'] = latest
        return JSONResponse(result, headers=headers)
    except ClientDisconnect:
        return JSONResponse({"error": "Client disconnected"}, 499, headers)
    except Conflict as exc:
        seen['error'] = exc
        if analysis:
            publish(error=str(exc))
        return JSONResponse({'error': str(exc)}, 409, headers)
    except (ValueError, IndexError, TypeError, KeyError, AttributeError, OverflowError,
            RecursionError, sqlite3.IntegrityError) as exc:
        seen['error'] = exc
        # str(KeyError('probe')) is only "'probe'": name the problem for the client.
        text = f'Missing or unknown field: {exc.args[0]}' if type(exc) is KeyError and exc.args else reason(exc)
        if analysis and not (submitted and submitted[0].status == 'cancelled'):
            publish(error=text[:3000])
        return JSONResponse({'error': text[:3000]}, 422, headers)


routes = [WebSocketRoute(path, events) for path in ('/events', '/ws/events')]
routes.append(Route('/api/{op}', handle, methods=['POST']))
app = FastAPI(lifespan=lifespan, docs_url=None, redoc_url=None, openapi_url=None)
app.router.routes.extend(routes)
app.add_api_route('/api/v1/{op}', handle, methods=['POST'])


async def handle_group(request: Request):
    """`/api/v1/{group}/{op}` of specification §15: the same request, grouped."""
    params = request.path_params
    if caller(request.headers) is not None and params['op'] not in GROUPS.get(params['group'], ()):
        return JSONResponse({'error': 'Unknown endpoint'}, 404)
    return await handle(request)


app.add_api_route('/api/v1/{group}/{op}', handle_group, methods=['POST'])
