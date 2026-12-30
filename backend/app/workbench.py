"""One set of commands for the Flutter editor and named MCP tools."""
from .physical import READS, WRITES, execute, extracted_circuit
from .physical.boards import check_board
from .commands import Transaction
from .core import Circuit

REPORTS={'generate_bill_of_materials','generate_assembly_instructions','export_physical_layout'}
PACKAGES={'list_physical_packages','get_component_footprint','get_component_pinout'}
EXTRA={'apply_topology','mark_step','set_potentiometer_position','enable_live_simulation'}
TOOLS=READS|WRITES|REPORTS|PACKAGES|EXTRA|{'get_power_consumption','get_component_dissipation','simulate_physical','cancel_layout'}


def validate_layouts(c, previous):
    from .physical.placement import validate
    # Schematic positioning does not alter an assembled board. The nominal
    # rating screen itself caches the electrical part fields and package IDs.
    excluded = {'x', 'y', 'vertical', 'reversed', 'probes'}
    changed = (c.mains != previous.mains or
               [p.model_dump(exclude=excluded) for p in c.parts] !=
               [p.model_dump(exclude=excluded) for p in previous.parts])
    for kind,b in c.layouts.items():
        check_board(b)
        if b['kind']!=kind:
            raise ValueError('Mismatched board type')
        valid=validate(c,b)
        b['validation']=valid
        old=previous.layouts.get(kind,{})
        if changed or not valid['valid'] or any(old.get(k)!=b.get(k) for k in
                ('placements','cuts','jumpers','solders','holes')):
            b['completed']=[]
    if len(c.model_dump_json().encode())>1_900_000:
        raise ValueError('Project exceeds portable size limit')
    return c


def refresh_layouts(c):
    """A stored circuit with the verdicts of this version instead of those saved with it.

    The rules, the ratings and the hazards change between versions. A board that no
    longer reads is kept and marked invalid, so its owner can still open the project.
    """
    c = c.model_copy(deep=True)
    for kind, board in c.layouts.items():
        try:
            validate_layouts(one := c.model_copy(update=dict(layouts={kind: board})), one)
        except (ValueError, KeyError, TypeError, IndexError) as exc:
            from .physical.placement import hazards
            danger = hazards(c, board)
            reason = str(exc) if isinstance(exc, ValueError) else 'Stored board cannot be read'
            board['validation'] = dict(
                valid=False, connectivity_valid=False, assembly_verified=False, errors=[reason],
                warnings=danger, hazards=danger, rating_screen=dict(status='not-run', components={}))
            board['completed'] = []
    return c


def command(c,op,data):
    kind=op.split('_')[1] if op.startswith('generate_') and op.endswith('_layout') else data.get('kind','breadboard')
    b=c.layouts.get(kind)
    if op in PACKAGES:
        from .physical.packages import CATALOG,package_for
        if op=='list_physical_packages':
            from .physical.selection import selection
            used = {p.footprint for p in c.parts} | {
                placed.get('package') for layout in c.layouts.values()
                for placed in (layout or {}).get('placements', {}).values()}
            extra = {key: CATALOG[key] for key in used if key and key.startswith('body:') and key in CATALOG}
            return dict(packages=CATALOG | extra, selection=selection(c))
        p={p.id:p for p in c.parts}[data['id']]
        return package_for(p,data.get('package') or (b or {}).get('placements',{}).get(p.id,{}).get('package'))
    if op in REPORTS:
        from .manufacturing import dispatch
        return dispatch(c,b,op,data)
    if op=='apply_topology':
        if data.get('confirm') is not True:
            raise ValueError('Confirm intentional topology change')
        return extracted_circuit(c,b)
    if op=='enable_live_simulation':
        return Circuit.model_validate(dict(c.model_dump(),live=data['modes'],debounce=data.get('debounce',300)))
    if op=='set_potentiometer_position':
        p={p.id:p for p in c.parts if p.id.startswith('P')}[data['id']]
        edits=[dict(op='update',id=q.id,fields=dict(position=data['position'],law=data.get('law',q.law)))
               for q in c.parts if q==p or p.gang and q.gang==p.gang and q.id.startswith('P')]
        return Transaction(edits=edits).apply(c)
    new=c.model_copy(deep=True)
    if op=='mark_step':
        steps=command(c,'generate_assembly_instructions',data)['steps']
        i=data['index']
        if type(i)!=int or not 0<=i<len(steps):
            raise ValueError('Invalid assembly index')
        done=set(b.get('completed',[]))
        (done.add if data['done'] else done.discard)(i)
        new.layouts[kind]['completed']=sorted(done)
    else:
        response=execute(c,b,op,dict(data,kind=kind))
        if op in READS:
            return response
        new.layouts[kind]=response
    return new
