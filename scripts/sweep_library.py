#!/usr/bin/env python3
"""Exercise the shipped library offline. Run from the checkout with Start.command's PYTHONPATH.

Uses the application linker, validated Circuit objects, ngspice and board operations.
The pytest fixture modules supply documented test circuits and independent assertions.
No server, user store, remote catalog or user-supplied SPICE input is opened.
"""
import argparse
import asyncio
from collections import defaultdict
from contextlib import ExitStack
import csv
import math
import os
from pathlib import Path
import secrets
import sys
from tempfile import TemporaryDirectory
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'backend/tests'))

from app import catalog, derived, library, spice  # noqa: E402
from app.core import Circuit, Part  # noqa: E402
from app.ics import opamp_parameters  # noqa: E402
from app.physical import execute  # noqa: E402
from app.physical.connectivity import compare_electrical_and_physical_topology  # noqa: E402
from app.physical.packages import package_for  # noqa: E402
import test_audio_parts as audio  # noqa: E402
import test_chips as chips  # noqa: E402
import test_devices as devices  # noqa: E402
import test_integrated as integrated  # noqa: E402
import test_library as fixtures  # noqa: E402
import test_library_fits as fits  # noqa: E402
from test_library_bodies import generic  # noqa: E402
import test_section_13 as section  # noqa: E402

PART = devices.part
SOLVE = spice.simulate
BOARDS = ('breadboard', 'stripboard', 'turretboard')
CSV_FIELDS = ('id', 'family', 'name', 'kind', 'model', 'simulation', 'check', 'reason',
              *(field for board in BOARDS for field in (board, board + '_detail')),
              'package', 'body', 'body_detail')


def by_first_parameter(module, model):
    for name in sorted(vars(module)):
        test = getattr(module, name)
        if not name.startswith('test_'):
            continue
        for mark in getattr(test, 'pytestmark', ()):
            if mark.name != 'parametrize':
                continue
            for values in mark.args[1]:
                if isinstance(values, str) and values == model and ',' not in mark.args[0]:
                    yield test, (values,)
                if isinstance(values, tuple) and len(values) > 1 and values[0] == model:
                    yield test, values


def chip_cases(model):
    yield from by_first_parameter(section, model)
    yield from by_first_parameter(integrated, model)
    yield from by_first_parameter(devices, model)
    special = {
        'lm317': integrated.test_adjustable_regulators_and_shunt_reference,
        'lm337': integrated.test_adjustable_regulators_and_shunt_reference,
        'tl431': integrated.test_adjustable_regulators_and_shunt_reference,
        'sn74hc138': devices.test_decoders_and_multiplexer,
        'sn74hc139': devices.test_decoders_and_multiplexer,
        'sn74hc157': devices.test_decoders_and_multiplexer,
        'sn74hc125': devices.test_tristate_buffer_lets_go_of_its_output,
        'cd4024b': devices.test_binary_counter_counts_after_reset,
        'cd4017b': devices.test_decade_counter_walks_its_outputs,
        'sn74hc164': devices.test_shift_register_passes_a_one_along,
        'lm13600': section.test_lm13600_transconductance,
        'that2181': section.test_that2181_gain,
        'tda7052': section.test_tda7052_differential_gain,
        'tda2822': section.test_tda2822_stereo_gain,
        'pam8403': section.test_pam8403_differential_gain_and_shutdown,
        'tda2003': section.test_tda2003_closed_loop_gain,
        'icl8038': section.test_icl8038_external_rc_and_output_swing,
    }
    if model in special:
        yield special[model], ()
    cases = {
        'lm311': (section.test_lm311_loaded_output, [(4.5, .008, .23), (30, .05, .75)]),
        'lm13700': (integrated.test_lm13700_output_current, [(.2, 500e-6)]),
        'lm393': (section.test_open_collectors, [(model, .13, 2)]),
        'that2180': (chips.test_that2180_gain_law, [(0, 0), (.122, -20)]),
        'xr2206': (section.test_xr2206_rc_frequency_and_fsk, [(1, 2000), (0, 1000)]),
        'cd4046': (section.test_cd4046_vco_from_ti_fm_application, [(1.25, 5000), (2.5, 10000)]),
        'cd4066b': (devices.test_analog_switch_resistance, [('vcc', 470), ('0', 1e10)]),
        'sn74hc04': (devices.test_wider_gates, [(model, ['1A'], '1Y', lambda b: not b[0])]),
        'sn74hc08': (devices.test_wider_gates, [(model, ['1A', '1B'], '1Y', all)]),
        'sn74hc32': (devices.test_wider_gates, [(model, ['1A', '1B'], '1Y', any)]),
        'cd4012b': (devices.test_wider_gates, [(model, list('ABCD'), 'J', lambda bits: not all(bits))]),
        'cd4072b': (devices.test_wider_gates, [(model, list('ABCD'), 'J', any)]),
    }
    if model in ('lm35', 'lm335', 'tmp235'):
        for temperature in (0, 25, 100):
            yield devices.test_temperature_sensors, (temperature,)
    if model in cases:
        test, args = cases[model]
        for values in args:
            yield test, values


def close(actual, expected, rel=.02, absolute=1e-8):
    if not math.isclose(actual, expected, rel_tol=rel, abs_tol=absolute):
        raise AssertionError(f'measured {actual:.8g}; expected {expected:.8g} (rel {rel:g}, abs {absolute:g})')


def op(circuit, node):
    result = SOLVE(circuit, 'op', node)
    return result['rows'][0][1 + result['nodes'].index(node)]


def ac(circuit, node, hz):
    return SOLVE(circuit, 'ac', node, dict(scale='linear', start=hz, stop=2*hz, points=3))['rows'][0][1]


def fixture(*parts):
    return Circuit(parts=list(parts))


def test_link(part, record, index=None):
    from app.main import dispatch, store

    async def insert():
        revision = store.read()[0]
        empty = await dispatch('create', {'revision': revision})
        added = await dispatch('transaction', {
            'revision': empty['revision'],
            'edits': [{'op': 'add', 'part': part.model_dump()}],
        })
        linked = await dispatch('use_library_component', {
            'revision': added['revision'], 'id': part.id, 'component': record['id'], 'model': index,
        })
        return Part.model_validate(linked['circuit']['parts'][0])

    return asyncio.run(insert())


def two_terminal(record, kind, value=None):
    return test_link(PART(kind+'1', value or 1, 'out', '0',
                          model='visaton-frs8' if kind == 'Y' else ''), record)


def amplifier_circuit(record, target, span):
    circuit = fixtures.stage(target.model, 11, supply=span / 2)
    circuit.parts[-1] = test_link(circuit.parts[-1], record)
    return circuit


def supply_span(record, ceiling):
    recommended = record.get('recommended_operating_conditions', {}).get('supply_voltage', {})
    if 'min' in recommended and 'max' in recommended:
        span = min(ceiling, recommended['max'])
        if recommended['min'] <= span:
            return span
    typical = recommended.get('typ')
    return typical if typical and typical <= ceiling else None


def low_voltage_opamp(record, target, span, save):
    figures = record['electrical_characteristics']
    terms = opamp_parameters(target.model)
    bandwidth = (figures.get('gbw') or figures['unity_gain_bw'])['typ']
    open_loop = figures['open_loop_gain']['typ']
    circuit = amplifier_circuit(record, target, span)
    target = circuit.parts[-1]
    save(circuit, target)
    close(op(circuit, 'out'), 0, absolute=.02)
    corner = bandwidth / 11
    rows = SOLVE(circuit, 'ac', 'out', {'source': 'V3', 'start': corner/1000, 'stop': corner,
                                        'points_per_decade': 40})['rows']
    close(rows[0][1], 11 / (1 + 11 / open_loop))
    close(rows[-1][1] / rows[0][1], 2**-.5, rel=.10)
    assert span > terms['high'] + terms['low'], 'Output headroom consumes the documented supply span'
    return circuit, target


def passive_value(record, kind):
    key = {'R': 'resistance', 'C': 'capacitance', 'L': 'inductance'}[kind]
    return key, library._value(record, key)


def passive_endpoint(record, key):
    figure = record.get('electrical_characteristics', {}).get(key, {})
    return figure.get('min') or figure.get('max')


def passive(record, kind, value):
    target = two_terminal(record, kind, value)
    series = value if kind == 'R' else 1000
    circuit = fixture(PART('V1', 1, 'in', '0'), PART('R2', series, 'in', 'out'), target)
    close(op(circuit, 'out'), {'R': .5, 'L': 0, 'C': 1}[kind], absolute=1e-5)
    if kind != 'R':
        hz = (1 / (series * value) if kind == 'C' else series / value) / math.tau
        close(ac(circuit, 'out', hz), 2**-.5)
    return circuit, target


def speaker(record):
    target = two_terminal(record, 'Y')
    figures = {key: derived._typ(record, key) for key in derived.SPEAKER}
    circuit = fixture(PART('V1', 1, 'in', '0'), PART('R1', 100, 'in', 'out'), target)
    close(op(circuit, 'out'), figures['re'] / (100 + figures['re']), rel=1e-5)
    for hz in (figures['fs']/4, figures['fs'], 3*figures['fs'], 10000):
        expected = audio.speaker_z(figures, hz)
        close(ac(circuit, 'out', hz), abs(expected / (expected + 100)), rel=1e-4)
    return circuit, target


def cable(record):
    target = test_link(PART('W1', 1, 'a', '0', 'out', 'ret', model='cable'), record)
    source, load = 100, 100
    circuit = fixture(PART('V1', 1, 'in', '0'), PART('R1', source, 'in', 'a'),
                      PART('R2', load, 'out', 'ret'), PART('V2', 0, 'ret', 'return0'),
                      PART('R3', 1e9, 'return0', '0'), target)
    data = record['electrical_characteristics']
    def get(*keys):
        return next((data[k].get('typ', data[k].get('max')) for k in keys if k in data), 0)
    r = get('resistance_conductor_per_m')
    shield = get('resistance_shield_per_m') or r
    close(op(circuit, 'out') - op(circuit, 'ret'), load / (source + r + load + shield), rel=1e-6)
    capacitance = get('capacitance_per_m', 'capacitance_conductor_conductor_per_m')
    inductance = get('inductance_per_m')
    if capacitance or inductance:
        hz = 1e6
        z = r + 1j*math.tau*hz*inductance
        y = 1j*math.tau*hz*capacitance/2
        far = 1 / (1/load + y)
        # A common return bypasses the cable shield in the AC fixture.
        grounded = fixture(PART('V1', 1, 'in', '0'), PART('R1', source, 'in', 'a'),
                           PART('R2', load, 'out', '0'),
                           Part.model_validate(target.model_dump() | dict(d='0')))
        near = 1 / (y + 1/(z + far))
        close(ac(grounded, 'out', hz), abs(near/(source + near) * far/(z + far)), rel=.002)
    return circuit, target


def optocoupler(record, model):
    rating = record['electrical_characteristics']['ctr']
    bias = rating['conditions']
    amps, volts = bias['current_A'], bias['voltage_V']
    target = test_link(devices.wired(model, {'ANODE': 'led', 'CATHODE': '0',
                                           'COLLECTOR': 'out', 'EMITTER': '0'}), record)
    sense = 1
    expected = rating.get('typ', rating['min'])
    circuit = fixture(PART('V1', volts + sense*amps*expected, 'rail', '0'),
                      PART('I1', amps, '0', 'led'), PART('R1', sense, 'rail', 'out'), target)
    found = (volts + sense*amps*expected - op(circuit, 'out')) / (sense*amps)
    close(found, expected)
    return circuit, target


def counter(model):
    reset = [PART('C98', 1e-6, 'vcc', 'rst'), PART('R98', 500, 'rst', '0')]
    pins = ['Q1', 'Q4'] if model == 'cd4020b' else ['Q1', 'Q2', 'Q3']
    nets = {'CLOCK': 'clk', 'RESET': 'rst'} | {pin: pin.lower() for pin in pins}
    levels = devices.clocked(model, nets, [pin.lower() for pin in pins],
                             [(.9+n)*1e-3 for n in range(24)], .024, extra=reset)
    q1 = levels[0]
    assert all(a != b for a, b in zip(q1[1:], q1[2:])), q1
    for pin, level in zip(pins[1:], levels[1:], strict=True):
        half_period = 2 ** (int(pin[1:]) - 1)
        assert any(a != b for a, b in zip(level[1:], level[2:])), level
        assert all(a != b for a, b in zip(level[1:], level[1+half_period:])), level


def shift_latch(model):
    # Delay the storage clock with an RC so the first shift precedes the strobe.
    target = devices.wired(model, {'VCC': 'vcc', 'GND': '0', 'SRCLR': 'vcc',
                                   'SRCLK': 'clk', 'RCLK': 'latch', 'OE': '0',
                                   'SER': 'vcc', 'QA': 'out'})
    circuit = fixture(PART('V1', 5, 'vcc', '0'), PART('V2', 0, 'clk', '0'),
                      PART('R1', 100000, 'out', '0'), PART('R2', 10000, 'clk', 'latch'),
                      PART('C1', 10e-9, 'latch', '0'), target)
    series = spice.simulate(circuit, 'tran', 'out', dict(source='V2', waveform='square', amplitude=5,
                            frequency=1000, stop=.003, maxstep=1e-6))['rows']
    close(min(series, key=lambda row: abs(row[0]-10e-6))[1], 0, absolute=.05)
    close(min(series, key=lambda row: abs(row[0]-.0003))[1], 5, absolute=.05)


def valve(record, kind, target, save):
    curves = next(t for t in record['tables'] if t['name'] in ('plate curves', 'forward curve per anode'))
    rows = sorted(curves['rows'], key=lambda row: row[-1])
    # Median current avoids relative comparisons in the cutoff region.
    row = rows[len(rows)//2]
    grid, plate, current = (0, *row) if kind == 'D' else row
    sense = .001
    if kind == 'D':
        target = test_link(PART('D1', 1, 'plate', 'sense'), record)
        circuit = fixture(PART('V1', plate, 'plate', '0'), PART('R1', sense, 'sense', '0'), target)
        save(circuit, target)
        fit, _ = derived._table(record, 'diode_fit')
        close(op(circuit, 'sense') / sense, current, rel=max(.10, fit.get('max_relative_error', 0)))
        return circuit, target
    else:
        nets = dict(a='sense', b='grid', c='0')
        extra = [PART('V2', grid, 'grid', '0')]
        if kind == 'H':
            heater = derived._typ(record, 'heater_voltage')
            if target.model.startswith('korenp('):
                screen = curves['conditions']['screen_voltage_V']
                nets |= dict(c='screen', d='0', e='0', f='heater', g='0')
                extra.append(PART('V3', screen, 'screen', '0'))
            else:
                nets |= dict(d='heater', e='heater', f='p2', g='grid', h='0', i='0')
                if heater >= 10:
                    nets |= dict(e='0', i='tap')
                extra.extend([PART('V3', plate, 'p2', '0')])
            extra.append(PART('V4', heater, 'heater', '0'))
        target = Part.model_validate(target.model_dump() | nets)
    circuit = fixture(PART('V1', plate + current*sense, 'supply', '0'),
                      PART('R1', sense, 'supply', 'sense'), target, *extra)
    save(circuit, target)
    measured = op(circuit, 'sense')
    measured = (plate + current*sense - measured) / sense
    fit, _ = derived._table(record, 'koren_fit')
    close(measured, current, rel=.10, absolute=max(fit.get('max_error', 0), current*.1))
    return circuit, target


def exercise(record, kind, model, placeholder, save):
    if model == 'cable':
        return 'Cable loop resistance and documented reactive terms', *cable(record)
    if model and model.startswith('4n'):
        return 'Datasheet current transfer ratio', *optocoupler(record, model)
    if kind == 'Y':
        return 'Thiele–Small impedance and DC coil resistance', *speaker(record)
    if kind in ('R', 'C', 'L'):
        key, value = passive_value(record, kind)
        if not value:
            raise LookupError(key)
        return 'Analytic divider/impedance', *passive(record, kind, value[0])
    if record['category'] == 'vacuum_tubes':
        return 'Tabulated plate/anode current', *valve(record, kind, placeholder, save)
    if kind in ('D', 'Q'):
        target = test_link(PART(kind+'1', 1, 'an' if kind == 'D' else 'c',
                                *(['b', '0'] if kind == 'Q' else ['0'])), record)
        if kind == 'D':
            point = next((p for key, sign in [('vf', 1), ('vz', -1), ('v_br', -1), ('vbr', -1)]
                          for p in ((v, i, sign) for v, i in fits.figures(record, key, 'current_A'))), None)
            if point:
                volts, amps, sign = point
                circuit = fixture(PART('I1', sign*amps, '0', 'an'), target)
                save(circuit, target)
                close(op(circuit, 'an'), sign*volts, rel=.03)
        else:
            sign = 1 if record['subtype'] == 'npn' else -1
            beta, amps, volts = next(p for p in fits.figures(record, 'hfe', 'current_A', 'voltage_V') if p[2] >= 1)
            circuit = fixture(PART('V1', sign*volts, 'c', '0'), PART('I1', sign*amps/beta, '0', 'b'), target)
            save(circuit, target)
            op(circuit, 'c')
        (fits.diode if kind == 'D' else fits.bjt)(record, target)
        return 'Datasheet operating points and modelled small-signal parameters', circuit, target
    if kind in ('J', 'M'):
        return 'Datasheet FET bias / conduction', *fet(record, kind, save)
    if kind == 'A' and (span := supply_span(record, 30)) and span < 30:
        return f'Closed-loop gain and bandwidth at {span:g} V supply span', *low_voltage_opamp(
            record, placeholder, span, save)
    cases = list(chip_cases(model)) if model else []
    if model in ('cd4020b', 'cd4040b'):
        cases = [(counter, (model,))]
    if model == 'sn74hc595':
        cases = [(shift_latch, (model,))]
    if kind == 'A':
        cases = [(fixtures.test_a_derived_model_keeps_its_datasheet_figures, (record['id'], placeholder.model))]
    if kind == 'F':
        marker = fixtures.test_linked_transformer_ratio_and_inductive_roll_off.pytestmark[0]
        cases = [(fixtures.test_linked_transformer_ratio_and_inductive_roll_off, args)
                 for args in marker.args[1] if args[0] == record['id']]
    if not cases:
        raise NotImplementedError('No numerical fixture for this linked model')

    first = None
    def linked_sim(circuit, mode='ac', probe='out', options=None, cancel=None):
        nonlocal first
        for part in circuit.parts:
            if not (part.id[0] == kind and (not model or part.model == model)):
                continue
            target = test_link(part, record)
            updated = [target if p.id == part.id else p for p in circuit.parts]
            circuit = Circuit.model_validate(circuit.model_dump() | dict(parts=updated))
            if first is None:
                first = (circuit, target)
                save(*first)
                if mode != 'op':
                    operating = circuit
                    if mode == 'tran' and options and options.get('waveform') in ('step', 'square'):
                        source = options.get('source')
                        if source:
                            parts = [Part.model_validate(p.model_dump() | dict(value=options.get('offset', 0)))
                                     if p.id == source else p for p in circuit.parts]
                            operating = Circuit.model_validate(circuit.model_dump() | dict(parts=parts))
                    SOLVE(operating, 'op', probe)
        return SOLVE(circuit, mode, probe, options, cancel)

    with ExitStack() as stack:
        for module in (spice, devices, integrated, fixtures, section, chips):
            if getattr(module, 'simulate', None) is SOLVE:
                stack.enter_context(patch.object(module, 'simulate', linked_sim))
        for test, args in cases:
            test(*args)
    if first is None:
        raise AssertionError('The numerical fixture did not simulate the linked record')
    return ', '.join(dict.fromkeys(fn.__name__ for fn, _ in cases)), *first


def fet(record, kind, save):
    import re
    data = record['electrical_characteristics']
    cards = [m for m in record['models'] if m.get('card')]
    sign = -1 if record['subtype'].lower().startswith('p') else 1
    default = next((i for i, card in enumerate(cards) if card['card'].split()[1].endswith('mid')), 0)
    first = None
    for index in dict.fromkeys((default, *range(len(cards)))):
        target = test_link(PART(kind+'1', 1, 'drain', 'gate', '0'), record, index)
        if kind == 'J':
            reference = data['idss']
            condition = reference.get('conditions', {}).get('note', '')
            match = re.search(r'VDS\s*=\s*[-−]?(\d+(?:[.,]\d+)?)\s*V', condition)
            if not match:
                raise NotImplementedError('No machine-readable VDS for IDSS')
            bias = sign*float(match[1].replace(',', '.'))
            gate = 0
            bounds = [reference.get(k, reference.get('typ')) for k in ('min', 'max')]
        else:
            reference = data['rds_on']
            condition = reference.get('conditions', {}).get('note', '')
            match = re.search(r'VGS\s*=\s*[-−]?(\d+(?:[.,]\d+)?)\s*V.*ID\s*=\s*[-−]?(\d+(?:[.,]\d+)?)\s*(m?A)', condition)
            if not match:
                raise NotImplementedError('No machine-readable VGS and ID for RDS(on)')
            gate = sign*float(match[1].replace(',', '.'))
            amps = float(match[2].replace(',', '.')) * (.001 if match[3] == 'mA' else 1)
            bias = sign*amps*reference['typ']
        sense = .001
        circuit = fixture(PART('V1', bias, 'rail', '0'), PART('R1', sense, 'rail', 'drain'),
                          PART('V2', gate, 'gate', '0'), target)
        if first is None:
            first = (circuit, target)
            save(*first)
        drain = op(circuit, 'drain')
        current = abs((bias - drain) / sense)
        if kind == 'J':
            low, high = bounds
            if (low and current < .95*low) or (high and current > 1.05*high):
                raise AssertionError(f'{target.model}: IDSS {current:.8g} A outside {bounds}')
        else:
            close(abs(drain)/current, reference['typ'], rel=.06)
    return first


def package_check(record, target):
    package = package_for(target) if target else None
    specs = record.get('packages', ())
    if not specs:
        raise ValueError('No record-specific package')
    issues = []
    def full_body(dimensions):
        return len(dimensions) == 3 and all(
            isinstance(d, (int, float)) and math.isfinite(d) and d > 0 for d in dimensions
        )

    for spec in specs:
        if not full_body(spec.get('body_mm') or ()):
            issues.append(spec['id'] + ': incomplete body_mm')
        pins = spec.get('pins', ())
        numbers = {pin['number'] for pin in pins}
        if not pins or len(numbers) != len(pins) or spec.get('pinout_status') != 'documented':
            issues.append(spec['id'] + ': absent or unverified pinout')
        if target and len(numbers) != len(target.pins()):
            issues.append(f"{spec['id']}: record {len(numbers)} pins, schematic {len(target.pins())}")
        mapping = spec.get('terminal_map')
        if mapping is not None and (len(set(mapping.values())) != len(mapping) or not set(mapping.values()) <= numbers):
            issues.append(spec['id'] + ': inconsistent terminal_map')
    if package and (set(package['pin_order']) != set(target.pin_keys()) or
                    len(package['pins']) != len(target.pins()) or
                    not full_body(package['body_mm'] or ())):
        issues.append('Selected app package lacks body dimensions or has another pin mapping')
    if not target:
        issues.append('No linked schematic to compare against')
    if issues:
        raise ValueError('; '.join(issues))
    return package['package_id']


def message(exc):
    return f'{type(exc).__name__}: {exc}'


def sweep(record, family, timeout):
    summary = library.summary(record)
    kind, model = summary['kind'], summary['chip']
    row = dict(id=record['id'], family=family, name=record['name'], kind=kind, model=model or '',
               simulation='', check='', reason='', package='', body='', body_detail='')
    circuit = target = None
    def save(c, p):
        nonlocal circuit, target
        circuit, target = c, p

    missing = summary['missing_values']
    if kind in ('R', 'C', 'L') and not passive_value(record, kind)[1] and not summary['consult_only']:
        missing = [passive_value(record, kind)[0]]
    if missing:
        row.update(simulation='NEEDS_VALUE', reason=', '.join(missing))
        if kind in ('R', 'C', 'L') and (value := passive_endpoint(record, missing[0])):
            try:
                circuit, target = passive(record, kind, value)
                row['check'] = f'Published series endpoint {value:.8g}: analytic divider/impedance'
            except (ValueError, RuntimeError, AssertionError, ArithmeticError, OSError) as exc:
                row.update(simulation='FAILS', reason=f'published series endpoint: {message(exc)}')
    elif summary['consult_only'] or kind == 'none':
        row.update(simulation='CONSULT_ONLY', reason=summary['consult_only'] or 'a supported model in this program')
    else:
        step = 'link'
        try:
            if model:
                pins = [f'p{i}' for i in range(len(library.CATALOG[model]['terminals']))]
                target = test_link(PART('W1', 1, *pins, model=model), record)
            else:
                if kind in ('R', 'C', 'L'):
                    base = two_terminal(record, kind)
                else:
                    base = generic(record, kind, derived.plan(record)[2])
                target = test_link(base, record)
            step = 'numerical check'
            row['check'], circuit, target = exercise(record, kind, model, target, save)
            row['simulation'] = 'WORKS'
        except (ValueError, RuntimeError, LookupError, AssertionError, StopIteration, ArithmeticError, OSError) as exc:
            row.update(simulation='FAILS', reason=f'{step}: {message(exc)}')

    for board in BOARDS:
        row[board] = 'FAIL'
        if not circuit:
            row[board+'_detail'] = 'No linked test circuit'
            continue
        try:
            physical_circuit = circuit
            span_note = ''
            if board == 'breadboard' and kind == 'A' and (span := supply_span(record, 24)):
                physical_circuit = amplifier_circuit(record, target, span)
                span_note = f' (supply span {span:g} V)'
            layout = execute(physical_circuit, None, f'generate_{board}_layout', {'timeout': timeout})
            comparison = compare_electrical_and_physical_topology(physical_circuit, layout)
            if not comparison['equivalent'] or target.id not in layout['placements']:
                raise AssertionError('; '.join(comparison['errors']) or 'Missing target placement')
            row[board] = 'PASS'
            row[board+'_detail'] = layout['placements'][target.id]['package'] + span_note
        except (ValueError, RuntimeError, AssertionError, StopIteration, ArithmeticError) as exc:
            row[board+'_detail'] = message(exc)
    if target:
        try:
            row['package'] = package_for(target)['package_id']
        except (ValueError, KeyError) as exc:
            row['body_detail'] = message(exc)
    try:
        package_check(record, target)
        row['body'] = 'PASS'
    except (ValueError, KeyError) as exc:
        row.update(body='FAIL', body_detail=message(exc))
    return row


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--csv', type=Path, default=ROOT / 'docs/library-sweep.csv')
    parser.add_argument('--board-timeout', type=float, default=2, help='routing budget per board in seconds')
    parser.add_argument('--family', action='append', help='limit to a collection (repeatable)')
    parser.add_argument('--record', action='append', help='limit to a catalog ID (repeatable)')
    args = parser.parse_args()
    records, families = catalog._catalog()
    if unknown := set(args.record or ()) - records.keys():
        parser.error('unknown catalog IDs: ' + ', '.join(sorted(unknown)))
    if unknown := set(args.family or ()) - set(families.values()):
        parser.error('unknown collections: ' + ', '.join(sorted(unknown)))
    counts = defaultdict(int)
    with TemporaryDirectory(prefix='library-sweep-', dir=ROOT) as data, patch.dict(os.environ, {
        'TAPE_DATA': data, 'TAPE_TOKEN': secrets.token_hex(32), 'TAPE_EXTERNAL_FILE': '',
    }), args.csv.open('w', newline='', encoding='utf-8') as output:
        from app.main import store
        writer = csv.DictWriter(output, CSV_FIELDS, lineterminator='\n')
        writer.writeheader()
        for ident, record in records.items():
            family = families[ident]
            if args.family and family not in args.family:
                continue
            if args.record and ident not in args.record:
                continue
            row = sweep(record, family, args.board_timeout)
            writer.writerow(row)
            output.flush()
            counts[row['simulation']] += 1
        store.db.close()
    print(dict(counts))


if __name__ == '__main__':
    main()
