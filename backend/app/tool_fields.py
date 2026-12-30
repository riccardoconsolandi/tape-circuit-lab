"""What each board tool of the MCP adapter accepts, in words a client can use."""
BOARD = 'kind (breadboard, perfboard, stripboard or turretboard)'
SHAPE = ('optional size (breadboard: 170, 400 or 830), rows, cols, copies, pitch_mm, gap, rails, '
         'segmented, direction (horizontal or vertical), unused (hole names), mains')
ROUTE = SHAPE + ', packages {part: package}, timeout (seconds)'
CUT = 'optional margin_mm and tolerance_mm'
ENDS = BOARD + ', from and to (hole names such as A1)'
PART = BOARD + ', id (part)'
PLACE = (PART + ', hole (hole of the first terminal), optional rotation (0, 90, 180, 270), '
         'package (from list_physical_packages), span (holes between the leads of a two-terminal part), '
         'pins {terminal: hole}; on a turret board optional terminal moves one chassis wire')
FIELDS = {
    'list_board_types': 'none',
    'get_board_definition': BOARD + ', ' + SHAPE,
    'create_physical_layout': BOARD + ', ' + SHAPE + '. Replaces the board of that kind with an empty one',
    'generate_breadboard_layout': ROUTE + '. Places and wires every part',
    'generate_perfboard_layout': ROUTE + '. Places and wires every part',
    'generate_stripboard_layout': ROUTE + '. Places and wires every part',
    'generate_turretboard_layout': ROUTE + '. Places and wires every part',
    'optimize_board_layout': BOARD + ', ' + ROUTE,
    'cancel_layout': 'none. Stops the routing of this revision',
    'place_component': PLACE,
    'move_component': PLACE,
    'rotate_component': PART + ', optional rotation; without it the next quarter turn that fits',
    'remove_component_placement': PART,
    'lock_component_position': PART,
    'unlock_component_position': PART,
    'connect_physical_pins': BOARD + ', from and to (hole names or part.terminal such as R1.a)',
    'add_jumper': ENDS, 'remove_jumper': ENDS,
    'add_solder': ENDS, 'remove_solder': ENDS,
    'add_track_cut': ENDS + ', adjacent on one strip', 'remove_track_cut': ENDS,
    'highlight_physical_component': PART,
    'highlight_board_holes': BOARD + ', holes (list) or hole',
    'highlight_copper_strip': BOARD + ', hole',
    'set_turret_clearance': 'kind turretboard, clearance_mm',
    'get_board_connectivity': BOARD + ', hole',
    'get_occupied_board_area': 'kind perfboard or stripboard',
    'propose_board_cut': BOARD + ', ' + CUT,
    'apply_board_cut': BOARD + ', keep (from propose_board_cut), confirm true, the same ' + CUT,
    'extract_physical_netlist': BOARD,
    'validate_physical_layout': BOARD,
    'compare_physical_and_schematic': BOARD,
    'apply_topology': BOARD + ', confirm true. Rewrites the schematic nets from the board',
    'generate_bill_of_materials': BOARD,
    'generate_assembly_instructions': BOARD,
    'mark_step': BOARD + ', index (assembly step), done (true or false)',
    'export_physical_layout': (
        BOARD + ', layer and format. layer components (default), copper, solder, cuts or jumpers: svg, png, pdf '
        '(cuts, solder and jumpers also csv and json); wiring: csv, json; netlist: json; bom: csv, json, md, pdf; '
        'assembly: json, md, pdf; project: pdf; cut: svg, png, pdf, csv, json. A turret board has drill '
        '(svg, png, pdf, csv, json) instead of copper, cuts and solder. ' + CUT + ' apply to layer cut'),
    'list_physical_packages': 'none',
    'get_component_footprint': 'id (part), optional package and kind',
    'get_component_pinout': 'id (part), optional package and kind',
    'set_potentiometer_position': 'id (potentiometer), position (0 to 1), optional law',
    'enable_live_simulation': 'modes (list of analyses), optional debounce (milliseconds)',
    'get_power_consumption': 'optional probe (net) and options',
    'get_component_dissipation': 'optional probe (net) and options',
    'simulate_physical': BOARD + ', mode (op, ac, tran and the others of simulate), probe (net), options',
}


def describe(name):
    fields = FIELDS[name]
    return (f'{name}. payload: revision (from circuit state) and {fields}.' if fields != 'none' else
            f'{name}. payload: revision (from circuit state). No other fields.')
