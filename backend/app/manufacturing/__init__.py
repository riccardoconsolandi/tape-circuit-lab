"""Checked assembly sequence and bench exports. Never trust a cached validation."""
import base64
import csv
import io
import json
import math

from ..physical.placement import hazards
from ..physical import execute
from ..physical.boards import KINDS
from ..physical.packages import package_for
from ..physical.turrets import KIND as TURRETS, uses
from .words import Words

TITLES = {TURRETS: 'Turret board'}

UNITS = dict(R='ohm', P='ohm', C='F', L='H', V='V', I='A', U='V/V', A='V/V', S='ohm', F='H', N='ohm', G='Pa')

# Letters printed at terminals a, b, c of the schematic symbol (pin_names.dart
# holds the same table). `c` is the emitter of a transistor: never print it raw.
SYMBOLS = dict(Q=('C', 'B', 'E'), M=('D', 'G', 'S'), J=('D', 'G', 'S'), P=('A', 'B', 'W'),
               U=('+', '−', 'OUT'), X=('1', '2', '3'), T=('P', 'G', 'K'), D=('A', 'K'),
               Y=('+', '−'), N=('+', '−'))


def symbol(part, terminal):
    names = SYMBOLS.get(part[0], ())
    at = 'abc'.find(terminal)
    return names[at] if 0 <= at < len(names) else terminal


def pin_text(pin):
    """Number and name of a package pin; a pin that is only numbered needs the number once."""
    number, label = str(pin['number']), str(pin['label'])
    return number if label == number else f'{number} {label}'


def step_orientation(pkg, rotation):
    """The package's own orientation, in words that stay true for a turned part."""
    text = pkg['orientation']
    if text == 'Pin 1 at origin, increasing along +X':
        return 'Follow the holes listed'
    if rotation and text.startswith('Top view: '):
        return 'Top view before turning the part: ' + text.removeprefix('Top view: ')
    return text


def amount(value, unit):
    """Printed value with an engineering prefix, as the interface shows it."""
    if unit == 'x':                # Number of equal devices in parallel.
        return '' if value == 1 else f'×{value:g}'
    if not value:
        return f'0 {unit}'
    power = max(-5, min(4, math.floor(math.log10(abs(value)*(1+1e-9))/3)))
    return f"{value/1000**power:g} {'fpnum kMGT'[power+5].strip()}{unit}"


def bom(circuit, board):
    grouped = {}
    for p in circuit.parts:
        placed = (board or {}).get('placements', {}).get(p.id, {})
        pkg = package_for(p, placed.get('package'))
        category = p.id[0]
        item = dict(category=category, value=p.value, unit=UNITS.get(category, 'x'),
                    commercial_name=pkg['commercial_name'], manufacturer=pkg['manufacturer'],
                    package=pkg['package_id'], footprint=pkg['footprint'],
                    tolerance=p.tolerance, watts=p.watts, volts=p.volts, amps=p.amps,
                    model=p.model, datasheet=pkg['datasheet_reference'],
                    ratings=pkg['ratings'], availability=pkg['verification_status'],
                    electrical_alternatives=[], physical_alternatives=[])
        if category in 'SKYGN':
            item['variant'] = p.model
        if category == 'F':
            item.update(turns_ratio=p.turns_ratio,coupling=p.coupling,primary_ohms=p.primary_ohms,secondary_ohms=p.secondary_ohms)
        if category == 'A':
            item['simulation_fidelity'] = 'Generic powered behavioral amplifier; no vendor equivalence'
        if category == 'P':
            item['law'] = p.law
            item['gang'] = p.gang
        key = json.dumps(item, sort_keys=True)
        group = grouped.setdefault(key, dict(item, refs=[], quantity=0))
        group['refs'].append(p.id)
        group['quantity'] += 1
    if (board or {}).get('kind') == TURRETS and board['placements']:
        # The part number depends on the plate thickness and shank: the user chooses it.
        grouped['turrets'] = dict(
            category='turret', value=board['turret_mm'], unit='mm diameter', refs=['Turrets'],
            quantity=len(drilling(board)), availability='choose for the plate thickness and voltage')
    return list(grouped.values())


def drilling(b):
    """Turrets to fit, with centres in millimetres from the top left corner of the plate."""
    used = uses(b)
    pitch = b['pitch_mm']
    return [dict(turret=h, x_mm=round((x+.5)*pitch, 3), y_mm=round((y+.5)*pitch, 3), connections=used[h])
            for h, (x, y) in sorted(b['holes'].items(), key=lambda e: e[1][::-1]) if h in used]


def chassis(b, step):
    """Wires under the plate first, then the plate over an earthed chassis."""
    for a, z in b['jumpers']:
        step(f'Run insulated wire under the board from {a} to {z}. Solder endpoints. Check continuity.',
             [a, z], kind='under')
    step('Fix the board on insulating standoffs and connect the metal chassis to protective earth. '
         'Check that nothing under the board touches the chassis.', kind='chassis')


def sequence(circuit, b, report):
    steps = []

    def step(text, holes=(), part='', kind='note', **details):
        # `text` is the English rendering; `kind` and the details let a client
        # compose the same instruction in another language.
        steps.append(dict(index=len(steps), text=text, id=part, holes=list(holes), kind=kind, **details))

    turrets = b['kind'] == TURRETS
    if turrets:
        fitted = [row['turret'] for row in drilling(b)]
        width, height = b['dimensions_mm']
        step(f"Cut an insulating plate of {width:g} x {height:g} mm and fit {len(fitted)} turrets using the drilling "
             "template. Work with power disconnected. Connectivity is not safety certification.",
             fitted, kind='turrets', count=len(fitted), width=width, height=height)
    else:
        step(f"Prepare the {b['kind']} with power disconnected. Check pitch {b['pitch_mm']} mm, "
             "contact groups, lead fit, polarity and ratings. Connectivity is not safety certification.",
             kind='prepare', board=b['kind'], pitch=b['pitch_mm'])
    for warning in report['warnings']:
        step('Check before installation. '+warning, kind='warning', detail=warning)
    for a,z in b['cuts']:
        step(f'Break copper between {a} and {z}. Verify isolation before linking.', [a,z], kind='cut')
    solder = b['kind'] != 'breadboard'
    positions = b['placements']
    # Wires go under a turret board before it is fixed over the chassis.
    under = turrets
    for p in sorted(circuit.parts, key=lambda x: positions[x.id]['external']):
        if under and positions[p.id]['external']:
            under = False
            chassis(b, step)
        pl = positions[p.id]
        pkg = package_for(p, pl['package'])
        pins = pl['pins']
        # A part whose pins are only numbered needs the number once.
        labels = [f"{pin_text(pin)} ({symbol(p.id, pin['terminal'])}) to {pins[pin['terminal']]}"
                  for pin in pkg['pins'] if pin['terminal'] in pins]
        action = 'Wire external' if pl['external'] else 'Insert'
        units = UNITS.get(p.id[0], 'x')
        note = pkg['polarity']
        if note and not note.endswith('.'):
            note += '.'
        orientation = step_orientation(pkg, pl['rotation'])
        text = ' '.join(part for part in (
            f"{' '.join(filter(None, (action, p.id, amount(p.value, units))))} · {pkg['name']} · {pl['rotation']}°.",
            f"{orientation.rstrip('.')}.", f"{', '.join(labels)}.", note, 'Check each terminal.') if part)
        step(text, pins.values(), p.id, kind='insert', package=pl['package'], value=p.value, pins=pins,
             rotation=pl['rotation'], polarity=pkg['polarity'], name=pkg['name'], units=units,
             external=pl['external'], orientation=orientation,
             terminals=[dict(number=pin['number'], label=pin['label'], terminal=pin['terminal'],
                             symbol=symbol(p.id, pin['terminal']), hole=pins[pin['terminal']])
                        for pin in pkg['pins'] if pin['terminal'] in pins])
        if solder:
            step(f"Solder {p.id} at {', '.join(pins.values())}. Inspect for bridges.", pins.values(), p.id,
                 kind='solder')
    if under:
        chassis(b, step)
    for field in ('solders','jumpers') if not turrets else ():
        for a,z in b[field]:
            action = 'Join by solder' if field == 'solders' else 'Run insulated jumper'
            step(f'{action} from {a} to {z}. '+('Solder endpoints. ' if solder else '')+
                 'Check continuity.', [a,z], kind='join', via='solder' if field == 'solders' else 'jumper',
                 soldered=solder)
    anchors = []
    for group in report['nets']:
        holes = [positions[t.split('.')[0]]['pins'][t.split('.')[1]] for t in group]
        distinct = list(dict.fromkeys(holes))
        holes = distinct if len(distinct) > 1 else holes
        anchors.append(holes[0])
        if len(holes)>1:
            step('With power disconnected check continuity across '+', '.join(holes)+'.', holes,
                 kind='continuity')
    step('Check for unintended bridges between distinct nets represented by '+
         ', '.join(anchors)+'. Allow for paths through components. Verify independently before power.', anchors,
         kind='bridges')
    return steps


def wiring(circuit,b):
    rows = []
    for p in circuit.parts:
        pl = b['placements'][p.id]
        labels = {pin['terminal']: pin_text(pin) for pin in package_for(p, pl['package'])['pins']}
        for k,h in pl['pins'].items():
            rows.append(dict(operation='terminal', start=f'{p.id}.{symbol(p.id, k)}', end=h, node=getattr(p,k),
                             pin=labels.get(k, '')))
    for field in ('cuts','solders','jumpers'):
        for a,z in b[field]:
            rows.append(dict(operation=field, start=a,end=z,node=''))
            if b['kind'] == TURRETS:
                # Straight line between centres: add slack and the ends.
                rows[-1]['straight_mm'] = round(math.dist(b['holes'][a], b['holes'][z])*b['pitch_mm'], 1)
    return rows


def _csv(items):
    output = io.StringIO()
    fields = list(dict.fromkeys(k for row in items for k in row))
    writer = csv.DictWriter(output, fieldnames=fields)
    writer.writeheader()
    for row in items:
        writer.writerow({k:json.dumps(v) if isinstance(v,(dict,list)) else v for k,v in row.items()})
    return output.getvalue().encode()


def _csv_hazards(danger, words):
    """Comment lines above the table. A circuit without hazards keeps a plain table."""
    return ''.join(f'# {words(w)}\r\n' for w in danger).encode()


def dispatch(c,b,op,data):
    """`phrases` returns the English sentences of an export instead of the file; `words` translates them."""
    words = Words(data.get('words'))
    if op != 'export_physical_layout' or not data.get('phrases'):
        return _dispatch(c, b, op, data, words)
    _dispatch(c, b, op, data, words)
    steps = data.get('layer') in ('project', 'assembly')
    return dict(phrases=list(words.asked),
                steps=_dispatch(c, b, 'generate_assembly_instructions', data, words)['steps'] if steps else [])


def _dispatch(c,b,op,data,words):
    if op=='generate_bill_of_materials':
        return dict(items=bom(c,b))
    kind = data.get('kind','board')
    layer, fmt = data.get('layer','components'), data.get('format','svg')
    if op=='generate_assembly_instructions' or layer!='bom':
        report = execute(c,b,'validate_physical_layout',{})
        if not report['valid']:
            raise ValueError('Assembly blocked. '+' / '.join(report['errors'][:6]))
        kind = b['kind']
        if op=='generate_assembly_instructions':
            return dict(steps=sequence(c,b,report))
    # A parts list needs no valid board, so its hazards come from the circuit alone.
    danger = hazards(c, b or dict(kind=kind)) if layer == 'bom' else report['hazards']
    if op=='export_physical_layout' and layer=='cut':
        from ..physical.board_cut import propose
        from .render import render_cut
        plan = propose(b, data)
        if not plan['cuttable'] or plan['empty']:
            raise ValueError('No cut to export. Place parts on a perfboard or stripboard first')
        if fmt=='json':
            raw = json.dumps(dict(hazards=danger, **plan) if danger else plan, indent=2).encode()
        elif fmt=='csv':
            raw = _csv_hazards(danger, words) + _csv([dict(quantity=k, value=plan[k]) for k in plan
                        if k not in ('empty','cuttable','warnings')] +
                       [dict(quantity='warning', value=w['code']+' '+', '.join(w['items']))
                        for w in plan['warnings']])
        else:
            raw = render_cut(b, plan, fmt, danger, words)
        return dict(name=f'{b["kind"]}-cut.{fmt}', bytes=base64.b64encode(raw).decode())
    if op!='export_physical_layout':
        raise ValueError('Unknown manufacturing operation')
    if kind not in ('board', *KINDS):
        raise ValueError('Unknown board')
    if layer in (('copper','cuts','solder') if kind == TURRETS else ('drill',)):
        raise ValueError('Unsupported export layer')
    if layer == 'bom':
        records = bom(c,b)
    elif layer == 'drill':
        records = drilling(b)
    elif layer == 'assembly':
        records = sequence(c,b,report)
    elif layer == 'netlist':
        records = report['nets']
    elif layer in ('wiring','cuts','jumpers','solder'):
        records = wiring(c,b)
        if layer != 'wiring':
            records = [r for r in records if r['operation']==layer+'s' or r['operation']==layer or
                       (layer=='solder' and r['operation']=='terminal' and kind!='breadboard')]
    elif layer in ('components','copper','project'):
        records = None
    else:
        raise ValueError('Unsupported export layer')
    if fmt=='json' and records is not None:
        raw = json.dumps(dict(hazards=danger, **{layer:records}) if danger else {layer:records}, indent=2).encode()
    elif fmt=='csv' and layer in ('bom','wiring','cuts','solder','jumpers','drill'):
        raw = _csv_hazards(danger, words) + _csv(records)
    elif fmt=='md' and layer in ('assembly','bom'):
        lines = ['# '+words(TITLES.get(kind, kind.title()))+' · '+words(dict(bom='Parts list',assembly='Assembly')[layer]),'']
        if danger:
            lines += ['**'+words(w)+'**' for w in danger]+['']
        for row in records:
            if layer=='assembly':
                lines.append('- [ ] '+words(row['text']))
            else:
                from .render import _row_text
                lines.append('- '+_row_text('Parts list',0,row,words))
        raw = '\n'.join(lines).encode()
    elif fmt in ('svg','png','pdf') and layer in ('components','copper','cuts','jumpers','solder','project','bom','assembly','drill'):
        from .render import render
        packet = {}
        if layer in ('project','assembly','bom'):
            if fmt!='pdf':
                raise ValueError('Choose PDF for multipage output')
            if layer in ('project','bom'):
                packet['Parts list'] = bom(c,b)
            if layer in ('project','assembly'):
                packet['Assembly'] = sequence(c,b,report)
            if layer=='project':
                packet['Wiring'] = wiring(c,b)
        raw = render(b,layer,fmt,packet,danger,words)
    else:
        raise ValueError('Unsupported format for this layer')
    return dict(name=f'{kind}-{layer}.{fmt}',bytes=base64.b64encode(raw).decode())
