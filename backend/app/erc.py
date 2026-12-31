"""Electrical rule check. Lists every finding instead of stopping at the first.

Errors stop a simulation, warnings deserve a look, information states a model choice.
A clean list is not a statement about safety or suitability of a real build.
"""
from . import chips
from .ics import layout
from .audio_parts import findings
from .core import Circuit
from .models import FAMILIES, switch_contacts

LOW_OHMS = 1.


def reversed_capacitors(c: Circuit):
    """Polarized capacitors that the DC operating point puts the wrong way round.

    Only the bias is checked: a signal swinging below zero is not.
    """
    from .spice import simulate
    try:
        op = simulate(c, 'op', c.nodes()[0])
    except (ValueError, RuntimeError, OSError):
        return []  # The simulation reports its own reason when it is run.
    volts = dict(zip(op['nodes'], op['rows'][0][1:]), **{'0': 0.})
    return [(p, volts[p.a]-volts[p.b]) for p in c.parts
            if p.polarized and volts[p.a]-volts[p.b] < -1e-3]


def check(c: Circuit):
    found = []

    def add(severity, code, parts=(), nets=(), detail=''):
        found.append(dict(severity=severity, code=code, parts=list(parts), nets=list(nets), detail=detail))

    if not c.parts:
        add('error', 'empty')
        return found
    pins = {}
    for p in c.parts:
        for net in p.pins():
            pins.setdefault(net, []).append(p.id)
    if '0' not in pins:
        add('error', 'no_ground')
    if not any(p.id[0] in 'VIG' for p in c.parts):
        add('error', 'no_source')
    healthy = []
    for p in c.parts:
        if len(set(p.pins())) == 1:
            add('error', 'part_shorted', [p.id], [p.a])
            continue
        if p.id[0] in FAMILIES:
            # An unknown or unsourced model never reaches this point: the circuit schema rejects it.
            if p.model.strip().lower() in ('', *FAMILIES[p.id[0]]):
                add('info', 'generic_model', [p.id])
        healthy.append(p)
    # Ideal sources and inductors must not close a loop on their own.
    group = {net: net for net in pins}

    def root(net):
        while group[net] != net:
            net = group[net]
        return net
    kept = []
    for p in healthy:
        if p.id[0] in 'VL':
            a, b = root(p.a), root(p.b)
            if a == b:
                add('error', 'ideal_loop', [p.id], [p.a, p.b])
                continue
            group[a] = b
        kept.append(p)
    # Pins that a package has and the chip does not use are meant to be left open.
    spare = {p.pins()[i] for p in c.parts if p.id[0] == 'A' for i in layout(p)['spare']}
    spare |= {p.pins()[i] for p in c.parts if p.id[0] == 'W' for i in chips.CATALOG.get(chips.base(p.model), {}).get('spare', ())}
    for net, parts in sorted(pins.items()):
        if net != '0' and len(parts) == 1 and net not in spare:
            add('warning', 'loose_terminal', parts, [net])
    if '0' in pins and kept:
        try:
            floating = Circuit(parts=kept).floating_nodes()
        except ValueError as exc:
            add('error', 'invalid', detail=str(exc))
        else:
            if floating:
                add('error', 'no_dc_path', sorted({r for n in floating for r in pins[n]}), floating)
    # Low resistance straight across an ideal voltage source.
    sources = {frozenset((p.a, p.b)): p for p in c.parts if p.id[0] == 'V' and p.value}
    for p in c.parts:
        links = [(p.a, p.b, p.value)] if p.id[0] in 'RN' else (
            [(a, b, r) for _, a, b, r in switch_contacts(p)] if p.id[0] == 'S' else [])
        for a, b, ohms in links:
            source = sources.get(frozenset((a, b)))
            if source is not None and a != b and ohms < LOW_OHMS:
                add('warning', 'source_nearly_shorted', [source.id, p.id], [a, b],
                    f'{abs(source.value)/ohms:.4g} A')
    for finding in findings(c):
        add(*finding)
    if any(p.polarized for p in c.parts) and not any(f['severity'] == 'error' for f in found):
        for part, volts in reversed_capacitors(c):
            add('warning', 'reverse_polarity', [part.id], [part.a, part.b], f'{volts:.3g} V')
    order = {'error': 0, 'warning': 1, 'info': 2}
    return sorted(found, key=lambda f: order[f['severity']])
