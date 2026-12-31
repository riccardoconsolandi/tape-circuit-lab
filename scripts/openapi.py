#!/usr/bin/env python3
"""Writes docs/openapi.json, the OpenAPI description of the local API.

The service publishes no documentation route, so this file is generated from the
same operation lists and Pydantic models the service uses. It holds no port and
no credential. `backend/tests/test_openapi.py` fails when it is out of date.

    python scripts/openapi.py            write the file
    python scripts/openapi.py --check    exit 1 when the file differs
"""
import json
import sys
import typing
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TARGET = ROOT / 'docs' / 'openapi.json'
# scripts/mcp.py would otherwise stand in for the MCP library that the bridge imports.
sys.path[:] = [p for p in sys.path if Path(p or '.').resolve() != ROOT / 'scripts']
sys.path.insert(0, str(ROOT / 'backend'))

# Operations answered before the revision check.
NO_REVISION = frozenset({'list_areas', 'get_presentation', 'set_agent_activity', 'health', 'schema', 'state', 'history', 'list', 'library', 'job', 'cancel',
                         'compare_revisions', 'read_models'})
STRING, INTEGER, BOOLEAN, OBJECT = ({'type': t} for t in ('string', 'integer', 'boolean', 'object'))
CIRCUIT = {'$ref': '#/components/schemas/Circuit'}
# Operation: (summary, required fields, optional fields). `revision` is added by rule.
FIELDS = {
    'health': ('Engine name and ngspice version', {}, {}),
    'schema': ('Circuit and transaction JSON schemas', {}, {}),
    'state': ('Current revision and circuit', {}, {}),
    'history': ('Stored revision numbers, newest first', {}, {}),
    'list': ('Saved project names', {}, {}),
    'library': ('Examples, device models and audio parts', {}, {}),
    'analyses': ('Latest analysis of each mode kept with the project; stale after an electrical change', {}, {}),
    'job': ('Status and result of a job', {'job': STRING}, {}),
    'cancel': ('Cancel a running job', {'job': STRING}, {}),
    'create': ('Start a blank draft', {}, {}),
    'example': ('Load a bundled example', {}, {'name': STRING}),
    'replace': ('Replace the draft', {'circuit': CIRCUIT}, {}),
    'value': ('Set the value of one part, in SI units', {'id': STRING, 'value': {'type': ['number', 'string']}}, {}),
    'transaction': ('Apply several edits as one revision', {'edits': {'type': 'array', 'items': OBJECT}}, {}),
    'undo': ('Undo the last change', {}, {}),
    'redo': ('Redo the last undone change', {}, {}),
    'recover': ('Restore a stored revision as a new one', {'target': INTEGER}, {}),
    'compare_revisions': ('Differences between two stored revisions', {'a': INTEGER}, {'b': INTEGER}),
    'read_models': ('List the models of a SPICE model file', {'text': STRING}, {'name': STRING}),
    'save': ('Save a named copy; overwrite replaces one', {'name': STRING}, {'overwrite': BOOLEAN}),
    'open': ('Open a saved copy', {'name': STRING}, {}),
    'export': ('Project ZIP, base64', {}, {'include': {'type': 'array', 'items': STRING}, 'probe': STRING}),
    'import': ('Replace the draft from a project ZIP', {'archive': STRING}, {}),
    'import_netlist': ('Replace the draft from a SPICE netlist', {'text': STRING}, {}),
    'auto_layout': ('Tidy schematic positions', {}, {}),
    'apply_layout': ('Use the board a finished search found', {'job': STRING}, {}),
    'validate': ('Check the topology and list the nets', {}, {}),
    'check': ('Every electrical finding with its severity', {}, {}),
    'netlist': ('Generated SPICE deck', {'mode': STRING, 'probe': STRING}, {'options': OBJECT}),
    'simulate': ('Run and wait for the result', {'mode': STRING, 'probe': STRING}, {'options': OBJECT}),
    'start': ('Start a job', {'mode': STRING, 'probe': STRING}, {'options': OBJECT}),
    'attach_audio': ('Attach a WAV source', {}, {'wav': STRING, 'options': OBJECT}),
    'get_audio': ('Attached WAV and its settings', {}, {}),
    'clear_audio': ('Remove the attached WAV', {}, {}),
    'highlight_component': ('Show one part in the editor', {'id': STRING}, {}),
    'highlight_net': ('Show one net in the editor', {'net': STRING}, {}),
    'highlight_signal_path': ('Show the signal path to a node', {'probe': STRING}, {'source': STRING}),
    'show_equations': ('Show the equations', {}, {}),
    'show_plot': ('Show the plot of a finished job, or the last one of the editor', {}, {'job': STRING}),
    'open_view': ('Open a workspace of the editor', {'view': STRING}, {}),
    'show_operating_point': ('Show the operating point', {}, {}),
    'set_presentation_mode': ('Enter or leave presentation mode', {'active': BOOLEAN}, {}),
    'get_presentation': ('What the editor was asked to show', {}, {}),
    'set_agent_activity': ('Say that an external client starts or ends a task, and its current step',
                           {'working': BOOLEAN},
                           {'step': STRING, 'index': INTEGER, 'total': INTEGER}),
}
ERRORS = {
    '401': 'Missing or revoked credential, or a request with an Origin header',
    '403': 'Operation not allowed in the current external access mode',
    '409': 'The draft changed: read the state again',
    '413': 'Request too large',
    '422': 'Invalid input or failed simulation',
}


def operations():
    """Every operation an MCP or HTTP client can name."""
    from app.bridge import Operation
    from app.workbench import TOOLS
    return sorted(set(typing.get_args(Operation)) | set(TOOLS))


def agent_operations():
    """The operations that carry their own request model."""
    from app.agent_api import OPERATIONS
    return OPERATIONS


def path(operation):
    summary, required, optional = FIELDS.get(operation, (
        'Physical prototype command; fields in docs/BOARD_FORMAT.md and the MCP tool descriptions',
        {}, {}))
    required, optional = dict(required), dict(optional)
    if operation not in NO_REVISION:
        required = {'revision': INTEGER, **required}
    body = {'type': 'object', 'properties': {**required, **optional}}
    if required:
        body['required'] = list(required)
    if operation not in FIELDS:
        body['additionalProperties'] = True
    if operation in agent_operations():
        item = agent_operations()[operation]
        summary = item.summary
        body = item.model.model_json_schema(ref_template='#/components/schemas/{model}')
        body.pop('$defs', None)
    from app.agent_api import COMMANDS
    if operation in COMMANDS:
        body = COMMANDS[operation].model_json_schema()
    error = {'content': {'application/json': {'schema': {'$ref': '#/components/schemas/Error'}}}}
    from app.api_groups import groups_of
    return {'post': {
        'operationId': operation,
        'tags': groups_of(operation),
        'summary': summary,
        'requestBody': {'required': True, 'content': {'application/json': {'schema': body}}},
        'responses': {
            '200': {'description': 'Result', 'content': {'application/json': {'schema': OBJECT}}},
            **{code: {'description': text, **error} for code, text in ERRORS.items()},
        },
    }}


def document():
    from app.commands import Transaction
    from app.core import Circuit

    schemas = {'Error': {'type': 'object', 'properties': {'error': STRING}, 'required': ['error']}}
    for model in (Circuit, Transaction):
        schema = model.model_json_schema(ref_template='#/components/schemas/{model}')
        schemas.update(schema.pop('$defs', {}))
        schemas[model.__name__] = schema
    # Types the request models of the named operations refer to.
    for item in agent_operations().values():
        schema = item.model.model_json_schema(ref_template='#/components/schemas/{model}')
        for name, definition in schema.get('$defs', {}).items():
            schemas.setdefault(name, definition)
    return {
        'openapi': '3.1.0',
        'info': {
            'title': 'TAPE Circuit Lab local API', 'version': '1.1',
            'description': 'Loopback only. POST a JSON object. Each operation is also served at '
                           '/api/v1/{tag}/{operation}. The port and the credential are described '
                           'in docs/API.md and docs/MCP.md.',
        },
        'servers': [{'url': 'http://127.0.0.1:{port}', 'variables': {'port': {'default': '8765'}}}],
        'security': [{'bearer': []}],
        'paths': {f'/api/v1/{name}': path(name) for name in operations()},
        'components': {'securitySchemes': {'bearer': {'type': 'http', 'scheme': 'bearer'}},
                       'schemas': schemas},
    }


def rendered():
    return json.dumps(document(), indent=1, ensure_ascii=False) + '\n'


if __name__ == '__main__':
    if sys.argv[1:] == ['--check']:
        sys.exit(0 if TARGET.read_text(encoding='utf-8') == rendered() else 1)
    if sys.argv[1:]:
        sys.exit('Usage: python scripts/openapi.py [--check]')
    TARGET.write_text(rendered(), encoding='utf-8')
    print(f'{TARGET.relative_to(ROOT)}: {len(document()["paths"])} operations')
