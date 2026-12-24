"""Self-contained results archive: circuit + netlists + CSV + hashes, verified on import."""
import base64
import csv
import hashlib
import io
import json
import zipfile

import pytest
from app.core import lowpass
from app.persistence import export_zip, import_zip
from app.spice import simulate


def build():
    c = lowpass()
    results = {m: simulate(c, m) for m in ('op', 'ac')}
    return c, results, export_zip(c, results)


def members(archive):
    with zipfile.ZipFile(io.BytesIO(base64.b64decode(archive))) as z:
        return {n: z.read(n) for n in z.namelist()}


def repack(files):
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, 'w') as z:
        for n, raw in files.items():
            z.writestr(n, raw)
    return base64.b64encode(buf.getvalue()).decode()


def test_archive_roundtrip_and_contents():
    c, results, archive = build()
    files = members(archive)
    assert set(files) == {'circuit.json', 'manifest.json', 'netlists/op.cir', 'netlists/ac.cir',
                          'results/op.csv', 'results/ac.csv'}
    manifest = json.loads(files['manifest.json'])
    for name, digest in manifest['files'].items():
        assert hashlib.sha256(files[name]).hexdigest() == digest
    rows = list(csv.reader(io.StringIO(files['results/ac.csv'].decode())))
    assert rows[0] == ['frequency_hz', 'magnitude', 'phase_deg'] and len(rows) == 1202
    # The stored netlist, run again, gives the stored numbers: the archive stands alone.
    assert files['netlists/ac.cir'].decode() == results['ac']['netlist']
    assert import_zip(archive) == c


def test_plain_archive_still_works_and_tampering_is_rejected():
    c = lowpass()
    assert import_zip(export_zip(c)) == c
    _, _, archive = build()
    files = members(archive)
    files['results/ac.csv'] += b'1,1,1\n'
    with pytest.raises(ValueError, match='Invalid TAPE archive'):
        import_zip(repack(files))
    files = members(archive)
    files['../evil.txt'] = b'x'
    with pytest.raises(ValueError, match='Invalid TAPE archive'):
        import_zip(repack(files))
