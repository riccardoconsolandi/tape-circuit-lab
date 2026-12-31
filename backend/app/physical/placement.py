"""Coordinates are pitch units. Pin mapping belongs to the selected package."""
import math
from .packages import CATALOG, package_for
from .connectivity import Conductors, compare_electrical_and_physical_topology
from ..tubes import family as tube_family


BOARD_HAZARD = ('Hazard: solder only, on a board rated for these voltages and currents. Common perfboard '
                'and stripboard are not rated: the layout shown is for study')
NO_BREADBOARD = ('Breadboard excluded for dangerous voltages. Solder on a board rated for the voltage '
                 'and current of the circuit')


def board_hazard(layout):
    from .turrets import HAZARD, KIND
    return HAZARD if layout.get('kind') == KIND else BOARD_HAZARD


def exclusions(circuit, layout):
    """Reasons that make a layout impossible. Dangerous circuits are soldered, never breadboarded."""
    if not circuit.parts:
        return ['Empty schematic']
    return [NO_BREADBOARD] if layout.get('kind') == 'breadboard' and hazards(circuit, layout) else []


def hazards(circuit, layout):
    """Warnings for circuits that can injure or kill. They stay with the layout and its exports."""
    found = []
    if any(p.id[0] in 'TH' or tube_family(p.model) == 'tubediode' for p in circuit.parts):
        found.append('Hazard: tube circuit. Anode supplies are usually high enough to kill')
    if getattr(circuit,'mains',False) or layout.get('mains'):
        found.append('Hazard: mains-powered circuit. Use a certified isolated supply, a fuse and protective earth')
    nominal=sum(abs(p.value) for p in circuit.parts if p.id.startswith('V'))
    if nominal > 24:
        found.append(f'Hazard: the source magnitudes add up to {nominal:.6g} V, above 24 V')
    for p in circuit.parts:
        if p.id.startswith('F') and nominal*max(p.turns_ratio,1/p.turns_ratio)>24:
            found.append(f'Hazard: {p.id} winding-ratio voltage estimate exceeds 24 V')
    if found:
        found.append(board_hazard(layout))
    return found


def usable(pkg, kind):
    # An off-board tube has no board footprint: its holes are only where the wires land.
    verified = pkg['verification_status']!='unverified' or pkg['package_type']=='tube'
    return kind in pkg['compatible'] and verified


def refusal(p, pkg, kind):
    """Why this package cannot be mounted, and which verified ones fit the part."""
    if kind == 'turretboard' and pkg['compatible'] and kind not in pkg['compatible']:
        return f'{p.id}: more than three leads do not fit between turrets. Mount this part on a perfboard'
    if p.id[0] == 'U':
        return (f"{p.id}: unavailable or incompatible package {pkg['package_id']}. "
                'No verified physical package exists for this ideal op amp without supply pins, '
                'so it can only be simulated. To build a board, use the dual op amp A with model tl072.')
    choices = []
    for key in CATALOG:
        try:
            if usable(package_for(p, key), kind):
                choices.append(key)
        except ValueError:
            continue
    if len(choices) > 8:
        choices = choices[:8]+[f'and {len(choices)-8} more']
    advice = ('Choose a package for this part: '+', '.join(choices) if choices else
              'No verified physical package exists for this part, so it can only be simulated')
    return f"{p.id}: unavailable or incompatible package {pkg['package_id']}. {advice}."


def placement(p,layout,data,index=None):
    pkg = package_for(p, data.get('package'))
    if not usable(pkg, layout['kind']):
        raise ValueError(refusal(p, pkg, layout['kind']))
    order = pkg['pin_order']
    if sorted(order)!=sorted(p.pin_keys()):
        raise ValueError(p.id+': invalid package terminal map')
    if layout['kind']=='turretboard':
        from .turrets import place
        if index is None:
            index = {tuple(v):h for h,v in layout['holes'].items()}
        return dict(place(p,layout,data,pkg,index),package=pkg['package_id'],
                    locked=bool(data.get('locked',False)),external=pkg['external'],pin_order=order)
    rot = data.get('rotation',0)
    if type(rot) is not int or rot not in (0,90,180,270):
        raise ValueError('Rotation must be 0, 90, 180 or 270 degrees')
    pitch = layout['pitch_mm']
    hole = data['hole']
    if hole not in layout['holes']:
        raise ValueError('Unknown placement hole')
    x,y = layout['holes'][hole]
    if index is None:
        index = {tuple(v):h for h,v in layout['holes'].items()}
    pins = {}
    span = data.get('span')
    for terminal in order:
        dx,dy = pkg['offsets'][terminal]
        if span is not None and terminal==order[-1]:
            if type(span) is not int or len(order)!=2 or not (pkg.get('min_span') or dx)<=span<=(pkg.get('max_span') or dx):
                raise ValueError(p.id+': lead span out of bounds')
            dx = span
        if not pkg['external']:
            dx,dy = dx*2.54/pitch,dy*2.54/pitch
            if abs(dx-round(dx))+abs(dy-round(dy))>1e-6:
                raise ValueError(p.id+': pitch mismatch')
        for _ in range(rot//90):
            dx,dy = -dy,dx
        target = index.get((x+round(dx),y+round(dy)))
        if not target or target in layout['unused'] or target.split('/')[:-1]!=hole.split('/')[:-1]:
            raise ValueError(p.id+': terminal outside usable area')
        pins[terminal] = target
    if pkg['package_type']=='DIP' and len(order)==8 and layout['kind']=='breadboard':
        # A through-hole DIP straddles the central groove, with one row in
        # each bank. Rail contacts are not package sockets.
        def bank(h):
            local = h.split('/')[-1]
            return -1 if local.startswith(('L+','L-','R+','R-')) else (ord(local[0])-65)//(layout['cols']//2)
        left = {bank(pins[k]) for k in order[:4]}
        right = {bank(pins[k]) for k in order[4:]}
        if {frozenset(left), frozenset(right)} != {frozenset({0}), frozenset({1})}:
            raise ValueError(p.id+': DIP must straddle the central breadboard groove')
    return dict(pins=pins,package=pkg['package_id'],rotation=rot,locked=bool(data.get('locked',False)),
                external=pkg['external'],pin_order=order,span=span,hole=hole)


def box(layout,pl,size=None):
    """Rectangle a part takes, leads included. `size` replaces the body of its package."""
    from .packages import CATALOG
    if layout['kind']=='turretboard':
        from .turrets import body
        return body(layout,pl)
    coords = [layout['holes'][h] for h in pl['pins'].values()]
    xs,ys = zip(*coords)
    w,h = max(xs)-min(xs)+.5,max(ys)-min(ys)+.5
    body = size or CATALOG[pl['package']]['body_mm']
    if body and not pl['external']:
        length,width = body[0]/layout['pitch_mm'], body[1]/layout['pitch_mm']
        if pl['rotation']%180:
            length,width = width,length
        w,h = max(w,length),max(h,width)
    x,y = (min(xs)+max(xs))/2, (min(ys)+max(ys))/2
    return (x-w/2,y-h/2,x+w/2,y+h/2)


def overlap(a,b):
    return a[0]<b[2] and b[0]<a[2] and a[1]<b[3] and b[1]<a[3]


def geometry(circuit,layout):
    graph = Conductors(layout)
    blocked = set(layout['unused'])
    occupied = {}
    problems = []
    warnings = list(graph.redundant)
    parts = {p.id:p for p in circuit.parts}
    boxes = {}
    index = {tuple(v):h for h,v in layout['holes'].items()}
    turrets = layout['kind']=='turretboard'
    for i,pl in layout['placements'].items():
        if i not in parts:
            problems.append(i+': no corresponding schematic part')
            continue
        try:
            actual = placement(parts[i],layout,pl,index)
            if actual != pl:
                problems.append(i+': pinout, polarity or orientation inconsistent')
            pkg = package_for(parts[i],pl['package'])
            if parts[i].id.startswith('F'):
                warnings.append(i+': verify both winding AC and transient voltages, insulation and real isolation independently')
            if pkg['verification_status']=='unverified':
                warnings.append(i+': socket pinout and dimensions unverified, check the datasheet')
            if pkg['verification_status']=='template':
                warnings.append(i+': template dimensions and polarity require bench verification')
            # On a turret board, chassis parts have only wire ends here.
            if not (turrets and actual['external']):
                area = box(layout,actual)
                for other,other_area in boxes.items():
                    if overlap(area,other_area):
                        problems.append(i+' overlaps '+other)
                boxes[i] = area
        except ValueError as exc:
            problems.append(str(exc))
        for h in pl['pins'].values():
            if (h in occupied and not turrets) or h in blocked:
                problems.append('Occupied or excluded hole '+h)
            occupied[h]=i
    for edge in layout['jumpers']+layout['solders']:
        for h in edge:
            if h in blocked or (layout['kind']=='breadboard' and h in occupied):
                problems.append('Occupied or excluded hole '+h)
            occupied[h]='wire'
    if turrets:
        from .turrets import NO_CLEARANCE, CLEARANCE_SCOPE, problems as turret_problems
        problems.extend(turret_problems(layout))
        warnings.append(NO_CLEARANCE if layout['clearance_mm'] is None else CLEARANCE_SCOPE)
    return problems,warnings


def validate(circuit,layout):
    problems,warnings = geometry(circuit,layout)
    report = compare_electrical_and_physical_topology(circuit,layout)
    problems.extend(exclusions(circuit,layout))
    try:
        circuit.validate_network()
    except ValueError as exc:
        problems.append(str(exc))
    report['errors'] = problems + report['errors']
    # Verify ratings only once connectivity and package geometry are coherent.
    # Template footprints never imply a verified physical specimen.
    report['connectivity_valid'] = not report['errors']
    report['assembly_verified'] = False
    report['rating_screen'] = dict(status='not-run', components={})
    if report['connectivity_valid']:
        from .ratings import screen
        screen_result, rating_errors, rating_warnings = screen(circuit,layout)
        report['rating_screen'] = screen_result
        report['errors'].extend(rating_errors)
        warnings.extend(rating_warnings)
        from .selection import needs, underrated, unmeasured, unrated
        if not needs(circuit):
            warnings.append('Part ratings could not be matched to this circuit: its simulation did not finish. '
                            'Choose documented parts by hand')
        warnings.extend(i+': no datasheet rating for these voltages or this power. Choose a documented part'
                        for i in unrated(circuit,layout))
        warnings.extend(f'{i}: rated {rated:g} V, this circuit calls for {wanted:.0f} V. Choose a documented part'
                        for i, rated, wanted in underrated(circuit,layout))
        warnings.extend(i+': no datasheet body for this value, its size is an estimate. Measure the part'
                        for i in unmeasured(circuit,layout))
        warnings.append('Verify the actual specimen, transient stress, insulation and thermal derating before assembly')
    if layout['kind']=='stripboard' and any(e.startswith('Short') for e in report['errors']):
        report['errors'].append('Check for missing track cuts or incorrect links')
    danger = hazards(circuit,layout)
    measured = [w for w in warnings if w.startswith('Hazard:') and w not in danger]
    if measured:
        danger = [w for w in danger if w != board_hazard(layout)] + measured + [board_hazard(layout)]
        if layout['kind'] == 'breadboard' and NO_BREADBOARD not in report['errors']:
            report['errors'].append(NO_BREADBOARD)
    warnings = danger + [w for w in warnings if w not in danger]
    return dict(**report,valid=not report['errors'],warnings=warnings,hazards=danger)
