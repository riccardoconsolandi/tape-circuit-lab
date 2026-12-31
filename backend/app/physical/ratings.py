"""Nominal operating-point screening; unmodelled stresses remain explicitly unknown."""
from functools import lru_cache
import math

from ..engine import time_budget
from ..ics import layout
from .packages import CATALOG


UNCHECKED = ('Ratings were not checked: the simulator found no DC operating point. '
             'Check the voltage and power of every part before assembly')
TOO_SLOW = ('Ratings were not checked: the DC operating point of this circuit takes too long to find. '
            'Check the voltage and power of every part before assembly')
# A hard circuit can keep ngspice busy for minutes, and the board must not wait for it.
SCREEN_SECONDS = 20


@lru_cache(maxsize=32)
def _screen(part_json, packages):
    from ..audio_parts import default_drive, rest
    from ..core import Circuit, Part
    from ..spice import simulate
    from ..analysis import measure

    circuit = Circuit(parts=[Part.model_validate_json(payload) for payload in part_json])
    packages = {i: CATALOG[key] for i, key in packages}
    considered = [
        p for p in circuit.parts
        if p.volts or p.amps or p.watts or packages[p.id]['ratings']
        or packages[p.id]['package_type'] == 'electrolytic' or p.id.startswith('A')
    ]
    with time_budget(SCREEN_SECONDS) as late:
        try:
            # Fixed, nominal DC sources. The user-configurable transient stimulus is not
            # part of a board definition. Use OP for polarity and semiconductor terminal voltage.
            op = simulate(circuit, 'op', circuit.nodes()[0], None, late)
            voltages = dict(zip(op['nodes'], op['rows'][0][1:], strict=True))
            if not all(math.isfinite(value) for value in voltages.values()):
                raise ValueError('non-finite operating-point voltage')
            voltages['0'] = 0.0
            # Existing zero-voltage sensors measure current and dissipation with DC
            # excitation using a constant-offset, zero-amplitude sine source.
            drive = default_drive(circuit.parts)
            need_current = any(p.amps or p.watts or any(
                key in packages[p.id]['ratings'] for key in ('IC_A','IF_A','ID_A','PD_W_at_TA25','power_W','contact_DC_A')
            ) for p in considered)
            stats = measure(circuit, 'power', circuit.nodes()[0], {
                'waveform': 'sine', 'amplitude': 0, 'offset': rest(drive),
                'stop': 0.0001, 'maxstep': 0.00001
            }, late)['components'] if need_current else {}
            for part in considered:
                if part.id.startswith('K'):
                    continue  # Connector current is explicitly unmodelled below.
                ratings = packages[part.id]['ratings']
                require_peak = part.amps or any(k in ratings for k in ('IC_A', 'IF_A', 'ID_A', 'contact_DC_A'))
                require_power = part.watts or any(k in ratings for k in ('PD_W_at_TA25', 'power_W'))
                require_terminal = any(k in ratings for k in ('IC_A', 'IF_A', 'ID_A'))
                if require_peak or require_power or require_terminal or part.id in stats:
                    values = stats[part.id]
                    required = [values['peak_A'], values['mean_W']]
                    if require_terminal:
                        required.append(values['terminal_peak_A']['a'])
                    terminal_peaks = values.get('terminal_peak_A', {})
                    if isinstance(terminal_peaks, dict) and 'a' in terminal_peaks:
                        required.append(terminal_peaks['a'])
                    if not all(math.isfinite(value) for value in required):
                        raise ValueError(f'{part.id}: non-finite rating measurement')
                    if values['peak_A'] < 0 or (isinstance(terminal_peaks, dict) and terminal_peaks.get('a', 0) < 0):
                        raise ValueError(f'{part.id}: negative peak current')
        except (ValueError, KeyError, IndexError, TypeError, OverflowError, StopIteration, OSError) as exc:
            # A circuit with no rest point, an oscillator for one, cannot be screened at DC. The board
            # is still drawn, and says that nothing was checked.
            if late.is_set() and str(exc) == 'Simulation cancelled':
                return {}, None, (), (TOO_SLOW,)
            if str(exc).startswith('ngspice did not converge'):
                return {}, None, (), (UNCHECKED,)
            return {}, None, (f'Nominal rating screen unavailable: {exc}',), ()

    errors, warnings, results = [], [], {}
    # A current source or voltage gain can create hazardous voltages even
    # where the sum of nominal voltage-source values is small.
    span = max(voltages.values())-min(voltages.values())
    if span > 24 * (1+1e-8):
        warnings.append(f'Hazard: nominal node voltage span {span:.6g} V exceeds 24 V')
    for p in considered:
        pkg = packages[p.id]
        catalog = pkg['ratings']
        vab = voltages[p.a]-voltages[p.b]
        values = results[p.id] = dict(V_ab=vab)
        if p.c:
            values.update(V_ac=voltages[p.a]-voltages[p.c],
                          V_bc=voltages[p.b]-voltages[p.c])
        terminal_voltages = {k:voltages[n] for k,n in p.terminal_items()}
        if len(terminal_voltages)>3:
            values['terminal_voltages_V'] = terminal_voltages
        if p.id in stats and p.id[0] != 'K':
            values.update(peak_terminal_A=stats[p.id]['peak_A'],
                          mean_W=stats[p.id]['mean_W'])
            terminal_peaks = stats[p.id].get('terminal_peak_A', {})
            if isinstance(terminal_peaks, dict) and 'a' in terminal_peaks:
                values['A_terminal_a'] = terminal_peaks['a']
        def maximum(label, value, limit):
            if limit is None:
                return
            if value > limit * (1+1e-8):
                errors.append(f'{p.id}: nominal {label} {value:.6g} exceeds rating {limit:g}')
        max_voltage = max(terminal_voltages.values())-min(terminal_voltages.values())
        maximum('terminal voltage (V)', max_voltage, p.volts)
        maximum('package voltage (V)', max_voltage, catalog.get('voltage_V'))
        if p.id[0] == 'K' and (p.amps or p.watts or any(
            key in catalog for key in ('IC_A', 'IF_A', 'ID_A', 'contact_DC_A', 'PD_W_at_TA25', 'power_W')
        )):
            errors.append(f'{p.id}: connector current and dissipation unmodelled; cannot verify entered or catalog ratings')
        else:
            maximum('terminal current (A)', values.get('peak_terminal_A',0), p.amps)
            maximum('dissipation (W)', abs(values.get('mean_W',0)), p.watts)
        if p.id[0]=='A':
            found = layout(p)
            high, low = ('abcdefghijklmn'[found[k]] for k in ('high', 'low'))
            supply = terminal_voltages[high]-terminal_voltages[low]
            values['supply_V']=supply
            if supply <= 0:
                errors.append(p.id+': supply polarity reversed or zero')
            minimum = catalog.get('supply_min_V')
            if minimum is not None and supply < minimum * (1-1e-8):
                errors.append(f'{p.id}: nominal supply voltage {supply:.6g} V below documented operating minimum {minimum:g} V')
            maximum('supply voltage (V)', supply, catalog.get('supply_max_V'))
            warnings.append(p.id+': generic powered amplifier model lacks vendor electrical fidelity')
        if p.id[0]=='S':
            keys=p.pin_keys()
            groups=[keys] if len(keys)==2 else [keys[i:i+3] for i in range(0,len(keys),3)]
            contact_v=max(abs(terminal_voltages[group[0]]-terminal_voltages[k]) for group in groups for k in group[1:])
            values['contact_max_V']=contact_v
            maximum('contact DC voltage (V)', contact_v, catalog.get('contact_DC_V'))
            maximum('contact DC current (A)', values.get('peak_terminal_A',0), catalog.get('contact_DC_A'))
        maximum('collector-emitter voltage (V)', abs(values.get('V_ac',0)), catalog.get('VCEO_V'))
        maximum('drain-source voltage (V)', abs(values.get('V_ac',0)), catalog.get('VDSS_V'))
        maximum('gate-source voltage (V)', abs(values.get('V_bc',0)), catalog.get('VGS_V'))
        maximum('gate reverse voltage (V)', max(0, -values.get('V_bc',0),
                    vab), catalog.get('VGS_reverse_V'))
        maximum('reverse voltage (V)', max(0,-vab), catalog.get('VR_V'))
        maximum('collector current (A)', values.get('A_terminal_a',0), catalog.get('IC_A'))
        maximum('forward current (A)', values.get('A_terminal_a',0) if vab>=0 else 0, catalog.get('IF_A'))
        maximum('drain current (A)', values.get('A_terminal_a',0), catalog.get('ID_A'))
        maximum('dissipation at TA=25 C (W)', abs(values.get('mean_W',0)), catalog.get('PD_W_at_TA25'))
        maximum('dissipation (W)', abs(values.get('mean_W',0)), catalog.get('power_W'))
        if pkg['package_type']=='electrolytic' and vab < -1e-8:
            errors.append(f'{p.id}: nominal reverse bias {vab:.6g} V on polarized capacitor')
        if p.c and p.amps and p.id[0] != 'K':
            warnings.append(f'{p.id}: nominal peak terminal current screened; transient stresses require review')
    return results, span, tuple(errors), tuple(warnings)


def screen(circuit, layout):
    # Avoid recomputing for geometry-only changes; filter editor coordinates out.
    from ..core import Part
    payloads = tuple(Part.model_validate(p.model_dump(exclude={'x','y','vertical','reversed'})).model_dump_json()
                     for p in circuit.parts)
    packages = tuple((p.id,layout['placements'][p.id]['package']) for p in circuit.parts)
    values, span, errors, warnings = _screen(payloads, packages)
    return dict(scope='nominal DC only; transient, temperature, derating and specimen verification excluded',
                status='failed' if errors else 'screened' if values else 'not-rated',
                node_span_V=span, components=values), list(errors), list(warnings)
