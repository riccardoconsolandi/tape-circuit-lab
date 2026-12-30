"""Check linked cards against independent datasheet operating points in ngspice."""
import math

import numpy as np
import pytest

from app import library
from app.core import Part
from app.engine import run_deck
from app.models import card, component

RECORDS = [
    r for r in library.shipped().values()
    if r['kind'] in ('D', 'Q', 'J', 'M', 'A') or r['id'] == 'ti-ths3001'
]
FITS = [r for r in RECORDS if library.model_plan(r)[0]]


def linked(record, values=None):
    kind = record['kind']
    terminals = dict(a='an', b='0') if kind == 'D' else dict(a='c', b='b', c='0')
    target = Part(id=kind + '1', value=1, **terminals)
    fields, account = library.link(target, record, values=values)
    assert account['not_modelled']
    return Part.model_validate(target.model_dump() | fields)


def bench(part, sources, vectors, command='op'):
    lines = ['Library card check', *component(part), *sources, '.control',
             'set wr_singlescale', 'set numdgt=15', command, 'wrdata data ' + vectors,
             'quit', '.endc', '.end']
    rows, _ = run_deck('\n'.join(lines) + '\n')
    return np.array(rows)[:, 1:]


def figures(record, prefix, *conditions):
    for key, q in record['electrical_characteristics'].items():
        bias = q.get('conditions', {})
        if (key == prefix or key.startswith(prefix + '_')) and 'typ' in q and all(c in bias for c in conditions):
            yield q['typ'], *(bias[c] for c in conditions)


def diode(record, part):
    anchors = 0
    for key, sign in [('vf', 1), ('vz', -1), ('v_br', -1), ('vbr', -1)]:
        for voltage, current in figures(record, key, 'current_A'):
            measured, = bench(part, [f'Itest 0 an {sign * current}'], 'v(an)')[0]
            assert measured == pytest.approx(sign * voltage, rel=.03)
            anchors += 1
    assert anchors
    for impedance, current, hz in figures(record, 'zz', 'current_A', 'frequency_Hz'):
        zener_current = record['electrical_characteristics']['vz']['conditions']['current_A']
        if math.isclose(current, zener_current, rel_tol=1e-6):
            real, imaginary = bench(part, [f'Itest an 0 {current} AC 1'],
                                    'v(an)', f'ac lin 1 {hz} {hz}')[0]
            assert math.hypot(real, imaginary) == pytest.approx(impedance, rel=.05)
    caps = sorted(figures(record, 'cj', 'voltage_V'), key=lambda p: p[1])
    if caps:
        cap, volts = caps[0]
        real, imaginary = bench(part, [f'Vtest an 0 {-volts} AC 1'], 'i(vtest)', 'ac lin 1 1Meg 1Meg')[0]
        assert -imaginary / (math.tau * 1e6) == pytest.approx(cap, rel=.04)


def bjt(record, part):
    sign = 1 if record['subtype'] == 'npn' else -1

    def active(vce, ic):
        rows = bench(part, [f'Vc c 0 {sign * vce}', 'Vb b 0 0'], 'v(b) i(vc) i(vb)',
                     f'dc Vb 0 {sign * 1.5} {sign * .0005}')
        measured = -sign * rows[:, 1]
        assert measured.min() < ic < measured.max()
        return np.interp(ic, measured, rows[:, 0]), np.interp(ic, measured, -sign * rows[:, 2])

    for beta, ic, ce in figures(record, 'hfe', 'current_A', 'voltage_V'):
        if ce >= 1:
            _, ib = active(ce, ic)
            assert ic / ib == pytest.approx(beta, rel=.04)
    for vbe, ic, ce in figures(record, 'vbe', 'current_A', 'voltage_V'):
        if ce >= vbe + .1:
            bias, _ = active(ce, ic)
            assert sign * bias == pytest.approx(vbe, rel=.03)

    model = card(part)
    if ' br=' in model:
        (sat, ic, ib), *_ = figures(record, 'vce_sat', 'current_A', 'base_current_A')
        (vc, _), = bench(part, [f'Ic 0 c {sign * ic}', f'Ib 0 b {sign * ib}'], 'v(c) v(b)')
        assert sign * vc == pytest.approx(sat, rel=.04)
    for name, enabled, driven, grounded in [
        ('cob', 'cjc=', 'c', 'b'), ('cib', 'cje=', 'b', 'c'),
    ]:
        if enabled not in model:
            continue
        (cap, reverse), *_ = figures(record, name, 'voltage_V')
        voltage = sign * reverse if driven == 'c' else -sign * reverse
        # The input capacitance is measured with the collector open.
        other = [f'Vother {grounded} 0 0'] if driven == 'c' else [f'Rother {grounded} 0 1T']
        _, imaginary = bench(part, [f'Vtest {driven} 0 {voltage} AC 1', *other],
                             'i(vtest)', 'ac lin 1 1Meg 1Meg')[0]
        assert -imaginary / (math.tau * 1e6) == pytest.approx(cap, rel=.05)
    if ' tf=' in model:
        (ft, ic, ce), *_ = figures(record, 'ft', 'current_A', 'voltage_V')
        bias, _ = active(ce, ic)
        cr, ci, br, bi = bench(part, [f'Vc c 0 {sign * ce}', f'Vb b 0 {bias} AC 1'],
                               'i(vc) i(vb)', f'ac lin 1 {ft} {ft}')[0]
        assert math.hypot(cr, ci) / math.hypot(br, bi) == pytest.approx(1, rel=.06)


@pytest.mark.parametrize('record', FITS, ids=lambda r: r['id'])
def test_linked_fit_against_record(record):
    part = linked(record)
    if record.get('subcategory') in ('diode-zener', 'diode-led', 'diode-schottky'):
        symbol = record['subcategory'].split('-')[1]
        assert part.model.split()[1] == symbol + '_library'
    {'D': diode, 'Q': bjt}[record['kind']](record, part)


def test_scoped_records_have_a_card_or_explain_why_linking_requires_input():
    for record in RECORDS:
        model, keys, reason, _ = library.model_plan(record)
        if not reason:
            assert model or any(m.get('card') for m in record.get('models', [])) or library.op_amp_card(record)[0]
            continue
        assert library.summary(record)['consult_only'] == reason
        assert library.summary(record)['missing_values'] == keys
        kind = record['kind']
        terminals = dict(a='a', b='b')
        if kind in 'QJMU':
            terminals['c'] = 'c'
        if kind == 'A':
            count = library.channels(record)
            terminals = {k: 'n' + k for k in 'abcdefghijklmn'[:14 if count == 4 else 8]}
            terminals['model'] = {1: 'single-opamp', 2: 'dual-opamp', 4: 'quad-opamp'}[count]
        part = Part(id=kind + '1', value=1, **terminals)
        with pytest.raises(ValueError, match='can only be consulted'):
            library.link(part, record)


@pytest.mark.parametrize('name', ['onsemi-mpf102', 'renesas-2sk1058', 'renesas-2sj162'])
def test_fet_with_supplied_missing_values(name):
    record = library.shipped()[name]
    if record['kind'] == 'J':
        part = linked(record, {'idss': .005, 'vgs_off': 3})
        idss, cutoff = bench(part, ['Vd c 0 15', 'Vg b 0 0'], 'i(vd)', 'dc Vg 0 -3 -3')[:, 0]
        assert -idss == pytest.approx(.005, rel=.02)
        assert -cutoff == pytest.approx(2e-9, rel=.05)
    else:
        part = linked(record, {'vgs_th': 1.3})
        sign = -1 if record['subtype'] == 'pmos' else 1
        vg = sign * (1.3 + (math.sqrt(3) - math.sqrt(.1)) * math.sqrt(12))
        current, = bench(part, [f'Vd c 0 {10 * sign}', f'Vg b 0 {1.3 * sign}'], 'i(vd)')[0]
        assert -sign * current == pytest.approx(.1, rel=.02)
        dc, = bench(part, [f'Vd c 0 {10 * sign}', f'Vg b 0 {vg}'], 'i(vd)')[0]
        assert -sign * dc == pytest.approx(3, rel=.02)
        real, _ = bench(part, [f'Vd c 0 {10 * sign}', f'Vg b 0 {vg} AC 1'], 'i(vd)',
                        'ac lin 1 1000 1000')[0]
        assert abs(real) == pytest.approx(record['electrical_characteristics']['gfs']['typ'], rel=.02)


def test_supplied_zener_and_bjt_points_reach_the_schematic_model():
    zener = next(r for r in RECORDS if r.get('subcategory') == 'diode-zener'
                 and library.summary(r)['missing_values'] == ['breakdown_voltage'])
    zener_point = zener['electrical_characteristics']['vz']
    voltage = zener_point['min']
    current = zener_point['conditions']['current_A']
    part = linked(zener, {'breakdown_voltage': voltage})
    measured, = bench(part, [f'Itest an 0 {current}'], 'v(an)')[0]
    assert -measured == pytest.approx(voltage, rel=.02)

    transistor = library.shipped()['onsemi-2n3904']
    part = linked(transistor, dict(hfe=150, vbe=.68, vbe_current=.01, vbe_vce=1))
    ic, ib = -bench(part, ['Vc c 0 1', 'Vb b 0 .68'], 'i(vc) i(vb)')[0]
    assert ic == pytest.approx(.01, rel=.02)
    assert ic / ib == pytest.approx(150, rel=.02)
