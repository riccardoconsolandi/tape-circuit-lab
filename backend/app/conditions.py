"""Real conditions for every analysis, and what each result says about them.

The conditions are the mains and the wiring of the hum window and the noise of the parts.
Hum and noise are disturbances in time: a rest point, a static sweep or a linear response has no
place for them, so those get only the real supply. Tolerances and temperature are not conditions:
they are options of the analyses that vary them.
"""
# Analyses that draw hum and noise. Every other one takes the supply only.
DISTURBED = ('ac', 'noise', 'spectrum', 'real', 'scope', 'scope_floor')
HANDLED_HERE = ('op', 'dc', 'parameter', 'temperature', 'monte', 'sensitivity', 'impedance', 'group_delay',
                'zout', 'current', 'family', 'curves', 'dynamic_transfer', 'tran', 'power', 'energy',
                'headroom', 'fft', 'imd', 'audio', 'symbolic', 'ac_transfer')


def settings_of(mode, options):
    """The hum settings of a request, wherever this analysis carries them."""
    return options if mode == 'real' else options.get('hum')


def floating(circuit, probe):
    """A warning when nothing but open switch contacts reaches the probe."""
    from .models import OPEN_CONTACT_OHMS, switch_contacts
    parts = [p for p in circuit.parts if probe in dict(p.terminal_items()).values()]
    if probe == '0' or not parts or any(p.id[0] != 'S' for p in parts):
        return []
    if any(r < OPEN_CONTACT_OHMS for p in parts for _, a, b, r in switch_contacts(p) if probe in (a, b)):
        return []
    return [f'V({probe}) is an open switch contact with nothing connected: its curve means nothing. '
            'Choose another measuring point']


def prepare(circuit, mode, options):
    """The circuit and options the analysis really runs with."""
    if mode not in HANDLED_HERE or mode == 'ac' or options.get('hum') is None:
        return circuit, options
    from .noise import powered
    rest = {k: v for k, v in options.items() if k != 'hum'}
    return powered(circuit, options['hum']), rest


def report(circuit, mode, probe, options, value):
    """Add to a result what was applied and what was not, and warn about a dead probe."""
    warnings = floating(circuit, probe) if mode not in ('curves', 'family', 'dynamic_transfer') else []
    settings = settings_of(mode, options)
    if settings is not None:
        from .noise import PEAK
        supply = bool(settings.get('mains'))
        found = dict(applied=['supply'] if supply else [], ignored=[])
        disturbed = mode in DISTURBED
        for name in ('hum', 'noise'):
            # The trace in time has no noise when the circuit offers no source to compute it from.
            missing = mode == 'real' and name == 'noise' and 'noise_V' not in value
            found['applied' if disturbed and not missing else 'ignored'].append(name)
        value['conditions'] = found
        if supply and not disturbed:
            warnings = [PEAK]+warnings
    if warnings:
        old = value.get('warnings') or []
        value['warnings'] = [*old, *(w for w in warnings if w not in old)]
    return value
