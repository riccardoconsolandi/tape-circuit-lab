"""Transactional board operation adapter. Persistence belongs to the circuit store."""
from copy import deepcopy
from .boards import KINDS, blank, definition, check_board
from .connectivity import (Conductors, compare_electrical_and_physical_topology,
                           extract_physical_netlist, connected, contacts, intended)

READS = set('list_board_types get_board_definition get_board_connectivity get_occupied_board_area propose_board_cut extract_physical_netlist validate_physical_layout compare_physical_and_schematic'.split())
WRITES = set('create_physical_layout place_component move_component rotate_component remove_component_placement lock_component_position unlock_component_position connect_physical_pins add_jumper remove_jumper add_track_cut remove_track_cut add_solder remove_solder apply_board_cut optimize_board_layout highlight_physical_component highlight_board_holes highlight_copper_strip set_turret_clearance'.split()) | {'generate_'+k+'_layout' for k in KINDS}


def jumper_for_pins(layout, endpoints):
    terminals = contacts(layout)
    graph = Conductors(layout)
    groups = graph.groups()
    blocked = set(layout['unused'])
    breadboard = layout['kind'] == 'breadboard'
    if breadboard:
        blocked.update(terminals.values())
        blocked.update(hole for jumper in layout['jumpers'] for hole in jumper)

    pair, roots = [], []
    for endpoint in endpoints:
        hole = terminals.get(endpoint, endpoint)
        if hole not in layout['holes']:
            raise ValueError(f'Unknown board hole or placed terminal {endpoint}')
        root = graph.root(hole)
        # A terminal names its conductor. An explicit hole names a landing point.
        candidates = groups[root] if breadboard and endpoint in terminals else [hole]
        landing = next((candidate for candidate in candidates if candidate not in blocked), None)
        if landing is None:
            raise ValueError(f'No free jumper contact for {endpoint}')
        pair.append(landing)
        roots.append(root)
    if roots[0] == roots[1]:
        raise ValueError('The jumper endpoints are already connected')
    return pair


def extracted_circuit(circuit, layout):
    from .placement import geometry
    issues,_ = geometry(circuit,layout)
    nets = extract_physical_netlist(layout)
    labels = intended(circuit)
    if issues or set(labels)!={t for net in nets for t in net}:
        raise ValueError('Correct geometry and place all terminals before extraction. '+' '.join(issues))
    used = set()
    mapping = {}
    for i,net in enumerate(nets):
        names = {labels[t] for t in net}
        if '0' in names and '0' not in used:
            node='0'
        else:
            node=next(iter(sorted(names-used)),f'physical_{i}')
        while node in used:
            node='p'+node
        used.add(node)
        mapping.update(dict.fromkeys(net,node))
    new=circuit.model_copy(deep=True)
    for p in new.parts:
        for k,_ in p.terminal_items():
            setattr(p,k,mapping[p.id+'.'+k])
    new.validate_network()
    return new


def next_orientation(part, board, args, current):
    """The next quarter turn that fits the board; the first refusal if none does."""
    from .placement import placement
    refusal = None
    for step in (90, 180, 270):
        try:
            return placement(part, board, {**args, 'rotation': (current+step) % 360})
        except ValueError as exc:
            refusal = refusal or exc
    raise refusal


def on_turrets(circuit, board, part, old, args, data):
    """Place or move on a turret board; `terminal` moves one chassis wire alone."""
    from .packages import package_for
    from .placement import placement
    from .turret_locate import seat
    from .turrets import Claims, land
    pkg = package_for(part, args.get('package'))
    if not pkg['external']:
        if 'rotation' in data:
            return placement(part, board, args)
        return seat(part, board, args)
    if data.get('terminal') is not None:
        if data['terminal'] not in old.get('pins', {}) or data.get('hole') not in board['holes']:
            raise ValueError('Unknown placement hole')
        args['pins'] = {**old['pins'], data['terminal']: data['hole']}
    elif 'pins' not in data and not (old.get('external') and data.get('hole') == old['hole']):
        if data.get('hole') not in board['holes']:
            raise ValueError('Unknown placement hole')
        rest = dict(board, placements={k: v for k, v in board['placements'].items() if k != part.id})
        args['pins'] = land(part, Claims(circuit, rest), data['hole'], pkg['package_type'])
    return placement(part, board, args)


def execute(circuit,layout,op,data):
    if op=='list_board_types':
        return dict(types=list(KINDS),sizes=[170,400,830])
    if op=='get_board_definition':
        return definition({**(layout or {}),**data})
    from .placement import placement, validate
    if op not in READS | WRITES:
        raise ValueError('Unknown board operation')
    if op=='create_physical_layout':
        b=blank(data)
        b['mains']=bool(data.get('mains',False))
    elif op.startswith('generate_') or op=='optimize_board_layout':
        from .routing import generate
        kind = op.split('_')[1] if op.startswith('generate_') else data['kind']
        try:
            b=generate(circuit,layout,dict(data,kind=kind,mains=bool(data.get('mains') or (layout or {}).get('mains'))))
        except TimeoutError as exc:
            raise ValueError(str(exc)) from exc
    else:
        if not layout:
            raise ValueError('Create a board first')
        b=deepcopy(layout)
        check_board(b)
        if op=='get_board_connectivity':
            return connected(circuit,b,data['hole'])
        if op=='get_occupied_board_area':
            from .occupied_area import occupied_area
            return occupied_area(b)
        if op=='propose_board_cut':
            from .board_cut import propose
            # A stored validation may predate a schematic edit.
            b['validation']=validate(circuit,b)
            return propose(b,data)
        if op in READS:
            return validate(circuit,b)
        b.pop('cost',None)
        i=data.get('id')
        places=b['placements']
        if op=='apply_board_cut':
            from .board_cut import apply
            b=apply(b,data)
        elif op=='set_turret_clearance':
            if b['kind']!='turretboard':
                raise ValueError('Choose a turret board first')
            b['clearance_mm']=data.get('clearance_mm')
            b['clearance_mm']=definition(b)['clearance_mm']
        elif op.startswith('highlight_'):
            if op=='highlight_physical_component':
                holes=list(places[i]['pins'].values())
            elif op=='highlight_copper_strip':
                holes=connected(circuit,b,data['hole'])['holes']
            else:
                holes=data.get('holes',[data.get('hole')])
            if not isinstance(holes,list) or not set(holes)<=b['holes'].keys():
                raise ValueError('Invalid highlighted holes')
            b['highlight']=dict(id=i,holes=holes)
        elif op.endswith('_position'):
            places[i]['locked']=op=='lock_component_position'
        elif op in ('place_component','move_component','rotate_component','remove_component_placement'):
            old=places.get(i,{})
            if old.get('locked'):
                raise ValueError('Position is locked')
            if op=='remove_component_placement':
                del places[i]
            else:
                p={p.id:p for p in circuit.parts}[i]
                args={**old,**data}
                if op=='place_component' and not args.get('package'):
                    from .selection import recommend
                    args['package']=recommend(circuit).get(i)
                if 'package' in data and 'span' not in data:
                    args.pop('span',None)
                if op=='rotate_component' and 'rotation' not in data:
                    if b['kind']=='turretboard':
                        if old['external']:
                            raise ValueError('Chassis wires do not rotate. Drag a wire end to another turret')
                        args.pop('span',None)
                    places[i]=next_orientation(p,b,args,old['rotation'])
                elif b['kind']=='turretboard':
                    places[i]=on_turrets(circuit,b,p,old,args,data)
                else:
                    places[i]=placement(p,b,args)
        elif op == 'connect_physical_pins':
            pair = jumper_for_pins(b, [data['from'], data['to']])
            if b['kind'] == 'turretboard':
                from .turrets import problems
                before = set(problems(b))
            b['jumpers'].append(pair)
            if b['kind'] == 'turretboard':
                new_problems = [problem for problem in problems(b) if problem not in before]
                if new_problems:
                    raise ValueError(new_problems[0])
        else:
            key='cuts' if op.endswith('track_cut') else 'solders' if op.endswith('solder') else 'jumpers'
            pair=[data['from'],data['to']]
            if op.startswith('remove_'):
                if pair not in b[key] and pair[::-1] not in b[key]:
                    noun = dict(jumpers='jumper', solders='solder joint', cuts='track cut')[key]
                    raise ValueError(f'There is no {noun} between {pair[0]} and {pair[1]}. '
                                     'Choose its two ends')
                b[key].remove(pair if pair in b[key] else pair[::-1])
            else:
                b[key].append(pair)
    b['validation']=validate(circuit,b)
    b['layout_revision']=(layout or {}).get('layout_revision',0)+1
    return b
