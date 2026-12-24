import pytest
from app.core import Circuit, Part, lowpass
from app.physical import execute


def divider():
    return Circuit(parts=[
        Part(id='V1',a='vin',b='0',value=10),
        Part(id='R1',a='vin',b='out',value=100),
        Part(id='R2',a='out',b='0',value=100),
    ])


def validate(circuit, board):
    return execute(circuit, board, 'validate_physical_layout', {})


def test_nominal_rating_screen_and_template_limit():
    c=divider()
    board=execute(c,{},'generate_perfboard_layout',{})
    assert board['validation']['valid']
    assert board['validation']['assembly_verified'] is False
    r1=c.parts[1]
    r1.watts=.3
    r1.amps=.06
    r1.volts=6
    report=validate(c,board)
    assert report['valid']
    measurement=report['rating_screen']['components']['R1']
    assert measurement['V_ab']==pytest.approx(5)
    assert measurement['A_terminal_a']==pytest.approx(.05)
    assert measurement['mean_W']==pytest.approx(.25)
    r1.watts=.2
    r1.amps=.04
    r1.volts=4
    report=validate(c,board)
    assert report['connectivity_valid']
    assert not report['valid']
    for word in ('voltage','current','dissipation'):
        assert any(word in error for error in report['errors'])


def test_nominal_reverse_polarity():
    c=lowpass()
    board=execute(c,{},'generate_stripboard_layout',{'packages':{'C1':'electrolytic'}})
    assert board['validation']['valid']
    c.parts[0].value=-1
    report=validate(c,board)
    assert not report['valid']
    assert any('reverse bias' in error for error in report['errors'])


def test_documented_package_catalog_pinout_and_model_family():
    from app.physical.packages import CATALOG, package_for
    for identity, kind, expected, model in [
        ('onsemi-2n3906','Q','cba','pnp'),
        ('interfet-j201','J','cab','njf'),
        ('fairchild-2n7000','M','cba','nmos'),
    ]:
        p=Part(id=kind+'1', a='out', b='gate', c='0', value=1, model=model)
        pkg=package_for(p,identity)
        assert pkg['pin_order']==list(expected)
        assert pkg['datasheet_reference'].startswith('https://')
        p.model={'Q':'npn','J':'pjf','M':'pmos'}[kind]
        with pytest.raises(ValueError,match='polarity'):
            package_for(p,identity)
    assert CATALOG['ti-tl072-pdip']['compatible']==[]
    assert CATALOG['ti-tl072-pdip']['offsets']=={}
    assert CATALOG['ti-tl072-pdip']['footprint'] is None
    assert [pin['label'] for pin in CATALOG['ti-tl072-pdip']['pins']][-1]=='VCC+'
    assert CATALOG['alpha-sf17020f-3pdt']['compatible']==[]
    assert CATALOG['bourns-pdb181-gtr']['pin_order']==list('acb')
    assert CATALOG['switchcraft-11']['pin_order']==list('ab')
    p=Part(id='P1',a='vin',b='0',c='out',value=47000)
    with pytest.raises(ValueError,match='ordering value'):
        package_for(p,'bourns-pdb181-gtr')


def test_mosfet_nominal_catalog_screen():
    c=Circuit(parts=[
        Part(id='V1',a='gate',b='0',value=21),
        Part(id='V2',a='supply',b='0',value=1),
        Part(id='R1',a='supply',b='out',value=1000),
        Part(id='M1',a='out',b='gate',c='0',value=1,model='nmos'),
    ])
    with pytest.raises(ValueError,match='gate-source voltage'):
        execute(c,{},'generate_perfboard_layout',{'packages':{'M1':'fairchild-2n7000'}})
    c.parts[0].value=3
    assert execute(c,{},'generate_perfboard_layout',{'packages':{'M1':'fairchild-2n7000'}})['validation']['valid']


def test_voltage_span_can_exceed_source_voltage():
    # 1 mA through 100 kΩ establishes 100 V despite no voltage source.
    c=Circuit(parts=[
        Part(id='I1',a='0',b='out',value=.001),
        Part(id='R1',a='out',b='0',value=100000),
    ])
    with pytest.raises(ValueError,match='Breadboard excluded'):
        execute(c,{},'generate_breadboard_layout',{})
    report=execute(c,{},'generate_perfboard_layout',{})['validation']
    assert any('voltage span' in w for w in report['hazards'])


def diode_circuit(resistance):
    return Circuit(parts=[
        Part(id='V1',a='vin',b='0',value=5),
        Part(id='R1',a='vin',b='x',value=resistance),
        Part(id='D1',a='x',b='0',value=1,model='d'),
    ])


def test_diode_forward_current_above_the_documented_rating_is_refused():
    # ngspice gives about 0.42 A through 10 ohm; the 1N4148 entry allows 0.3 A.
    with pytest.raises(ValueError,match=r'forward current \(A\) 0\.4\d* exceeds rating 0\.3'):
        execute(diode_circuit(10),{},'generate_perfboard_layout',{'packages':{'D1':'1n4148'}})
    ok=execute(diode_circuit(1000),{},'generate_perfboard_layout',{'packages':{'D1':'1n4148'}})
    assert ok['validation']['valid']
    assert ok['validation']['rating_screen']['components']['D1']['A_terminal_a']<.01


def bjt_circuit(base_resistance):
    return Circuit(parts=[
        Part(id='V1',a='vcc',b='0',value=5),
        Part(id='V2',a='bb',b='0',value=3),
        Part(id='R1',a='vcc',b='col',value=10),
        Part(id='R2',a='bb',b='base',value=base_resistance),
        Part(id='Q1',a='col',b='base',c='0',value=1,model='npn'),
    ])


def test_collector_current_above_the_documented_rating_is_refused():
    with pytest.raises(ValueError,match=r'collector current \(A\) 0\.2\d* exceeds rating 0\.2'):
        execute(bjt_circuit(1000),{},'generate_perfboard_layout',{'packages':{'Q1':'2n3904'}})
    ok=execute(bjt_circuit(100000),{},'generate_perfboard_layout',{'packages':{'Q1':'2n3904'}})
    assert ok['validation']['valid']


def test_op_amp_supply_below_the_documented_minimum_is_refused():
    from test_multipin_physical import dual
    c=dual()
    rail=next(p for p in c.parts if p.id=='V3')
    rail.value=5
    with pytest.raises(ValueError,match=r'supply voltage 5 V below documented operating minimum 7'):
        execute(c,{},'generate_perfboard_layout',{'packages':{'A1':'tl072-pdip8-footprint'}})
    rail.value=9
    assert execute(c,{},'generate_perfboard_layout',{'packages':{'A1':'tl072-pdip8-footprint'}})['validation']['valid']



@pytest.fixture
def isolated_screen_cache():
    from app.physical.ratings import _screen
    _screen.cache_clear()
    yield
    _screen.cache_clear()


def test_missing_current_measurement_rejects_rating_screen(monkeypatch, isolated_screen_cache):
    from app import analysis
    c = divider()
    board = execute(c, {}, 'generate_perfboard_layout', {})
    c.parts[1].amps = .06
    monkeypatch.setattr(analysis, 'measure', lambda *args: {'components': {}})
    report = validate(c, board)
    assert not report['valid']
    assert report['rating_screen']['status'] == 'failed'
    assert any('unavailable' in error.lower() for error in report['errors'])


def test_nonfinite_operating_point_rejects_rating_screen(monkeypatch, isolated_screen_cache):
    from app import spice
    c = divider()
    board = execute(c, {}, 'generate_perfboard_layout', {})
    c.parts[1].volts = 6
    original = spice.simulate
    def invalid_result(*args):
        data = original(*args)
        data['rows'][0][1] = float('nan')
        return data
    monkeypatch.setattr(spice, 'simulate', invalid_result)
    report = validate(c, board)
    assert not report['valid']
    assert report['rating_screen']['status'] == 'failed'
    assert any('unavailable' in error.lower() for error in report['errors'])


@pytest.mark.parametrize('peak', [float('nan'), float('inf'), -1.0])
def test_invalid_peak_current_rejects_rating_screen(monkeypatch, peak, isolated_screen_cache):
    from app import analysis
    c = divider()
    board = execute(c, {}, 'generate_perfboard_layout', {})
    c.parts[1].amps = .06
    monkeypatch.setattr(analysis, 'measure', lambda *args: {
        'components': {'R1': {'peak_A': peak, 'mean_W': .25}},
    })
    report = validate(c, board)
    assert not report['valid']
    assert report['rating_screen']['status'] == 'failed'
    assert any(('negative' if peak == -1 else 'non-finite') in error.lower() for error in report['errors'])


def test_missing_semiconductor_terminal_current_rejects_screen(monkeypatch, isolated_screen_cache):
    from app import analysis
    from app.physical.ratings import _screen
    c = diode_circuit(1000)
    board = execute(c, {}, 'generate_perfboard_layout', {'packages': {'D1': '1n4148'}})
    _screen.cache_clear()
    monkeypatch.setattr(analysis, 'measure', lambda *args: {
        'components': {'D1': {'peak_A': .001, 'mean_W': .001}},
    })
    report = validate(c, board)
    assert not report['valid']
    assert report['rating_screen']['status'] == 'failed'


def test_incomplete_measurement_cannot_raise_or_validate(monkeypatch, isolated_screen_cache):
    from app import analysis
    c = divider()
    board = execute(c, {}, 'generate_perfboard_layout', {})
    c.parts[1].amps = .06
    monkeypatch.setattr(analysis, 'measure', lambda *args: {
        'components': {'R1': {'peak_A': .05}},
    })
    report = validate(c, board)
    assert not report['valid']
    assert report['rating_screen']['status'] == 'failed'


def test_unmodelled_connector_current_is_not_reported_as_zero():
    c = divider()
    c.parts.append(Part(id='K1', a='out', b='0', value=1, model='ts'))
    board = execute(c, {}, 'generate_perfboard_layout', {})
    c.parts[-1].amps = .01
    report = validate(c, board)
    measurement = report['rating_screen']['components']['K1']
    assert 'peak_terminal_A' not in measurement
    assert 'A_terminal_a' not in measurement
    assert 'mean_W' not in measurement
    assert not report['valid']
    assert report['rating_screen']['status'] == 'failed'
    assert any('unmodelled' in error.lower() for error in report['errors'])
