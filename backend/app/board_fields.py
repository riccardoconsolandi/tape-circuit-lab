"""Stray capacitance, induced voltage and copper resistance of a built board.

Every conductor becomes a chain of straight thin segments. One matrix of average
inverse distances gives both the potential of the charges and the mutual partial
inductances. Geometry only: hum_board.py adds the voltages and currents.
"""
import math

import numpy as np

from .physical.connectivity import Conductors, contacts, intended
from .physical.packages import CATALOG

EPS0 = 8.8541878128e-12
MU0 = 4e-7*math.pi
COPPER_OHM_M = 1.72e-8
WIRE_MM2 = .5
# Heights in millimetres: wires of a turret board run underneath, strips are on the solder side.
WIRE_HEIGHT = dict(breadboard=6., perfboard=-2., stripboard=1.5, turretboard=-3.)
STRIP_HEIGHT = dict(breadboard=-5., stripboard=-1.6)
# Radius of the round wire equal to a flat strip (a quarter of its width) and its copper section, mm².
STRIP = dict(breadboard=(.9, 1.), stripboard=(.5, 2*.035))
LONGEST = 10.  # mm
LANE = 1.6     # mm between crossing wires, insulation included


def touching(one, other):
    """Whether two straight wires seen from above come closer than one lane, common ends apart."""
    (a, b), (c, d) = one, other
    if any(np.array_equal(x, y) for x in one for y in other):
        # Wires from one hole only touch when they leave in the same direction.
        if np.array_equal(a, d) or np.array_equal(b, d):
            c, d = d, c
        if np.array_equal(b, c):
            a, b = b, a
        u, v = b-a, d-c
        return u@v > .97*np.linalg.norm(u)*np.linalg.norm(v)

    def gap(p, x, y):
        t = min(1, max(0, (p-x)@(y-x)/((y-x)@(y-x))))
        return np.linalg.norm(p-x-t*(y-x))

    def side(x, y, p):
        return (y[0]-x[0])*(p[1]-x[1])-(y[1]-x[1])*(p[0]-x[0])

    crossing = side(a, b, c)*side(a, b, d) < 0 and side(c, d, a)*side(c, d, b) < 0
    return crossing or min(gap(a, c, d), gap(b, c, d), gap(c, a, b), gap(d, a, b)) < LANE


class Copper:
    """Segments of one board, with the net and the current path of each."""

    def __init__(self, circuit, layout):
        self.layout, pitch = layout, layout['pitch_mm']
        kind, holes = layout['kind'], layout['holes']
        nets, self.pins = intended(circuit), contacts(layout)
        graph = Conductors(layout)
        owner = {graph.root(h): nets[t] for t, h in self.pins.items() if t in nets}
        self.nodes, self.edges, self.parts = {}, [], {}
        self.a, self.b, self.radius, self.net, self.tag = [], [], [], [], []
        # Whole ways through the copper, from hole to hole, for a field from outside.
        self.ways, self.leads = [], {}
        used = set(self.pins.values()) | {h for pair in layout['jumpers']+layout['solders'] for h in pair}

        def spot(hole, height):
            x, y = holes[hole]
            return np.array([x*pitch, y*pitch, height])

        wire = math.sqrt(WIRE_MM2/math.pi)
        laid = []
        for a, b in layout['jumpers']+layout['solders']:
            net = owner.get(graph.root(a))
            if net is None:
                continue
            # Insulated wires that cross or run along each other lie on top of one another.
            line = spot(a, 0)[:2], spot(b, 0)[:2]
            taken = {lane for other, lane in laid if touching(line, other)}
            lane = next(i for i in range(len(laid)+1) if i not in taken)
            laid.append((line, lane))
            height = WIRE_HEIGHT[kind]+math.copysign(LANE, WIRE_HEIGHT[kind])*lane
            self.link(a, b, spot(a, height), spot(b, height), wire, WIRE_MM2, net)
        cuts = {frozenset(e) for e in layout['cuts']}
        for line in layout['groups']:
            radius, area = STRIP[kind]
            stretch = []
            for h, after in zip(line, [*line[1:], None]):
                stretch.append(h)
                if after is not None and frozenset((h, after)) not in cuts:
                    continue
                net = owner.get(graph.root(h))
                if net is not None:
                    marks = [i for i, x in enumerate(stretch) if x in used or i in (0, len(stretch)-1)]
                    for i, j in zip(marks, marks[1:]):
                        self.link(stretch[i], stretch[j], spot(stretch[i], STRIP_HEIGHT[kind]),
                                  spot(stretch[j], STRIP_HEIGHT[kind]), radius, area, net)
                stretch = []
        for name, pl in layout['placements'].items():
            for k, h in pl['pins'].items():
                self.nodes.setdefault(h, len(self.nodes))
                # Wires to a chassis part leave the board at right angles and add nothing here.
                if pl['external'] and f'{name}.{k}' in nets:
                    self.parts[f'{name}.{k}'] = range(0)
            if pl['external']:
                # Its wires leave together from the middle of their holes.
                away = {k: spot(h, 0) for k, h in pl['pins'].items() if f'{name}.{k}' in nets}
                for k, hole in away.items():
                    self.leads[f'{name}.{k}'] = [hole, sum(away.values())/len(away)]
                continue
            body = CATALOG[pl['package']]['body_mm'] or [3, 3, 3]
            height = 1+min(body)/2
            ends = {k: spot(h, height) for k, h in pl['pins'].items() if f'{name}.{k}' in nets}
            centre = sum(ends.values())/len(ends)
            for k, end in ends.items():
                self.leads[f'{name}.{k}'] = [spot(pl['pins'][k], 0), end, centre]
                # Half of the body carries the voltage and the current of its own lead.
                self.parts[f'{name}.{k}'] = self.pieces(end, end+.8*(centre-end), max(.3, min(body)/4), nets[f'{name}.{k}'])
        self.lead = len(self.edges)
        self.a, self.b = np.array(self.a), np.array(self.b)
        self.radius = np.array(self.radius)
        self.fields()

    def pieces(self, a, b, radius, net):
        count = max(1, math.ceil(np.linalg.norm(b-a)/LONGEST))
        first = len(self.a)
        for i in range(count):
            self.a.append(a+(b-a)*i/count)
            self.b.append(a+(b-a)*(i+1)/count)
            self.radius.append(radius)
            self.net.append(net)
        return range(first, first+count)

    def link(self, start, end, a, b, radius, area, net):
        for h in (start, end):
            self.nodes.setdefault(h, len(self.nodes))
        length = np.linalg.norm(b-a)
        self.ways.append([a*[1, 1, 0], a, b, b*[1, 1, 0]])
        self.edges.append((self.nodes[start], self.nodes[end], COPPER_OHM_M*length*1e-3/(area*1e-6),
                           self.pieces(a, b, radius, net), start, end))

    def fields(self):
        """Average of 1/r between the segments, in 1/m. The radius keeps it finite."""
        a, b = self.a*1e-3, self.b*1e-3
        vector = b-a
        length = np.maximum(np.linalg.norm(vector, axis=1), 1e-5)
        # Three-point Gauss rule on one segment, the closed formula along the other.
        inverse = np.zeros((len(a), len(a)))
        for at, weight in ((.5-math.sqrt(.15), 5/18), (.5, 8/18), (.5+math.sqrt(.15), 5/18)):
            p = (a+vector*at)[:, None]
            r1 = np.sqrt(((p-a)**2).sum(axis=2)+(self.radius*1e-3)**2)
            r2 = np.sqrt(((p-b)**2).sum(axis=2)+(self.radius*1e-3)**2)
            inverse += weight*2*np.arctanh(np.minimum(length/(r1+r2), 1-1e-12))/length
        self.inverse = (inverse+inverse.T)/2
        self.inductance = MU0/(4*math.pi)*(vector@vector.T)*self.inverse

    def capacitance(self, names):
        """Farads between nets. The field that leaves the board ends on earth, not on another net."""
        member = np.array([[n == name for name in names] for n in self.net], float).reshape(len(self.net), len(names))
        charge = np.linalg.solve(self.inverse/(4*math.pi*EPS0), member)
        between = -(member.T@charge)
        between = (between+between.T)/2
        np.fill_diagonal(between, 0)
        return np.maximum(between, 0)

    def reached(self, integral):
        """Voltage each terminal gains when `integral` gives the voltage along a way of points in millimetres.

        All ways close at the holes and inside the parts, so only the enclosed field counts.
        """
        spread = np.zeros((len(self.nodes), 0))
        along = np.array([integral(w) for w in self.ways])
        if self.edges:
            incidence = np.zeros((len(self.edges), len(self.nodes)))
            for i, (x, y, *_) in enumerate(self.edges):
                incidence[i, x], incidence[i, y] = -1, 1
            conduct = incidence.T/np.array([e[2] for e in self.edges])
            spread = np.linalg.pinv(conduct@incidence, hermitian=True)@conduct
        volts = spread@along
        return {t: volts[self.nodes[self.pins[t]]]+integral(self.leads[t]) for t in self.parts}

    def drops(self, currents):
        """Voltage each terminal gains in the copper, split into resistance and induction per rad/s.

        `currents` maps a terminal to the phasors flowing into the part, one per harmonic.
        """
        count = len(next(iter(currents.values())))
        demand = np.zeros((len(self.nodes), count), complex)
        for t in self.parts:
            demand[self.nodes[self.pins[t]]] += currents[t]
        incidence = np.zeros((len(self.edges), len(self.nodes)))
        ohms = np.array([e[2] for e in self.edges])
        for i, (x, y, *_) in enumerate(self.edges):
            incidence[i, x], incidence[i, y] = -1, 1
        flow = np.zeros((len(self.a), count), complex)
        spread = np.zeros((len(self.nodes), 0))
        edge = np.zeros((0, count))
        if self.edges:
            conduct = incidence.T/ohms
            # Symmetric matrix: the general solver of the OpenBLAS build of NumPy can fail on it.
            inverse = np.linalg.pinv(conduct@incidence, hermitian=True)
            edge = (incidence@(inverse@-demand)*-1).astype(complex)/ohms[:, None]
            spread = inverse@conduct
            for i, (*_, segments, _, _) in enumerate(self.edges):
                flow[list(segments)] = edge[i]
        for t, segments in self.parts.items():
            flow[list(segments)] = currents[t]
        induced = -self.inductance@flow
        along = np.array([induced[list(e[3])].sum(axis=0) for e in self.edges]).reshape(len(self.edges), count)
        resistive = spread@(-ohms[:, None]*edge) if self.edges else np.zeros((len(self.nodes), count))
        inductive = spread@along if self.edges else np.zeros((len(self.nodes), count), complex)
        return ({t: resistive[self.nodes[self.pins[t]]] for t in self.parts},
                {t: inductive[self.nodes[self.pins[t]]]+induced[list(s)].sum(axis=0) for t, s in self.parts.items()}, edge)
