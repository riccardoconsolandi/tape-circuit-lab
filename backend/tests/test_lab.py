"""Signal calibration and end-to-end ngspice spectral / audio tests."""
import io
import base64

import numpy as np
import pytest
import soundfile as sf

from app.demos import demo
from app.lab import spectrum, analyze, encode


def test_coherent_calibration():
    phase = np.arange(8192)*2*np.pi*16/8192
    signal = 2+.7*(np.sin(phase)+.03*np.cos(2*phase)+.04*np.sin(3*phase))
    _, harmonics, thd, thdn = spectrum(signal)
    assert harmonics[:3] == pytest.approx([.7,.021,.028], abs=1e-12)
    assert thd == pytest.approx(5, abs=1e-10)
    assert thdn == pytest.approx(5, abs=1e-10)
    with pytest.raises(ValueError):
        spectrum(np.ones(8192))


def test_fft_rc():
    d = analyze(demo('rc'),'fft','out')
    print('RC H1 / THD %',d['harmonics'][0],d['thd_percent'])
    assert d['harmonics'][0] == pytest.approx(1/np.hypot(1,2*np.pi),rel=.0001)
    assert d['thd_percent'] < .001


@pytest.mark.parametrize('rate',[44100,48000,96000])
def test_wav(rate):
    x = .4*np.sin(np.arange(rate//10)*2*np.pi*1000/rate)
    source = encode(np.stack([x,-x],axis=1), rate)
    result = analyze(demo('divider'),'audio','out',dict(wav=source,channel='left',offset=.2))
    wet, actual = sf.read(io.BytesIO(base64.b64decode(result['wet'])))
    assert actual == rate and wet.shape == x.shape
    assert np.mean(wet) == pytest.approx(0,abs=2e-7)
    assert result['dc'] == pytest.approx(.1,abs=2e-5)
    gain = np.linalg.norm(wet)/np.linalg.norm(x)/result['gain']
    print(rate, 'divider output/input',gain)
    assert gain == pytest.approx(.5,rel=.005)


@pytest.mark.parametrize('factor,out_rate', [(4, 44100), (8, 96000), (2, None)])
def test_oversampling_and_output_rate(factor, out_rate):
    """A 1 kHz tone keeps its level and frequency whatever the two rates are."""
    x = .4*np.sin(np.arange(4800)*2*np.pi*1000/48000)
    d = analyze(demo('divider'), 'audio', 'out', dict(wav=encode(x, 48000), oversampling=factor, output_rate=out_rate))
    volts, rate = sf.read(io.BytesIO(base64.b64decode(d['raw_wav'])))
    assert rate == (out_rate or 48000) == d['output_rate'] and d['oversampling'] == factor
    assert len(volts) == pytest.approx(rate/10, abs=1)
    inner = volts[rate//50:rate//50+int(rate*.06)]
    t = np.arange(len(inner))/rate
    level = 2*abs(np.mean(inner*np.exp(-2j*np.pi*1000*t)))
    assert level == pytest.approx(.2, rel=.002)


def test_audio_source_resistance():
    """1 kohm feeding a 2 x R divider: the level falls by the resistor ratio."""
    c = demo('divider')
    total = sum(p.value for p in c.parts if p.id[0] == 'R')
    source = encode(.4*np.sin(np.arange(4800)*2*np.pi*1000/48000), 48000)
    peak = [np.std(np.array(analyze(c, 'audio', 'out', dict(wav=source, source_ohms=ohms))['rows'])[:, 1])
            for ohms in (0, 1000)]
    assert peak[1]/peak[0] == pytest.approx(total/(total+1000), rel=1e-3)


@pytest.mark.parametrize('bad', [dict(oversampling=3), dict(output_rate=12345), dict(source_ohms=-1),
                                 dict(oversampling=8, frames=48000)])
def test_audio_option_limits(bad):
    with pytest.raises(ValueError):
        analyze(demo('divider'), 'audio', 'out', dict(wav=encode(np.zeros(48000), 48000), **bad))


def test_simulator_settings(monkeypatch, tmp_path):
    import shutil
    from app import spice
    real = shutil.which('ngspice')
    monkeypatch.setenv('TAPE_NGSPICE', real)
    assert spice.simulator() == real
    monkeypatch.setenv('TAPE_NGSPICE', str(tmp_path/'missing'))
    with pytest.raises(ValueError, match='unavailable'):
        analyze(demo('rc'), 'fft', 'out')
    for text, seconds in (('30', 30), ('0', 15), ('9999', 15), ('x', 15)):
        monkeypatch.setenv('TAPE_NGSPICE_SECONDS', text)
        assert spice.time_limit(15) == seconds


def test_each_run_is_logged_without_content(monkeypatch):
    from app import engine, spice
    lines = []
    monkeypatch.setattr(engine, 'log', lambda event, **fields: lines.append(dict(event=event, **fields)))
    source = 'secret title\nV1 a 0 1\nR1 a 0 1k\n.control\nset wr_singlescale\nop\nwrdata data v(a)\nquit\n.endc\n.end\n'
    spice.run_deck(source)
    with pytest.raises(ValueError):
        spice.run_deck('secret title\nR1 a\n.end\n')
    monkeypatch.setenv('TAPE_NGSPICE', '/nowhere')
    with pytest.raises(ValueError):
        spice.run_deck(source)
    assert [x['outcome'] for x in lines] == ['ok', 'failed', 'unavailable'] and lines[0]['rows'] == 1
    assert 'secret' not in str(lines)


def test_wav_of_the_default_length():
    """One second at 48 kHz, the length the window proposes, must complete."""
    x = .4*np.sin(np.arange(48000)*2*np.pi*220/48000)
    result = analyze(demo('divider'),'audio','out',dict(wav=encode(x,48000),frames=48000))
    wet, rate = sf.read(io.BytesIO(base64.b64decode(result['wet'])))
    assert rate == 48000 and wet.shape == x.shape and result['frames'] == 48000
    assert np.linalg.norm(wet)/np.linalg.norm(x)/result['gain'] == pytest.approx(.5,rel=.001)


def test_other_analyses_keep_the_row_limit():
    from app.spice import run_deck
    source = 'rows\nV1 a 0 1\nR1 a 0 1k\n.control\nset wr_singlescale\ntran 1u 1m 0 1u\nwrdata data v(a)\nquit\n.endc\n.end\n'
    with pytest.raises(ValueError, match='exceeds 100 rows'):
        run_deck(source, row_limit=100)
    assert len(run_deck(source)[0]) > 100


def test_audio_bounds():
    with pytest.raises(ValueError):
        analyze(demo('rc'),'audio','out',dict(wav=encode(np.zeros(128),48000),channel='right'))
    with pytest.raises(ValueError):
        analyze(demo('rc'),'fft','out',dict(frequency=float('nan')))


def test_unscaled_volts_wav():
    source = encode(np.zeros(128), 48000)
    d = analyze(demo('divider'),'audio','out',dict(wav=source,offset=6))
    samples,rate = sf.read(io.BytesIO(base64.b64decode(d['raw_wav'])))
    assert rate == 48000
    np.testing.assert_array_equal(samples,np.array(d['rows'])[:,1])
    assert np.mean(samples) == pytest.approx(3,rel=.001)
    assert d['removed_dc']


def test_drift():
    c = demo('rc')
    c.parts[1].value=20000
    early=analyze(c,'fft','out',dict(warmup_cycles=1,frequency=10000))
    late=analyze(c,'fft','out',dict(warmup_cycles=256,frequency=10000))
    assert early['cycle_drift']>.001
    assert late['cycle_drift']<.001


def test_fuzz_harmonics_crosscheck():
    """Independent rectangular Fourier projections on finer ngspice output."""
    from app.spice import run_deck
    c = demo('fuzz')
    result = analyze(c, 'fft', 'out', dict(warmup_cycles=384))
    assert result['cycle_drift'] < 1e-5
    estimates = []
    for samples_per_cycle in (1024, 2048):
        step = 1/(1000*samples_per_cycle)
        command = f'tran {step:.17g} .4 .3839 {step:.17g}'
        old = next(line for line in result['netlist'].splitlines() if line.startswith('tran '))
        rows, _ = run_deck(result['netlist'].replace(old, command))
        t, y = np.asarray(rows).T
        ts = .384 + np.arange(samples_per_cycle*16)*step
        signal = np.interp(ts, t, y)
        harmonics = np.array([2*abs(np.mean(signal*np.exp(-2j*np.pi*k*1000*ts)))
                              for k in range(1,11)])
        ratio = 100*np.linalg.norm(harmonics[1:])/harmonics[0]
        all_distortion = 100*np.sqrt(np.var(signal)-harmonics[0]**2/2)/(harmonics[0]/np.sqrt(2))
        estimates.append(ratio)
        print(samples_per_cycle, 'H1–10', harmonics.tolist(), 'THD', ratio,
              'THD+N', all_distortion, 'mean/min/max', signal.mean(), signal.min(), signal.max())
        assert harmonics == pytest.approx(result['harmonics'], abs=.001)
        assert ratio == pytest.approx(result['thd_percent'], abs=.03)
        assert all_distortion == pytest.approx(result['thdn_percent'], abs=.06)
    assert abs(estimates[0]-estimates[1]) < .01
    assert np.linalg.norm(result['harmonics'][1:]) > result['harmonics'][0]


def test_lab_drive_selection():
    c = demo('fuzz')
    c.parts.insert(0,c.parts.pop(1))
    result = analyze(c, 'fft', 'out', dict(source='V1', warmup_cycles=384))
    assert result['source'] == 'V1'
    assert result['thd_percent'] == pytest.approx(136.0238, abs=.05)
    assert 'V2 rail 0 DC 9' in result['netlist']
    # Check that the retained audio source follows the same selection.
    sample = .01*np.sin(np.arange(128)*2*np.pi*1000/48000)
    rendered = analyze(c, 'audio', 'out', dict(source='V1', wav=encode(sample,48000)))
    assert 'V2 rail 0 DC 9' in rendered['netlist']
    assert rendered['source'] == 'V1'
    with pytest.raises(ValueError,match='voltage drive'):
        analyze(c, 'fft', 'out', dict(source='R1'))
