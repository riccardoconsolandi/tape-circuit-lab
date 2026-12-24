"""Compare TAPE Circuit Lab analyses of the Tube Screamer with the ElectroSmash analysis page.

Run with Start.command style paths: PYTHONPATH=backend python -P scripts/compare_electrosmash.py
Page values are quoted as stated on https://www.electrosmash.com/posts/tube-screamer-analysis/
(TS808, 2SC1815 with beta 350). The model here uses the 2N3904 reduced DC set, the generic diode
and an ideal op-amp, so absolute numbers are expected to differ where the page depends on those parts.
"""
import math
import sys

from app.analysis import measure
from app.lab import analyze
from app.screamer import build
from app.spice import simulate

VT = .025852
OUT = []


def say(*parts):
    line = ' '.join(str(p) for p in parts)
    print(line)
    OUT.append(line)


def rows(c, mode, probe):
    return simulate(c, mode, probe)['rows']


def at(r, f):
    return min(r, key=lambda x: abs(x[0] - f))[1]


def ratio(a, b):
    return [(x[0], x[1] / y[1]) for x, y in zip(a, b, strict=True)]


def corners(curve):
    """Return (peak gain, lower -3 dB, upper -3 dB) of a band shaped gain curve."""
    peak = max(curve, key=lambda x: x[1])
    half = peak[1] / math.sqrt(2)
    low = next((f for f, g in curve if g >= half), None)
    high = next((f for f, g in curve if f > peak[0] and g <= half), None)
    return peak[1], low, high


def stage1(c):
    return ratio(rows(c, 'ac', 'o1'), rows(c, 'ac', 'n3'))


def formula_stage1(rdist, f):
    w = math.tau * f
    zf = 1 / (1 / (51e3 + rdist) + 1j * w * 51e-12)
    return abs(1 + zf / (4.7e3 + 1 / (1j * w * .047e-6)))


def main():
    c = build()
    op = simulate(c, 'op')
    v = dict(zip(op['nodes'], op['rows'][0][1:], strict=True))
    say('## 1. Bias')
    say(f'- Page: bias 4.5 V from R32/R33. App: V(vb) = {v["vb"]:.3f} V, V(o1) = {v["o1"]:.3f} V, V(out) = {v["out"]:.1e} V')

    def currents(r2):
        cc = build()
        next(p for p in cc.parts if p.id == 'R2').value = r2
        o = simulate(cc, 'op')
        w = dict(zip(o['nodes'], o['rows'][0][1:], strict=True))
        ib = (w['vb'] - w['b1']) / r2
        return ib, w['e1'] / 10e3 - ib, w
    ib, ic, _ = currents(510e3)
    (ib1, ic1, _), (ib2, ic2, _) = currents(480e3), currents(540e3)
    beta_dc, beta_ac = ic / ib, (ic2 - ic1) / (ib2 - ib1)
    rpi = beta_ac * VT / ic
    say(f'- Q1 from ngspice: Ic {ic * 1e6:.0f} uA, Ib {ib * 1e6:.2f} uA, beta dc {beta_dc:.0f}, beta ac (dIc/dIb) {beta_ac:.0f}, rpi {rpi / 1e3:.1f} kohm.'
        ' The page assumes beta 350 for the 2SC1815; the reduced 2N3904 set (BF 416 with leakage terms) has a much lower beta at this current')

    say('## 2. Input buffer')
    zin = rows(c, 'impedance', 'vin')
    for f in (100, 1000, 100000):
        say(f'- App |Zin| at {f} Hz = {at(zin, f) / 1e3:.1f} kohm')
    page = 1e3 + 1 / (1 / 510e3 + 1 / (1e3 + 351 * 10e3))
    page_style = 1e3 + 1 / (1 / 510e3 + 1 / (rpi + (beta_ac + 1) * 10e3))
    loaded = 1e3 + 1 / (1 / 510e3 + 1 / (rpi + (beta_ac + 1) * 5e3))
    say(f'- Page: Zin = R1 + R2 // [rpi + (beta+1)R3] = 446 kohm (beta 350); same formula with beta 350 evaluates to {page / 1e3:.0f} kohm.'
        f' With this model beta: {page_style / 1e3:.0f} kohm; with R5 (10 kohm) in parallel with R3 as the netlist has it: {loaded / 1e3:.0f} kohm')

    say('## 3. Clipping stage (U1 first section), small signal, diodes idle')
    for name, drive, rd in (('minimum drive', 0.0, 0.0), ('maximum drive', 1.0, 500e3)):
        cc = build(drive=drive)
        curve = stage1(cc)
        peak, low, high = corners(curve)
        theo = [(f, formula_stage1(rd, f)) for f, _ in curve]
        tp, tl, th = corners(theo)
        say(f'- {name} (Rdist {rd / 1e3:.0f} kohm): app peak gain {peak:.1f} ({20 * math.log10(peak):.1f} dB), -3 dB at {low:.0f} Hz and '
            f'{(high or 0) / 1e3:.1f} kHz; formula 1+(R6+Rd)/Zg gives {tp:.1f}, {tl:.0f} Hz, {(th or 0) / 1e3:.1f} kHz')
    say('- Page: gain 1+(51k+Rdist)/4.7k = 12 (21 dB) at Rdist 0 and 118 (41 dB) at 500 kohm; R4C3 high-pass 720 Hz;'
        ' R6+Rdist with C4 low-pass 61.2 kHz at Rdist 0 and 5.6 kHz at 500 kohm')
    cc = build(drive=1.0)
    gmax = stage1(cc)
    say(f'- App gain at 2 kHz and max drive {at(gmax, 2000):.1f}, formula {formula_stage1(500e3, 2000):.1f}; page low-frequency-free limit 118')
    gmin = stage1(build(drive=0.0))
    say(f'- App gain at 5 kHz and min drive {at(gmin, 5000):.2f}, page 11.85 ({1 + 51 / 4.7:.2f} from the formula)')
    cc = build(drive=1.0)
    gs = stage1(cc)
    plateau = max(g for f, g in gs if 1000 <= f <= 3000)
    say(f'- App max drive plateau {plateau:.1f} against the page formula 118.2: the page value ignores C3 and C4 corners')

    say('## 4. Tone stage low-pass (R7, C5)')
    low = ratio(rows(c, 'ac', 'n5'), rows(c, 'ac', 'o1'))
    ref = at(low, 50)
    f3 = next(f for f, g in low if f > 50 and g <= ref / math.sqrt(2))

    def exact(f):
        w = math.tau * f
        zvb = 1 / (1 / 5e3 + 1j * w * 47e-6)
        z = 1 / (1 / (10e3 + zvb) + 1j * w * .22e-6)
        return abs(z / (1e3 + z))
    r_exact = [(f, exact(f)) for f, _ in low]
    e3 = next(f for f, g in r_exact if f > 50 and g <= at(r_exact, 50) / math.sqrt(2))
    say(f'- App n5/o1 at 50 Hz {ref:.3f}, -3 dB below that at {f3:.0f} Hz. Exact network with R9 and the 4.5 V rail impedance: {e3:.0f} Hz.'
        ' Page: 1/(2 pi R7 C5) = 723.4 Hz, which leaves R9 out')

    say('## 5. Output impedance')

    def zout_formula(rsrc, beta, rpi_):
        rb = 1 / (1 / 510e3 + 1 / rsrc)
        return 1 / (1 / 10e3 + 1 / (100 + 1 / (1 / 10e3 + (beta + 1) / (rb + rpi_))))
    for label, level, rsrc in (('level full', 1.0, 1e3), ('level half', .5, 1e3 + 25e3)):
        zo = measure(build(level=level), 'zout', 'out')['rows']
        say(f'- {label}: app |Zout| = {at(zo, 100):.0f} ohm at 100 Hz, {at(zo, 1000):.0f} at 1 kHz, {at(zo, 10000):.0f} at 10 kHz;'
            f' formula with the real driver resistance {rsrc / 1e3:.0f} kohm and this model beta: {zout_formula(rsrc, beta_ac, rpi):.0f} ohm')
    say(f'- Page: Zout = RC // [RB + (R13 // R12/(beta+1))] = 1.2 kohm for beta 350, which treats the driver as an open circuit behind R12.'
        f' That formula with beta 350 evaluates to {zout_formula(1e12, 350, 0):.0f} ohm; with this model beta {zout_formula(1e12, beta_ac, rpi):.0f} ohm')

    say('## 6. Overall response (V1 = 1 V, out/vin in dB)')
    for label, kw in (('min drive, tone mid, level full', dict(drive=0)), ('mid drive', dict(drive=.5)),
                      ('max drive', dict(drive=1)), ('mid drive, tone fully toward R11 side', dict(tone=0)),
                      ('mid drive, tone fully toward C6 side', dict(tone=1))):
        r = rows(build(**kw), 'ac', 'out')
        top = max(r, key=lambda x: x[1])
        say(f'- {label}: peak {20 * math.log10(top[1]):.1f} dB at {top[0]:.0f} Hz; at 100 Hz {20 * math.log10(at(r, 100)):.1f}, '
            f'1 kHz {20 * math.log10(at(r, 1000)):.1f}, 10 kHz {20 * math.log10(at(r, 10000)):.1f} dB')
    say('- Page: the hump comes from the 720 Hz R4C3 high-pass and the 723 Hz R7C5 low-pass. It gives no numeric hump frequency or dB value in text')

    say('## 7. Clipping onset at minimum drive (page: unclipped below about 90 mV peak, using VF = 1 V)')
    for amp in (.02, .05, .09, .15, .25, .4):
        r = analyze(build(drive=0), 'fft', 'o1', dict(frequency=1000, amplitude=amp, warmup_cycles=60))
        say(f'- input {amp * 1000:.0f} mV: THD {r["thd_percent"]:.2f} %, H1 {r["harmonics"][0]:.3f} V, H3 {r["harmonics"][2]:.4f} V')
    say('- The generic diode here conducts earlier than the page 1 V figure, so the knee sits lower. It is a model difference, not a solver one')
    if len(sys.argv) > 1:
        open(sys.argv[1], 'w').write('\n'.join(OUT) + '\n')


if __name__ == '__main__':
    main()
