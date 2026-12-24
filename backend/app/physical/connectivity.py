"""Independent conductor partition. No device joins its own terminals."""
from collections import defaultdict
from .boards import check_board


class Conductors:
    def __init__(self, layout):
        check_board(layout)
        self.parent = {h:h for h in layout['holes']}
        self.redundant = []
        cuts = {frozenset(e) for e in layout['cuts']}
        for line in layout['groups']:
            for a,b in zip(line,line[1:]):
                if frozenset((a,b)) not in cuts:
                    self.join(a,b)
        for a,b in layout['solders']:
            self.join(a,b)
        for a,b in layout['jumpers']:
            if not self.join(a,b):
                self.redundant.append(f'Unnecessary jumper {a}–{b}')

    def root(self,h):
        while self.parent[h] != h:
            self.parent[h] = self.parent[self.parent[h]]
            h = self.parent[h]
        return h

    def join(self,a,b):
        x,y = self.root(a),self.root(b)
        if x == y:
            return False
        self.parent[y] = x
        return True

    def groups(self):
        result = defaultdict(list)
        for h in self.parent:
            result[self.root(h)].append(h)
        return result


def intended(circuit):
    return {p.id+'.'+k:n for p in circuit.parts for k,n in p.terminal_items()}


def contacts(layout):
    return {i+'.'+k:h for i,p in layout['placements'].items() for k,h in p['pins'].items()}


def extract_physical_netlist(layout):
    graph = Conductors(layout)
    nets = defaultdict(list)
    for t,h in contacts(layout).items():
        nets[graph.root(h)].append(t)
    return sorted(sorted(net) for net in nets.values())


def differences(circuit, nets):
    expected = intended(circuit)
    grouped = defaultdict(set)
    errors = []
    for i,net in enumerate(nets):
        missing = set(net) - expected.keys()
        if missing:
            errors.append('Unknown terminal '+', '.join(sorted(missing)))
        nodes = {expected[t] for t in net if t in expected}
        if len(nodes)>1:
            errors.append('Short between '+', '.join(sorted(nodes))+' at '+', '.join(net))
        for n in nodes:
            grouped[n].add(i)
    for n,indices in grouped.items():
        if len(indices)>1:
            errors.append('Missing connection on '+n+' between '+' / '.join(', '.join(nets[i]) for i in sorted(indices)))
    for t in sorted(expected.keys()-{t for net in nets for t in net}):
        errors.append('Disconnected terminal '+t)
    return errors


def compare_electrical_and_physical_topology(circuit, layout):
    nets = extract_physical_netlist(layout)
    errors = differences(circuit,nets)
    return dict(equivalent=not errors, nets=nets, errors=errors)


def connected(circuit,layout,hole):
    g = Conductors(layout)
    holes = g.groups()[g.root(hole)]
    active = set(holes)
    terms = [t for t,h in contacts(layout).items() if h in active]
    nodes = intended(circuit)
    return dict(holes=holes,terminals=terms,nodes=sorted({nodes[t] for t in terms if t in nodes}))
