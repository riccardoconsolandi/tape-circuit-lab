import json
from typing import Literal
from . import audio_parts
from .models import FAMILIES, card, DC, SOURCE, subcircuit, SWITCH_POLES, ROTARY, switch_contacts
from .units import si_value
from . import chips, devices, tubes
from .spice_import import outer_pins
from .ics import opamp_parameters, amplifiers, layout_nets, LAYOUTS
from pydantic import StrictFloat, field_validator, BaseModel, ConfigDict, Field, JsonValue, model_validator

# Components of one project.
MAX_PARTS = 1000


# Terminals of a part, in the order of its pins: nine for tubes and switches, up to 18 for the
# DIP packages of integrated circuits.
PINS = 'abcdefghijklmnopqr'
NET = r'^(0|[a-z][a-z0-9_]{0,30})$'
# Integrated circuits of kind W and their pin count.
CHIPS = {'that2180': 8, 'lm3914': 18, **{name: len(c['terminals']) for name, c in chips.CATALOG.items()}}


class Part(BaseModel):
    model_config = ConfigDict(extra='forbid', allow_inf_nan=False)
    id: str = Field(pattern=r'^[RCLVIDQJMPUTXASKHFYGNW][1-9][0-9]{0,5}$')
    a: str = Field(pattern=r'^(0|[a-z][a-z0-9_]{0,30})$')
    b: str = Field(pattern=r'^(0|[a-z][a-z0-9_]{0,30})$')
    c: str | None = Field(default=None, pattern=r'^(0|[a-z][a-z0-9_]{0,30})$')
    d: str | None = Field(default=None, pattern=r'^(0|[a-z][a-z0-9_]{0,30})$')
    e: str | None = Field(default=None, pattern=r'^(0|[a-z][a-z0-9_]{0,30})$')
    f: str | None = Field(default=None, pattern=r'^(0|[a-z][a-z0-9_]{0,30})$')
    g: str | None = Field(default=None, pattern=r'^(0|[a-z][a-z0-9_]{0,30})$')
    h: str | None = Field(default=None, pattern=r'^(0|[a-z][a-z0-9_]{0,30})$')
    i: str | None = Field(default=None, pattern=r'^(0|[a-z][a-z0-9_]{0,30})$')
    j: str | None = Field(default=None, pattern=NET, exclude_if=lambda v: v is None)
    k: str | None = Field(default=None, pattern=NET, exclude_if=lambda v: v is None)
    l: str | None = Field(default=None, pattern=NET, exclude_if=lambda v: v is None)
    m: str | None = Field(default=None, pattern=NET, exclude_if=lambda v: v is None)
    n: str | None = Field(default=None, pattern=NET, exclude_if=lambda v: v is None)
    o: str | None = Field(default=None, pattern=NET, exclude_if=lambda v: v is None)
    p: str | None = Field(default=None, pattern=NET, exclude_if=lambda v: v is None)
    q: str | None = Field(default=None, pattern=NET, exclude_if=lambda v: v is None)
    r: str | None = Field(default=None, pattern=NET, exclude_if=lambda v: v is None)
    reversed: bool = False
    # A capacitor with a positive terminal (a) and a negative one (b).
    polarized: bool | None = Field(default=None, exclude_if=lambda v: not v)
    # Link to a library record: its id, part number and terminals in pin order, copied
    # here so the project opens without that record.
    device: str | None = Field(default=None, pattern=r'^[a-z0-9][a-z0-9._-]{1,79}$', exclude_if=lambda v: v is None)
    device_name: str | None = Field(default=None, max_length=80, exclude_if=lambda v: v is None)
    pinout: str | None = Field(default=None, pattern=r'^(abc|acb|bac|bca|cab|cba)$', exclude_if=lambda v: v is None)
    link_values: dict[str, StrictFloat] | None = Field(default=None, max_length=12, exclude_if=lambda v: v is None)
    # A board body made from the record's measurements (physical/packages.py).
    footprint: str | None = Field(default=None, max_length=80, pattern=r'^body:[A-Za-z0-9:.-]+$',
                                  exclude_if=lambda v: v is None)
    # An imported subcircuit carries everything it uses.
    model: str = Field(default='', max_length=65536)
    provenance: str = Field(default='', max_length=1024)
    position: float = Field(default=.5, ge=0, le=1)
    law: str = Field(default='linear', pattern='^(linear|log|reverse-log)$')
    tolerance: float = Field(default=.05, ge=0, le=1)
    watts: float | None = Field(default=None, gt=0)
    volts: float | None = Field(default=None, gt=0)
    amps: float | None = Field(default=None, gt=0)
    gang: str = Field(default='', max_length=24)
    # Terminals marked as test points on the drawing.
    probes: str = Field(default='', pattern=r'^[a-r]{0,18}$')
    value: float
    turns_ratio: float = Field(default=1, ge=.001, le=1000)
    coupling: float = Field(default=.99, gt=0, lt=1)
    primary_ohms: float = Field(default=1, gt=0, le=1e6)
    secondary_ohms: float = Field(default=1, gt=0, le=1e6)
    heater_ohms: float | None = Field(default=None, gt=0, le=1e6)

    @field_validator('value', mode='before')
    @classmethod
    def parse_value(cls, value, info):
        return si_value(value, info.data.get('id', '?')[0])

    def pin_keys(self):
        return tuple(key for key in PINS if getattr(self,key) is not None)

    def terminal_items(self):
        return tuple((key,getattr(self,key)) for key in self.pin_keys())

    def pins(self):
        return tuple(net for _,net in self.terminal_items())


    x: int = 100
    y: int = 100
    vertical: bool = False

    @model_validator(mode='after')
    def check(self):
        kind = self.id[0]
        if self.polarized and kind != 'C':
            raise ValueError(self.id+': only a capacitor can be polarized')
        if kind == 'A':
            if (self.model.lower() not in ('', 'single-opamp', 'dual-opamp', 'quad-opamp', 'tl072')
                    and opamp_parameters(self.model) is None):
                raise ValueError(self.id+': expected dual-opamp, single-opamp, quad-opamp or tl072')
            supplies = LAYOUTS[amplifiers(self.model)]
            count = len(supplies['terminals'])
            low, high = (getattr(self, 'abcdefghijklmn'[supplies[k]]) for k in ('low', 'high'))
            if low is not None and high == low:
                raise ValueError(self.id+': supply terminals must be distinct')
        elif kind == 'W':
            name = chips.base(self.model)
            if name == 'cable':
                if not 0 < self.value <= 1000:
                    raise ValueError(self.id+': expected a cable length between 0 and 1000 metres')
            elif name in devices.SENSORS:
                if not -55 <= self.value <= 150:
                    raise ValueError(self.id+': expected a temperature between -55 and 150 degrees')
            elif "value_range" in chips.CATALOG.get(name, {}):
                low, high = chips.CATALOG[name]["value_range"]
                if self.value != 1 and not low <= self.value <= high:
                    raise ValueError(f"{self.id}: delay setting must be between {low:g} and {high:g}")
            elif name not in CHIPS or self.value != 1:
                raise ValueError(self.id+': expected a known integrated circuit with value 1')
            count = CHIPS[name]
        elif kind == 'S':
            name = self.model.lower() or 'spst'
            if name not in SWITCH_POLES and name not in ROTARY:
                raise ValueError(self.id+': expected spst, spdt, dpdt, 3pdt, rotary4, rotary6 or rotary12')
            count = 2 if name=='spst' else ROTARY[name]+1 if name in ROTARY else SWITCH_POLES[name]*3
            if not 0 < self.value <= 1e6:
                raise ValueError(self.id+': contact resistance must be >0 and <=1 Mohm')
        elif kind == 'K':
            name = self.model.lower() or 'ts'
            if name not in audio_parts.CONNECTORS or self.value != 1:
                raise ValueError(self.id+': expected a known connector with value 1')
            count = audio_parts.CONNECTORS[name]
        elif kind in 'YGN':
            count = audio_parts.check(self)
        elif kind == 'F':
            if self.model.lower() not in ('','transformer'):
                raise ValueError(self.id+': expected generic coupled-inductor transformer')
            count = 4
        elif kind == 'H':
            if tubes.family(self.model):
                tubes.numbers(self.id, self.model)
            name = tubes.base(self.model) or 'dual-triode'
            if name not in ('dual-triode','pentode'):
                raise ValueError(self.id+': expected dual-triode or pentode')
            count = 9 if name=='dual-triode' else 7
            if self.model.lower()=='pentode' and self.d != self.e:
                raise ValueError(self.id+': generic pentode requires suppressor tied to cathode')
        else:
            count = 3 if kind in 'QJMPUTX' else 2
            if kind == 'X':
                count = len(outer_pins(self.model)) or 3
        if self.pin_keys() != tuple(PINS[:count]):
            raise ValueError(self.id+': incorrect or noncontiguous terminals')
        if kind == 'T' and tubes.family(self.model):
            tubes.numbers(self.id, self.model)
        if kind == 'X':
            subcircuit(self)
        elif kind in FAMILIES:
            card(self)
            if self.model.strip().lower() in DC:
                self.provenance = SOURCE+' (reduced DC parameter set)'
            elif self.provenance == SOURCE+' (reduced DC parameter set)':
                if self.model.strip().lower().startswith('.model'):
                    raise ValueError('Provide the imported card source instead of the previous preset source')
                self.provenance = ''
        elif kind in 'YG':
            source = audio_parts.source_of(self)
            if source or self.provenance in audio_parts.SOURCES:
                self.provenance = source
        elif self.model and kind not in 'ASKHFNW' and not (kind == 'T' and tubes.family(self.model) == 'koren'):
            raise ValueError('This part does not accept a model')
        if kind not in 'VI' and self.value <= 0 and not (kind == 'W' and chips.base(self.model) in devices.SENSORS):
            raise ValueError('Component values must be positive')
        return self

class AudioOptions(BaseModel):
    # Persist only bounded simulation settings. Binary media belongs to Store.
    model_config = ConfigDict(extra='forbid', allow_inf_nan=False)
    amplitude: float = Field(default=1, gt=0, le=100)
    offset: float = Field(default=0, ge=-500, le=500)
    channel: Literal['mix', 'left', 'right'] = 'mix'
    start_frame: int = Field(default=0, ge=0, strict=True)
    frames: int = Field(default=48000, ge=16, le=48000, strict=True)
    remove_dc: bool = Field(default=True, strict=True)
    # Simulated samples for each WAV sample, and rate of the exported result (None: as the WAV).
    oversampling: Literal[2, 4, 8] = 2
    output_rate: Literal[44100, 48000, 88200, 96000, 192000] | None = None
    # Resistance between the player and the circuit. 0 is an ideal source.
    source_ohms: float = Field(default=0, ge=0, le=1e7)
    source: str | None = Field(default=None, pattern=r'^[VG][1-9][0-9]{0,5}$')


class AudioAttachment(BaseModel):
    model_config = ConfigDict(extra='forbid')
    digest: str = Field(pattern=r'^[0-9a-f]{64}$')
    options: AudioOptions = Field(default_factory=AudioOptions)


class Annotation(BaseModel):
    """Free text on the drawing. It has no electrical meaning."""
    model_config = ConfigDict(extra='forbid')
    x: int = Field(ge=-100000, le=100000)
    y: int = Field(ge=-100000, le=100000)
    text: str = Field(min_length=1, max_length=200)


class Area(BaseModel):
    """A named rectangle that groups part of the drawing. No electrical meaning."""
    model_config = ConfigDict(extra='forbid')
    name: str = Field(min_length=1, max_length=48)
    x: int = Field(ge=-100000, le=100000)
    y: int = Field(ge=-100000, le=100000)
    width: int = Field(ge=20, le=200000)
    height: int = Field(ge=20, le=200000)
    color: Literal['blue', 'green', 'violet', 'pink', 'amber', 'red', 'grey'] = 'blue'
    border: Literal['thin', 'thick', 'dashed'] = 'thick'


class Circuit(BaseModel):
    model_config = ConfigDict(extra='forbid')
    version: int = Field(default=1, ge=1, le=1)
    notes: str = Field(default="", max_length=4096)
    layouts: dict[str,dict] = Field(default_factory=dict, max_length=4)
    live: list[str] = Field(default_factory=list, max_length=12)
    debounce: int = Field(default=300, ge=150, le=500)
    mains: bool = False
    audio: AudioAttachment | None = None
    analysis_settings: dict[str, dict[str, JsonValue]] = Field(default_factory=dict, max_length=32)
    parts: list[Part] = Field(max_length=MAX_PARTS)
    annotations: list[Annotation] = Field(default_factory=list, max_length=64)
    # Left out while empty, so projects without areas stay readable by version 1.1.
    areas: list[Area] = Field(default_factory=list, max_length=32, exclude_if=lambda v: not v)

    @field_validator('parts', mode='before')
    @classmethod
    def room(cls, parts):
        if isinstance(parts, list) and len(parts) > MAX_PARTS:
            raise ValueError(f'A project holds at most {MAX_PARTS} components')
        return parts

    @field_validator('areas')
    @classmethod
    def distinct_areas(cls, areas):
        if len({a.name for a in areas}) != len(areas):
            raise ValueError('Area names must be different')
        return areas

    @field_validator('analysis_settings')
    @classmethod
    def bounded_analysis_settings(cls, settings):
        if any(not key.isascii() or not key.replace('_', '').isalnum() or len(key) > 32
               for key in settings):
            raise ValueError('Invalid analysis name')
        if any('wav' in options for options in settings.values()):
            raise ValueError('Attach audio through the audio source workflow')
        if len(json.dumps(settings, allow_nan=False).encode()) > 32768:
            raise ValueError('Analysis settings exceed size limit')
        return settings

    @model_validator(mode='after')
    def unique(self):
        if set(self.layouts) - {'breadboard','perfboard','stripboard','turretboard'}:
            raise ValueError('Unknown layout kind')
        if set(self.live) - set('op ac tran fft power energy impedance headroom audio zout dc'.split()):
            raise ValueError('Unknown live analysis')
        if len(set(p.id for p in self.parts)) != len(self.parts):
            raise ValueError('Duplicate ID')
        return self

    def nodes(self):
        return sorted({n for p in self.parts for n in p.pins()} - {'0'})

    def floating_nodes(self):
        """Nodes without a DC path to ground, after rejecting shorted parts and ideal loops."""
        connected = {'0'}
        groups = {n:{n} for n in self.nodes()+['0']}
        edges = []
        for p in self.parts:
            kind = p.id[0]
            if len(set(p.pins())) == 1:
                raise ValueError(f'{p.id}: shorted terminals')
            if kind in 'VL':
                if p.a in groups[p.b]:
                    raise ValueError(f'{p.id}: loop of ideal voltage sources or inductors')
                merged = groups[p.a] | groups[p.b]
                for n in merged:
                    groups[n] = merged
            if kind == 'X':
                edges.extend(subcircuit(p)[1])
            elif kind in 'YGN':
                edges.extend(audio_parts.edges(p))
            elif kind in 'RLVDQP':
                edges.append(set(p.pins()))
            elif kind in 'JMT':
                edges.append({p.a,p.c})
            elif kind == 'U':
                edges.append({p.c,'0'})
            elif kind == 'A':
                # The behavioral input bias paths and output stages are
                # referenced to the explicit negative supply, with a rail load.
                low = layout_nets(p)[1]
                edges.extend({net,low} for net in p.pins() if net != low)
            elif kind == 'W':
                pins = p.pins()
                if chips.base(p.model) in chips.CATALOG:
                    ground = pins[chips.CATALOG[chips.base(p.model)]['ground']]
                    edges.extend({net, ground} for net in pins if net != ground)
                elif p.model.lower() == 'that2180':
                    # Input and control pins return to the ground pin; OUT only sinks a current.
                    edges.extend({pins[n],pins[5]} for n in range(4))
                else:
                    edges.extend(({pins[8],pins[1]},{pins[4],pins[1]},{pins[3],pins[5]},{pins[6],pins[7]}))
            elif kind == 'S':
                edges.extend({a,b} for _,a,b,_ in switch_contacts(p))
            elif kind == 'F':
                edges.extend(({p.a,p.b},{p.c,p.d}))
            elif kind == 'H':
                if tubes.is_pentode(p.model):
                    edges.extend(({p.a,p.e},{p.c,p.e},{p.f,p.g}))
                else:
                    edges.extend(({p.a,p.c},{p.f,p.h},{p.d,p.i},{p.e,p.i}))
            # Connector contacts are separate external ports, not DC links.
        for _ in edges:
            before = len(connected)
            for edge in edges:
                if connected & edge:
                    connected.update(edge)
            if before == len(connected):
                break
        return sorted(set(self.nodes()) - connected)

    def validate_network(self):
        floating = self.floating_nodes()
        if not self.nodes() or floating:
            raise ValueError('Missing ground or floating DC nodes: '+', '.join(floating))
        if not any(p.id[0] in 'VIG' for p in self.parts):
            raise ValueError('Missing source')

def lowpass():
    return Circuit(parts=[Part(id=i,a=a,b=b,value=v,x=x,y=y,vertical=t)
        for i,a,b,v,x,y,t in [('V1','vin','0',1,160,240,True),
        ('R1','vin','out',10000,320,160,False),('C1','out','0',1e-7,480,240,True)]])
