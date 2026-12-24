"""Simultaneous two-node AC transfer measurement backed by a single ngspice solve."""
import hashlib
import math

from . import spice
from .audio_parts import default_drive
from .core import Circuit
from .smart_probe import transfer_samples
from .smart_probe_blocks import recognize_block

COLUMNS = ['frequency_hz', 'input_real_v', 'input_imag_v',
           'output_real_v', 'output_imag_v', 'gain', 'gain_db', 'phase_deg']

GROUND = '0'


def _validate_node(node, nodes, role):
    """Check a probe node against the validated circuit before interpolating."""
    if not isinstance(node, str) or not node.strip():
        raise ValueError(f'Invalid {role} node')
    if node == GROUND:
        raise ValueError(f'Ground node {node!r} cannot be measured by ngspice')
    if node not in nodes:
        raise ValueError(f'Unknown {role} node {node!r}')
    return node


def _drive_source(circuit, options):
    """Mirror the stimulus selection used while building the deck."""
    sources = [p for p in circuit.parts if p.id[0] in 'VIG']
    wanted = options.get('source')
    if wanted is not None:
        drive = next((p for p in sources if p.id == wanted), None)
        if drive is None:
            raise ValueError('Unknown drive source ' + str(wanted))
        return drive.id
    if not sources:
        raise ValueError('Circuit has no stimulus source')
    return default_drive(sources).id


def _interpolate(source, output_node, input_node):
    """Replace the single final control-section wrdata directive with both probes."""
    lines = source.split('\n')
    try:
        head_index = lines.index('.control')
        tail_index = lines.index('.endc')
    except ValueError:
        raise ValueError('Unexpected ngspice deck structure')
    if tail_index <= head_index:
        raise ValueError('Unexpected ngspice deck structure')
    control = lines[head_index + 1:tail_index]
    positions = [i for i, line in enumerate(control) if line.startswith('wrdata ')]
    if len(positions) != 1:
        raise ValueError('Unexpected ngspice deck structure')
    index = positions[0]
    if index != len(control) - 2 or control[-1] != 'quit':
        raise ValueError('Unexpected ngspice deck structure')
    if control[index] != f'wrdata data v({output_node})':
        raise ValueError('Unexpected ngspice deck structure')
    control[index] = f'wrdata data v({input_node}) v({output_node})'
    return '\n'.join(lines[:head_index + 1] + control + lines[tail_index:])


def _check_sweep(rows, options):
    """Apply the same endpoint rules as the shared AC simulation."""
    start = float(options.get('start', 1))
    end = float(options.get('stop', 1e6))
    scale = options.get('scale', 'log')
    command = spice.frequency_sweep(options)
    if scale == 'linear':
        points = options.get('points', 201)
        if (len(rows) != points or not math.isclose(rows[0][0], start, rel_tol=1e-9)
                or not math.isclose(rows[-1][0], end, rel_tol=1e-9)):
            raise ValueError('Incomplete linear frequency sweep')
        return scale
    density = options.get('points_per_decade', 200)
    if (len(rows) < 2 or not math.isclose(rows[0][0], start, rel_tol=1e-9)
            or rows[-1][0] < end * 10 ** (-1 / density) * (1 - 1e-9)
            or (command == 'dec 200 1 1Meg' and len(rows) != 1201)):
        raise ValueError('Incomplete frequency sweep')
    return scale


def simulate_ac_transfer(circuit, input_node, output_node, options=None, cancel=None):
    options = options or {}
    spice.check_cancel(cancel)

    # A single validated deck fixes the circuit, the sweep and the output probe.
    source = spice.deck(circuit, 'ac', output_node, options)
    validated = Circuit.model_validate(source and circuit.model_dump())
    nodes = validated.nodes()
    input_node = _validate_node(input_node, nodes, 'input')
    output_node = _validate_node(output_node, nodes, 'output')

    deck_source = _interpolate(source, output_node, input_node)
    spice.check_cancel(cancel)
    rows, log = spice.run_deck(deck_source, cancel)

    if not rows or any(len(r) != 5 or not all(map(math.isfinite, r)) for r in rows):
        raise ValueError('Malformed ngspice transfer output')

    scale = _check_sweep(rows, options)

    frequencies = [r[0] for r in rows]
    input_voltages = [complex(r[1], r[2]) for r in rows]
    output_voltages = [complex(r[3], r[4]) for r in rows]
    samples = transfer_samples(frequencies, input_voltages, output_voltages)
    if len(samples) != len(rows):
        raise ValueError('Malformed transfer samples')

    measured = []
    for row, sample in zip(rows, samples):
        measured.append([row[0], row[1], row[2], row[3], row[4],
                         sample['gain'], sample['gain_db'], sample['phase_deg']])

    spice.check_cancel(cancel)
    # Connectivity only: a candidate block, never evidence of behaviour.
    topology = None
    if input_node != output_node:
        topology = recognize_block(
            validated.model_dump()['parts'], input_node, output_node, GROUND)
    return dict(topology=topology,
                mode='ac_transfer',
                input_node=input_node,
                output_node=output_node,
                columns=list(COLUMNS),
                rows=measured,
                netlist=deck_source,
                sha256=hashlib.sha256(deck_source.encode()).hexdigest(),
                log=log,
                nodes=nodes,
                frequency_scale=scale,
                source=_drive_source(validated, options))
