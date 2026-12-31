"""Shorter answers for an AI client. Claude Code refuses results over 25,000 tokens by default,
and a plain AC sweep alone is about 75,000 characters. Nothing is computed or rounded here: rows
are left out, evenly, and the answer says so."""
from .core import Part

ROWS = 120
PAGE = 250   # parts in one brief answer: about 25,000 characters
STATE = ('state', 'get_circuit', 'get_project', 'open', 'open_project', 'example', 'undo', 'redo',
         'recover', 'import', 'import_netlist')
PAGED = STATE + ('simulate',)   # answers that list one row per part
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


def circuit(c, first=1):
    kept = {k: v for k, v in c.items() if v not in ({}, [], '', None) and k not in ('version', 'debounce')}
    kept['parts'] = [part(p) for p in c['parts'][first-1:first-1+PAGE]]
    if c.get('layouts'):
        kept['layouts'] = {kind: layout(b) for kind, b in c['layouts'].items()}
    return kept


def page(table, first, out, name):
    """One page of a table with a row for each part."""
    if len(table) <= PAGE:
        return table
    kept = dict(list(table.items())[first-1:first-1+PAGE])
    out.setdefault('pages', {})[name] = (f'{first}-{first-1+len(kept)} of {len(table)}; '
                                         f'send {{"first_part": {first+PAGE}}} with the same request for more')
    return kept


def result(data, first=1):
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
            if key == 'rows':
                # Peaks fall between the rows that are kept: give them from all of the run.
                columns = [[v for v in column if isinstance(v, (int, float))] for column in zip(*out[key])]
                out['column_range'] = [[min(c), max(c)] if c else None for c in columns]
            out[key] = thin(out[key])
    if 'operating_point_details' in out:
        out['operating_point_details'] = {'components': page(
            out['operating_point_details']['components'], first, out, 'components')}
        nodes = data.get('nodes') or []
        out['node_volts'] = dict(zip(nodes, data['rows'][0][1:]))
        out.pop('rows', None)
    if isinstance(out.get('components'), dict):
        out['components'] = page(out['components'], first, out, 'components')
    if cut:
        out['shortened'] = (f'{", ".join(cut)}: reduced. Do not work out amplitudes or distortion from '
                            'these rows. detail "full" returns all')
    return out


def brief(operation, data, first=1):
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
        if operation in STATE:
            answer = dict(data, circuit=circuit(data['circuit'], first))
            total = len(data['circuit']['parts'])
            if total > PAGE:
                last = first-1+len(answer['circuit']['parts'])
                answer['shortened'] = (
                    f'parts {first}-{last} of {total}. Send {{"first_part": {last+1}}} to read on'
                    if last < total else f'parts {first}-{last} of {total}, the last ones')
                answer['shortened'] += ', or detail "full" for all'
            return answer
        # An edit: the client knows what it sent.
        c = data['circuit']
        nets = sorted({p[k] for p in c['parts'] for k in 'abcdefghijklmnopqr' if p.get(k)})
        short = {'revision': data['revision'], 'parts': len(c['parts']), 'nets': nets}
        if c.get('layouts'):
            short['layouts'] = {kind: layout(b) for kind, b in c['layouts'].items()}
        return short | {key: data[key] for key in ('report', 'library') if key in data}
    if isinstance(data.get('result'), dict):
        return dict(data, result=result(data['result'], first))
    if 'mode' in data:
        return result(data, first)
    return data


def one_schema(data, name):
    if name in ('circuit', 'transaction'):
        return data[name]
    if name not in data['operations']:
        raise ValueError('Unknown operation')
    return data['operations'][name]
