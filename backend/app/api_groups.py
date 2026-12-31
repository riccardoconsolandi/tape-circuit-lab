"""The endpoint groups of specification §15.

`/api/v1/{group}/{operation}` is the same request as `/api/v1/{operation}`: one
handler, one permission check, one revision check. The group only says where an
operation belongs, and an operation asked under the wrong group is not found.
"""
from .agent_api import OPERATIONS
from .workbench import TOOLS

_NAMED = {
    'health': 'health',
    'system': 'health schema external_access',
    'projects': ('create_project open_project save_project duplicate_circuit get_project '
                 'list_projects list open save create example import'),
    'circuits': ('get_circuit state replace import_netlist auto_layout set_component_position '
                 'set_component_rotation list_areas set_area remove_area'),
    'components': ('add_component remove_component replace_component set_component_value '
                   'set_component_parameter add_source add_probe value library list_components '
                   'search_components get_component_definition list_physical_packages '
                   'get_component_footprint get_component_pinout search_library get_library_component '
                   'use_library_component save_library_component remove_library_component'),
    'models': ('get_component_model get_model_provenance import_spice_model validate_spice_model '
               'read_models'),
    'nets': ('connect_terminals disconnect_terminals create_net rename_net add_ground '
             'highlight_net'),
    'commands': ('transaction undo redo apply_layout highlight_component highlight_signal_path '
                 'show_equations show_plot show_operating_point open_view set_presentation_mode '
                 'get_presentation set_agent_activity'),
    'revisions': 'history list_revisions get_circuit_revision recover compare_revisions undo redo',
    'validation': ('validate validate_circuit check validate_physical_layout '
                   'compare_physical_and_schematic'),
    'netlists': 'netlist generate_netlist extract_physical_netlist',
    'simulations': ('simulate start job cancel run_dc_operating_point run_dc_sweep run_ac_analysis '
                    'run_dynamic_transfer run_transient_analysis run_noise_analysis run_parameter_sweep '
                    'run_temperature_sweep run_monte_carlo get_simulation_status '
                    'get_simulation_results cancel_simulation simulate_physical'),
    'analysis': ('calculate_fft calculate_thd calculate_impedance calculate_transfer_function '
                 'calculate_cutoff_frequency calculate_gain compare_simulations get_node_voltage '
                 'get_component_current get_component_power get_power_consumption '
                 'get_component_dissipation'),
    'audio': 'attach_audio get_audio clear_audio load_audio simulate_audio export_audio compare_audio',
    'exports': ('analyses export save_file export_physical_layout generate_bill_of_materials '
                'generate_assembly_instructions'),
    'settings': 'external_access probe_layout save_probe_layout',
}

GROUPS = {name: frozenset(ops.split()) for name, ops in _NAMED.items()}
# Board commands that are no listing, check or export change the project: commands.
_placed = frozenset().union(*GROUPS.values())
GROUPS['commands'] |= frozenset(TOOLS) - _placed
UNGROUPED = frozenset(OPERATIONS) - _placed


def groups_of(operation):
    return [name for name, ops in GROUPS.items() if operation in ops]
