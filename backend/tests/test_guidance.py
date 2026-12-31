"""The guides given to an AI client: their limits, and every example run on the real service."""
import json
import os
import re
import secrets
import tempfile

import pytest
from starlette.testclient import TestClient

os.environ.setdefault('TAPE_DATA', tempfile.mkdtemp())
os.environ.setdefault('TAPE_TOKEN', secrets.token_hex())

from app import bridge, compact, guidance, main  # noqa: E402
from app.persistence import Store  # noqa: E402
from app.tool_fields import FIELDS  # noqa: E402


@pytest.fixture
def api(tmp_path, monkeypatch):
    monkeypatch.setattr(main, 'store', Store(tmp_path))
    with TestClient(main.app, headers={'Authorization': 'Bearer ' + main.token}) as client:
        def send(op, **data):
            if data.pop('current', True):
                data['revision'] = client.post('/api/state', json={}).json()['revision']
            reply = client.post(f'/api/v1/{op}', json=data)
            assert reply.status_code == 200, (op, data, reply.text[:400])
            return reply.json()
        send.plain = lambda op, **d: client.post(f'/api/v1/{op}', json=d).json()
        yield send


def examples(topic):
    """JSON objects of a guide that name an operation."""
    text, found, decoder = guidance.GUIDES[topic].replace('REV', '0'), [], json.JSONDecoder()
    for at in (m.start() for m in re.finditer(r'\{"operation"', text)):
        found.append(decoder.raw_decode(text[at:])[0])
    return found


def stage(api):
    """The transistor stage of guide start."""
    api('create')   # A new store opens on the RC example.
    first = examples('start')[0]
    api(first['operation'], **{k: v for k, v in first['payload'].items() if k != 'revision'})


def test_limits_of_the_clients():
    assert len(guidance.INSTRUCTIONS) <= 2000
    assert len(guidance.CIRCUIT_TOOL) <= 2048 and len(guidance.GUIDE_TOOL) <= 2048
    assert guidance.CIRCUIT_TOOL.isascii() and guidance.GUIDE_TOOL.isascii()
    # Codex: the first 512 characters hold a complete text.
    first = guidance.INSTRUCTIONS.split('\n\n')[0]
    assert len(first) <= 512
    for word in ('guide', 'validate_circuit', 'mains', 'language', 'questions'):
        assert word in first
    assert all(len(text) < 6000 for text in guidance.GUIDES.values())
    assert all((g + '\n' + guidance.INSTRUCTIONS).isascii() for g in guidance.GUIDES.values())


def test_the_design_questions_are_asked_for_everywhere():
    """A client may read only one of these texts."""
    for text in (guidance.INSTRUCTIONS, guidance.CIRCUIT_TOOL, guidance.GUIDES['questions']):
        assert 'design questions' in text.lower() and '10' in text
    for word in ('Vague', 'Detailed specification'):
        assert word in guidance.INSTRUCTIONS and word in guidance.GUIDES['questions']
    for text in (guidance.GUIDES['start'], guidance.GUIDE_TOOL, guidance.DESIGN_PROMPT):
        assert 'questions' in text
    assert 'questions' in guidance.TOPICS


def test_source_and_supply_questions_drive_the_design():
    questions = guidance.GUIDES['questions']
    for prompt in (guidance.INSTRUCTIONS, questions):
        assert 'always ask about sources and supply' in prompt.lower()
        assert 'details already given' in prompt and 'decide yourself' in prompt

    sources, supply = questions.split('- Sources: ')[1].split('- Supply: ')
    supply, examples = supply.split('Typical values to propose')
    for detail in ('how many', 'guitar, bass', 'dynamic or condenser microphone',
                   'line, sensor, generator', 'typical and maximum level', 'explicit unit',
                   'output impedance', 'frequency range', 'sine, several tones, or audio file'):
        assert detail in sources
    for detail in ('voltage', 'single or dual', 'battery or certified isolated adapter',
                   'current', 'voltage tolerance or flat-battery voltage'):
        assert detail in supply
    assert "not specifications for the person's device" in examples
    assert '0.1 V peak typical' in examples and 'single 9 V battery' in examples
    assert 'Use the answers in the schematic' in examples
    assert 'Use the agreed levels' in examples
    assert 'peak volts for transient amplitudes' in ' '.join(examples.split())
    assert 'pascal (Pa)' in examples
    assert '`run_dynamic_transfer` (dBV RMS' in examples


def test_every_named_operation_exists():
    known = set(bridge.Operation.__args__) | set(FIELDS) | {'guide'}
    listed = guidance.CIRCUIT_TOOL.split('Read:')[1].split('Modes:')[0]
    listed += guidance.CIRCUIT_TOOL.split('Show the person:')[1].split('\n\n')[0]
    names = set(re.findall(r'\b[a-z]+(?:_[a-z]+)+\b', re.sub(r'\([^)]*\)', '', listed)))
    assert names <= known, names - known
    for text in guidance.GUIDES.values():
        for name in re.findall(r'`([a-z_]+)`', text):
            assert name in known | {'value', 'model', 'circuit', 'status', 'data', 'revision', 'job'}, name


def test_examples_run(api):
    stage(api)
    for topic in guidance.TOPICS:
        for example in examples(topic):
            if example['operation'] == 'transaction':
                continue
            data = {k: v for k, v in example['payload'].items() if k != 'revision'}
            api(example['operation'], **data)


def test_start_example_is_a_working_amplifier(api):
    stage(api)
    assert api('validate_circuit')['valid']
    # Bias by hand: Thevenin of the divider, one junction, and the base current for a gain of 100 to 400.
    thevenin, ohms = 9*22/122, 100000*22000/122000
    low, high = ((thevenin-.65)/(1+ohms/(beta*1000)) for beta in (100, 400))
    assert low < api('get_node_voltage', node='emit')['volts'] < high+.03
    # Gain: collector load 4.7k in parallel with 100k, over 1k and re.
    load = 4700*100000/104700
    assert api('calculate_gain', probe='out', options={'source': 'V1'})['gain'] == pytest.approx(load/1026, rel=.03)


def test_analysis_table(api):
    stage(api)
    def run(mode, **options):
        return api('simulate', mode=mode, probe='out', options={'source': 'V1', **options})
    run('tran', waveform='sine', amplitude=.1, frequency=1000, stop=.005, maxstep=5e-6, probes=['out', 'coll'])
    run('imd', frequency1=900, frequency2=1000, amplitude=.05)
    run('zout')
    run('impedance')
    run('dc', start=-1, stop=1, steps=21)
    run('family', part='R3', values=[2200, 4700], analysis='ac')
    run('monte', tolerances={'R1': .05}, steps=3, metric='ac_gain')
    run('sensitivity', parts=['R3'], metric='ac_gain')
    run('temperature', start=0, stop=50, steps=3)
    run('headroom', low=2, high=9, amplitude=.1, waveform='sine')
    run('power', amplitude=.1, waveform='sine', stop=.005, load='R5')
    run('curves', part='Q1')


def test_parts_table(api):
    """Every model named in the table is accepted with the terminals of the table."""
    nets = [f'n{i}' for i in range(18)]
    def add(name, count, value=1, **fields):
        api('create')
        pins = dict(zip('abcdefghijklmnopqr', nets[:count]))
        api('transaction', edits=[{'op': 'add', 'part': {'id': name, **pins, 'value': value, **fields}}])
    zeners = ['zener-'+z for z in '3v3 4v7 5v1 6v2 9v1 12v 15v 24v'.split()]
    for m in ['silicon-signal', 'rectifier', 'schottky', 'germanium', 'led-red', 'led-green', 'led-orange',
              'led-yellow', 'led-blue', 'led-white', 'led-infrared', *zeners]:
        add('D1', 2, model=m)
    for m in ('2n3904', '2n2222', 'pnp', 'npn', 'germanium-pnp', 'germanium-npn'):
        add('Q1', 3, model=m)
    for name, m in (('J1', 'njf'), ('J1', 'pjf'), ('M1', 'nmos'), ('M1', 'pmos')):
        add(name, 3, model=m)
    add('U1', 3, 100000)
    add('T1', 3)
    for m in ('tl072', ''):
        add('A1', 8, 100000, model=m)
    add('H1', 9, model='dual-triode')
    nets[3] = nets[4]
    add('H1', 7, model='pentode')
    nets[3] = 'n3'
    add('F1', 4, 10, turns_ratio=.05, coupling=.99, primary_ohms=100, secondary_ohms=1)
    add('P1', 3, 10000, law='reverse-log', position=.2)
    for m, n in (('spst', 2), ('spdt', 3), ('dpdt', 6), ('3pdt', 9), ('rotary4', 5), ('rotary6', 7), ('rotary12', 13)):
        add('S1', n, .01, model=m, position=0)
    for m, n in (('ts', 2), ('trs', 3), ('ts-3.5', 2), ('trs-3.5', 3), ('trrs-3.5', 4), ('xlr3', 3), ('rca', 2)):
        add('K1', n, model=m)
    for m, v in (('voltmeter', '10meg'), ('ammeter', .01), ('vu', '10k')):
        add('N1', 2, v, model=m)
    for m in ('visaton-frs8', 'headphone-32'):
        add('Y1', 2, model=m)
    for m, n in (('dynamic', 3), ('condenser', 3), ('electret', 2), ('shure-sm58', 3)):
        add('G1', n, model=m)
    add('W1', 8, model='that2180')
    add('W1', 18, model='lm3914')


def test_switch_position(api):
    """Position 0 joins the common to b, as the table says."""
    api('create')
    api('transaction', edits=[{'op': 'add', 'part': p} for p in (
        dict(id='V1', a='x', b='0', value=5), dict(id='S1', a='x', b='left', c='right', value=.01, model='spdt', position=0),
        dict(id='R1', a='left', b='0', value=1000), dict(id='R2', a='right', b='0', value=1000))])
    assert api('get_node_voltage', node='left')['volts'] == pytest.approx(5, abs=.01)
    assert api('get_node_voltage', node='right')['volts'] == pytest.approx(0, abs=.01)


def test_brief_results_fit_and_keep_the_figures(api):
    stage(api)
    for mode in ('op', 'ac', 'tran', 'fft', 'imd', 'zout', 'impedance', 'dc', 'spectrum', 'power', 'scope'):
        options = {'source': 'V1', 'amplitude': .05, 'details': True} if mode == 'op' else {'source': 'V1', 'amplitude': .05}
        full = api('simulate', mode=mode, probe='out', options=options)
        short = compact.brief('simulate', full)
        assert len(json.dumps(short)) < 12000, (mode, len(json.dumps(short)))
        for key in ('thd_percent', 'imd_percent', 'frequency_features', 'waveform_features', 'metrics', 'noise_report'):
            assert short.get(key) == full.get(key)
    rows = [[i, i*i] for i in range(1000)]
    assert compact.thin(rows)[0] == rows[0] and compact.thin(rows)[-1] == rows[-1] and len(compact.thin(rows)) == compact.ROWS


def test_brief_state_loses_nothing_but_defaults(api):
    stage(api)
    full = api.plain('state')
    short = compact.brief('state', full)
    from app.core import Circuit
    assert Circuit.model_validate(short['circuit']) == Circuit.model_validate(full['circuit'])
    assert len(json.dumps(short)) < len(json.dumps(full))/3


def test_areas_recipe_keeps_blocks_apart(api):
    """set_area and auto_layout after each block: every part ends in its own area."""
    blocks = {'Input': [('C1', 'in', 'x'), ('R1', 'x', '0'), ('R2', 'x', 'y')],
              'Tone': [('R3', 'y', 'z'), ('C2', 'z', '0'), ('R4', 'z', 'w'), ('C3', 'w', '0')],
              'Output': [('R5', 'w', 'out'), ('R6', 'out', '0')], 'Supply': [('V1', 'in', '0'), ('R7', 'in', '0')]}
    api('create')
    for name, parts in blocks.items():
        api('transaction', edits=[{'op': 'add', 'part': dict(id=i, a=a, b=b, value=1)} for i, a, b in parts])
        api('set_area', name=name, parts=[p[0] for p in parts])
        api('auto_layout')
    found = {a['name']: sorted(a['parts']) for a in api.plain('list_areas')['areas']}
    assert found == {name: sorted(p[0] for p in parts) for name, parts in blocks.items()}


def test_a_measured_plot_can_be_shown(api):
    """The job that show_plot asks for is in the answer, short or full."""
    stage(api)
    answer = api('simulate', mode='ac', probe='out', options={'source': 'V1'})
    assert compact.brief('simulate', answer)['job'] == answer['job']
    shown = api('show_plot', job=answer['job'])['presentation']
    assert shown['show'] == 'plot' and shown['job'] == answer['job']
    for op in ('calculate_thd', 'calculate_cutoff_frequency'):
        assert api('show_plot', job=api(op, probe='out', options={'source': 'V1', 'amplitude': .05})['job'])
