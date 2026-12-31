"""One authoritative draft, immutable named snapshots, durable undo and redo."""
from contextlib import contextmanager
import base64
import hashlib
import io
import re
import sqlite3
import zipfile

from .core import AudioAttachment, AudioOptions, Circuit, lowpass
from .record import fingerprint

MAX_WAV_BYTES = 5_000_000
MAX_ARCHIVE_BASE64 = 16_000_000
MAX_ARCHIVE_EXPANDED = 12_000_000
MAX_ARCHIVE_MEMBERS = 96
IMAGE_NAME = re.compile('[a-z0-9_-]{1,48}')
AUDIO_MEMBER = 'media/source.wav'


def decode_media(encoded):
    if not isinstance(encoded, str) or len(encoded) > 4*((MAX_WAV_BYTES+2)//3):
        raise ValueError('WAV exceeds the 5 MB limit')
    raw = base64.b64decode(encoded, validate=True)
    if not raw or len(raw) > MAX_WAV_BYTES:
        raise ValueError('WAV exceeds the 5 MB limit or is empty')
    return raw


def checked_attachment(raw, options):
    if not raw or len(raw) > MAX_WAV_BYTES:
        raise ValueError('WAV exceeds the 5 MB limit or is empty')
    settings = AudioOptions.model_validate(options)
    # Reuse the production WAV reader and exact selection rules.
    from .lab import load_audio
    try:
        load_audio(dict(settings.model_dump(exclude_none=True), wav=base64.b64encode(raw).decode('ascii')))
    except (RuntimeError, OSError) as exc:
        raise ValueError('Invalid WAV source') from exc
    return AudioAttachment(digest=hashlib.sha256(raw).hexdigest(), options=settings)


class Conflict(ValueError):
    pass


class Store:
    def __init__(self, directory):
        directory.mkdir(exist_ok=True, parents=True)
        self.directory = directory
        # Counts the times another project took the place of the draft.
        self.project = 0
        self.db = sqlite3.connect(directory / 'state.sqlite', isolation_level=None,
                                  check_same_thread=False)
        self.db.executescript("""
            CREATE TABLE IF NOT EXISTS projects(name TEXT PRIMARY KEY, rev INTEGER, body TEXT);
            CREATE TABLE IF NOT EXISTS versions(rev INTEGER PRIMARY KEY, body TEXT NOT NULL);
            CREATE TABLE IF NOT EXISTS timeline(seq INTEGER PRIMARY KEY, stack TEXT, rev INTEGER);
            CREATE TABLE IF NOT EXISTS analyses(name TEXT, mode TEXT, body TEXT NOT NULL,
                                                PRIMARY KEY(name, mode));
            CREATE TABLE IF NOT EXISTS audio_media(digest TEXT PRIMARY KEY, body BLOB NOT NULL);
            CREATE TABLE IF NOT EXISTS origins(rev INTEGER PRIMARY KEY, name TEXT, pristine INTEGER);
            CREATE TABLE IF NOT EXISTS project_folders(name TEXT PRIMARY KEY, folder TEXT NOT NULL);
        """)
        with self.write():
            self.db.execute("INSERT OR IGNORE INTO projects VALUES('current',0,?)",
                            (lowpass().model_dump_json(),))
            self.db.execute("""INSERT OR IGNORE INTO versions
                              SELECT rev,body FROM projects WHERE name='current'""")
            self.adopt()

    def adopt(self):
        """A draft written by an earlier version: find the saved project it is a copy of."""
        rev, circuit = self.read()
        if self.db.execute('SELECT 1 FROM origins WHERE rev=?', (rev,)).fetchone():
            return
        name = next((n for n in self.names() if self.read(n)[1] == circuit), None)
        self.put_origin(rev, name, rev == 0 and circuit == lowpass())

    def origin(self, rev):
        """Which saved project a revision belongs to, and whether it is as it came in."""
        row = self.db.execute('SELECT name,pristine FROM origins WHERE rev=?', (rev,)).fetchone()
        return (row[0], bool(row[1])) if row else (None, False)

    def put_origin(self, rev, name, pristine):
        self.db.execute('INSERT OR REPLACE INTO origins VALUES(?,?,?)', (rev, name, int(pristine)))

    def folder(self, name):
        row = self.db.execute('SELECT folder FROM project_folders WHERE name=?', (name,)).fetchone()
        return row[0] if row else None

    def unsaved(self):
        """The project of the draft, and whether closing would leave work outside it."""
        rev, circuit = self.read()
        name, pristine = self.origin(rev)
        if name in self.names():
            return name, self.read(name)[1] != circuit
        return None, not pristine and circuit != Circuit(parts=[])

    @contextmanager
    def write(self):
        self.db.execute('BEGIN IMMEDIATE')
        try:
            yield
            self.db.commit()
        except BaseException:
            self.db.rollback()
            raise

    def read(self, name='current'):
        row = self.db.execute('SELECT rev,body FROM projects WHERE name=?', (name,)).fetchone()
        if not row:
            raise ValueError('Unknown project')
        return row[0], Circuit.model_validate_json(row[1])

    def version(self, target):
        if type(target) is not int:
            raise ValueError('Expected integer target revision')
        row = self.db.execute('SELECT body FROM versions WHERE rev=?', (target,)).fetchone()
        if not row:
            raise ValueError('Unknown revision')
        return Circuit.model_validate_json(row[0])

    def history(self):
        return [r[0] for r in self.db.execute('SELECT rev FROM versions ORDER BY rev DESC')]

    def names(self):
        return [r[0] for r in self.db.execute(
            "SELECT name FROM projects WHERE name!='current' ORDER BY rowid DESC")]

    def analyses(self, name):
        return self.db.execute('SELECT mode,body FROM analyses WHERE name=? ORDER BY mode',
                               (name,)).fetchall()

    def put_analysis(self, name, mode, body):
        self.db.execute('INSERT OR REPLACE INTO analyses VALUES(?,?,?)', (name, mode, body))

    def replace_analyses(self, name, rows):
        self.db.execute('DELETE FROM analyses WHERE name=?', (name,))
        for mode, body in rows:
            self.put_analysis(name, mode, body)

    def media(self, digest):
        row = self.db.execute('SELECT body FROM audio_media WHERE digest=?', (digest,)).fetchone()
        if row is None:
            raise ValueError('Missing WAV source. Import its complete ZIP archive or attach it again.')
        raw = row[0]
        if len(raw) > MAX_WAV_BYTES or hashlib.sha256(raw).hexdigest() != digest:
            raise ValueError('Stored WAV failed integrity check')
        return raw

    def audio_options(self, circuit):
        if circuit.audio is None:
            raise ValueError('No attached WAV source')
        return dict(circuit.audio.options.model_dump(exclude_none=True),
                    wav=base64.b64encode(self.media(circuit.audio.digest)).decode('ascii'))

    def stored(self, op, data):
        """The circuit that open, recover, undo or redo would bring back; None if there is none."""
        if op == 'open':
            return self.read(data['name'])[1]
        if op == 'recover':
            return self.version(data['target'])
        row = self.db.execute('SELECT rev FROM timeline WHERE stack=? ORDER BY seq DESC LIMIT 1',
                              (op,)).fetchone()
        return self.version(row[0]) if row else None

    def refresh(self, rev, before, after):
        """Replace the derived verdicts of the draft in place: not an edit, so no new revision."""
        with self.write():
            if self.read() == (rev, before):
                body = after.model_dump_json()
                # New verdicts alone must not make a saved project look changed.
                name = self.origin(rev)[0]
                if name in self.names() and self.read(name)[1] == before:
                    self.db.execute('UPDATE projects SET body=? WHERE name=?', (body, name))
                self.db.execute("UPDATE projects SET body=? WHERE name='current'", (body,))
                self.db.execute('UPDATE versions SET body=? WHERE rev=?', (body, rev))

    def change(self, rev, op, data, circuit, *, media=None, checked=None, analyses=()):
        """`checked` pairs the stored circuit seen before the write with its refreshed copy."""
        other = op in ('open', 'create', 'example', 'import', 'import_netlist')
        with self.write():
            current_revision, previous = self.read()
            if current_revision != rev:
                raise Conflict('Revision conflict. Refresh and retry.')
            if op in ('open', 'save'):
                name = data['name']
                if not re.fullmatch('[a-zA-Z0-9_-]{1,48}', name) or name == 'current':
                    raise ValueError('Invalid project name. Use letters, digits, - and _, at most 48')
                if op == 'save':
                    overwrite = data.get('overwrite', False)
                    if type(overwrite) is not bool:
                        raise ValueError('Expected boolean overwrite')
                    if not overwrite and name in self.names():
                        raise ValueError('Project name already used. Confirm to replace the saved copy')
                    # Replacing also brings the project to the top of the recent list.
                    self.db.execute('INSERT OR REPLACE INTO projects VALUES(?,?,?)',
                                    (name, rev, circuit.model_dump_json()))
                    self.replace_analyses(name, self.analyses('current'))
                    if data.get('folder'):
                        self.db.execute('INSERT OR REPLACE INTO project_folders VALUES(?,?)',
                                        (name, data['folder']))
                    self.put_origin(rev, name, False)
                    return rev, circuit
                circuit = self.read(name)[1]
            # Another project brings its own analyses, or none.
            if op == 'open':
                self.replace_analyses('current', self.analyses(data['name']))
            elif op in ('create', 'example', 'import', 'import_netlist'):
                self.replace_analyses('current', analyses)
            if op == 'recover':
                circuit = self.version(data['target'])
            if op in ('undo', 'redo'):
                row = self.db.execute('SELECT seq,rev FROM timeline WHERE stack=? '
                                      'ORDER BY seq DESC LIMIT 1', (op,)).fetchone()
                if not row:
                    raise ValueError('Nothing to ' + op)
                circuit = self.version(row[1])
                self.db.execute('DELETE FROM timeline WHERE seq=?', (row[0],))
            else:
                self.db.execute("DELETE FROM timeline WHERE stack='redo'")
            if checked is not None:
                if circuit != checked[0]:
                    raise Conflict('Revision conflict. Refresh and retry.')
                circuit = checked[1]
            if media is not None:
                if circuit.audio is None or hashlib.sha256(media).hexdigest() != circuit.audio.digest:
                    raise ValueError('WAV digest mismatch')
                if len(media) > MAX_WAV_BYTES:
                    raise ValueError('WAV exceeds the 5 MB limit')
                self.db.execute('INSERT OR IGNORE INTO audio_media VALUES(?,?)', (circuit.audio.digest, media))
            if circuit.audio is not None:
                raw = self.media(circuit.audio.digest)
                if circuit.audio != previous.audio and media is None:
                    if checked_attachment(raw, circuit.audio.options) != circuit.audio:
                        raise ValueError('Inconsistent WAV attachment')
            self.db.execute('INSERT INTO timeline(stack,rev) VALUES(?,?)',
                            ('redo' if op == 'undo' else 'undo', rev))
            body = circuit.model_dump_json()
            # The project of a draft follows it through undo, redo and recover.
            if op in ('undo', 'redo'):
                origin = self.origin(row[1])
            elif op == 'recover':
                origin = self.origin(data['target'])
            elif op == 'open':
                origin = data['name'], False
                self.db.execute('UPDATE projects SET body=? WHERE name=?', (body, data['name']))
            elif op in ('create', 'example', 'import') or op == 'replace' and data.get('detached'):
                origin = None, True
            elif op == 'import_netlist':
                origin = None, False
            else:
                origin = self.origin(rev)[0], False
            self.put_origin(rev+1, *origin)
            self.db.execute('INSERT INTO versions VALUES(?,?)', (rev+1, body))
            self.db.execute("UPDATE projects SET rev=?,body=? WHERE name='current'",
                            (rev+1, body))
            if other:
                self.project += 1
        return rev+1, circuit


def export_zip(circuit, results=None, *, media=None, analyses=None, images=None):
    """ZIP with circuit.json. `results` (mode -> simulate() output) adds a self-contained
    record: manifest.json with SHA-256 of every file, the ngspice netlist that produced
    each result, and the result rows as CSV, so the archive can be checked or re-run alone."""
    import csv
    import hashlib
    import json
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, 'w', compression=zipfile.ZIP_DEFLATED) as archive:
        files = {'circuit.json': circuit.model_dump_json().encode()}
        if circuit.audio is not None:
            if media is None or hashlib.sha256(media).hexdigest() != circuit.audio.digest:
                raise ValueError('Missing or inconsistent archive WAV')
            if len(media) > MAX_WAV_BYTES:
                raise ValueError('WAV exceeds the 5 MB limit')
            files[AUDIO_MEMBER] = media
        elif media is not None:
            raise ValueError('Audio data without attachment')
        for mode, result in (results or {}).items():
            files[f'netlists/{mode}.cir'] = result['netlist'].encode()
            out = io.StringIO()
            writer = csv.writer(out, lineterminator='\n')
            header = (['frequency_hz', 'magnitude', 'phase_deg'] if mode in ('ac', 'impedance')
                      else ['index'] + list(result['nodes']) if mode == 'op'
                      else ['x', result['probe']])
            writer.writerow(header)
            writer.writerows(result['rows'])
            files[f'results/{mode}.csv'] = out.getvalue().encode()
        for mode, entry in (analyses or {}).items():
            result = entry['result']
            files[f'results/{mode}.json'] = json.dumps(entry, allow_nan=False).encode()
            if result.get('netlist') and f'netlists/{mode}.cir' not in files:
                files[f'netlists/{mode}.cir'] = result['netlist'].encode()
            rows = result.get('rows')
            if rows and f'results/{mode}.csv' not in files:
                out = io.StringIO()
                csv.writer(out, lineterminator='\n').writerows(rows)
                files[f'results/{mode}.csv'] = out.getvalue().encode()
        for name, raw in (images or {}).items():
            if not IMAGE_NAME.fullmatch(name) or not raw.startswith(b'\x89PNG\r\n\x1a\n'):
                raise ValueError('Expected named PNG images')
            files[f'images/{name}.png'] = raw
        if results or analyses or images or media is not None:
            files['manifest.json'] = json.dumps(dict(
                format='tape-circuit-lab-archive-1',
                engine=next(iter((results or {}).values()), {}).get('engine', 'ngspice'),
                note='Simulation output, not laboratory validation. Model limits: docs/VALIDATION_REPORT.md',
                files={name: hashlib.sha256(raw).hexdigest() for name, raw in files.items()},
            ), indent=1).encode()
        if len(files) > MAX_ARCHIVE_MEMBERS:
            raise ValueError('Too many archive members')
        if sum(map(len, files.values())) > MAX_ARCHIVE_EXPANDED:
            raise ValueError('Archive expanded size exceeds limit')
        for name, raw in files.items():
            if name != AUDIO_MEMBER and len(raw) > 2_000_000:
                raise ValueError('Archive member too large')
            archive.writestr(name, raw)
    encoded = base64.b64encode(buf.getvalue()).decode('ascii')
    if len(encoded) > MAX_ARCHIVE_BASE64:
        raise ValueError('Archive too large')
    return encoded


ARCHIVE_EXTRAS = re.compile(r'^(manifest\.json|netlists/[a-z_]+\.cir|results/[a-z_]+\.(csv|json)'
                            r'|images/[a-z0-9_-]{1,48}\.png)$')


def import_zip(encoded, *, with_media=False):
    # Read bounded members in memory. Never unpack paths to the filesystem. Only circuit.json
    # is trusted as input; the manifest, netlists and CSVs are records and are verified, not run.
    import hashlib
    import json
    try:
        if len(encoded) > MAX_ARCHIVE_BASE64:
            raise ValueError('Archive too large')
        with zipfile.ZipFile(io.BytesIO(base64.b64decode(encoded, validate=True))) as archive:
            names = archive.namelist()
            if 'circuit.json' not in names or len(set(names)) != len(names):
                raise ValueError('Expected circuit.json')
            if len(names) > MAX_ARCHIVE_MEMBERS or any(n not in ('circuit.json', AUDIO_MEMBER) and not ARCHIVE_EXTRAS.fullmatch(n) for n in names):
                raise ValueError('Unexpected archive member')
            blobs = {}
            expanded = 0
            for name in names:
                limit = MAX_WAV_BYTES if name == AUDIO_MEMBER else 2_000_000
                with archive.open(name) as stream:
                    raw = stream.read(limit+1)
                expanded += len(raw)
                if len(raw) > limit or expanded > MAX_ARCHIVE_EXPANDED:
                    raise ValueError('Project too large')
                blobs[name] = raw
            if 'manifest.json' in blobs:
                recorded = json.loads(blobs['manifest.json'])['files']
                if set(recorded) != set(blobs)-{'manifest.json'}:
                    raise ValueError('Incomplete archive manifest')
                for name, digest in recorded.items():
                    if hashlib.sha256(blobs[name]).hexdigest() != digest:
                        raise ValueError('Archive hash mismatch')
            elif set(blobs) != {'circuit.json'}:
                raise ValueError('Missing archive manifest')
            circuit = Circuit.model_validate_json(blobs['circuit.json'])
            media = blobs.get(AUDIO_MEMBER)
            if circuit.audio is not None:
                if media is None or checked_attachment(media, circuit.audio.options) != circuit.audio:
                    raise ValueError('Missing or inconsistent archive WAV')
            elif media is not None:
                raise ValueError('Audio data without attachment')
    except Exception as exc:
        raise ValueError('Invalid TAPE archive') from exc
    return (circuit, media) if with_media else circuit


def archive_analyses(encoded):
    """The analyses of an archive that import_zip has accepted, as rows for the store."""
    import json
    rows = []
    with zipfile.ZipFile(io.BytesIO(base64.b64decode(encoded))) as archive:
        circuit = Circuit.model_validate_json(archive.read('circuit.json'))
        for name in archive.namelist():
            found = re.fullmatch(r'results/([a-z_]+)\.json', name)
            if not found:
                continue
            try:
                entry = json.loads(archive.read(name))
                result, stale = entry['result'], entry['stale']
                if result['mode'] != found[1] or not isinstance(result.get('rows', []), list):
                    raise ValueError
                body = dict(fingerprint='' if stale else fingerprint(circuit), result=result)
                rows.append((found[1], json.dumps(body, allow_nan=False)))
            except (ValueError, KeyError, TypeError) as exc:
                raise ValueError('Invalid TAPE archive') from exc
    return rows
