"""Tube Screamer true bypass from the ElectroSmash schematic, simulated with real ngspice.

Substituted models (2N3904 DC set, generic diode, ideal VCVS) change absolute levels,
so the checks below test structure the schematic fixes: bias, the closed form gain of
the clipping stage, the mid hump, symmetric clipping and monotonic drive.
"""
import math

import pytest
from app.demos import demo
from app.lab import analyze
from app.screamer import build
from app.spice import simulate


def curve(c, probe):
    return simulate(c, 'ac', probe)['rows']


def near(rows, f):
    return min(rows, key=lambda r: abs(r[0] - f))[1]


def test_example_is_registered_and_valid():
    c = demo('tube_screamer')
    c.validate_network()
    assert {p.id for p in c.parts} >= {'Q1', 'Q3', 'U1', 'U2', 'D1', 'D2', 'P1', 'P2', 'P3'}
    assert c.parts[0].id == 'V1', 'the analyses drive the first voltage source'
    assert 'Substitutions' in c.notes


def test_bias_point():
    c = build()
    op = simulate(c, 'op')
    v = dict(zip(op['nodes'], op['rows'][0][1:], strict=True))
    assert v['vcc'] == pytest.approx(9, abs=1e-9)
    assert v['vb'] == pytest.approx(4.5, rel=.02)          # R32 = R33, lightly loaded
    for node in ('o1', 'o2', 'n5'):
        assert v[node] == pytest.approx(v['vb'], abs=.01)  # capacitor coupled, unity DC gain
    assert v['e1'] < v['b1'] < v['vcc'] and v['e3'] < v['b3']
    assert abs(v['out']) < 1e-6                            # C9 blocks DC


@pytest.mark.parametrize('f', [100, 400, 1000, 5000, 20000])
def test_clipping_stage_matches_closed_form(f):
    c = build()
    r6, p1 = 51e3, 500e3 * (81**.5 - 1) / 80               # log taper at half rotation
    w = math.tau * f
    zf = 1 / (1 / (r6 + p1) + 1j * w * 51e-12)
    zg = 4.7e3 + 1 / (1j * w * .047e-6)
    expected = abs(1 + zf / zg)
    measured = near(curve(c, 'o1'), f) / near(curve(c, 'n3'), f)
    assert measured == pytest.approx(expected, rel=.02)


def test_mid_hump():
    rows = curve(build(), 'out')
    gains = [(f, 20 * math.log10(near(rows, f))) for f in (20, 100, 300, 720, 2000, 8000, 20000)]
    peak = max(gains, key=lambda x: x[1])
    assert peak[0] in (300, 720) and 20 < peak[1] < 32
    assert gains[0][1] < peak[1] - 20 and gains[-1][1] < peak[1] - 15


def test_clipping_is_symmetric_and_grows_with_drive():
    thd = {}
    for drive in (0, .5, 1):
        r = analyze(build(drive=drive), 'fft', 'o1', dict(frequency=1000, amplitude=.1, warmup_cycles=60))
        h = r['harmonics']
        assert max(h[1], h[3]) < .01 * h[2]                # antiparallel diodes: odd harmonics only
        assert r['cycle_drift'] < 1e-4
        thd[drive] = r['thd_percent']
    assert thd[0] < thd[.5] < thd[1]
    small = analyze(build(drive=0), 'fft', 'o1', dict(frequency=1000, amplitude=.02, warmup_cycles=60))
    assert small['thd_percent'] < .1                       # diodes idle at low level


def test_input_and_output_impedance_match_closed_forms():
    from app.analysis import measure
    vt = .025852

    def op(r2):
        c = build()
        next(p for p in c.parts if p.id == 'R2').value = r2
        o = simulate(c, 'op')
        v = dict(zip(o['nodes'], o['rows'][0][1:], strict=True))
        ib = (v['vb'] - v['b1']) / r2
        return ib, v['e1'] / 10e3 - ib
    (i1, c1), (i2, c2) = op(480e3), op(540e3)
    beta = (c2 - c1) / (i2 - i1)
    ib, ic = op(510e3)
    rpi = beta * vt / ic
    zin = 1e3 + 1 / (1 / 510e3 + 1 / (rpi + (beta + 1) * 5e3))      # R5 loads the emitter at signal frequencies
    assert near(simulate(build(), 'impedance', 'vin')['rows'], 1000) == pytest.approx(zin, rel=.03)
    rb = 1 / (1 / 510e3 + 1 / 1e3)                                   # driven by R53 at full level
    zout = 1 / (1 / 10e3 + 1 / (100 + 1 / (1 / 10e3 + (beta + 1) / (rb + rpi))))
    assert near(measure(build(), 'zout', 'out')['rows'], 1000) == pytest.approx(zout, rel=.05)


def test_tone_lowpass_includes_bias_divider():
    c = build()
    low = [(a[0], a[1] / b[1]) for a, b in zip(curve(c, 'n5'), curve(c, 'o1'), strict=True)]
    ref = near(low, 50)
    f3 = next(f for f, g in low if f > 50 and g <= ref / math.sqrt(2))
    assert f3 == pytest.approx(804, rel=.02)                          # page value 723 Hz leaves R9 out


def test_drive_source_can_be_chosen_explicitly():
    c = build()
    c.parts.sort(key=lambda p: p.id != 'V2')          # supply first, the old trap
    assert simulate(c, 'ac', 'out')['rows'] == simulate(c, 'ac', 'out', {'source': 'V1'})['rows']
    wrong = simulate(c, 'ac', 'out', {'source': 'V2'})['rows']
    right = simulate(c, 'ac', 'out', {'source': 'V1'})['rows']
    assert near(wrong, 1000) < 1e-3 * near(right, 1000)   # supply rejection, not the audio path
    assert near(right, 1000) == pytest.approx(near(curve(build(), 'out'), 1000), rel=1e-6)
    with pytest.raises(ValueError, match='Unknown drive source'):
        simulate(c, 'ac', 'out', {'source': 'V9'})
