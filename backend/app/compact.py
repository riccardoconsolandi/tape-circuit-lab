"""Shorter answers for an AI client. Claude Code refuses results over 25,000 tokens by default,
and a plain AC sweep alone is about 75,000 characters. Nothing is computed or rounded here: rows
are left out, evenly, and the answer says so."""
from .core import Part

ROWS = 120
DEFAULTS = {name: field.default for name, field in Part.model_fields.items() if not field.is_required()}
# Kept by the program for reproducibility, of no use while designing. detail "full" returns them.
DROPPED = {'netlist', 'log', 'sha256', 'trial_hashes', 'trial_values', 'group_delay_s', 'group_delay_method',
           'input_noise', 'transfer', 'contributions', 'raw_wav', 'dry', 'wet', 'noise', 'snr_definition',
           'resampling'}
SPECTRA = {'fft', 'imd'}   # figures are in harmonics and products, rows are 8,000 bins


def thin(rows, limit=ROWS):
    if len(rows) <= limit:
        return rows
    last = len(rows) - 1
    return [rows[round(i * last / (limit - 1))] for i in range(limit)]


def part(p):
    return {k: v for k, v in p.items() if k not in DEFAULTS or v != DEFAULTS[k]}


def layout(board):
    valid = board.get('validation') or {}
    return {k: valid[k] for k in ('valid', 'errors', 'warnings', 'hazards') if k in valid} | {
        'placed': len(board.get('placements') or {})}


def circuit(c):
    kept = {k: v for k, v in c.items() if v not in ({}, [], '', None) and k not in ('version', 'debounce')}
    kept['parts'] = [part(p) for p in c['parts']]
    if c.get('layouts'):
        kept['layouts'] = {kind: layout(b) for kind, b in c['layouts'].items()}
    return kept


def result(data):
    out = {k: v for k, v in data.items() if k not in DROPPED}
    cut = []
    if data.get('mode') == 'dynamic_transfer':
        # Keep every measured frequency and its conclusions in brief output.
        # Full output retains all points, including individual failure diagnostics.
        out['curves'] = [{k: v for k, v in curve.items() if k != 'points'} | {
            'point_status_counts': {status: sum(p['status'] == status for p in curve['points'])
                                    for status in sorted({p['status'] for p in curve['points']})},
        } for curve in data['curves']]
        cut.append('curves.points')
    if data.get('mode') in SPECTRA:
        out.pop('rows', None)
        cut.append('rows')
    for key in ('rows', 'input', 'output', 'hum'):
        if isinstance(out.get(key), list) and len(out[key]) > ROWS:
            cut.append(key)
            out[key] = thin(out[key])
    if 'operating_point_details' in out:
        out['operating_point_details'] = {'components': out['operating_point_details']['components']}
        nodes = data.get('nodes') or []
        out['node_volts'] = dict(zip(nodes, data['rows'][0][1:]))
        out.pop('rows', None)
    if cut:
        out['shortened'] = f'{", ".join(cut)}: reduced. detail "full" returns all'
    return out


def brief(operation, data):
    """The answer of one operation, short enough to read."""
    if not isinstance(data, dict):
        return data
    if operation in ('netlist', 'generate_netlist', 'export', 'export_audio', 'export_physical_layout'):
        return data
    if operation == 'schema':
        return {'operations': sorted(data['operations']),
                'hint': 'schema {"name": operation} returns the fields of one of them'}
    if operation == 'list_physical_packages':
        return {k: v for k, v in data.items() if k != 'packages'} | {
            'packages': sorted(data['packages'])}
    if 'circuit' in data and 'revision' in data:
        if operation in ('state', 'get_circuit', 'get_project', 'open', 'open_project', 'example', 'undo', 'redo',
                         'recover', 'import', 'import_netlist'):
            return dict(data, circuit=circuit(data['circuit']))
        # An edit: the client knows what it sent.
        c = data['circuit']
        nets = sorted({p[k] for p in c['parts'] for k in 'abcdefghijklmnopqr' if p.get(k)})
        short = {'revision': data['revision'], 'parts': len(c['parts']), 'nets': nets}
        if c.get('layouts'):
            short['layouts'] = {kind: layout(b) for kind, b in c['layouts'].items()}
        return short | {key: data[key] for key in ('report', 'library') if key in data}
    if isinstance(data.get('result'), dict):
        return dict(data, result=result(data['result']))
    if 'mode' in data:
        return result(data)
    return data


def one_schema(data, name):
    if name in ('circuit', 'transaction'):
        return data[name]
    if name not in data['operations']:
        raise ValueError('Unknown operation')
    return data['operations'][name]
