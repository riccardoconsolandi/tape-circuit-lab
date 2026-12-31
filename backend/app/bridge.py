"""Thin stdio MCP adapter. All mutations are validated by the HTTP service."""
import os
from typing import Literal

import httpx
from mcp.server.fastmcp import FastMCP
from mcp.types import ToolAnnotations

from . import guidance
from .access import READ_TOOLS, read_credentials
from .compact import brief, one_schema, PAGED

server = FastMCP('TAPE Circuit Lab', instructions=guidance.INSTRUCTIONS)
transport = None
Operation = Literal[
    'state', 'replace', 'create', 'value', 'simulate', 'save', 'open', 'list',
    'example', 'transaction', 'schema', 'validate', 'check', 'netlist', 'start', 'job',
    'cancel', 'history', 'compare_revisions', 'read_models', 'undo', 'redo', 'recover', 'export', 'import', 'analyses', 'health', 'library',
    'attach_audio', 'get_audio', 'clear_audio', 'import_netlist', 'auto_layout', 'apply_layout', 'highlight_component', 'highlight_net',
    'highlight_signal_path', 'show_equations', 'show_plot', 'show_operating_point', 'open_view',
    'set_presentation_mode', 'get_presentation', 'set_agent_activity',
    'list_areas', 'set_area', 'remove_area',
    # The names of specification §13.2 (agent_api.py).
    'create_project', 'open_project', 'save_project', 'get_project', 'list_projects', 'get_circuit',
    'get_circuit_revision', 'list_revisions', 'duplicate_circuit', 'add_component',
    'remove_component', 'replace_component', 'set_component_value', 'set_component_parameter',
    'connect_terminals', 'disconnect_terminals', 'create_net', 'rename_net', 'add_ground',
    'add_source', 'add_probe', 'set_component_position', 'set_component_rotation',
    'validate_circuit', 'search_components', 'list_components', 'get_component_definition',
    'search_library', 'get_library_component', 'use_library_component', 'save_library_component',
    'remove_library_component', 'get_component_model', 'import_spice_model', 'validate_spice_model', 'get_model_provenance',
    'run_dynamic_transfer', 'generate_netlist', 'run_dc_operating_point', 'run_dc_sweep', 'run_ac_analysis',
    'run_transient_analysis', 'run_noise_analysis', 'run_parameter_sweep', 'run_temperature_sweep',
    'run_monte_carlo', 'get_simulation_status', 'cancel_simulation', 'get_simulation_results',
    'calculate_fft', 'calculate_thd', 'calculate_impedance', 'calculate_transfer_function',
    'calculate_cutoff_frequency', 'calculate_gain', 'compare_simulations', 'get_node_voltage',
    'get_component_current', 'get_component_power', 'load_audio', 'simulate_audio', 'export_audio',
    'compare_audio',
]


def credentials():
    """An owned test session passes TAPE_TOKEN. Everyone else uses the switch in the app."""
    if os.environ.get('TAPE_TOKEN'):
        return int(os.environ.get('TAPE_PORT', '8765')), os.environ['TAPE_TOKEN']
    return read_credentials(os.environ['TAPE_EXTERNAL_FILE'])


# A client may drop the instructions of the server: the first answer of a session repeats them.
introduced = False


async def ask(operation, payload, detail='brief'):
    global introduced
    try:
        port, token = credentials()
    except PermissionError as exc:
        return {'status': 401, 'data': {'error': str(exc)}}
    url = f'http://127.0.0.1:{port}/api/v1/{operation}'
    first = 1
    if operation in PAGED and 'first_part' in payload:
        # Paging belongs to the brief answer: the app always returns the whole circuit.
        payload = dict(payload)
        first = payload.pop('first_part')
        if type(first) is not int or first < 1:
            return {'status': 422, 'data': {'error': 'first_part is a whole number from 1'}}
    async with httpx.AsyncClient(transport=transport, trust_env=False, timeout=120) as client:
        try:
            response = await client.post(url, json=payload, headers={
                'Authorization': 'Bearer ' + token})
        except httpx.ConnectError:
            return {'status': 503, 'data': {'error': 'TAPE Circuit Lab is not running'}}
        except httpx.TimeoutException:
            return {'status': 504, 'data': {'error': 'No answer in 120 s. Use start and poll job'}}
    data = response.json()
    if response.status_code == 200:
        if operation == 'schema' and payload.get('name'):
            try:
                data = one_schema(data, payload['name'])
            except ValueError as exc:
                return {'status': 422, 'data': {'error': str(exc)}}
        elif detail == 'brief':
            data = brief(operation, data, first)
    answer = {'status': response.status_code, 'data': data}
    if not introduced and response.status_code == 200:
        introduced = True
        answer['instructions'] = guidance.INSTRUCTIONS
    return answer


@server.tool(description=guidance.CIRCUIT_TOOL)
async def circuit(operation: Operation, payload: dict, detail: Literal['brief', 'full'] = 'brief') -> dict:
    return await ask(operation, payload, detail)


@server.tool(description=guidance.GUIDE_TOOL, annotations=ToolAnnotations(readOnlyHint=True))
async def guide(topic: Literal[guidance.TOPICS] = 'start') -> str:
    global introduced
    if introduced:
        return guidance.guide(topic)
    introduced = True
    return guidance.INSTRUCTIONS + '\n' + guidance.guide(topic)


@server.resource('tape://guide/{topic}', mime_type='text/markdown')
def guide_resource(topic: str) -> str:
    return guidance.guide(topic)


@server.prompt(name='design_circuit', description='Design, build and test a circuit from a request in plain words')
def design_circuit(request: str) -> str:
    return guidance.DESIGN_PROMPT.format(request=request)


from .tool_fields import describe
from .workbench import TOOLS


def register_tool(name):
    async def invoke(payload: dict, detail: Literal['brief', 'full'] = 'brief') -> dict:
        return await ask(name, payload, detail)
    server.tool(name=name, description=describe(name),
                annotations=ToolAnnotations(readOnlyHint=name in READ_TOOLS))(invoke)


for tool_name in sorted(TOOLS):
    register_tool(tool_name)


if __name__ == '__main__':
    server.run()
