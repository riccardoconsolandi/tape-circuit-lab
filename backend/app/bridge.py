"""Thin stdio MCP adapter. All mutations are validated by the HTTP service."""
import os
from typing import Literal

import httpx
from mcp.server.fastmcp import FastMCP

from .access import read_credentials

server = FastMCP('TAPE Circuit Lab', instructions=(
    'The user watches the editor while you work and may edit the same draft. Before your first '
    'operation on a task call circuit set_agent_activity with {"working": true}, and with '
    '{"working": false} when you have finished or need the user. The editor shows a spinner '
    'in between.'))
transport = None
Operation = Literal[
    'state', 'replace', 'create', 'value', 'simulate', 'save', 'open', 'list',
    'example', 'transaction', 'schema', 'validate', 'check', 'netlist', 'start', 'job',
    'cancel', 'history', 'compare_revisions', 'read_models', 'undo', 'redo', 'recover', 'export', 'import', 'health', 'library',
    'attach_audio', 'get_audio', 'clear_audio', 'import_netlist', 'auto_layout', 'apply_layout', 'highlight_component', 'highlight_net',
    'highlight_signal_path', 'show_equations', 'show_plot', 'show_operating_point',
    'set_presentation_mode', 'get_presentation', 'set_agent_activity',
    'list_areas', 'set_area', 'remove_area',
    # The names of specification §13.2 (agent_api.py).
    'create_project', 'open_project', 'save_project', 'get_project', 'list_projects', 'get_circuit',
    'get_circuit_revision', 'list_revisions', 'duplicate_circuit', 'add_component',
    'remove_component', 'replace_component', 'set_component_value', 'set_component_parameter',
    'connect_terminals', 'disconnect_terminals', 'create_net', 'rename_net', 'add_ground',
    'add_source', 'add_probe', 'set_component_position', 'set_component_rotation',
    'validate_circuit', 'search_components', 'list_components', 'get_component_definition',
    'get_component_model', 'import_spice_model', 'validate_spice_model', 'get_model_provenance',
    'generate_netlist', 'run_dc_operating_point', 'run_dc_sweep', 'run_ac_analysis',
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


@server.tool()
async def circuit(operation: Operation, payload: dict) -> dict:
    """Read state, library, health, schema, list or history with {}. Otherwise include revision
    from state, except for job/cancel which take job ID only. create clears the draft,
    replace takes circuit, value takes id and value (SI), transaction takes edits
    matching schema. save/open/example take name; save refuses a name already used unless
    overwrite is true. recover takes target revision. compare_revisions takes a and optionally b
    (default: the current one) and lists parts added, removed, changed (before, after) and moved.
    read_models takes text and name of a model file and lists its .model and .subckt entries: put
    model and provenance of a usable one on a part with a transaction.
    export/import use archive (base64 ZIP). import_netlist takes text: a SPICE netlist
    (title line, R C L V I D Q J M E, .model) that replaces the draft; the report
    lists renamed parts and what was left out. auto_layout tidies schematic positions
    (no net or value changes). highlight_component takes id, highlight_net net,
    highlight_signal_path probe (and source), set_presentation_mode active;
    show_equations, show_plot and show_operating_point take nothing. They change
    what the editor shows, never the project; get_presentation reads it. validate checks topology; check lists
    every electrical finding with severity. netlist and
    simulate/start take mode, probe node. Simulation options go under options.
    attach_audio takes wav (base64 WAV) and options (amplitude, offset, channel,
    start_frame, frames, remove_dc, source, oversampling 2|4|8, output_rate, source_ohms). get_audio returns WAV and settings;
    clear_audio removes the current attachment. Audio simulations can reuse
    the attached WAV by omitting options.wav. These operations require revision.
    Modes: op/ac/tran/dc/noise/parameter/temperature/monte/current/impedance/audio/
    fft/imd/symbolic/group_delay/sensitivity/zout/power/energy/headroom/ac_transfer
    (options.input_node)/spectrum (signal, harmonics and device noise on one
    axis; options amplitude (peak), frequency, and hum with the options of hum to add the mains lines; ac and
    noise take the same hum option; figures in noise_report)/scope (one settled period of input
    and output; options wave sine|square|triangle|note|two_tones, amplitude, frequency, frequency2)/scope_floor
    (noise record and hum below it)/family (options part, values, analysis)/curves (options part)/hum
    (options: ground wiring, chassis, cables, mains; docs/API.md). For a circuit fed from the house add
    grid {region europe|usa, quality ideal|typical|poor}, transformers and pickups for stray fields, and
    without [effects] to leave some out)/hum_advice (same options as hum: tries each possible correction
    and the best ones together; together.options repeats them with hum)/real (same options plus trace: the output in time, ideal and real)/hum_board (hum caused by part
    positions; options kind, mains {source: {rms, phase}}, grid, transformers, search true to look for quieter
    positions, seconds, grow true lets a turret board get wider). To place parts with little hum:
    start hum_board with search, poll job, compare now and best (hum_V, worst_V, pairs, moved),
    then apply_layout with that job ID while the revision is unchanged; undo reverts it.
    Lock a part first to keep its place.

    The named operations of the specification (add_component, connect_terminals, run_ac_analysis,
    calculate_thd, get_node_voltage, load_audio, compare_audio and the rest) take one object each:
    read its fields with operation schema, under operations. Poll job after start or run_*. Returns HTTP status and data. Refresh state
    on 409 before considering another edit. Never silently overwrite changes.

    Areas group the drawing into named blocks (power supply, input stage, ...). set_area takes
    revision, name, parts (list of ids) or x, y, width, height; color blue|green|violet|pink|amber|
    red|grey and border thin|thick|dashed are optional, rename_to renames. list_areas takes {} and
    tells which parts and nets are in each; remove_area takes revision and name. auto_layout keeps
    the parts of an area together.

    set_agent_activity takes working (true or false) and no revision. Send true when you start a
    task and false when you finish: the editor shows the user that you are still at work.
    """
    try:
        port, token = credentials()
    except PermissionError as exc:
        return {'status': 401, 'data': {'error': str(exc)}}
    url = f'http://127.0.0.1:{port}/api/v1/{operation}'
    async with httpx.AsyncClient(transport=transport, trust_env=False, timeout=120) as client:
        try:
            response = await client.post(url, json=payload, headers={
                'Authorization': 'Bearer ' + token})
        except httpx.ConnectError:
            return {'status': 503, 'data': {'error': 'TAPE Circuit Lab is not running'}}
        return {'status': response.status_code, 'data': response.json()}


from .tool_fields import describe
from .workbench import TOOLS


def register_tool(name):
    async def invoke(payload: dict) -> dict:
        return await circuit(name, payload)
    server.tool(name=name, description=describe(name))(invoke)


for tool_name in sorted(TOOLS):
    register_tool(tool_name)


if __name__ == '__main__':
    server.run()
