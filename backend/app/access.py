"""User-controlled access for external local clients (MCP or HTTP).

The editor authenticates with the internal session token, which is only passed
through the environment of the processes the launcher owns. External clients get
a different, random credential that exists only while the user keeps the switch
on. It is published in one owner-only file read by the MCP adapter, never logged,
never part of a project, and never survives a restart.

Limit: any process running as the same macOS user can read that user's files and
process environment. This separates capabilities and allows revocation; it is not
a sandbox against other software of the same user.
"""
import json
import os
from pathlib import Path
import re
import secrets
import shlex
import stat
import time

from pydantic import ValidationError

from .agent_api import READ as AGENT_READ, WRITE as AGENT_WRITE

READ_OPS = frozenset(
    'health library schema state list history compare_revisions read_models job cancel get_audio validate check netlist '
    'simulate start export get_presentation set_agent_activity'.split()) | AGENT_READ
WRITE_OPS = frozenset(
    'replace create value transaction example save open undo redo recover import '
    'import_netlist auto_layout apply_layout attach_audio clear_audio '
    'highlight_component highlight_net highlight_signal_path show_equations show_plot '
    'show_operating_point open_view set_presentation_mode'.split()) | AGENT_WRITE
# Physical and reporting commands that leave the project unchanged.
READ_TOOLS = frozenset(
    'list_board_types get_board_definition get_board_connectivity get_occupied_board_area '
    'propose_board_cut extract_physical_netlist validate_physical_layout '
    'compare_physical_and_schematic generate_bill_of_materials generate_assembly_instructions '
    'export_physical_layout list_physical_packages get_component_footprint '
    'get_component_pinout get_power_consumption get_component_dissipation '
    'simulate_physical'.split())
MODES = ('read', 'edit')
# The service only sees requests, never a client that is thinking between two of
# them. A client can say when it starts and ends; without that, a short quiet time
# after its last request stands in. The long one only guards against a client that
# vanishes without saying it has finished.
QUIET_SECONDS = 45
DECLARED_SECONDS = 600
# What the activity list may copy from a request: short identifiers, never free text.
NAME = re.compile(r'[A-Za-z0-9_+.-]{1,48}')
SECRET = re.compile(r'Bearer\s+\S+|[0-9a-fA-F]{32,}|[A-Za-z0-9+/=_-]{40,}')
QUOTED = re.compile(r'"[^"]*"|\'[^\']*\'')
SHORT = 120
STEP = 80


def _name(value):
    return value if isinstance(value, str) and NAME.fullmatch(value) else ''


def _step(text, index, total):
    """The step a client says it is on, as the editor writes it beside the indicator."""
    if text is None:
        if index is not None or total is not None:
            raise ValueError('index and total need a step')
        return None
    if not isinstance(text, str) or not (line := ' '.join(
            ''.join(c if c.isprintable() else ' ' for c in text).split())):
        raise ValueError('step must be a short text')
    if len(line) > STEP:
        raise ValueError(f'step is limited to {STEP} characters')
    if (index is None) != (total is None):
        raise ValueError('Give index and total together')
    if index is not None and not (type(index) is int and type(total) is int and 1 <= index <= total <= 99):
        raise ValueError('index must be from 1 to total, and total at most 99')
    return dict(text=line, index=index, total=total)


def reason(error):
    """The text of a refusal, without the validator's own heading and links."""
    if not isinstance(error, ValidationError):
        return str(error)
    lines = []
    for item in error.errors(include_url=False, include_input=False, include_context=False):
        where = '.'.join(str(x) for x in item['loc'])
        text = item['msg'].removeprefix('Value error, ')
        lines.append(f'{where}: {text}' if where else text)
    return '\n'.join(lines)


def _problem(error):
    """A refused call in a line, without the content that was sent."""
    if isinstance(error, ValidationError):
        first = error.errors(include_url=False, include_input=False, include_context=False)[0]
        where = '.'.join(filter(None, (_name(str(x)) for x in first['loc'])))
        text = first['msg'].removeprefix('Value error, ')
        error = f'{where}: {text}' if where else text
    return SECRET.sub('…', QUOTED.sub('…', ' '.join(str(error).split())))[:SHORT]


def _changes(before, after):
    """Parts added (+), removed (-) and changed (~) by an edit."""
    old = {p.id: p.model_dump() for p in before.parts}
    new = {p['id']: p for p in after['parts']}
    found = ([f'+{k}' for k in new if k not in old] + [f'-{k}' for k in old if k not in new]
             + [f'~{k}' for k in new if k in old and new[k] != old[k]])
    found += [k for k, v in after['layouts'].items() if before.layouts.get(k) != v]
    if not found:
        if [a.model_dump() for a in before.areas] != after.get('areas', []):
            return 'areas'
        audio = before.audio.digest if before.audio else None
        if audio != (after['audio'] or {}).get('digest'):
            found = ['audio']
    return ' '.join(found[:8]) + (f' +{len(found)-8}' if len(found) > 8 else '')


def activity_detail(data=None, before=None, result=None, error=None):
    """What one external request did, for the activity list of specification §13.5."""
    if error is not None:
        return _problem(error)
    data, result = data or {}, result or {}
    if before is not None and 'circuit' in result:
        # A saved or opened project is named; a save changes no part.
        named = [_name(data.get('name')), _changes(before, result['circuit'])]
        return ' '.join(filter(None, named))[:SHORT]
    words = []
    if 'status' in result and 'job' in result:
        words = [_name(data.get('mode')), _name(data.get('probe'))] if 'job' not in data \
            else [_name(result['status'])]
        if result.get('error'):
            words.append(_problem(result['error']))
    else:
        words = [_name(data.get(k)) for k in ('mode', 'probe', 'name', 'id', 'node', 'net', 'signal')]
    return ' '.join(filter(None, words))[:SHORT]


def client_launcher():
    """Fixed place under the user's home, so client settings name no machine or folder."""
    return Path.home()/'Library/Application Support/TAPE Circuit Lab/mcp'


def client_command():
    """Shell line for a client configuration: identical on every Mac."""
    return f'exec "$HOME/{client_launcher().relative_to(Path.home())}"'


def publish_launcher():
    """Point the fixed launcher at this app. It holds no credential."""
    command = os.environ.get('TAPE_MCP_COMMAND')
    if not command:
        return
    path = client_launcher()
    path.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
    draft = path.with_name(f'.mcp-{secrets.token_hex(8)}')
    fd = os.open(draft, os.O_CREAT | os.O_EXCL | os.O_WRONLY | os.O_NOFOLLOW, 0o700)
    with os.fdopen(fd, 'w') as stream:
        stream.write('#!/bin/sh\n# Written by TAPE Circuit Lab when external access is turned on.\n'
                     f"export TAPE_SESSION_ROOT={shlex.quote(os.environ.get('TAPE_SESSION_ROOT', ''))}\n"
                     f'exec {shlex.quote(command)} --mcp\n')
    os.replace(draft, path)


def external_file():
    value = os.environ.get('TAPE_EXTERNAL_FILE')
    return Path(value) if value else None


class ExternalAccess:
    def __init__(self, tools, path=None):
        self.tools = frozenset(tools)
        self.path = path
        self.token = None
        self.mode = 'read'
        self.calls = 0
        self.recent = []
        self.jobs = set()
        self.latest_analysis = None
        self.clock = time.monotonic
        self.forget_activity()

    def forget_activity(self):
        self.running = 0  # requests being served now
        self.declared = False
        self.step = None
        self.until = 0.0

    def declare(self, working, step=None, index=None, total=None):
        """Note the start or end of a task and its current step. Returns whether that changed."""
        if type(working) is not bool:
            raise ValueError('working must be true or false')
        before = self.declared, self.step
        shown = _step(step, index, total)
        self.declared, self.step = working, shown if working else None
        self.until = self.clock() + DECLARED_SECONDS if working else 0.0
        return before != (self.declared, self.step)

    def working(self, job_running=False):
        """Whether an external client is still at work, for the editor's indicator."""
        return self.enabled and (job_running or self.running > 0 or self.clock() < self.until)

    @property
    def enabled(self):
        return self.token is not None

    def matches(self, presented):
        """Constant-time comparison; False whenever the switch is off."""
        token = self.token
        return token is not None and secrets.compare_digest(
            presented, ('Bearer ' + token).encode())

    def permitted(self, op):
        reading = READ_OPS | (READ_TOOLS & self.tools)
        if op in reading:
            return True
        return self.mode == 'edit' and op in WRITE_OPS | self.tools

    def known(self, op):
        return op in READ_OPS | WRITE_OPS | self.tools

    def enable(self, mode):
        if mode not in MODES:
            raise ValueError('External access mode must be read or edit')
        port = os.environ.get('TAPE_PORT', '')
        publish_launcher()
        token = secrets.token_hex(32)
        self.withdraw()
        if self.path is not None:
            fd = os.open(self.path, os.O_CREAT | os.O_EXCL | os.O_WRONLY | os.O_NOFOLLOW, 0o600)
            with os.fdopen(fd, 'w') as stream:
                json.dump(dict(port=port, token=token), stream)
        self.token, self.mode = token, mode
        self.calls, self.recent = 0, []
        self.forget_activity()

    def withdraw(self):
        """Revoke first, then remove the published file."""
        self.token = None
        self.latest_analysis = None
        if self.path is None:
            return
        try:
            info = self.path.lstat()
        except FileNotFoundError:
            return
        if not (stat.S_ISREG(info.st_mode) or stat.S_ISLNK(info.st_mode)) or info.st_uid != os.getuid():
            raise ValueError('Unsafe external access file. Left untouched.')
        self.path.unlink()

    def record(self, op, status, revision, detail=''):
        self.calls += 1
        if op != 'set_agent_activity':
            self.until = self.clock() + (DECLARED_SECONDS if self.declared else QUIET_SECONDS)
        self.recent = [dict(operation=op, status=status, revision=revision, detail=detail,
                            time=int(time.time()))] + self.recent[:19]

    def changes_project(self, op):
        return op not in READ_OPS | (READ_TOOLS & self.tools)

    def view(self):
        # Never contains the credential: the editor does not need it either.
        return dict(enabled=self.enabled, mode=self.mode,
                    address=f"127.0.0.1:{os.environ.get('TAPE_PORT', '')}",
                    calls=self.calls, recent=self.recent,
                    adapter=client_command())


def read_credentials(path):
    """Used by the adapter for every call, so switching access off is immediate."""
    try:
        fd = os.open(path, os.O_RDONLY | os.O_NOFOLLOW)
    except OSError:
        raise PermissionError('External access is off. Turn it on in TAPE Circuit Lab: '
                              'External access, in the top bar.') from None
    with os.fdopen(fd) as stream:
        info = os.fstat(stream.fileno())
        if (not stat.S_ISREG(info.st_mode) or info.st_uid != os.getuid()
                or info.st_mode & 0o077 or info.st_size > 512):
            raise PermissionError('Unsafe external access file. Nothing sent.')
        data = json.load(stream)
    port, token = int(data['port']), data['token']
    if not 0 < port < 65536 or not isinstance(token, str) or len(token) != 64:
        raise PermissionError('Invalid external access file. Nothing sent.')
    return port, token
