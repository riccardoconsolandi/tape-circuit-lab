"""Library records: what is shipped, linking to a part, and components of your own."""
import json
import math
import runpy

import pytest

from app import library
from app.core import Part
from app.derived import plan
from app.physical.packages import package_for
from app.spice import simulate
from app.core import Circuit


def dual(value=1e5):
    return Part(id='A1', value=value, **{k: 'n' + k for k in 'abcdefgh'})


def part(id, value=1, **fields):
    letters = 'abc' if id[0] in 'QJM' else 'ab'
    return Part(id=id, value=value, **{k: f'n{k}' for k in letters}, **fields)


def own(**changes):
    return dict(id='mio-trasformatore', record_type='device', kind='F', category='magnetics',
                name='Trasformatore del caricatore', origin='ai_mcp', electrical_characteristics={
                    'turns_ratio': dict(typ=.05, unit='1', provenance='USER_MEASURED'),
                    'inductance_primary': dict(typ=2.0, unit='H', provenance='ESTIMATED',
                                               method='from size')}) | changes


def test_every_shipped_record_is_well_formed_and_says_so():
    records = library.shipped()
    assert len(records) > 300
    for record in records.values():
        library.check(record)
        assert record['record_type'] != 'generic'
        assert 'VALIDATED' not in record.get('status', [])


def test_electromechanical_import_requires_an_official_source_that_was_read():
    script = library.LIBRARY.parent / 'scripts' / 'import-library.py'
    incomplete = runpy.run_path(str(script))['incomplete']
    read = dict(id='maker', access='read', official=True)
    unread = dict(read, access='not_accessible')
    mirror = dict(id='mirror', access='read', official=False)
    assert incomplete({'sources': [read]}, 'electromechanical') is None
    assert incomplete({'sources': [unread]}, 'electromechanical') == 'datasheet not read'
    assert incomplete({'sources': [unread, mirror]}, 'electromechanical') == 'unofficial source'
    assert incomplete({'record_type': 'generic', 'sources': [read]}, 'electromechanical') == 'generic'


def test_shipped_electromechanical_records_are_consultation_only():
    path = library.LIBRARY / 'components' / 'electromechanical.json'
    records = json.loads(path.read_text(encoding='utf-8'))['records']
    ids = {r['id'] for r in records}
    assert {'neutrik-np2x', 'mogami-w2524', 'takachi-cube10-m3'} <= ids
    assert ids.isdisjoint({'omron-g5v-2', 'belden-8412', 'bourns-mf-r'})
    reason = 'a verified model in this program'
    targets = [part(kind + '1') for kind in ('K', 'S', 'R')]
    for record in records:
        shipped = library.get(record['id'], None)
        assert shipped == record
        assert any(s.get('access') == 'read' and s.get('official') is True for s in record['sources'])
        if library.cable_model(shipped):
            continue  # A cable with a stated resistance is simulated: test_devices.
        assert plan(shipped) == (('none',), reason, {})
        assert library.summary(shipped)['consult_only'] == reason
        for target in targets:
            with pytest.raises(ValueError, match=f'This record can only be consulted: it lacks {reason}'):
                library.link(target, shipped)
    assert library.search(None, 'neutrik-np2x')['total'] > 0
    assert library.search(None, 'neutrik-np2x', kind='K')['total'] == 0


@pytest.mark.parametrize('name', ['ti-lm7705', 'ti-ina826'])
def test_catalog_marks_records_without_an_insertable_kind_as_consultation(name):
    row, = library.search(None, name)['components']
    assert row['kind'] == 'none'
    assert row['consult_only'] == 'a verified model in this program'
    assert not row['has_card']


def test_consultation_guard_preserves_existing_relay_and_custom_connector(tmp_path):
    connector = part('K1')
    existing = library.get('omron-g5v-2', None)
    assert plan(existing) == (('none',), 'a model in this program', {})
    custom = dict(id='mio-connettore', record_type='device', kind='K',
                  category='connectors', name='Connettore mio', origin='user')
    library.save(custom, tmp_path)
    record = library.get(custom['id'], tmp_path)
    assert plan(record) == (('K',), None, {})
    fields, _ = library.link(connector, record)
    assert fields['device'] == record['id']


def test_every_shipped_card_is_accepted_by_the_simulator_whitelist():
    for record in library.shipped().values():
        for index, _ in enumerate(m for m in record.get('models', []) if m.get('card')):
            fields, _ = library.link(part(record['kind']+'1'), record, index)
            assert fields['model'].startswith('.model')


def test_linking_a_transistor_keeps_the_pinout_of_the_record():
    found = library.search(None, '2n3904 onsemi', 'Q')['components']
    assert 'onsemi-2n3904' in [c['id'] for c in found]
    q = part('Q1')
    record = library.get('onsemi-2n3904', None)
    with pytest.raises(ValueError, match='it lacks hfe'):
        library.link(q, record)
    fields, account = library.link(q, record, values={'hfe': 150, 'vbe': .68,
                                                      'vbe_current': .01, 'vbe_vce': 1})
    linked = Part.model_validate(q.model_dump() | fields)
    assert linked.pinout == 'cba' and 'model from library numbers' in account['simulation']
    assert package_for(linked)['package_id'] == '2n3904'
    with pytest.raises(ValueError, match='another pinout'):
        package_for(linked, 'p2n2222a')
    with pytest.raises(ValueError, match='for a Q'):
        library.link(part('R1'), record)


def test_a_linked_card_simulates():
    record = next(r for r in library.shipped().values()
                  if r['kind'] == 'J' and r.get('subtype') == 'njf' and any(m.get('card') for m in r.get('models', [])))
    j = Part(id='J1', a='drain', b='0', c='s', value=1)
    fields, _ = library.link(j, record)
    circuit = Circuit(parts=[Part(id='V1', a='vcc', b='0', value=9), Part(id='R1', a='vcc', b='drain', value=4700),
                             Part(id='R2', a='s', b='0', value=1000), Part.model_validate(j.model_dump() | fields)])
    result = simulate(circuit, 'op', 'drain')
    assert 0 < result['rows'][0][1+result['nodes'].index('drain')] < 9


def test_a_component_of_your_own_with_partial_data(tmp_path):
    library.save(own(), tmp_path)
    record = library.get('mio-trasformatore', tmp_path)
    assert library.estimated(record) == ['inductance_primary']
    target = Part(id='F1', a='p1', b='0', c='s1', d='0', value=1, model='transformer')
    with pytest.raises(ValueError, match='Missing transformer values: primary_ohms, secondary_ohms'):
        library.link(target, record)
    fields, account = library.link(target, record, values={'primary_ohms': 3, 'secondary_ohms': 4})
    assert fields['turns_ratio'] == .05 and fields['value'] == 2.0
    assert account['copied']['value']['provenance'] == 'ESTIMATED'
    assert account['copied']['primary_ohms'] == {'value': 3, 'provenance': 'USER_SUPPLIED'}
    library.remove('mio-trasformatore', tmp_path)
    with pytest.raises(ValueError, match='Unknown'):
        library.get('mio-trasformatore', tmp_path)


@pytest.mark.parametrize('name, ohms, assumptions', [
    ('lundahl-ll1663', (204, .4), ['primary_ohms: calculated for 2 windings in series']),
    ('lundahl-ll1664', (148, .5), ['primary_ohms: calculated for 2 windings in series']),
    ('lundahl-ll1682', (210, .2), ['primary_ohms: calculated for 2 windings in series',
                                  'secondary_ohms: calculated for 2 windings in parallel']),
])
def test_linked_transformer_ratio_and_inductive_roll_off(name, ohms, assumptions):
    record = library.get(name, None)
    assert library.summary(record)['missing_values'] == []
    target = part('F1', 1, c='out', d='0', coupling=.999)
    fields, account = library.link(target, record)
    assert (fields['primary_ohms'], fields['secondary_ohms']) == ohms
    assert account['assumed'] == assumptions
    assert 'Core saturation, hysteresis and core losses are not simulated' in account['simulation']
    assert account['copied']['primary_ohms']['provenance'] == 'CALCULATED'
    linked = Part.model_validate(target.model_dump() | fields | {'b': '0'})
    circuit = Circuit(parts=[
        Part(id='V1', a='in', b='0', value=1), Part(id='R1', a='in', b='na', value=1000), linked,
    ])
    # Open secondary: n*k times the voltage across Lp in the primary RL divider.
    figures = {'lundahl-ll1663': (35, .041667), 'lundahl-ll1664': (35, .052083),
               'lundahl-ll1682': (100, .03125)}
    inductance, ratio = figures[name]
    corner = (1000 + ohms[0]) / (math.tau * inductance)
    for hz in (.1 * corner, corner, 1000):
        _, gain, _ = simulate(circuit, 'ac', options={'start': hz, 'stop': 2 * hz})['rows'][0]
        x = hz / corner
        assert gain == pytest.approx(.999 * ratio * x / math.hypot(1, x), rel=5e-6)
        if hz == 1000:
            assert gain == pytest.approx(ratio, rel=.002)


def test_transformer_ambiguous_connections_and_existing_values():
    record = library.get('lundahl-ll1530', None)
    target = part('F1', c='out', d='0')
    assert library.summary(record)['missing_values'] == ['value', 'primary_ohms', 'secondary_ohms']
    with pytest.raises(ValueError, match='Missing transformer values: secondary_ohms'):
        library.link(target, record, values={'value': 4, 'primary_ohms': 84})
    supplied = {'value': 4, 'primary_ohms': 84, 'secondary_ohms': 1580}
    fields, account = library.link(target, record, values=supplied)
    assert fields['turns_ratio'] == 3.5
    for key, value in supplied.items():
        assert account['copied'][key] == {'value': value, 'provenance': 'USER_SUPPLIED'}
    with pytest.raises(ValueError, match='already available from the record: turns_ratio'):
        library.link(target, record, values=supplied | {'turns_ratio': 7})
    with pytest.raises(ValueError, match='positive finite number: value'):
        library.link(target, record, values=supplied | {'value': float('nan')})


def test_transformer_ratio_note_pin_agreement_and_record_note_exceptions():
    from app.derived import transformer_values

    record = library.get('lundahl-ll1538', None)
    copied, _ = transformer_values(record)
    assert copied['primary_ohms'] == {'value': 22, 'provenance': 'CALCULATED'}
    assert copied['secondary_ohms']['value'] == 880
    assert library.summary(record | {'packages': []})['missing_values'] == [
        'value', 'primary_ohms', 'secondary_ohms']
    record = library.get('lundahl-ll1620', None)
    copied, _ = transformer_values(record)
    assert copied['primary_ohms'] == {'value': 308, 'provenance': 'MANUFACTURER_SPECIFIED'}
    assert library.summary(record)['missing_values'] == ['value', 'secondary_ohms']


@pytest.mark.parametrize('changes, message', [
    (dict(origin='catalog'), 'origin user or ai_mcp'),
    (dict(id='../x'), 'does not match'),
    (dict(id='onsemi-2n3904'), 'shipped library'),
    (dict(electrical_characteristics={'turns_ratio': dict(typ=1, unit='1', provenance='ESTIMATED')}), 'method'),
])
def test_a_wrong_record_is_refused(tmp_path, changes, message):
    with pytest.raises(ValueError, match=message):
        library.save(own(**changes), tmp_path)
    assert not list(tmp_path.glob('*.json'))


def test_shipped_records_cannot_be_removed(tmp_path):
    with pytest.raises(ValueError, match='your own'):
        library.remove('onsemi-2n3904', tmp_path)


def measured(kind, shape, body, **extra):
    record = own(id='mio-pezzo', kind=kind, category='passive', name='Mio pezzo',
                 electrical_characteristics={},
                 packages=[dict(id='body', shape=shape, mounting='THT', body_mm=body, **extra)])
    if kind == 'C':
        record['polarized'] = False
    if kind == 'Q':
        record |= dict(subtype='npn', category='semiconductors')
    return record


def linked(part_, record):
    library.check(record)
    fields, _ = library.link(part_, record)
    return Part.model_validate(part_.model_dump() | fields)


def test_measurements_become_a_body_of_their_own():
    c = linked(part('C1', 1e-6), measured('C', 'film', [13, 5, 11], pin_pitch_mm=10))
    package = package_for(c)
    assert package['package_id'] == 'body:C:film:ab:13x5x11:10:board'
    assert package['body_mm'] == [13, 5, 11] and package['offsets']['b'] == [4, 0]
    assert package['verification_status'] == 'template'
    q = linked(part('Q1'), measured('Q', 'to-92', [5, 4, 5], terminal_map={'a': 3, 'b': 2, 'c': 1},
                                    pinout_status='documented'))
    assert package_for(q)['pin_order'] == ['c', 'b', 'a']


@pytest.mark.parametrize('kind', ['breadboard', 'stripboard', 'perfboard'])
def test_a_measured_body_is_mounted_and_keeps_its_size(kind):
    from app.physical import execute
    from app.physical.connectivity import compare_electrical_and_physical_topology as compare
    c1 = linked(Part(id='C1', a='out', b='0', value=1e-6), measured('C', 'film', [13, 5, 11], pin_pitch_mm=10))
    circuit = Circuit(parts=[Part(id='V1', a='in', b='0', value=1), Part(id='R1', a='in', b='out', value=1000), c1])
    layout = execute(circuit, None, f'generate_{kind}_layout', {})
    assert layout['validation']['valid'] and compare(circuit, layout)['equivalent']
    assert layout['placements']['C1']['package'] == c1.footprint


def test_a_body_id_is_read_strictly_and_stays_out_of_the_listing():
    from app.physical.packages import CATALOG
    assert 'body:C:film:ab:13x5x11:10:board' in CATALOG
    for wrong in ('body:C:to-92:ab:1x1x1:0:board', 'body:C:film:ab:0x5x11:10:board',
                  'body:Q:to-92:aab:5x4x5:0:board', 'body:x'):
        assert wrong not in CATALOG and CATALOG.get(wrong) is None
    assert not any(key.startswith('body:') for key in CATALOG)


def derived():
    """Every dual op amp of the library whose record says enough."""
    found = []
    for record in library.shipped().values():
        card, _ = library.op_amp_card(record)
        if card:
            found.append((record['id'], card))
    return found


def stage(card, gain, supply=15.0, load=10000, base=1000):
    """Non-inverting stage on two supplies; the second half follows."""
    return Circuit(parts=[
        Part(id='V1', a='vp', b='0', value=supply), Part(id='V2', a='0', b='vn', value=supply),
        Part(id='V3', a='in', b='0', value=0), Part(id='R1', a='m', b='0', value=base),
        Part(id='R2', a='out', b='m', value=base * (gain - 1)), Part(id='R3', a='out', b='0', value=load),
        amplifier(card)])


def amplifier(card):
    """The package with its first amplifier in the stage and the others following ground."""
    from app.ics import LAYOUTS, amplifiers
    found = LAYOUTS[amplifiers(card)]
    keys = 'abcdefghijklmn'
    nets = {keys[i]: f'free{i}' for i in found['spare']}
    nets |= {keys[found['low']]: 'vn', keys[found['high']]: 'vp'}
    for n, (out, minus, plus) in enumerate(found['stages']):
        nets |= ({keys[out]: 'out', keys[minus]: 'm', keys[plus]: 'in'} if n == 0 else
                 {keys[out]: f'o{n}', keys[minus]: f'o{n}', keys[plus]: '0'})
    return Part(id='A1', value=1e5, model=card, provenance='test', **nets)


def test_some_duals_get_a_model_and_others_say_why():
    assert {'ti-tl072', 'ti-opa2134', 'ti-mc33078', 'ti-lm4562'} <= {i for i, _ in derived()}
    with pytest.raises(ValueError, match='it lacks output_headroom_high, output_headroom_low'):
        library.link(dual(), library.shipped()['ti-ne5532'])


@pytest.mark.parametrize('record', [
    r for r in library.shipped().values() if r['kind'] == 'A' and library.summary(r)['missing_values']
], ids=lambda r: r['id'])
def test_opamp_link_with_missing_electrical_points(record):
    fixture = dict(open_loop_gain=5e4, gbw=1e6, output_headroom_high=2., output_headroom_low=3.)
    values = {key: fixture[key] for key in library.summary(record)['missing_values']}
    start = follower('single-opamp' if library.channels(record) == 1 else 'dual-opamp').parts[-1]
    fields, account = library.link(start, record, values=values)
    assert set(account['copied']) == set(values)
    assert 'input offset and bias current' in account['not_modelled']
    q = record['electrical_characteristics']
    gbw = values.get('gbw') or (q.get('gbw') or q['unity_gain_bw'])['typ']
    gain = values.get('open_loop_gain') or q['open_loop_gain']['typ']
    slew = q['slew_rate']['typ']
    corner = gbw / 11
    rows = simulate(stage(fields['model'], 11), 'ac', 'out', {
        'source': 'V3', 'start': corner / 1000, 'stop': corner, 'points_per_decade': 40})['rows']
    assert rows[0][1] == pytest.approx(11 / (1 + 11 / gain), rel=.01)
    assert rows[-1][1] == pytest.approx(rows[0][1] / math.sqrt(2), rel=.06)
    supply = 15 if 'output_headroom_high' in values else 20
    high, low = (values['output_headroom_high'], values['output_headroom_low']) if supply == 15 else (4, 4)
    interval = 40 / slew
    wave = simulate(stage(fields['model'], 1.001, supply=supply, base=1e6), 'tran', 'out', {
        'source': 'V3', 'waveform': 'square', 'offset': -25, 'amplitude': 50,
        'frequency': 1 / (12 * interval), 'stop': 24 * interval, 'maxstep': interval / 200})['rows']
    assert max(r[1] for r in wave) == pytest.approx(supply - high, abs=.35)
    assert min(r[1] for r in wave) == pytest.approx(low - supply, abs=.35)
    slopes = [(b[1] - a[1]) / (b[0] - a[0])
              for a, b in zip(wave, wave[1:]) if b[0] > a[0] and abs(a[1]) < 4]
    assert max(slopes) == pytest.approx(slew, rel=.15)


@pytest.mark.parametrize('name, card', derived())
def test_a_derived_model_keeps_its_datasheet_figures(name, card):
    from app.ics import opamp_parameters
    from app.spice import simulate
    d = opamp_parameters(card)
    gain = 11
    circuit = stage(card, gain)
    op = simulate(circuit, 'op', 'out')
    assert dict(zip(op['nodes'], op['rows'][0][1:]))['out'] == pytest.approx(0, abs=.02)
    corner = d['gbw'] / gain
    rows = simulate(circuit, 'ac', 'out', {'source': 'V3', 'start': min(100.0, corner / 1e3), 'stop': corner,
                                           'points_per_decade': 40})['rows']
    assert rows[0][1] == pytest.approx(gain / (1 + gain / d['gain']), rel=.01)
    assert rows[-1][1] == pytest.approx(rows[0][1] / 2 ** .5, rel=.1)
    noise = simulate(circuit, 'noise', 'out', {'source': 'V3', 'start': 1e3, 'stop': 2e3,
                                               'points_per_decade': 10})
    # The feedback resistors add their own noise to the amplifier's.
    resistors = 1.6576e-20 * 1000 * 10 / 11
    assert noise['input_noise'][0][1] == pytest.approx((d['noise'] ** 2 + resistors) ** .5, rel=.05)
    # A large square step: the output moves at the slew rate and stops at the stated headroom.
    step = 26 / d['slew']
    wave = simulate(stage(card, 1.001, load=d['load'], base=1e6), 'tran', 'out', {
        'source': 'V3', 'waveform': 'square', 'offset': -20, 'amplitude': 40, 'frequency': 1 / (12 * step),
        'stop': 24 * step, 'maxstep': step / 200})['rows']
    values = [row[1] for row in wave]
    assert max(values) == pytest.approx(15 - d['high'], abs=.35)
    assert min(values) == pytest.approx(-15 + d['low'], abs=.35)
    slopes = [(b[1] - a[1]) / (b[0] - a[0]) for a, b in zip(wave, wave[1:]) if b[0] > a[0] and abs(a[1]) < 5]
    assert max(slopes) == pytest.approx(d['slew'], rel=.2)


def test_an_unloaded_output_stays_within_the_rails():
    from app.spice import simulate
    card = dict(derived())['ti-opa2197']
    rows = simulate(stage(card, 1.001, load=1e8, base=1e7), 'tran', 'out', {
        'source': 'V3', 'waveform': 'square', 'offset': -20, 'amplitude': 40, 'frequency': 1e4,
        'stop': 3e-4, 'maxstep': 1e-7})['rows']
    assert -15.02 < min(r[1] for r in rows) and max(r[1] for r in rows) < 15.02


@pytest.mark.parametrize('kind', ['breadboard', 'stripboard', 'perfboard'])
def test_a_linked_op_amp_is_mounted(kind):
    from app.physical import execute
    circuit = stage(dict(derived())['ti-opa2134'], 11, supply=9)
    layout = execute(circuit, None, f'generate_{kind}_layout', {})
    assert layout['validation']['valid']
    assert layout['placements']['A1']['package'] == 'dual-opamp-dip8'


def test_a_card_from_another_component_does_not_stay():
    opa = library.shipped()['ti-opa2134']
    first = dual()
    fields, _ = library.link(first, opa)
    linked_part = Part.model_validate(first.model_dump() | fields)
    with pytest.raises(ValueError, match='it lacks output_headroom'):
        library.link(linked_part, library.shipped()['ti-ne5532'])
    again, _ = library.link(linked_part, library.shipped()['ti-ne5532'],
                            values={'output_headroom_high': 3, 'output_headroom_low': 3})
    assert again['model'] != linked_part.model and again['device'] == 'ti-ne5532'


@pytest.mark.parametrize('text', ['opamp(gain=1)', 'opamp(gain=1e5 gbw=1e6 slew=1e6 ohms=1 limit=1 high=1 '
                                  'low=1 noise=1e-9 supply=nan)', 'opamp(.include x)'])
def test_a_broken_card_is_refused(text):
    with pytest.raises(ValueError):
        Part(id='A1', a='a', b='b', c='c', d='d', e='e', f='f', g='g', h='h', value=1, model=text)


def follower(model, value=1e5):
    """Every amplifier of the package as a follower of its own input."""
    from app.ics import LAYOUTS, amplifiers
    found = LAYOUTS[amplifiers(model)]
    keys = 'abcdefghijklmn'
    nets = {keys[i]: f'free{i}' for i in found['spare']}
    nets |= {keys[found['low']]: 'vn', keys[found['high']]: 'vp'}
    parts = [Part(id='V1', a='vp', b='0', value=9), Part(id='V2', a='0', b='vn', value=9)]
    for n, (out, minus, plus) in enumerate(found['stages'], 1):
        nets |= {keys[out]: f'out{n}', keys[minus]: f'out{n}', keys[plus]: f'in{n}'}
        parts += [Part(id=f'V{n + 2}', a=f'in{n}', b='0', value=n / 2),
                  Part(id=f'R{n}', a=f'out{n}', b='0', value=10000)]
    extra = {} if '(' not in model else {'provenance': 'test'}
    return Circuit(parts=[*parts, Part(id='A1', value=value, model=model, **nets, **extra)])


def test_singles_and_quads_of_the_library_are_dual_like_parts():
    from app.erc import check
    records = library.shipped()
    assert library.channels(records['ti-tl071']) == 1
    assert library.channels(records['ti-tl074']) == 4
    assert library.channels(records['ti-tl072']) == 2
    modelled = [library.channels(r) for r in records.values() if r['kind'] == 'A' and library.op_amp_card(r)[0]]
    assert modelled.count(1) > 10 and modelled.count(4) > 5 and modelled.count(2) >= 20
    for model in ('single-opamp', 'quad-opamp'):
        assert not [f for f in check(follower(model)) if f['code'] == 'loose_terminal']


@pytest.mark.parametrize('name', ['single-opamp', 'quad-opamp', 'ti-tl071', 'ti-tl074', 'ti-opa134'])
def test_every_amplifier_of_the_package_works(name):
    from app.spice import simulate
    model = name if name.endswith('opamp') else library.op_amp_card(library.shipped()[name])[0]
    circuit = follower(model)
    op = simulate(circuit, 'op', 'out1')
    found = dict(zip(op['nodes'], op['rows'][0][1:]))
    stages = 4 if name in ('quad-opamp', 'ti-tl074') else 1
    for n in range(1, stages + 1):
        assert found[f'out{n}'] == pytest.approx(n / 2, abs=.01)


@pytest.mark.parametrize('kind', ['breadboard', 'stripboard', 'perfboard'])
@pytest.mark.parametrize('model, package', [('single-opamp', 'single-opamp-dip8'),
                                            ('quad-opamp', 'quad-opamp-dip14')])
def test_singles_and_quads_are_mounted(kind, model, package):
    from app.physical import execute
    from app.physical.connectivity import compare_electrical_and_physical_topology as compare
    circuit = follower(model)
    layout = execute(circuit, None, f'generate_{kind}_layout', {})
    assert layout['validation']['valid'] and compare(circuit, layout)['equivalent']
    assert layout['placements']['A1']['package'] == package


def test_a_single_cannot_take_a_dual_record():
    with pytest.raises(ValueError):
        library.link(follower('single-opamp').parts[-1], library.shipped()['ti-tl072'])


def test_compatible_search_pages_and_manufacturer_filter():
    npn = part('Q1', model='npn')
    all_rows = library.search(None, kind='Q', limit=50)
    candidates = library.search(None, part=npn, limit=1)
    assert 'onsemi' in candidates['manufacturers']
    assert candidates['total'] > 1
    assert candidates['total'] < all_rows['total']
    pages = [library.search(None, part=npn, limit=3, offset=i)
             for i in range(0, candidates['total'], 3)]
    rows = [row for page in pages for row in page['components']]
    assert len({row['id'] for row in rows}) == candidates['total']
    assert any(row['id'] == 'onsemi-2n3904' for row in rows)
    assert all((row['consult_only'] is None or row['missing_values']) and row['subtype'] != 'pnp' for row in rows)
    filtered = library.search(None, '2n3904', part=npn, manufacturer='onsemi')
    assert [row['id'] for row in filtered['components']] == ['onsemi-2n3904']
    assert library.search(None, '2n3904', part=part('Q1', model='pnp'))['total'] == 0


def test_compatible_search_checks_terminal_layout_and_builtin_chip():
    single = Part(id='A1', value=1e5, model='single-opamp',
                  **{k: 'n' + k for k in 'abcdefgh'})
    assert library.search(None, part=single)['components']
    assert all(row['amplifiers'] == 1 for row in library.search(None, part=single)['components'])
    assert all(row['amplifiers'] == 2 for row in library.search(None, part=dual())['components'])
    timer = Part(id='W1', model='ne555', value=1, **{k: 'n' + k for k in 'abcdefgh'})
    # Single timers with this pin order take the same wires.
    assert {row['chip'] for row in library.search(None, part=timer)['components']} == {'ne555', 'tlc555', 'lm555', 'lmc555', 'icm7555'}
    triode = Part(id='H1', model='dual-triode', value=1,
                  **{k: 'n' + k for k in 'abcdefghi'})
    assert library.search(None, 'el34', part=triode)['total'] == 0
    pentode = Part(id='H1', model='pentode', value=1, a='a', b='b', c='c', d='e', e='e', f='f', g='g')
    assert 'tube-el34' in {row['id'] for row in library.search(None, 'el34', part=pentode)['components']}


def test_a_speaker_goes_back_to_the_generic_one():
    start = Part(id='Y1', a='a', b='0', value=1, model='visaton-frs8', watts=30)
    fields, _ = library.link(start, library.shipped()['eminence-820h'])
    back = library.unlink(Part.model_validate(start.model_dump() | fields))
    assert Part.model_validate(start.model_dump() | fields | back).model == 'visaton-frs8'


@pytest.mark.parametrize('maker', [None, 'Lundahl'])
def test_models_that_simulate_at_once_come_before_those_missing_a_value(maker):
    transformer = Part(id='F1', value=1, a='p1', b='p2', c='s1', d='s2')
    pages = library.search(None, part=transformer, manufacturer=maker, limit=50)
    lacking = [bool(row['missing_values']) for row in pages['components']]
    assert lacking[0] is False and True in lacking and lacking == sorted(lacking)
    first_page = library.search(None, part=transformer, manufacturer=maker, limit=1)
    assert first_page['total'] == pages['total']
    assert first_page['components'] == pages['components'][:1]
