"""The copy of a saved project that the person keeps in a folder of their choice.

It is the same archive as Export ZIP, so Import ZIP reads it back. Once a folder is chosen,
every later save of that project rewrites the file."""
import base64
import os
import re
import tempfile
from pathlib import Path

from . import record
from .persistence import export_zip


def default_folder():
    return Path(os.environ.get('TAPE_PROJECT_FOLDER')
                or Path.home() / 'Documents' / 'TAPE Circuit Lab')


def save(store, circuit, data, commit):
    """Write the file beside its place, save the project, then move the file over."""
    name = data['name']
    # The name becomes a file name: check it before any path is built.
    if not isinstance(name, str) or not re.fullmatch('[a-zA-Z0-9_-]{1,48}', name) or name == 'current':
        return commit()
    folder = data.get('folder') or store.folder(name)
    if not folder:
        return commit()
    if not isinstance(folder, str) or not Path(folder).is_absolute():
        raise ValueError('Expected the full path of a folder')
    folder = Path(folder)
    target = folder / f'{name}.zip'
    attached = store.media(circuit.audio.digest) if circuit.audio else None
    archive = export_zip(circuit, media=attached, analyses=record.analyses(store, circuit))
    temporary = None
    try:
        if folder == default_folder():
            folder.mkdir(parents=True, exist_ok=True)
        if str(folder) != store.folder(name) and target.exists() and data.get('overwrite') is not True:
            raise ValueError('File already exists in that folder. Confirm to replace it')
        with tempfile.NamedTemporaryFile(dir=folder, prefix='.tape-', delete=False) as stream:
            temporary = Path(stream.name)
            stream.write(base64.b64decode(archive))
        temporary.chmod(0o644)
        saved = commit()
        os.replace(temporary, target)
    except OSError as exc:
        raise ValueError(f'Cannot write {target}: {exc.strerror or exc}') from exc
    finally:
        if temporary is not None:
            temporary.unlink(missing_ok=True)
    return saved
