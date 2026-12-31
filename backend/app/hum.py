"""Hum from the supply, real ground wiring, chassis, protective earth and nearby cables.

The schematic keeps one ideal ground. Here net 0 is split into points joined by
copper wires, chassis are separate conductors and the netlist node 0 is the
building's earth. Mains sources run together with the signal until the hum is
steady. See docs/HUM_AND_GROUNDING.md for the reasoning and the limits.
"""
from concurrent.futures import ThreadPoolExecutor
import math
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field, ValidationError

from .audio_parts import rest, stimulus
from .cables import coupling
from .grid import Grid, Wave
from .models import component, subcircuit
from .spice import check_cancel, run_deck
from .stray import AXES, Pickup, Ring, Transformer, flux

COPPER_OHM_M = 1.72e-8  # 20 °C
MU0 = 4e-7*math.pi
SHORT = 1e-7            # stands for a connection without resistance
CYCLES = 10             # mains cycles in each measuring window
HARMONICS = 20
WIRES_EXAMINED = 16  # equal wires in a chain carry equal drops: a short list would pick at random
QUIET = 1e-9            # volts; below this a result says nothing
# Tried in order. Tighter current tolerances stall on rectifiers with ampere pulses.
SOLVERS = ('reltol=1e-5 abstol=1e-9 vntol=1e-7 method=gear', 'reltol=1e-5 abstol=1e-9 vntol=1e-7',
           'reltol=1e-4 abstol=1e-8 vntol=1e-6 method=gear')
PATIENCE = 60  # seconds for one run: long quiet transients on a busy computer
NAME = r'^[a-z][a-z0-9_]{0,23}$'
TERMINAL = r'^[A-Z][1-9][0-9]{0,5}\.[a-z]$'
BOARDS = ('turretboard', 'perfboard')


class Strict(BaseModel):
    model_config = ConfigDict(extra='forbid', allow_inf_nan=False)


class Mains(Strict):
    rms: float = Field(gt=0, le=1000)
    phase: float = Field(default=0, ge=-360, le=360)


class Wire(Strict):
    a: str = Field(pattern=NAME)
    b: str = Field(pattern=NAME)
    length_mm: float = Field(gt=0, le=100000)
    area_mm2: float = Field(default=.5, ge=.01, le=100)
    # A measured or published resistance, such as a cable shield, replaces the copper formula.
    ohms: float | None = Field(default=None, gt=0, le=1e6)

    def resistance(self):
        return self.ohms or COPPER_OHM_M*self.length_mm*1e-3/(self.area_mm2*1e-6)

    def inductance(self):
        """Partial inductance of a straight round wire; its return path is not included."""
        length, radius = self.length_mm*1e-3, math.sqrt(self.area_mm2*1e-6/math.pi)
        return MU0*length/(2*math.pi)*max(math.log(2*length/radius)-.75, .25)


class Chassis(Strict):
    metal: bool = True
    mains_powered: bool = True
    protection: Literal['earth', 'insulated', 'none'] = 'earth'
    earth_ohms: float = Field(default=.1, gt=0, le=1e6)
    # Between this chassis' earth contact and the common earth. None means unknown.
    earth_volts: float | None = Field(default=None, ge=0, le=100)
    leakage_ma: float | None = Field(default=None, ge=0, le=100)


class Join(Strict):
    point: str = Field(pattern=NAME)
    chassis: str = Field(pattern=NAME)
    ohms: float = Field(default=0, ge=0, le=1e9)
    farads: float = Field(default=0, ge=0, le=1)


class Bond(Strict):
    a: str = Field(pattern=NAME)
    b: str = Field(pattern=NAME)
    ohms: float = Field(default=.01, gt=0, le=1e6)


class BoardWiring(Strict):
    kind: Literal['turretboard', 'perfboard']
    area_mm2: float = Field(default=.5, ge=.01, le=100)


class Signal(Strict):
    source: str = Field(pattern=r'^[VIG][1-9][0-9]{0,5}$')
    amplitude: float = Field(gt=0, le=1000)


class Heater(Strict):
    """The heater supply, which the schematic does not contain. Its wires run side by side."""
    rms: float = Field(default=6.3, gt=0, le=100)
    amps: float = Field(gt=0, le=50)
    spacing_mm: float = Field(default=2.5, gt=0, le=1000)
    pitch_mm: float | None = Field(default=None, ge=2, le=1000)  # one full turn; None is not twisted
    area_mm2: float = Field(default=.75, ge=.01, le=100)
    reference: Literal['centre', 'resistors', 'side'] = 'centre'
    point: str = Field(pattern=NAME)


class Shield(Strict):
    """Connected at one end. It stops the electric field, the magnetic one only as the return wire."""
    point: str = Field(pattern=NAME)
    farads_per_m: float = Field(default=1e-10, gt=0, le=1e-8)
    carries_return: bool = True


class Cable(Strict):
    """A stretch where the wire that reaches one terminal runs beside a disturbing one."""
    end: str = Field(pattern=TERMINAL)
    beside: str = Field(pattern=f'{TERMINAL}|^heater$')
    length_mm: float = Field(gt=0, le=10000)
    distance_mm: float = Field(gt=0, le=10000)      # between wire centres
    return_mm: float = Field(default=10, gt=0, le=10000)
    beside_return_mm: float = Field(default=10, gt=0, le=10000)
    ground: str | None = Field(default=None, pattern=NAME)
    area_mm2: float = Field(default=.25, ge=.01, le=100)
    chassis: str | None = Field(default=None, pattern=NAME)
    height_mm: float | None = Field(default=None, gt=0, le=1000)
    shield: Shield | None = None


class Trace(Strict):
    """What the output looks like: the signal of this run and how much of it to show."""
    source: str | None = Field(default=None, pattern=r'^[VIG][1-9][0-9]{0,5}$')
    amplitude: float = Field(default=0, ge=0, le=1000)
    frequency: float = Field(default=1000, ge=1, le=20000)
    seconds: float = Field(default=.06, gt=0, le=.2)


class Assembly(Strict):
    """What the schematic does not say about the ground."""
    frequency: Literal[50, 60] = 50
    mains: dict[str, Mains] = Field(default_factory=dict, max_length=8)
    board: BoardWiring | None = None
    wires: list[Wire] = Field(default_factory=list, max_length=128)
    terminals: dict[str, str] = Field(default_factory=dict, max_length=4500)
    chassis: dict[str, Chassis] = Field(default_factory=dict, max_length=8)
    joins: list[Join] = Field(default_factory=list, max_length=32)
    bonds: list[Bond] = Field(default_factory=list, max_length=16)
    reference: str | None = Field(default=None, pattern=NAME)
    heater: Heater | None = None
    cables: list[Cable] = Field(default_factory=list, max_length=8)
    signal: Signal | None = None
    # The mains as it is. It also sets the frequency. None is a perfect sine.
    grid: Grid | None = None
    transformers: list[Transformer] = Field(default_factory=list, max_length=8)
    pickups: list[Pickup] = Field(default_factory=list, max_length=8)
    # Effects left out of the calculation, as if they did not exist.
    without: list[Literal['level', 'harmonics', 'fluctuation', 'tone', 'ground_wiring', 'earth_loop', 'cables',
                          'transformers']] = Field(default_factory=list, max_length=8)
    trace: Trace | None = None


def assembly(options):
    try:
        return Assembly.model_validate(options)
    except ValidationError as error:
        first = error.errors()[0]
        raise ValueError(f"Ground wiring, {'.'.join(map(str, first['loc'])) or 'data'}: {first['msg']}") from None


def grounded(circuit):
    """Terminals the schematic connects to net 0, with the reference of an ideal op amp."""
    found = [f'{p.id}.{k}' for p in circuit.parts for k, net in p.terminal_items() if net == '0']
    return found+[p.id+'.ref' for p in circuit.parts if p.id[0] == 'U']


def board_ground(circuit, wiring):
    """Points and wires of net 0 on a built board. Lengths are straight lines between holes."""
    from .physical.connectivity import Conductors, contacts
    layout = circuit.layouts.get(wiring.kind)
    if not layout:
        raise ValueError('Generate this board first, or enter the ground wires by hand')
    graph, where = Conductors(layout), contacts(layout)
    expected = {f'{p.id}.{k}' for p in circuit.parts for k, net in p.terminal_items() if net == '0'}
    roots = {graph.root(where[t]) for t in expected if t in where}
    terminals = {t: where[t].lower() for t in expected if t in where}
    wires = []
    for a, b in [*layout['jumpers'], *layout['solders']]:
        if graph.root(a) in roots:
            length = math.dist(layout['holes'][a], layout['holes'][b])*layout['pitch_mm']
            wires.append(Wire(a=a.lower(), b=b.lower(), length_mm=max(length, .1), area_mm2=wiring.area_mm2))
    return terminals, wires


def reach(start, edges):
    seen, queue = {start}, [start]
    while queue:
        here = queue.pop()
        for a, b in edges:
            for x, y in ((a, b), (b, a)):
                if x == here and y not in seen:
                    seen.add(y)
                    queue.append(y)
    return seen


class Network:
    """The checked ground of one circuit, ready to be written as a netlist."""

    def __init__(self, circuit, options, probe):
        self.circuit, self.probe = circuit, probe
        self.setup = s = assembly(options)
        if probe not in circuit.nodes():
            raise ValueError('Invalid probe')
        circuit.validate_network()
        sources = {p.id: p for p in circuit.parts if p.id[0] in 'VIG'}
        for name in s.mains:
            if name not in sources or name[0] != 'V':
                raise ValueError(f'{name}: a mains supply must be a voltage source of the circuit')
        if s.signal and (s.signal.source not in sources or s.signal.source in s.mains):
            raise ValueError('The signal needs a source that is not the mains')
        for name, box in s.chassis.items():
            if box.metal and box.mains_powered and box.protection == 'none':
                raise ValueError(f'Danger: metal chassis {name} has no protective earth. Connect it before looking for hum')
        if s.grid:
            s.frequency = s.grid.frequency
        if 'cables' in s.without:
            s.cables = []
        if 'transformers' in s.without:
            s.pickups = []
        self.wave = Wave(s.frequency, s.grid, s.without)
        self.wires = list(s.wires)
        self.terminals = {}
        if s.board:
            self.terminals, wires = board_ground(circuit, s.board)
            self.wires = wires+self.wires
        self.terminals.update(s.terminals)
        self.check()
        self.loops = self.fluxes()

    def check(self):
        s, needed = self.setup, grounded(self.circuit)
        unknown = sorted(set(self.terminals)-set(needed))
        if unknown:
            raise ValueError(f"Not a ground terminal: {', '.join(unknown[:8])}")
        points = set(self.terminals.values()) | {p for w in self.wires for p in (w.a, w.b)}
        self.reference = s.reference or self.output_return()
        if self.reference not in points:
            raise ValueError('Choose the ground point the output is measured from')
        self.assumed = []
        for t in needed:
            if t not in self.terminals and t.endswith('.ref'):
                self.terminals[t] = self.reference
                self.assumed.append(t)
        missing = [t for t in needed if t not in self.terminals]
        if missing:
            raise ValueError(f"Choose a ground point for: {', '.join(missing[:8])}")
        for j in s.joins:
            if j.point not in points or j.chassis not in s.chassis:
                raise ValueError('A chassis connection names an unknown point or chassis')
        if any(n not in s.chassis for b in s.bonds for n in (b.a, b.b)):
            raise ValueError('A chassis connection names an unknown point or chassis')
        for part in self.circuit.parts:
            if part.id[0] == 'X' and any('0' in line.split()[1:-1] for line in subcircuit(part)[0][1:-2]):
                raise ValueError(f'{part.id}: this macro has an internal ground, which cannot be placed')
        edges = [(w.a, w.b) for w in self.wires]+[(j.point, '#'+j.chassis) for j in s.joins]
        edges += [('#'+b.a, '#'+b.b) for b in s.bonds]
        edges += [('#'+n, '#') for n, box in s.chassis.items() if box.protection == 'earth']
        joined = reach(self.reference, edges)
        apart = sorted(points-joined)
        if apart:
            raise ValueError(f"No ground wire reaches: {', '.join(apart[:8])}")
        self.couplings = [self.coupled(c, points) for c in s.cables]
        # Without any path to earth one point is the reference: no current flows in it.
        self.floating = '#' not in joined
        self.idle = [n for n in s.chassis if '#'+n not in reach('#', edges) | joined]
        if any(c.chassis in self.idle for c in s.cables):
            raise ValueError('Connect the chassis under a cable to ground or earth first')

    def coupled(self, cable, points):
        """Capacitances and mutual inductance of one stretch, after checking that it can exist."""
        s = self.setup
        nets = {f'{p.id}.{k}': net for p in self.circuit.parts for k, net in p.terminal_items()}
        heater = s.heater if cable.beside == 'heater' else None
        for t in [cable.end]+([] if cable.beside == 'heater' else [cable.beside]):
            if nets.get(t, '0') == '0':
                raise ValueError(f'Cable to {cable.end}: {t} is not a terminal with a signal or a supply')
        if cable.beside == 'heater' and not heater:
            raise ValueError(f'Cable to {cable.end}: describe the heater supply first')
        if nets[cable.end] == nets.get(cable.beside):
            raise ValueError(f'Cable to {cable.end}: both wires belong to the same net')
        named = [cable.ground, cable.shield and cable.shield.point, heater and heater.point]
        if any(p and p not in points for p in named):
            raise ValueError(f'Cable to {cable.end}: unknown ground point')
        if (cable.chassis is None) != (cable.height_mm is None):
            raise ValueError(f'Cable to {cable.end}: give both the chassis and the height above it')
        if cable.chassis and not (cable.chassis in s.chassis and s.chassis[cable.chassis].metal):
            raise ValueError(f'Cable to {cable.end}: the height needs a metal chassis')
        spacing = heater.spacing_mm if heater else cable.beside_return_mm
        own = math.sqrt(cable.area_mm2/math.pi)
        other = math.sqrt(heater.area_mm2/math.pi) if heater else own
        lowest = cable.height_mm and cable.height_mm-(spacing/2 if heater and heater.pitch_mm else 0)
        if (cable.distance_mm <= own+other or cable.return_mm <= 2*own or spacing <= 2*other
                or lowest is not None and lowest <= max(own, other)):
            raise ValueError(f'Cable to {cable.end}: the wires would touch')
        between, plane, henries = coupling(
            *(1e-3*x for x in (cable.length_mm, cable.distance_mm, cable.return_mm, spacing)),
            [1e-3*x for x in (own, own, other, other)], pitch=heater and heater.pitch_mm and heater.pitch_mm*1e-3,
            height=cable.height_mm and cable.height_mm*1e-3)
        if cable.shield and cable.shield.carries_return:
            henries = 0.
        return between, plane, henries

    def fluxes(self):
        """RMS webers through each loop from all transformers together."""
        s = self.setup
        if s.pickups and not s.transformers:
            raise ValueError('Add the transformer whose field reaches the loop')
        nets = {f'{p.id}.{k}': net for p in self.circuit.parts for k, net in p.terminal_items()}
        for p in s.pickups:
            if nets.get(p.end, '0') == '0':
                raise ValueError(f'Loop at {p.end}: this is not a terminal with a signal or a supply')
        return [flux(s.transformers, p) for p in s.pickups]

    def output_return(self):
        """Ground of the part that listens to the probe; a source hides the hum on its own ground."""
        for p in sorted(self.circuit.parts, key=lambda p: p.id[0] in 'VIG'):
            nets = dict(p.terminal_items())
            key = next((k for k, n in nets.items() if n == '0' and f'{p.id}.{k}' in self.terminals), None)
            if key and self.probe in nets.values():
                return self.terminals[f'{p.id}.{key}']
        return next(iter(self.terminals.values()), None)

    def unknown(self):
        """Causes left out because the user has not given the data. They are not zero."""
        s = self.setup
        found = [f'{n}: voltage between earths not entered' for n, box in s.chassis.items()
                 if box.protection == 'earth' and box.earth_volts is None and len(s.chassis) > 1]
        found += [f'{n}: leakage current not entered' for n, box in s.chassis.items()
                  if box.protection == 'insulated' and box.mains_powered and box.leakage_ma is None]
        if s.pickups and any(t.microtesla is None for t in s.transformers):
            found.append('Transformer field not entered: the result is for 1 µT at the stated distance')
        return found+[f'{t}: ground point assumed at the output' for t in self.assumed]

    def netlist(self, start, perfect=(), earth=True, signal=False, solver=SOLVERS[0],
                cables='CLF', skip=None, bare=None, pure=False, trace=None):
        """`perfect` lists the wires taken as ideal. `earth` includes voltages between earths and leakage.
        `cables` keeps their capacitance (C), induced voltage (L) and the transformer field (F); `skip` leaves
        one stretch out and `bare` one loop. `pure` is a perfect mains."""
        s, f = self.setup, self.setup.frequency
        wave = Wave(f) if pure else self.wave
        if 'ground_wiring' in s.without:
            perfect = range(len(self.wires))
        earth = earth and 'earth_loop' not in s.without
        # The ends of an ideal wire are one node, so that no leftover resistance counts as hum.
        same = {}

        def at(point):
            while point in same:
                point = same[point]
            return '_g_'+point

        for i in perfect:
            a, b = at(self.wires[i].a)[3:], at(self.wires[i].b)[3:]
            if a != b:
                same[a] = b
        lines = ['TAPE Circuit Lab hum']
        ends, coupled = self.cabling(at, cables, skip, bare, wave)
        lines += coupled
        for part in self.circuit.parts:
            moved = {k: at(self.terminals[f'{part.id}.{k}'])
                     for k, net in part.terminal_items() if net == '0'}
            moved.update((t.split('.')[1], node) for t, node in ends.items() if t.split('.')[0] == part.id)
            p = part.model_copy(update=moved)
            if p.id[0] == 'U':
                lines.append(f"E{p.id} {p.c} {at(self.terminals[p.id+'.ref'])} {p.a} {p.b} {p.value:.17g}")
                continue
            if p.id[0] not in 'VI':
                lines.extend(component(p))
                if p.id[0] != 'G':
                    continue
            name, plus, minus = stimulus(p)
            if p.id in s.mains:
                supply = s.mains[p.id]
                # A slow rise keeps transformer cores and capacitors free of a switch-on offset.
                lines.append(f'Bmains{p.id} {plus} {minus} V=min(time/0.1,1)*'
                             +wave.volts(supply.rms*math.sqrt(2), supply.phase))
            elif trace and p.id == trace.source:
                lines.append(f'{name} {plus} {minus} SIN({rest(p):.17g} {trace.amplitude:.17g} {trace.frequency:.17g})')
            elif signal and p.id == s.signal.source:
                lines.append(f'{name} {plus} {minus} SIN({rest(p):.17g} {s.signal.amplitude:.17g} {self.tone:.17g})')
            else:
                lines.append(f'{name} {plus} {minus} DC {rest(p):.17g}')
        for i, w in enumerate(self.wires):
            if at(w.a) != at(w.b):
                lines += [f'Rground{i} {at(w.a)} _m_{i} {w.resistance():.17g}',
                          f'Lground{i} _m_{i} {at(w.b)} {w.inductance():.17g}']
        for n, box in s.chassis.items():
            if n in self.idle:
                continue
            if box.protection == 'earth':
                volts = (box.earth_volts or 0)*math.sqrt(2) if earth else 0
                lines += [f'Rearth{n} _box_{n} _pe_{n} {box.earth_ohms:.17g}', f'Vearth{n} _pe_{n} 0 SIN(0 {volts:.17g} {f})']
            elif box.leakage_ma and earth:
                lines.append(f'Ileak{n} 0 _box_{n} SIN(0 {box.leakage_ma*1e-3*math.sqrt(2):.17g} {f})')
        for i, j in enumerate(s.joins):
            lines.append(f'Rjoin{i} {at(j.point)} _box_{j.chassis} {j.ohms or SHORT:.17g}')
            if j.farads:
                lines.append(f'Cjoin{i} {at(j.point)} _box_{j.chassis} {j.farads:.17g}')
        lines += [f'Rbond{i} _box_{b.a} _box_{b.b} {b.ohms:.17g}' for i, b in enumerate(s.bonds)
                  if b.a not in self.idle]
        if self.floating:
            lines.append(f'Rreference {at(self.reference)} 0 {SHORT:.17g}')
        step, stop = 1/(400*f), start+2*CYCLES/f
        if trace:
            step, stop = min(step, 1/(40*trace.frequency)), start+trace.seconds
        drops = ' '.join(f'v({at(w.a)},{at(w.b)})' for w in self.wires)
        return '\n'.join(lines+['.options '+solver, '.control', 'set wr_singlescale',
                                'set numdgt=15', f'tran {step:.17g} {stop:.17g} {start:.17g} {step:.17g}',
                                f'wrdata data v({self.probe},{at(self.reference)}) {drops}', 'quit', '.endc', '.end', ''])

    def cabling(self, at, cables, skip, bare, wave):
        """Netlist lines of the coupled stretches and the node each wire reaches its terminal with."""
        s, f, ends, lines = self.setup, self.setup.frequency, {}, []
        nets = {f'{p.id}.{k}': net for p in self.circuit.parts for k, net in p.terminal_items()}
        used = [(i, c) for i, c in enumerate(s.cables) if cables and i != skip]
        heater = s.heater
        if heater and any(c.beside == 'heater' for _, c in used):
            tie, peak = at(heater.point), heater.rms*math.sqrt(2)
            if heater.reference == 'resistors':
                lines += [f'Bheater _h_go _h_back V={wave.volts(peak)}', f'Rheater1 _h_go {tie} 100',
                          f'Rheater2 _h_back {tie} 100']
            else:
                share = .5 if heater.reference == 'centre' else 1
                lines.append(f'Bheater1 _h_go {tie} V={wave.volts(share*peak)}')
                lines.append(f'Bheater2 {tie} _h_back V={wave.volts((1-share)*peak)}')
        for i, c in used:
            between, plane, henries = self.couplings[i]
            before = ends.get(c.end, nets[c.end])
            if 'L' in cables and henries:
                ends[c.end] = after = f'_c_{i}'
                if c.beside == 'heater':
                    volts = 2*math.pi*f*henries*heater.amps*math.sqrt(2)
                    lines.append(f'Binduced{i} {after} {before} V={wave.volts(-volts, slope=True)}')
                else:
                    # The current of the other wire, differentiated by an inductor of its own.
                    start = ends.get(c.beside, nets[c.beside])
                    ends[c.beside] = f'_i_{i}'
                    lines += [f'Vsense{i} {start} _i_{i} 0', f'Fsense{i} 0 _d_{i} Vsense{i} 1',
                              f'Lsense{i} _d_{i} 0 1e-6', f'Rsense{i} _d_{i} 0 1',
                              f'Einduced{i} {after} {before} _d_{i} 0 {-henries*1e6:.17g}']
            if 'C' in cables:
                ground = at(c.ground or self.reference)
                other = ('_h_go', '_h_back') if c.beside == 'heater' else (nets[c.beside], ground)
                inside = nets[c.end]
                nodes = [at(c.shield.point) if c.shield else inside, ground, *other]
                found = [(nodes[a], nodes[b], between[a, b]) for a in range(4) for b in range(a)]
                if c.chassis:
                    found += [(node, '_box_'+c.chassis, g) for node, g in zip(nodes, plane)]
                if c.shield:
                    found.append((inside, nodes[0], c.shield.farads_per_m*c.length_mm*1e-3))
                lines += [f'Ccable{i}_{k} {a} {b} {value:.17g}' for k, (a, b, value) in enumerate(found)
                          if a != b and value > 0]
        if 'F' in cables:
            for i, (p, webers) in enumerate(zip(s.pickups, self.loops)):
                if i != bare and webers:
                    # The flux is the integral of the mains voltage, so the loop repeats its shape.
                    before, ends[p.end] = ends.get(p.end, nets[p.end]), f'_l_{i}'
                    lines.append(f'Bfield{i} _l_{i} {before} V={wave.volts(-2*math.pi*f*webers*math.sqrt(2))}')
        return ends, lines

    @property
    def tone(self):
        """A test tone with whole cycles in a window, where the Hann window cancels its trace on the
        nearest harmonic and on the noise lines: that takes two bins or more, a tenth of the mains each."""
        return self.setup.frequency*20.3


def lines_of(times, values, frequency, wanted, flat=False):
    """Complex RMS amplitudes at `wanted` multiples of the mains over whole cycles, without slow drift.

    `flat` weighs all samples alike: lines a tenth of the mains apart then stay separate."""
    import numpy as np
    count = 400*CYCLES
    t = times[0]+np.arange(count)/(400*frequency)
    y = np.interp(t, times, values)
    window = np.ones(count) if flat else np.hanning(count+1)[:-1]
    ramp = np.linspace(-1, 1, count)
    # A straight line would take part of the slow lines `flat` is there to separate.
    y = y-y.mean() if flat else y-np.polyval(np.polyfit(ramp, y, 1), ramp)
    phase = np.exp(-2j*np.pi*frequency*np.outer(wanted, t))
    return (phase*window*y).sum(axis=1)*math.sqrt(2)/window.sum()


def rms(phasors):
    return math.sqrt(sum(abs(x)**2 for x in phasors))


def solve(network, cancel, start, **changes):
    for solver in SOLVERS:
        try:
            return run_deck(network.netlist(start, solver=solver, **changes), cancel, PATIENCE)[0]
        except ValueError as error:
            if solver == SOLVERS[-1] or not str(error).startswith('ngspice did not converge'):
                raise


def measure(network, cancel, start=1., **changes):
    """Hum phasors once two consecutive windows agree. The circuit is given more time until they do."""
    import numpy as np
    f, orders = network.setup.frequency, np.arange(1, HARMONICS+1)
    while True:
        data = np.array(solve(network, cancel, start, **changes)).T
        half = start+CYCLES/f
        first, last = data[0] <= half*(1+1e-9), data[0] >= half*(1-1e-9)
        early = lines_of(data[0][first], data[1][first], f, orders)
        late = lines_of(data[0][last], data[1][last], f, orders)
        between = rms(lines_of(data[0][last], data[1][last], f, orders+.5))
        steady = rms(late-early) <= max(.02*rms(late), 3*between, QUIET)
        if steady or start >= 4:
            break
        start *= 2
    drops = [rms(lines_of(data[0][last], row[last], f, orders)) for row in data[2:]]
    # The fluctuation and foreign tones fall on fifths and tenths beside the harmonics.
    beside = np.array([k+x for k in range(HARMONICS) for x in (.2, .3, .7, .8)])
    foreign = 0. if network.wave.pure or changes.get('pure') else rms(
        lines_of(data[0][last], data[1][last], f, beside, flat=True))
    # What differs between two equal windows is error as well, even on the harmonics themselves.
    return dict(hum=late, noise=max(between, rms(late-early)), steady=steady, start=start, drops=drops, foreign=foreign)


def loudness(network, cancel, start):
    """The test tone at the probe, in its own run: next to volts of signal, microvolts of hum are lost."""
    import numpy as np
    data = np.array(solve(network, cancel, start, signal=True)).T
    f = network.setup.frequency
    last = data[0] >= (start+CYCLES/f)*(1-1e-9)
    return float(abs(lines_of(data[0][last], data[1][last], f, [network.tone/f])[0]))


def decibel(value, reference):
    return 20*math.log10(value/reference) if value > 0 and reference > 0 else None


def quietest(setup):
    """Volts RMS in each loop as the transformers stand and with all of them turned along each axis."""
    omega = 2*math.pi*setup.frequency
    return [dict(end=p.end, volts=omega*abs(flux(setup.transformers, p)),
                 microtesla=1e6*float(math.hypot(*sum(Ring(t).field([[x*1e-3 for x in p.at]])[0]
                                                      for t in setup.transformers))),
                 axes={k: omega*abs(flux(setup.transformers, p, k)) for k in AXES}) for p in setup.pickups]


def picture(circuit, probe, options, cancel=None):
    """The output in time, once with a perfect mains and wiring and once with every effect switched on."""
    import numpy as np
    network = Network(circuit, options, probe)
    trace = network.setup.trace or Trace()
    if trace.source and (trace.source in network.setup.mains
                         or trace.source not in {p.id for p in circuit.parts if p.id[0] in 'VIG'}):
        raise ValueError('The signal needs a source that is not the mains')
    start = measure(network, cancel)['start']
    changes = [dict(perfect=range(len(network.wires)), earth=False, cables='', pure=True), dict()]
    with ThreadPoolExecutor(2) as pool:
        ideal, real = pool.map(lambda c: np.array(solve(network, cancel, start, trace=trace, **c)).T, changes)
    count = min(4000, max(400, round(trace.seconds*max(400*network.setup.frequency, 40*trace.frequency))))
    t = np.linspace(start, start+trace.seconds, count)
    both = [np.interp(t, d[0], d[1]) for d in (ideal, real)]
    noise, figures, missing = device_noise(circuit, probe, options, trace, t-start, cancel)
    if noise is not None:
        both = [both[0], both[1]+noise, noise]
    return dict(mode='family', analysis='tran', part='real', probe=probe, nodes=circuit.nodes(),
                series=['ideal', 'real', 'noise'][:len(both)], varied='conditions', sampling='interpolated',
                rows=np.vstack([t-start, *both]).T.tolist(), warnings=network.unknown()+missing, **figures)


def device_noise(circuit, probe, options, trace, times, cancel):
    """The noise of the parts at `times`: (samples, figures, warnings).

    It is the small-signal noise at the rest point, as in the noise analysis: it does not
    change with the size of the signal."""
    import numpy as np
    from .audio_parts import default_drive
    from .measurements import integrated_noise
    from .noise import AUDIO, RECORD_RATE, powered, record, silent, within
    from .spice import simulate
    # The noise analysis needs a voltage source to refer to; which one does not change the output.
    sources = [p for p in circuit.parts if p.id[0] in 'VG']
    if not sources:
        return None, {}, ['Component noise needs a voltage source: it is not in this trace']
    mains = options.get('mains') or {}
    wanted = next((p for p in sources if p.id == trace.source), None) or default_drive(
        [p for p in sources if p.id not in mains] or sources)
    found = simulate(powered(circuit, options), 'noise', probe,
                     dict(source=wanted.id, start=1, stop=RECORD_RATE/2, points_per_decade=50), cancel)
    whole = record(found['rows'], trace.seconds)
    noise = whole[np.round(times*RECORD_RATE).astype(int) % len(whole)]
    band = integrated_noise(within(found['rows'], *AUDIO))['rms_V']
    quiet = silent(circuit.parts)
    warnings = ['Some models make no noise: '+', '.join(quiet)] if quiet else []
    return noise, dict(noise_V=band, noise_from_hz=AUDIO[0], noise_to_hz=AUDIO[1]), warnings


def analyze(circuit, probe, options, cancel=None):
    network = Network(circuit, options, probe)
    s = network.setup
    everything = range(len(network.wires))
    full = measure(network, cancel)
    check_cancel(cancel)
    moving = any((box.earth_volts if box.protection == 'earth' else box.leakage_ma) for box in s.chassis.values())
    ranked = sorted((i for i in everything if full['drops'][i] > 0), key=lambda i: -full['drops'][i])[:WIRES_EXAMINED]
    # Effects come back one after another: the differences add up to the total, phase included.
    change = dict(perfect=everything, earth=False, cables='', pure=True)
    steps = [('supply', dict(change))]
    if not network.wave.ideal:
        change.pop('pure')
        steps.append(('mains_quality', dict(change)))
    change.pop('perfect')
    steps.append(('ground_wiring', dict(change)))
    change.pop('earth')
    steps.append(('earth_loop', dict(change) if moving else None))
    if s.cables:
        steps += [('cable_capacitance', dict(change, cables='C')), ('cable_induction', dict(change, cables='CL'))]
    if s.pickups:
        steps.append(('transformer_field', dict(change, cables='CLF')))
    # The last step has everything, which has been computed.
    last = max(i for i, (_, c) in enumerate(steps) if c is not None)
    changes = [c for i, (_, c) in enumerate(steps) if c is not None and i != last]
    singles = [dict(perfect=(i,)) for i in ranked]+[dict(skip=i) for i in range(len(s.cables))]
    singles += [dict(bare=i) for i in range(len(s.pickups))]

    with ThreadPoolExecutor(4) as pool:
        tone = pool.submit(loudness, network, cancel, full['start']) if s.signal else None
        runs = list(pool.map(lambda c: measure(network, cancel, full['start'], **c), changes+singles))
        signal = tone.result() if tone else None
    done, alone = iter(runs[:len(changes)]), runs[len(changes):]
    levels = []
    for i, (_, c) in enumerate(steps):
        levels.append(levels[-1] if c is None else full['hum'] if i == last else next(done)['hum'])
    without, bare = alone[:len(ranked)], alone[len(ranked):len(ranked)+len(s.cables)]
    still = alone[len(ranked)+len(s.cables):]
    total, noise = rms(full['hum']), max(QUIET, *(r['noise'] for r in [full, *runs]))

    def cause(name, phasors, **more):
        size = rms(phasors)
        return dict(cause=name, rms_V=size, resolved=size > 3*noise, **more)

    causes = [cause(name, levels[i]-(levels[i-1] if i else 0)) for i, (name, _) in enumerate(steps)]
    wires = []
    for i, run in zip(ranked, without):
        w = network.wires[i]
        wires.append(cause('wire', full['hum']-run['hum'], a=w.a, b=w.b, length_mm=w.length_mm,
                           ohms=w.resistance(), drop_V=full['drops'][i], without_V=rms(run['hum'])))
    cables = [cause('cable', full['hum']-r['hum'], end=c.end, beside=c.beside, without_V=rms(r['hum']),
                    farads=float(between[0, 2]+between[0, 3]), henries=float(henries))
              for c, r, (between, _, henries) in zip(s.cables, bare, network.couplings)]
    fields = [cause('field', full['hum']-r['hum'], without_V=rms(r['hum']), **found)
              for r, found in zip(still, quietest(s))]
    warnings = network.unknown()
    if not all(r['steady'] for r in [full, *runs]):
        warnings.append('The hum had not settled: slow supply filters need a longer simulation')
    return dict(mode='hum', probe=probe, reference=network.reference, frequency=s.frequency, hum_V=total,
                numerical_floor_V=noise, resolved=total > 3*noise, other_V=full['foreign'],
                signal_V=signal,
                hum_dB=decibel(total, signal) if signal else None,
                rows=[[s.frequency*(n+1), float(abs(x))] for n, x in enumerate(full['hum'])],
                causes=sorted(causes, key=lambda c: -c['rms_V']), wires=sorted(wires, key=lambda c: -c['rms_V']),
                cables=sorted(cables, key=lambda c: -c['rms_V']),
                fields=sorted(fields, key=lambda c: -c['rms_V']), points=sorted({*network.terminals.values(), *(p for w in network.wires for p in (w.a, w.b))}),
                warnings=warnings)
