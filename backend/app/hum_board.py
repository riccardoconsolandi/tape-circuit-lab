"""Hum caused by where the parts sit on a board, and a search for better places.

The circuit is solved once with ideal connections: voltages and currents at the mains
harmonics, then the small-signal effect at the output of a current into every net and of
a voltage in series with every terminal. A placement only changes capacitance, induction
and copper resistance, so each one is judged without another simulation.
See docs/HUM_AND_GROUNDING.md for the limits.
"""
from copy import deepcopy
import math
import random
import time
from typing import Literal

import numpy as np
from pydantic import Field, ValidationError

from .audio_parts import rest, stimulus
from .board_fields import Copper
from .grid import Grid, Wave
from .hum import CYCLES, HARMONICS, NAME, PATIENCE, SOLVERS, Mains, Strict, lines_of, rms
from .models import component, subcircuit
from .physical import execute
from .physical.boards import definition
from .physical.connectivity import intended
from .physical.placement import box, overlap, placement, validate
from .physical.routing import cost, route
from .spice import check_cancel, run_deck
from .stray import AXES, Ring, Transformer

SETTLED = .02
LENGTH_WEIGHT = .002  # a tie between placements goes to the shorter wires


class Request(Strict):
    kind: Literal['breadboard', 'perfboard', 'stripboard', 'turretboard']
    frequency: Literal[50, 60] = 50
    mains: dict[str, Mains] = Field(default_factory=dict, max_length=8)
    grid: Grid | None = None  # its fluctuation and foreign tone do not matter for positions
    transformers: list[Transformer] = Field(default_factory=list, max_length=8)
    search: bool = False
    seconds: float = Field(default=20, ge=1, le=60)
    grow: bool = False  # a turret board may get more columns
    seed: int = Field(default=1, ge=0, le=10**6)


def request(options):
    try:
        found = Request.model_validate(options)
        if found.grid:
            found.frequency = found.grid.frequency
        return found
    except ValidationError as error:
        first = error.errors()[0]
        raise ValueError(f"Board hum, {'.'.join(map(str, first['loc'])) or 'data'}: {first['msg']}") from None


class Response:
    """What the circuit does with a disturbance at each net and terminal."""

    def __init__(self, circuit, probe, setup, cancel=None):
        if probe not in circuit.nodes():
            raise ValueError('Invalid probe')
        circuit.validate_network()
        sources = {p.id for p in circuit.parts if p.id[0] == 'V'}
        for name in setup.mains:
            if name not in sources:
                raise ValueError(f'{name}: a mains supply must be a voltage source of the circuit')
        if not setup.mains:
            raise ValueError('Choose which sources are the mains supply first')
        self.circuit, self.setup, self.cancel = circuit, setup, cancel
        self.wave = Wave(setup.frequency, setup.grid, ('fluctuation', 'tone'))
        self.terminals = [f'{p.id}.{k}' for p in circuit.parts for k, _ in p.terminal_items()]
        self.nets = sorted({n for p in circuit.parts for _, n in p.terminal_items()} - {'0'})
        self.seen = self.listener(probe)
        self.operate()
        self.transfer()

    def listener(self, probe):
        """The probe is read on the part that listens to it, across its own terminals."""
        for p in sorted(self.circuit.parts, key=lambda p: p.id[0] in 'VIG'):
            nets = dict(p.terminal_items())
            if probe in nets.values() and '0' in nets.values():
                plus, minus = (next(k for k, n in nets.items() if n == want) for want in (probe, '0'))
                return f'v({self.node(p.id+"."+plus)},{self.node(p.id+"."+minus)})'
        return f'v({probe})'

    def node(self, terminal):
        return '_t'+str(self.terminals.index(terminal))

    def parts(self, supply):
        lines = []
        for part in self.circuit.parts:
            p = part.model_copy(update={k: self.node(f'{part.id}.{k}') for k, _ in part.terminal_items()})
            if p.id[0] == 'U':
                lines.append(f'E{p.id} {p.c} 0 {p.a} {p.b} {p.value:.17g}')
                continue
            if p.id[0] not in 'VI':
                lines.extend(component(p))
                if p.id[0] != 'G':
                    continue
            name, plus, minus = stimulus(p)
            lines.append(supply(p.id, plus, minus) if p.id in self.setup.mains
                         else f'{name} {plus} {minus} DC {rest(p):.17g}')
        return lines

    def wrap(self, lines, control):
        return '\n'.join(['TAPE Circuit Lab board hum', *lines, '.control', 'set wr_singlescale', 'set numdgt=15',
                          *control, 'quit', '.endc', '.end', ''])

    def operate(self):
        """Steady voltages of the nets and currents into the terminals, as phasors, and their mean."""
        f = self.setup.frequency

        def supply(name, plus, minus):
            m = self.setup.mains[name]
            return f'Bmains{name} {plus} {minus} V=min(time/0.1,1)*'+self.wave.volts(m.rms*math.sqrt(2), m.phase)

        nets = dict(t for p in self.circuit.parts for t in ((f'{p.id}.{k}', n) for k, n in p.terminal_items()))
        links = [f'Vt{i} {nets[t]} {self.node(t)} 0' for i, t in enumerate(self.terminals)]
        wanted = ' '.join([self.seen]+[f'v({n})' for n in self.nets]+[f'i(vt{i})' for i in range(len(links))])
        orders, start = np.arange(1, HARMONICS+1), 1.
        while True:
            step, stop = 1/(400*f), start+2*CYCLES/f
            for solver in SOLVERS:
                try:
                    rows = run_deck(self.wrap(
                        [*self.parts(supply), *links, '.options '+solver],
                        [f'tran {step:.17g} {stop:.17g} {start:.17g} {step:.17g}', 'wrdata data '+wanted]), self.cancel, PATIENCE)[0]
                    break
                except ValueError as error:
                    if solver == SOLVERS[-1] or not str(error).startswith('ngspice did not converge'):
                        raise
            data = np.array(rows).T
            half = start+CYCLES/f
            windows = [data[0] <= half*(1+1e-9), data[0] >= half*(1-1e-9)]
            early, late = (np.array([lines_of(data[0][w], y[w], f, orders) for y in data[1:]]) for w in windows)
            if rms(late[0]-early[0]) <= max(SETTLED*rms(late[0]), 1e-9) or start >= 4:
                break
            start *= 2
        self.steady = rms(late[0]-early[0]) <= max(SETTLED*rms(late[0]), 1e-9)
        self.start, last, count = start, windows[1], len(self.nets)
        self.ripple = late[0]
        self.volts = np.vstack([late[1:1+count], np.zeros(HARMONICS)])
        self.amps = dict(zip(self.terminals, late[1+count:]))
        t = data[0][last]
        self.mean = [np.trapezoid(y[last], t)/(t[-1]-t[0]) for y in data[2:2+count]]

    def transfer(self):
        """Small-signal gain to the output. A huge inductor holds each net at its mean voltage."""
        f = self.setup.frequency
        nets = {f'{p.id}.{k}': n for p in self.circuit.parts for k, n in p.terminal_items()}
        lines = self.parts(lambda name, plus, minus: f'V{name}mains {plus} {minus} 0')
        lines += [f'Vt{i} {nets[t]} {self.node(t)} DC 0 AC 0' for i, t in enumerate(self.terminals)]
        for i, (n, mean) in enumerate(zip(self.nets, self.mean)):
            lines += [f'Vhold{i} _h{i} 0 {mean:.17g}', f'Rhold{i} _h{i} _k{i} 1', f'Lhold{i} _k{i} {n} 1e9',
                      f'Iin{i} 0 {n} DC 0 AC 0']
        names = [f'iin{i}' for i in range(len(self.nets))]+[f'vt{i}' for i in range(len(self.terminals))]
        control = []
        for name in names:
            control += [f'alter {name} ac=1', f'ac lin {HARMONICS} {f} {HARMONICS*f}', f'alter {name} ac=0']
        plots = ' '.join(f'ac{i+1}.{self.seen}' if ',' not in self.seen else
                         'ac{0}.v({1})-ac{0}.v({2})'.format(i+1, *self.seen[2:-1].split(','))
                         for i in range(len(names)))
        rows = np.array(run_deck(self.wrap([*lines, '.options reltol=1e-5 gmin=1e-15'],
                                           [*control, 'wrdata data '+plots]), self.cancel)[0]).T
        # With one common scale every complex vector takes two columns.
        gains = rows[1::2]+1j*rows[2::2]
        count = len(self.nets)
        self.by_current = np.vstack([gains[:count], np.zeros(HARMONICS)])
        # The source lowers the voltage on the side of the part.
        self.by_voltage = dict(zip(self.terminals, -gains[count:]))

    def hum(self, layout):
        """Phasors at the output added by one layout, by cause, with the pairs that matter."""
        omega = 2*math.pi*self.setup.frequency*np.arange(1, HARMONICS+1)
        copper = Copper(self.circuit, layout)
        names = [*self.nets, '0']
        farads = copper.capacitance(names)
        # Current into net i from net j, through what i does at the output.
        difference = self.volts[None]-self.volts[:, None]
        pairs = 1j*omega*farads[:, :, None]*difference*self.by_current[:, None]
        resistive, inductive, _ = copper.drops({t: self.amps[t] for t in copper.parts})
        ohmic = {t: v*self.by_voltage[t] for t, v in resistive.items()}
        induced = {t: 1j*omega*v*self.by_voltage[t] for t, v in inductive.items()}
        return dict(field=self.stray(copper, [Ring(t) for t in self.setup.transformers]),
                    capacitance=pairs.sum(axis=(0, 1)), induction=sum(induced.values()), copper=sum(ohmic.values()),
                    pairs=pairs, farads=farads, names=names, induced=induced, ohmic=ohmic)


    def stray(self, copper, rings):
        """Phasors at the output from the field of the transformers in the loops of this board."""
        if not rings:
            return np.zeros(HARMONICS, complex)
        for ring in rings:
            if ring.inside(np.array([copper.a, copper.b]).reshape(-1, 3)*1e-3):
                raise ValueError('A transformer overlaps the board: check its position')
        volts = copper.reached(lambda way: sum(ring.along([p*1e-3 for p in way], 12e-3) for ring in rings))
        # The loop voltage repeats the shape of the mains: minus the derivative of the flux.
        shape = -2*math.pi*self.setup.frequency*self.wave.phasors(range(1, HARMONICS+1))
        return shape*sum(v*self.by_voltage[t] for t, v in volts.items())


CAUSES = ('capacitance', 'induction', 'copper', 'field')


def added(found):
    return rms(sum(found[k] for k in CAUSES))


def exposure(found):
    """Worst case for a search: two disturbances that happen to cancel do not count as quiet."""
    each = found['pairs']+found['pairs'].transpose(1, 0, 2)
    size = np.sqrt((abs(each)**2).sum(axis=2))
    return size.sum()/2+rms(found['induction'])+rms(found['copper'])+rms(found['field'])


def report(response, layout, found=None):
    """The figures of one layout, ready for the interface."""
    found = found or response.hum(layout)
    names, pairs = found['names'], found['pairs']
    ranked = []
    for i in range(len(names)):
        for j in range(i):
            size = rms(pairs[i, j]+pairs[j, i])
            if size > 0:
                # The net that passes the disturbance on is named first.
                first, second = (i, j) if rms(pairs[i, j]) >= rms(pairs[j, i]) else (j, i)
                ranked.append(dict(net=names[first], beside=names[second], farads=float(found['farads'][i, j]),
                                   rms_V=size))
    ranked.sort(key=lambda r: -r['rms_V'])
    total = response.ripple+sum(found[k] for k in CAUSES)
    named = CAUSES if response.setup.transformers else CAUSES[:3]
    return dict(hum_V=rms(total), added_V=added(found), worst_V=float(exposure(found)),
                causes=sorted((dict(cause=k, rms_V=rms(found[k])) for k in named),
                              key=lambda c: -c['rms_V']),
                pairs=ranked[:6], wire_mm=wire_length(layout), rows=[[response.setup.frequency*(n+1), float(abs(x))]
                                                                     for n, x in enumerate(total)])


def turned(response, layout):
    """What each transformer adds alone, as it stands and along each axis."""
    copper = Copper(response.circuit, layout)
    return [dict(rms_V=rms(response.stray(copper, [Ring(t)])),
                 axes={k: rms(response.stray(copper, [Ring(t, k)])) for k in AXES}) for t in response.setup.transformers]


def wire_length(layout):
    holes = layout['holes']
    return layout['pitch_mm']*sum(math.dist(holes[a], holes[b]) for a, b in layout['jumpers']+layout['solders'])


class Search:
    """Annealing over places and rotations; wires are laid again after each move."""

    def __init__(self, response, layout, cancel=None):
        self.response, self.cancel = response, cancel
        self.circuit = response.circuit
        self.parts = {p.id: p for p in self.circuit.parts}
        self.net = intended(self.circuit)
        self.index = {tuple(v): h for h, v in layout['holes'].items()}
        rail = {h for line in layout['power'].values() for h in line}
        self.holes = [h for h in layout['holes'] if h not in rail and h not in layout['unused']]
        self.free = [n for n, pl in layout['placements'].items() if not pl['locked'] and n in self.parts]

    def value(self, layout):
        found = self.response.hum(layout)
        return exposure(found)*(1+LENGTH_WEIGHT*wire_length(layout)/max(layout['dimensions_mm']))

    def moved(self, layout, name, hole, rotation):
        """The same part at another hole, or None when it does not fit there."""
        old = layout['placements'][name]
        if old['external']:
            return self.landed(layout, name, hole)
        try:
            return placement(self.parts[name], layout, dict(old, hole=hole, rotation=rotation), self.index)
        except ValueError:
            return None

    def landed(self, layout, name, hole):
        """A chassis part has only wire ends: one of them goes to another hole."""
        if layout['kind'] != 'turretboard':
            try:
                return placement(self.parts[name], layout, dict(layout['placements'][name], hole=hole), self.index)
            except ValueError:
                return None
        from .physical.turrets import Claims, land
        old = layout['placements'][name]
        rest = dict(layout, placements={k: v for k, v in layout['placements'].items() if k != name}, jumpers=[])
        try:
            pins = land(self.parts[name], Claims(self.circuit, rest), hole, '')
            return placement(self.parts[name], layout, dict(old, pins=pins), self.index)
        except ValueError:
            return None

    def neighbour(self, layout, dice, reach):
        """One part moved, or two exchanged. None when the result does not fit."""
        name = dice.choice(self.free)
        new = dict(layout, placements=dict(layout['placements']), jumpers=[], cuts=[], solders=[])
        old = layout['placements'][name]
        turns = (90, 270) if layout['kind'] == 'turretboard' and len(old['pins']) == 2 else (
            0, 180) if layout['kind'] == 'turretboard' else (0, 90, 180, 270)
        if dice.random() < .35 and len(self.free) > 1:
            other = dice.choice([n for n in self.free if n != name])
            there = layout['placements'][other]
            if old['external'] != there['external']:
                return None
            del new['placements'][other]
            changes = [(name, there['hole'], old['rotation']), (other, old['hole'], there['rotation'])]
        else:
            x, y = layout['holes'][old['hole']]
            near = [h for h in self.holes if max(abs(layout['holes'][h][0]-x), abs(layout['holes'][h][1]-y)) <= reach]
            changes = [(name, dice.choice(near or self.holes), dice.choice(turns))]
        for part, hole, rotation in changes:
            place = self.moved(layout, part, hole, rotation)
            if place is None:
                return None
            new['placements'][part] = place
        nets, turrets = {}, layout['kind'] == 'turretboard'
        for n, pl in new['placements'].items():
            for k, h in pl['pins'].items():
                net = self.net[f'{n}.{k}']
                # Turrets hold several leads of one net; a hole takes one.
                if h in nets and (not turrets or nets[h] != net):
                    return None
                nets[h] = net
        areas = [(n, box(new, pl)) for n, pl in new['placements'].items()
                 if not (pl['external'] and turrets)]
        names = {part for part, *_ in changes}
        if any(n in names and overlap(a, b) for n, a in areas for m, b in areas if m != n):
            return None
        try:
            route(self.circuit, new, lambda: check_cancel(self.cancel))
        except ValueError:
            return None
        return new

    def run(self, layout, seconds, seed):
        dice, begin = random.Random(seed), time.monotonic()
        now, level = layout, self.value(layout)
        best, lowest, tried = layout, level, 0
        width = max(max(v) for v in layout['holes'].values())
        while self.free:
            passed = (time.monotonic()-begin)/seconds
            if passed >= 1:
                break
            check_cancel(self.cancel)
            heat = .3*(1-passed)**2
            new = self.neighbour(now, dice, max(2, round(width*(1-passed)**1.5)))
            if new is None:
                continue
            tried += 1
            value = self.value(new)
            if value < level or dice.random() < math.exp(-math.log(value/level)/max(heat, 1e-6)):
                if not validate(self.circuit, new)['valid']:
                    continue
                now, level = new, value
                if value < lowest:
                    best, lowest = new, value
        return best, tried


def wider(layout):
    """The same turret board with free turrets on the right, for parts to move apart."""
    size = definition(dict(layout, cols=min(26, layout['cols']+max(4, layout['cols']//2))))
    return {**layout, **size}


def analyze(circuit, probe, options, cancel=None):
    setup = request(options)
    layout = circuit.layouts.get(setup.kind)
    made = not layout
    if made:
        layout = execute(circuit, None, f'generate_{setup.kind}_layout', dict(timeout=10, cancel=cancel))
    check = validate(circuit, layout)
    if not check['valid']:
        raise ValueError('Correct this board first: '+'; '.join(check['errors'][:3]))
    for part in circuit.parts:
        if part.id[0] == 'X' and any('0' in line.split()[1:-1] for line in subcircuit(part)[0][1:-2]):
            raise ValueError(f'{part.id}: this macro has an internal ground, which cannot be placed')
    response = Response(circuit, probe, setup, cancel)
    result = dict(mode='hum_board', probe=probe, kind=setup.kind, frequency=setup.frequency, made=made,
                  supply_V=rms(response.ripple), now=report(response, layout), warnings=[])
    if setup.transformers:
        result['transformers'] = turned(response, layout)
        if any(t.microtesla is None for t in setup.transformers):
            result['warnings'].append('Transformer field not entered: the result is for 1 µT at the stated distance')
    if not response.steady:
        result['warnings'].append('The hum had not settled: slow supply filters need a longer simulation')
    if made:
        result['layout'] = layout
    if setup.search:
        first = wider(layout) if setup.grow and setup.kind == 'turretboard' else layout
        best, tried = Search(response, first, cancel).run(first, setup.seconds, setup.seed)
        if best is first:
            best = layout
        if best is not layout:
            best = dict(deepcopy(best), cost=cost(best, {}), validation=validate(circuit, best),
                        layout_revision=layout.get('layout_revision', 0)+1)
            best.pop('highlight', None)
        # A chassis part stays in place: only the ends of its wires change.
        moved = [dict(id=n, before=pl['hole'], after=best['placements'][n]['hole'], wires=pl['external'])
                 for n, pl in layout['placements'].items()
                 if pl['pins'] != best['placements'][n]['pins']]
        result.update(best=report(response, best), layout=best, moved=moved, tried=tried)
        if setup.transformers:
            result['transformers'] = turned(response, best)
    return result
