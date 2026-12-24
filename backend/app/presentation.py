"""What an agent asks the editor to show. It never changes the project.

The state lives only while the service runs. The editor reads it after a
`presentation.updated` event and draws it; values shown come from the editor's
own simulations.
"""
from .arrange import _supplies

COMMANDS = ('highlight_component', 'highlight_net', 'highlight_signal_path', 'show_equations',
            'show_plot', 'show_operating_point', 'set_presentation_mode', 'get_presentation')


def _block_edges(edges, first):
    """Indices of the edges in the same two-connected block as edge `first`."""
    adjacent = {}
    for index, (u, v) in enumerate(edges):
        adjacent.setdefault(u, []).append((v, index))
        adjacent.setdefault(v, []).append((u, index))
    start = edges[first][0]
    order, low, stack, used = {start: 0}, {start: 0}, [], set()
    walk = [(start, None, iter(adjacent[start]))]
    while walk:
        node, via, rest = walk[-1]
        step = next(rest, None)
        if step is not None:
            other, index = step
            if index == via or index in used:
                continue
            used.add(index)
            stack.append(index)
            if other in order:
                low[node] = min(low[node], order[other])
            else:
                order[other] = low[other] = len(order)
                walk.append((other, index, iter(adjacent[other])))
            continue
        walk.pop()
        if not walk:
            break
        parent = walk[-1][0]
        low[parent] = min(low[parent], low[node])
        if low[node] >= order[parent]:
            block = []
            while block[-1:] != [via]:
                block.append(stack.pop())
            if first in block:
                return set(block)
    return set()


def signal_path(circuit, probe, source=None):
    """Parts on a route from the input source to the probe net.

    Ground and supply rails end a route, so bypass, emitter and collector supply
    parts are left out. This is topology only: it says nothing about how much
    signal takes each branch.
    """
    if probe not in circuit.nodes():
        raise ValueError('Probe node does not exist')
    parts = list(circuit.parts)
    supplies = _supplies(parts)
    reference = {'0'} | {net for p in supplies for net in (p.a, p.b)}
    if source is None and circuit.audio:
        source = circuit.audio.options.source
    inputs = [p for p in parts if p.id[0] in 'VGI' and p not in supplies]
    if source is not None:
        inputs = [p for p in parts if p.id == source and p.id[0] in 'VGI']
    if not inputs:
        raise ValueError('Add or choose an input source for the signal path')
    drive = inputs[0]
    begin = next((net for net in drive.pins() if net not in reference), None)
    if begin is None or probe in reference:
        raise ValueError('No signal path from the source to this net')
    if begin == probe:
        return [drive.id]
    edges, owners = [(begin, probe)], [None]
    for part in parts:
        if part.id == drive.id:
            continue
        nets = sorted({net for net in part.pins() if net not in reference})
        for i, u in enumerate(nets):
            for v in nets[i+1:]:
                edges.append((u, v))
                owners.append(part.id)
    found = {owners[index] for index in _block_edges(edges, 0)} - {None}
    if not found:
        raise ValueError('No signal path from the source to this net')
    return [drive.id]+[p.id for p in parts if p.id in found]


class Presentation:
    def __init__(self):
        self.state = dict(seq=0, active=False, parts=[], net=None, show=None, last=None)

    def view(self, circuit):
        """The state, without references to things that no longer exist."""
        ids, nets = {p.id for p in circuit.parts}, set(circuit.nodes())
        return dict(self.state, parts=[i for i in self.state['parts'] if i in ids],
                    net=self.state['net'] if self.state['net'] in nets else None)

    def clear(self):
        """Drop every highlight. Returns whether something was shown.

        Full screen is left as it is: the person in front of it decides.
        """
        if not (self.state['parts'] or self.state['net'] or self.state['show']):
            return False
        self.state.update(parts=[], net=None, show=None, seq=self.state['seq']+1, last='clear')
        return True

    def command(self, op, data, circuit):
        """Apply one command. Returns (state, changed)."""
        if op == 'get_presentation':
            return self.view(circuit), False
        change = {}
        if op == 'highlight_component':
            if data['id'] not in {p.id for p in circuit.parts}:
                raise ValueError('Unknown component')
            change = dict(parts=[data['id']], net=None)
        elif op == 'highlight_net':
            if data['net'] not in circuit.nodes():
                raise ValueError('Unknown net')
            change = dict(parts=[], net=data['net'])
        elif op == 'highlight_signal_path':
            change = dict(parts=signal_path(circuit, data['probe'], data.get('source')), net=None)
        elif op == 'set_presentation_mode':
            if type(data.get('active')) is not bool:
                raise ValueError('Expected boolean active')
            change = dict(active=data['active'])
            if not data['active']:
                change.update(parts=[], net=None, show=None)
        else:
            change = dict(show=op.removeprefix('show_'))
        self.state.update(change, seq=self.state['seq']+1, last=op)
        return self.view(circuit), True
