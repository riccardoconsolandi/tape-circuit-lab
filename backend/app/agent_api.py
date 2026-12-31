"""The operations of specification §13.2 by name, for agents and API clients.

Each one is a typed request turned into operations the service already has, so
revision checks, validation, events and external access stay in one place. The
names the editor uses (undo, redo, auto_layout, the highlight and show commands,
set_presentation_mode) are already those of the specification.
"""
import asyncio
import base64
from dataclasses import dataclass
import io
import math
import re
from typing import Any, Literal

from pydantic import BaseModel, ConfigDict, Field, StrictFloat, StrictInt, ValidationError

from .areas import around, members
from . import ics, library
from .core import PINS, Area, Part
from .persistence import Conflict
from .reliability import part_level

PIN = Literal[tuple(PINS)]
NET = r'^(0|[a-z][a-z0-9_]{0,30})$'
PROJECT_NAME = '[a-zA-Z0-9_-]{1,48}'


class Request(BaseModel):
    model_config = ConfigDict(extra='forbid', allow_inf_nan=False)


class Revised(Request):
    revision: StrictInt


class Named(Revised):
    name: str


class CreateProject(Revised):
    name: str | None = None


class SaveProject(Named):
    overwrite: bool = False


class CircuitRevision(Request):
    target: StrictInt


class OnePart(Revised):
    id: str


class AddComponent(Revised):
    part: Part


class ReplaceComponent(OnePart):
    part: Part


class SetValue(OnePart):
    value: float | str


class SetParameter(OnePart):
    name: str
    value: Any


class Connect(OnePart):
    pin: PIN
    other: str
    terminal: PIN


class Terminal(OnePart):
    pin: PIN


class End(Request):
    id: str
    pin: PIN


class CreateNet(Revised):
    name: str = Field(pattern=NET)
    terminals: list[End] = Field(min_length=1, max_length=512)


class RenameNet(Revised):
    old: str = Field(pattern=NET)
    new: str = Field(pattern=NET)


class AddSource(Revised):
    id: str = Field(pattern=r'^[VI][1-9][0-9]{0,5}$')
    positive: str = Field(pattern=NET)
    negative: str = Field(pattern=NET)
    value: float | str
    x: int | None = None
    y: int | None = None


class Position(OnePart):
    x: StrictInt
    y: StrictInt


class Rotation(OnePart):
    rotation: Literal[0, 90, 180, 270]


class Nothing(Request):
    pass


class Catalog(Request):
    kind: str | None = Field(default=None, pattern='^[A-Z]$')


class Search(Catalog):
    query: str = Field(min_length=1, max_length=80)


class Definition(Request):
    name: str = Field(min_length=1, max_length=80)


class ImportModel(OnePart):
    text: str = Field(max_length=1_000_000)
    name: str = Field(min_length=1, max_length=80)
    provenance: str | None = Field(default=None, min_length=1, max_length=1024)
    file_name: str = Field(default='', max_length=200)
    # Files that the model file includes, and the terminal order wanted for a subcircuit.
    files: dict[str, str] | None = None
    pins: list[str] | None = Field(default=None, max_length=18)
    nets: list[str] | None = Field(default=None, max_length=18)


class LibrarySearch(Request):
    query: str = Field(default='', max_length=80)
    kind: str | None = Field(default=None, pattern='^[A-Z]$')
    limit: int = Field(default=20, ge=1, le=50)
    offset: int = Field(default=0, ge=0)
    manufacturer: str | None = None
    part: OnePart | None = Field(default=None, description='Only records compatible with this draft part')
    own_only: bool = False


class LibraryName(Request):
    component: str = Field(pattern=r'^[a-z0-9][a-z0-9._-]{1,79}$')


class LibraryDetails(LibraryName):
    part: OnePart | None = Field(default=None, description='Include linking limits for this linked draft part')


class LibraryUse(OnePart):
    component: str | None = Field(pattern=r'^[a-z0-9][a-z0-9._-]{1,79}$')
    model: int | None = Field(default=None, ge=0, le=20)
    values: dict[str, StrictFloat] | None = Field(
        default=None, max_length=12, description='Only keys in missing_values, in SI units')


class LibrarySave(Request):
    record: dict


class ValidateModel(Request):
    text: str = Field(max_length=1_000_000)
    file_name: str = Field(default='', max_length=200)
    files: dict[str, str] | None = None
    model: str = Field(default='', max_length=80)


class Netlist(Revised):
    mode: str
    probe: str
    options: dict | None = None


class Run(Revised):
    probe: str = 'out'
    options: dict = Field(default_factory=dict)


class Gain(Run):
    frequency: float = Field(default=1000, ge=1e-6, lt=1e12)


class Job(Request):
    job: str


class Pair(Request):
    a: str
    b: str


class NodeVoltage(Revised):
    node: str = Field(pattern=NET)


class ExportAudio(Job):
    signal: Literal['wet', 'dry', 'raw'] = 'wet'


class LoadAudio(Revised):
    wav: str
    options: dict | None = None


@dataclass(frozen=True)
class Operation:
    model: type
    summary: str
    run: Any
    writes: bool
    starts: bool       # Returns a job the caller will ask about.
    jobs: tuple        # Request fields that name an existing job.


OPERATIONS = {}


def operation(name, model, summary, *, writes=False, starts=False, jobs=()):
    def register(function):
        OPERATIONS[name] = Operation(model, summary, function, writes, starts, tuple(jobs))
        return function
    return register


@dataclass
class Service:
    """What an operation may use: the service's own entry point, store and jobs."""
    call: Any
    store: Any
    jobs: Any

    def current(self, revision):
        rev, circuit = self.store.read()
        if revision != rev:
            raise Conflict('Revision conflict. Refresh and retry.')
        return circuit

    def part(self, revision, name):
        circuit = self.current(revision)
        for part in circuit.parts:
            if part.id == name:
                return circuit, part
        raise ValueError('Unknown component')

    async def edit(self, revision, *edits):
        return await self.call('transaction', {'revision': revision, 'edits': list(edits)})

    async def update(self, revision, name, **fields):
        return await self.edit(revision, {'op': 'update', 'id': name, 'fields': fields})

    def finished(self, name, mode=None):
        job = self.jobs.records.get(name)
        if not job or job.status != 'done':
            raise ValueError('Expected a finished job')
        if mode and job.result.get('mode') != mode:
            raise ValueError(f'Expected the job of a {mode} simulation')
        return job.result


def fresh_net(circuit, part, pin):
    name = f'n{part.lower()}{pin}'
    used = set(circuit.nodes())
    while name in used:
        name += 'x'
    return name


def terminal(part, pin):
    if pin not in part.pin_keys():
        raise ValueError(f'{part.id} has no terminal {pin}')
    return getattr(part, pin)


# Projects

@operation('create_project', CreateProject, 'Start a blank project, saved at once when named', writes=True)
async def create_project(service, request):
    if request.name is not None:
        if not re.fullmatch(PROJECT_NAME, request.name) or request.name == 'current':
            raise ValueError('Invalid project name. Use letters, digits, - and _, at most 48')
        if request.name in service.store.names():
            raise ValueError('Project name already used')
    made = await service.call('create', {'revision': request.revision})
    if request.name is not None:
        await service.call('save', {'revision': made['revision'], 'name': request.name})
    return made


@operation('open_project', Named, 'Open a saved project', writes=True)
async def open_project(service, request):
    return await service.call('open', request.model_dump())


@operation('save_project', SaveProject, 'Save the draft under a name', writes=True)
async def save_project(service, request):
    return await service.call('save', request.model_dump())


@operation('duplicate_circuit', Named, 'Save a copy of the draft under a new name', writes=True)
async def duplicate_circuit(service, request):
    return await service.call('save', request.model_dump())


@operation('get_project', Nothing, 'Current draft and the saved project names')
async def get_project(service, request):
    state = await service.call('state', {})
    return dict(state, projects=service.store.names())


@operation('list_projects', Nothing, 'Saved project names')
async def list_projects(service, request):
    return {'projects': service.store.names()}


@operation('get_circuit', Nothing, 'Current revision and circuit')
async def get_circuit(service, request):
    return await service.call('state', {})


@operation('get_circuit_revision', CircuitRevision, 'The circuit as it was at a stored revision')
async def get_circuit_revision(service, request):
    # Not called revision: that field always means the current one.
    return {'target': request.target,
            'circuit': service.store.version(request.target).model_dump()}


@operation('list_revisions', Nothing, 'Stored revision numbers, newest first')
async def list_revisions(service, request):
    return {'revisions': service.store.history()}


# Areas of the drawing

class SetArea(Revised):
    name: str = Field(min_length=1, max_length=48)
    parts: list[str] | None = Field(default=None, min_length=1)
    x: int | None = None
    y: int | None = None
    width: int | None = None
    height: int | None = None
    color: str | None = None
    border: str | None = None
    rename_to: str | None = Field(default=None, min_length=1, max_length=48)


class OneArea(Revised):
    name: str


async def keep_areas(service, revision, circuit, areas):
    return await service.call('replace', {'revision': revision,
                                          'circuit': dict(circuit.model_dump(), areas=areas)})


@operation('list_areas', Nothing, 'Named areas of the drawing, with the parts and nets in each')
async def list_areas(service, request):
    rev, circuit = service.store.read()
    return {'revision': rev, 'areas': members(circuit)}


@operation('set_area', SetArea,
           'Create or change a named area: around the listed parts, or from x, y, width and height',
           writes=True)
async def set_area(service, request):
    circuit = service.current(request.revision)
    areas = [a.model_dump() for a in circuit.areas]
    old = next((a for a in areas if a['name'] == request.name), None)
    given = {k: v for k in ('x', 'y', 'width', 'height', 'color', 'border')
             if (v := getattr(request, k)) is not None}
    if request.parts is not None:
        known = {p.id: p for p in circuit.parts}
        if not set(request.parts) <= set(known):
            raise ValueError('Unknown component')
        given.update(around([known[name] for name in request.parts]))
    elif old is None and not {'x', 'y', 'width', 'height'} <= set(given):
        raise ValueError('A new area needs parts, or x, y, width and height')
    if old is None and 'color' not in given:
        # A new area takes the colour used least, so neighbours can be told apart.
        used = [a['color'] for a in areas]
        given['color'] = min(('blue', 'green', 'violet', 'amber', 'pink', 'red', 'grey'), key=used.count)
    area = Area.model_validate({**(old or {'name': request.name}), **given,
                                'name': request.rename_to or request.name}).model_dump()
    if old is None:
        areas.append(area)
    else:
        areas[areas.index(old)] = area
    return await keep_areas(service, request.revision, circuit, areas)


@operation('remove_area', OneArea, 'Remove a named area. Its parts stay', writes=True)
async def remove_area(service, request):
    circuit = service.current(request.revision)
    areas = [a.model_dump() for a in circuit.areas if a.name != request.name]
    if len(areas) == len(circuit.areas):
        raise ValueError('Unknown area')
    return await keep_areas(service, request.revision, circuit, areas)


# Circuit design

@operation('add_component', AddComponent, 'Add one part', writes=True)
async def add_component(service, request):
    return await service.edit(request.revision, {'op': 'add', 'part': request.part.model_dump(exclude_unset=True)})


@operation('remove_component', OnePart, 'Remove one part', writes=True)
async def remove_component(service, request):
    return await service.edit(request.revision, {'op': 'remove', 'id': request.id})


@operation('replace_component', ReplaceComponent, 'Put another part in the place of one', writes=True)
async def replace_component(service, request):
    fields = request.part.model_dump()
    _, old = service.part(request.revision, request.id)
    for key in {'x', 'y', 'vertical'} - request.part.model_fields_set:
        fields[key] = getattr(old, key)
    if request.part.id == request.id:
        del fields['id']
        return await service.update(request.revision, request.id, **fields)
    return await service.edit(request.revision, {'op': 'remove', 'id': request.id},
                              {'op': 'add', 'part': fields})


@operation('set_component_value', SetValue, 'Set the value of a part, SI units or 10k, 100n', writes=True)
async def set_component_value(service, request):
    return await service.edit(request.revision,
                              {'op': 'value', 'id': request.id, 'value': request.value})


@operation('set_component_parameter', SetParameter, 'Set one other field of a part', writes=True)
async def set_component_parameter(service, request):
    if request.name not in Part.model_fields or request.name in ('id', *PINS):
        raise ValueError('Unknown parameter. Terminals are changed with connect and disconnect')
    return await service.update(request.revision, request.id, **{request.name: request.value})


@operation('connect_terminals', Connect, 'Join the nets of two terminals', writes=True)
async def connect_terminals(service, request):
    return await service.edit(request.revision, dict(
        op='connect', id=request.id, pin=request.pin, other=request.other,
        terminal=request.terminal))


@operation('disconnect_terminals', Terminal, 'Take one terminal off its net', writes=True)
async def disconnect_terminals(service, request):
    circuit, part = service.part(request.revision, request.id)
    net = terminal(part, request.pin)
    if net != '0' and sum(pins.count(net) for pins in (p.pins() for p in circuit.parts)) < 2:
        raise ValueError('That terminal is not connected to anything')
    return await service.update(request.revision, part.id,
                                **{request.pin: fresh_net(circuit, part.id, request.pin)})


@operation('create_net', CreateNet, 'Put terminals on a new named net', writes=True)
async def create_net(service, request):
    circuit = service.current(request.revision)
    if request.name == '0':
        raise ValueError('Use add_ground for ground')
    if request.name in circuit.nodes():
        raise ValueError('That net exists. Use connect_terminals to join it')
    changes = {}
    for end in request.terminals:
        _, part = service.part(request.revision, end.id)
        terminal(part, end.pin)
        changes.setdefault(part.id, {})[end.pin] = request.name
    return await service.edit(request.revision, *(
        {'op': 'update', 'id': name, 'fields': fields} for name, fields in changes.items()))


@operation('rename_net', RenameNet, 'Give a net another name', writes=True)
async def rename_net(service, request):
    circuit = service.current(request.revision)
    if request.new in circuit.nodes():
        raise ValueError('That net exists. Use connect_terminals to join it')
    return await service.edit(request.revision,
                              {'op': 'rename', 'old': request.old, 'new': request.new})


@operation('add_ground', Terminal, 'Connect a terminal, and its net, to ground', writes=True)
async def add_ground(service, request):
    return await service.edit(request.revision,
                              {'op': 'ground', 'id': request.id, 'pin': request.pin})


@operation('add_source', AddSource, 'Add a voltage or current source', writes=True)
async def add_source(service, request):
    part = dict(id=request.id, a=request.positive, b=request.negative, value=request.value)
    part |= {k: v for k, v in (('x', request.x), ('y', request.y)) if v is not None}
    return await service.edit(request.revision, {'op': 'add', 'part': part})


@operation('add_probe', Terminal, 'Mark a terminal as a test point on the drawing', writes=True)
async def add_probe(service, request):
    _, part = service.part(request.revision, request.id)
    terminal(part, request.pin)
    return await service.update(request.revision, part.id,
                                probes=''.join(sorted(set(part.probes + request.pin))))


@operation('set_component_position', Position, 'Move a part on the schematic', writes=True)
async def set_component_position(service, request):
    return await service.update(request.revision, request.id, x=request.x, y=request.y)


@operation('set_component_rotation', Rotation, 'Turn a part to 0, 90, 180 or 270 degrees', writes=True)
async def set_component_rotation(service, request):
    return await service.update(request.revision, request.id,
                                vertical=request.rotation in (90, 270),
                                reversed=request.rotation in (180, 270))


@operation('validate_circuit', Revised, 'Topology check and every electrical finding')
async def validate_circuit(service, request):
    findings = (await service.call('check', {'revision': request.revision}))['findings']
    try:
        nodes = (await service.call('validate', {'revision': request.revision}))['nodes']
    except ValueError as error:
        return {'revision': request.revision, 'valid': False, 'error': str(error),
                'findings': findings}
    return {'revision': request.revision, 'valid': True, 'nodes': nodes, 'findings': findings}


# Library

# Terminal order of the types documented in docs/COMPONENT_LIBRARY.md.
TYPES = {
    'R': ('resistor', ('first', 'second')), 'C': ('capacitor', ('first', 'second')),
    'L': ('inductor', ('first', 'second')), 'V': ('voltage source', ('positive', 'negative')),
    'I': ('current source', ('positive', 'negative')),
    'P': ('potentiometer', ('end', 'end', 'wiper')), 'D': ('diode', ('anode', 'cathode')),
    'Q': ('bipolar transistor', ('collector', 'base', 'emitter')),
    'J': ('JFET', ('drain', 'gate', 'source')), 'M': ('MOSFET', ('drain', 'gate', 'source')),
    'U': ('ideal voltage amplifier', ('+ input', '- input', 'output')),
    'T': ('triode', ('plate', 'grid', 'cathode')), 'X': ('subcircuit', ('first', 'second', 'third')),
    'Y': ('loudspeaker', ('plus', 'minus')), 'N': ('meter', ('plus', 'minus')),
    'A': ('operational amplifier with supply pins: single, dual or quad by model', ()), 'S': ('switch', ()), 'K': ('connector', ()),
    'H': ('tube with heater', ()), 'F': ('transformer', ()), 'G': ('microphone', ()),
    'W': ('integrated circuit', ()),
}


async def entries(service, kind=None):
    """The component types, then every named model with its kind, level and source."""
    library = await service.call('library', {})
    levels = library['levels']
    found = [dict(name=letter, kind=letter, category='type', title=title, terminals=list(pins),
                  level=1) for letter, (title, pins) in TYPES.items()]

    def model(name, letter, parameters, source):
        found.append(dict(name=name, kind=letter, category='model', parameters=parameters,
                          level=levels[name], source=source))

    for name, parameters in library['models'].items():
        model(name, 'Q', parameters, library['source'])
    for letter, models in library['generic'].items():
        for name, card in models.items():
            model(name, letter, card, library['generic_source'])
    for letter, group in (('Y', 'speakers'), ('G', 'microphones')):
        for name, entry in library['audio'][group].items():
            model(name, letter, {k: v for k, v in entry.items() if k != 'source'},
                  entry.get('source') or library['generic_source'])
    for name, entry in ics.CATALOG.items():
        found.append(dict(name=name, kind=entry['kind'], category='model', level=levels[name],
                          terminals=list(entry['terminals']), source=entry['source'],
                          parameters={'note': entry['note']}))
    return [x for x in found if kind in (None, x['kind'])]


@operation('list_components', Catalog, 'Component types and named models')
async def list_components(service, request):
    return {'components': await entries(service, request.kind)}


@operation('search_components', Search, 'Find types and models by name or title')
async def search_components(service, request):
    wanted = request.query.lower()
    return {'components': [
        x for x in await entries(service, request.kind)
        if wanted in ' '.join([x['name'], x.get('title', ''),
                               str(x.get('parameters', ''))]).lower()]}


@operation('get_component_definition', Definition, 'One type or named model')
async def get_component_definition(service, request):
    for entry in await entries(service):
        if entry['name'].lower() == request.name.lower():
            return entry
    raise ValueError('Unknown component definition')


async def described(service, request):
    _, part = service.part(request.revision, request.id)
    levels = (await service.call('library', {}))['levels']
    return part, part_level(part, levels)


@operation('get_component_model', OnePart, 'The model a part uses, and its level')
async def get_component_model(service, request):
    part, level = await described(service, request)
    return {'revision': request.revision, 'id': part.id, 'model': part.model, 'level': level}


@operation('get_model_provenance', OnePart, 'Where the model of a part comes from')
async def get_model_provenance(service, request):
    part, level = await described(service, request)
    return {'revision': request.revision, 'id': part.id, 'model': part.model,
            'provenance': part.provenance, 'level': level,
            # A typed or imported card is taken on the word of whoever gave its source.
            'declared_by_user': part.model.strip().startswith('.') and bool(part.provenance)}


def own_components(service):
    return service.store.directory / 'components'


@operation('search_library', LibrarySearch, 'Find components in the library and among your own')
async def search_library(service, request):
    part = service.part(request.part.revision, request.part.id)[1] if request.part else None
    return await asyncio.to_thread(library.search, own_components(service), request.query,
                                   request.kind, request.limit, offset=request.offset,
                                   manufacturer=request.manufacturer, part=part, own_only=request.own_only)


@operation('get_library_component', LibraryDetails, 'The whole record of a library component')
async def get_library_component(service, request):
    record = library.get(request.component, own_components(service))
    summary = library.summary(record)
    missing = summary['missing_values']
    result = dict(record=record, estimated=library.estimated(record), missing_values=missing,
                  consult_only=summary['consult_only'], value_conditions=summary['value_conditions'],
                  validation=library.NOT_VALIDATED)
    if request.part:
        _, part = service.part(request.part.revision, request.part.id)
        if part.device == request.component:
            values = {key: getattr(part, key) for key in missing} if part.id.startswith('F') else part.link_values
            alternatives = [m['card'] for m in record.get('models', []) if m.get('card')]
            model = alternatives.index(part.model) if part.model in alternatives else None
            try:
                fields, report = library.link(part, record, model=model, values=values)
                if fields.get('model', part.model) == part.model:
                    result['library'] = report
                else:
                    result['relink_required'] = True
            except ValueError:
                # A project may still carry a link made before these inputs were required.
                result['relink_required'] = bool(missing)
    return result


@operation('use_library_component', LibraryUse, 'Link a part to a library component', writes=True)
async def use_library_component(service, request):
    _, part = service.part(request.revision, request.id)
    values = request.values
    if request.component is None:
        if values:
            raise ValueError('Link values require a library record')
        return await service.update(request.revision, part.id, **library.unlink(part))
    record = library.get(request.component, own_components(service))
    fields, account = library.link(part, record, request.model, values)
    return dict(await service.update(request.revision, part.id, **fields), library=account)


@operation('save_library_component', LibrarySave, 'Create or change a component of your own', writes=True)
async def save_library_component(service, request):
    record = library.save(request.record, own_components(service))
    return dict(library.summary(record), estimated=library.estimated(record),
                validation=library.NOT_VALIDATED)


@operation('remove_library_component', LibraryName, 'Remove a component of your own', writes=True)
async def remove_library_component(service, request):
    library.remove(request.component, own_components(service))
    return {'removed': request.component}


async def checked_models(service, request, **more):
    return await service.call('read_models', {'text': request.text, 'name': request.file_name,
                                              'files': request.files, **more})


@operation('validate_spice_model', ValidateModel, 'Check the models of a SPICE model file')
async def validate_spice_model(service, request):
    found = await checked_models(service, request, model=request.model)
    return dict(found, valid=all(not row['problem'] for row in found['models']))


@operation('import_spice_model', ImportModel, 'Put one model of a file on a part', writes=True)
async def import_spice_model(service, request):
    circuit, part = service.part(request.revision, request.id)
    found = await checked_models(service, request, model=request.name,
                                 pins={request.name: request.pins} if request.pins else None)
    rows = [row for row in found['models'] if row['name'].lower() == request.name.lower()]
    if len(rows) != 1:
        raise ValueError('The file does not hold exactly one model of that name')
    row = rows[0]
    if row['problem']:
        raise ValueError(row['problem'])
    if row['kind'] != part.id[0]:
        raise ValueError(f'That model is for a {row["kind"]} part')
    fields = dict(model=row['model'], provenance=request.provenance or found['provenance'])
    if row['kind'] == 'X':
        # One part pin for each pin of the subcircuit: keep the nets that are there, name new ones.
        nets = request.nets or [*part.pins(), *(None,) * 18]
        for n, key in enumerate('abcdefghijklmnopqr'):
            net = None
            if n < len(row['pins']):
                net = nets[n] if n < len(nets) and nets[n] else fresh_net(circuit, part.id, n+1)
            if net != getattr(part, key):
                fields[key] = net
    return await service.update(request.revision, part.id, **fields)


# Simulation

@operation('generate_netlist', Netlist, 'The SPICE deck of an analysis')
async def generate_netlist(service, request):
    data = request.model_dump(exclude_none=True)
    return await service.call('netlist', data)


def run_operation(name, mode, summary):
    async def run(service, request):
        return await service.call('start', dict(request.model_dump(), mode=mode))
    operation(name, Run, summary, starts=True)(run)


for _name, _mode, _summary in (
        ('run_dc_operating_point', 'op', 'Start a DC operating point'),
        ('run_dynamic_transfer', 'dynamic_transfer', 'Start a steady-state single-sine level sweep'),
        ('run_dc_sweep', 'dc', 'Start a DC sweep'),
        ('run_ac_analysis', 'ac', 'Start an AC analysis'),
        ('run_transient_analysis', 'tran', 'Start a transient analysis'),
        ('run_noise_analysis', 'noise', 'Start a noise analysis'),
        ('run_parameter_sweep', 'parameter', 'Start a parameter sweep'),
        ('run_temperature_sweep', 'temperature', 'Start a temperature sweep'),
        ('run_monte_carlo', 'monte', 'Start a Monte Carlo analysis')):
    run_operation(_name, _mode, _summary)


@operation('get_simulation_status', Job, 'State of a job, without its result', jobs=('job',))
async def get_simulation_status(service, request):
    view = await service.call('job', {'job': request.job})
    view.pop('result', None)
    return view


@operation('get_simulation_results', Job, 'State and result of a job', jobs=('job',))
async def get_simulation_results(service, request):
    return await service.call('job', {'job': request.job})


@operation('cancel_simulation', Job, 'Cancel a running job', jobs=('job',))
async def cancel_simulation(service, request):
    return await service.call('cancel', {'job': request.job})


# Analysis

async def solve(service, request, mode, **options):
    data = dict(revision=request.revision, probe=request.probe, mode=mode,
                options={**request.options, **options})
    return await service.call('simulate', data)


def picked(result, *keys):
    return {key: result[key] for key in ('revision', 'mode', 'probe', *keys) if key in result}


@operation('calculate_fft', Run, 'Spectrum of the output for a sine input')
async def calculate_fft(service, request):
    return await solve(service, request, 'fft')


@operation('calculate_thd', Run, 'Total harmonic distortion for a sine input')
async def calculate_thd(service, request):
    result = await solve(service, request, 'fft')
    return picked(result, 'job', 'thd_percent', 'thdn_percent', 'frequency', 'harmonics')


@operation('calculate_impedance', Run, 'Driving-point impedance against frequency')
async def calculate_impedance(service, request):
    return await solve(service, request, 'impedance')


@operation('calculate_transfer_function', Run, 'Symbolic transfer function of a linear circuit')
async def calculate_transfer_function(service, request):
    return await solve(service, request, 'symbolic')


@operation('calculate_cutoff_frequency', Run, 'Half-power frequencies within the AC sweep')
async def calculate_cutoff_frequency(service, request):
    result = await solve(service, request, 'ac')
    return picked(result, 'job', 'frequency_features')


@operation('calculate_gain', Gain, 'Small-signal gain at one frequency')
async def calculate_gain(service, request):
    result = await solve(service, request, 'ac', scale='linear', start=request.frequency,
                         stop=request.frequency * 1.001, points=3)
    frequency, gain, phase = result['rows'][0][:3]
    return dict(picked(result), frequency_hz=frequency, gain=gain, phase_deg=phase,
                gain_db=None if gain <= 0 else 20 * math.log10(gain))


@operation('compare_simulations', Pair, 'Difference between two finished results', jobs=('a', 'b'))
async def compare_simulations(service, request):
    first, second = service.finished(request.a), service.finished(request.b)
    if (first.get('mode'), first.get('probe')) != (second.get('mode'), second.get('probe')):
        raise ValueError('Compare two results of the same analysis and probe')
    import numpy as np
    a, b = (np.asarray(x.get('rows') or [], float) for x in (first, second))
    if a.ndim != 2 or b.ndim != 2 or a.shape[1] < 2 or b.shape[1] != a.shape[1]:
        raise ValueError('These results have no comparable rows')
    out = {'mode': first.get('mode'), 'probe': first.get('probe'),
           'revisions': [first.get('revision'), second.get('revision')]}
    if first.get('mode') == 'op':
        return dict(out, difference=(b[0] - a[0]).tolist())
    if np.any(np.diff(a[:, 0]) <= 0) or np.any(np.diff(b[:, 0]) <= 0):
        raise ValueError('These results have no comparable rows')
    low, high = max(a[0, 0], b[0, 0]), min(a[-1, 0], b[-1, 0])
    at = a[(a[:, 0] >= low) & (a[:, 0] <= high), 0]
    if not len(at):
        raise ValueError('The two results do not overlap')
    difference = np.interp(at, b[:, 0], b[:, 1]) - np.interp(at, a[:, 0], a[:, 1])
    worst = int(np.argmax(np.abs(difference)))
    return dict(out, points=len(at), max_difference=float(difference[worst]),
                at=float(at[worst]), rms_difference=float(np.sqrt(np.mean(difference ** 2))))


@operation('get_node_voltage', NodeVoltage, 'DC voltage of one net')
async def get_node_voltage(service, request):
    circuit = service.current(request.revision)
    if request.node == '0':
        return {'revision': request.revision, 'node': '0', 'volts': 0.0}
    if request.node not in circuit.nodes():
        raise ValueError('Unknown net')
    result = await service.call('simulate', dict(
        revision=request.revision, mode='op', probe=request.node, options={}))
    volts = result['rows'][0][1 + circuit.nodes().index(request.node)]
    return {'revision': request.revision, 'node': request.node, 'volts': volts}


async def operating_point(service, request):
    circuit, part = service.part(request.revision, request.id)
    result = await service.call('simulate', dict(
        revision=request.revision, mode='op', probe=circuit.nodes()[0],
        options={'details': True}))
    detail = result['operating_point_details']['components'].get(part.id)
    if not detail or not detail.get('available'):
        raise ValueError((detail or {}).get('reason') or f'No current is measured in {part.id}')
    return part, detail


@operation('get_component_current', OnePart, 'DC current into each terminal of a part')
async def get_component_current(service, request):
    part, detail = await operating_point(service, request)
    return {'revision': request.revision, 'id': part.id, 'terminal_A': detail['terminal_A']}


@operation('get_component_power', OnePart, 'DC power absorbed by a part')
async def get_component_power(service, request):
    part, detail = await operating_point(service, request)
    return {'revision': request.revision, 'id': part.id, 'absorbed_W': detail['absorbed_W']}


# Audio

@operation('load_audio', LoadAudio, 'Attach a WAV as the source of the circuit', writes=True)
async def load_audio(service, request):
    return await service.call('attach_audio', request.model_dump(exclude_none=True))


@operation('simulate_audio', Run, 'Start an offline audio simulation', starts=True)
async def simulate_audio(service, request):
    return await service.call('start', dict(request.model_dump(), mode='audio'))


@operation('export_audio', ExportAudio, 'A WAV of a finished audio job, base64', jobs=('job',))
async def export_audio(service, request):
    result = service.finished(request.job, 'audio')
    key = {'wet': 'wet', 'dry': 'dry', 'raw': 'raw_wav'}[request.signal]
    return {'job': request.job, 'signal': request.signal, 'wav': result[key],
            # raw holds output volts; wet and dry share one playback gain.
            'volts_per_full_scale': 1.0 if request.signal == 'raw' else 1 / result['gain']}


def output_volts(result):
    import soundfile
    samples, rate = soundfile.read(io.BytesIO(base64.b64decode(result['raw_wav'])))
    return samples, rate


@operation('compare_audio', Pair, 'Levels and difference of two audio results', jobs=('a', 'b'))
async def compare_audio(service, request):
    first, second = (service.finished(x, 'audio') for x in (request.a, request.b))

    def measure():
        import numpy as np
        (a, rate_a), (b, rate_b) = output_volts(first), output_volts(second)

        def level(x):
            return {'rms_V': float(np.sqrt(np.mean(x ** 2))), 'peak_V': float(np.abs(x).max()),
                    'samples': len(x)}

        out = {'a': dict(level(a), rate=rate_a), 'b': dict(level(b), rate=rate_b)}
        if rate_a == rate_b and len(a) == len(b):
            out['difference'] = level(b - a)
        return out

    return await asyncio.to_thread(measure)


# The names of the specification the service already had. It carries them out as
# before; these are their request models, checked after the revision.

class Command(BaseModel):
    model_config = ConfigDict(extra='ignore', strict=True)
    revision: int


class HighlightComponent(Command):
    id: str


class HighlightNet(Command):
    net: str


class HighlightPath(Command):
    probe: str
    source: str | None = None


class ShowPlot(Command):
    job: str | None = None


class OpenView(Command):
    view: str


class PresentationMode(Command):
    active: bool


COMMANDS = {
    'undo': Command, 'redo': Command, 'auto_layout': Command,
    'highlight_component': HighlightComponent, 'highlight_net': HighlightNet,
    'highlight_signal_path': HighlightPath, 'show_equations': Command, 'show_plot': ShowPlot,
    'show_operating_point': Command, 'open_view': OpenView, 'set_presentation_mode': PresentationMode}
# What a field of the wrong type has always been answered with.
WRONG = {'id': 'Unknown component', 'net': 'Unknown net', 'probe': 'Probe node does not exist',
         'source': 'Add or choose an input source for the signal path',
         'active': 'Expected boolean active', 'job': 'Expected a finished job',
         'view': 'Unknown view'}


def check_command(name, data):
    """Validate one of those commands against its model, with the wording clients know."""
    model = COMMANDS.get(name)
    if model is None:
        return
    try:
        model.model_validate(data)
    except ValidationError as error:
        first = error.errors()[0]
        field = first['loc'][0]
        if first['type'] == 'missing' and field != 'active':
            raise KeyError(field) from None
        raise ValueError(WRONG[field]) from None


def request_models():
    """Name and request model of every operation that has one."""
    return {**{name: item.model for name, item in OPERATIONS.items()}, **COMMANDS}


READ = frozenset(name for name, item in OPERATIONS.items() if not item.writes)
WRITE = frozenset(name for name, item in OPERATIONS.items() if item.writes)
STARTS = frozenset(name for name, item in OPERATIONS.items() if item.starts)
JOB_FIELDS = {name: item.jobs for name, item in OPERATIONS.items() if item.jobs}


async def run(name, data, call, store, jobs):
    """Validate a request and carry it out. A wrong field is reported by name."""
    item = OPERATIONS[name]
    return await item.run(Service(call, store, jobs), item.model.model_validate(data))
