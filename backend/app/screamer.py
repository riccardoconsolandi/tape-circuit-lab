"""Tube Screamer true bypass audio path from the ElectroSmash schematic and bill of materials.

Audio path only: input buffer, clipping amp, tone, level, output buffer, bias and
supply. The 3PDT bypass and the JFET switching section of the other drawing are
not part of the true bypass bill of materials and are not modelled.

Model substitutions, none of them the real part:
  Q1, Q3   2SC1815 / 2N5089 / MPSA18 are not in the library. Uses the documented
           reduced 2N3904 parameter set. Bias and gain differ from the real part.
  D1, D2   MA150 / 1N4148 are not in the library. Uses the generic default diode
           (Is = 1e-14 A), which conducts at a different voltage than a 1N4148.
  U1       JRC4558 is not in the library. Uses an ideal VCVS of gain 1e5 per
           section: no bandwidth limit, no slew rate, no supply rails.
  D8       reverse polarity diode and the jack switching are omitted.
"""
from .core import Circuit, Part

NOTES = ('Tube Screamer true bypass audio path. Q1 Q3 use 2N3904 DC parameters, D1 D2 use the generic '
         'diode, U1 is an ideal VCVS. Substitutions for unavailable 2SC1815 MA150 JRC4558. Not a '
         'measurement of the real pedal.')


def build(drive=.5, tone=.5, level=1.0, source=1.0):
    parts = []

    def add(ref, a, b, value, x, y, vertical=False, c=None, model='', **extra):
        parts.append(Part(id=ref, a=a, b=b, c=c, value=value, x=x, y=y, vertical=vertical, model=model, **extra))

    # The analyses drive the first voltage source in the list, so the signal source comes first.
    add('V1', 'vin', '0', source, 80, 320, True)
    # Supply and the 4.5 V reference.
    add('V2', 'vcc', '0', 9, 80, 80, True)
    add('R33', 'vcc', 'vb', 10000, 160, 80, True)
    add('R32', 'vb', '0', 10000, 160, 200, True)
    add('C16', 'vb', '0', 47e-6, 240, 200, True)
    add('C17', 'vcc', '0', 100e-6, 280, 80, True)
    # Input buffer.
    add('C1', 'vin', 'c1o', .02e-6, 200, 320)
    add('R1', 'c1o', 'b1', 1000, 320, 320)
    add('R2', 'vb', 'b1', 510000, 320, 240, True)
    add('Q1', 'vcc', 'b1', 1, 460, 320, False, 'e1', '2n3904')
    add('R3', 'e1', '0', 10000, 460, 440, True)
    add('C2', 'e1', 'n3', 1e-6, 600, 380)
    add('R5', 'n3', 'vb', 10000, 660, 440, True)
    # Clipping amp.
    add('U1', 'n3', 'inv', 100000, 740, 360, False, 'o1')
    add('R4', 'vb', 'm4', 4700, 740, 480, True)
    add('C3', 'm4', 'inv', .047e-6, 820, 540)
    add('R6', 'inv', 'f1', 51000, 760, 200)
    add('P1', 'f1', 'o1', 500000, 900, 200, False, 'o1', law='log', position=drive)
    add('C4', 'inv', 'o1', 51e-12, 820, 120)
    add('D1', 'inv', 'o1', 1, 900, 100, True)
    add('D2', 'o1', 'inv', 1, 980, 100, True)
    # Tone and level stage.
    add('R7', 'o1', 'n5', 1000, 1080, 360)
    add('C5', 'n5', '0', .22e-6, 1140, 420, True)
    add('R9', 'n5', 'vb', 10000, 1200, 420, True)
    add('U2', 'n5', 'n6', 100000, 1280, 340, False, 'o2')
    add('R8', 'tc', '0', 220, 1200, 200, True)
    add('C6', 'tc', 'tl', .22e-6, 1280, 200)
    add('P2', 'tl', 'tr', 20000, 1400, 200, False, 'n6', position=tone)
    add('R11', 'tr', 'o2', 1000, 1520, 200)
    add('C7', 'o2', 'c7o', 1e-6, 1480, 340)
    add('R53', 'c7o', 'p3t', 1000, 1600, 340)
    add('P3', 'p3t', '0', 100000, 1660, 400, True, 'wip', position=1 - level)
    # Output buffer.
    add('C8', 'wip', 'b3', .1e-6, 1760, 320)
    add('R12', 'vb', 'b3', 510000, 1820, 240, True)
    add('Q3', 'vcc', 'b3', 1, 1900, 320, False, 'e3', '2n3904')
    add('R13', 'e3', '0', 10000, 1900, 440, True)
    add('R51', 'e3', 'q3o', 100, 2040, 380)
    add('C9', 'q3o', 'out', 10e-6, 2160, 380)
    add('R52', 'out', '0', 10000, 2220, 440, True)
    return Circuit(parts=parts, notes=NOTES)


POWERED_NOTES = (
    'Tube Screamer audio path teaching variant. A1 is a generic powered dual '
    'op amp, and its eight DIP terminals explicitly include the 9 V supply and '
    'ground. Rail-limited behavioral sources, 100 ohm output resistance, '
    '1 Gohm input bias paths and 1 Mohm idle rail load; no vendor model, '
    'current limit, frequency compensation or slew-rate model. Q1/Q3 use '
    'reduced 2N3904 parameters and D1/D2 generic diodes. The signal path '
    'retains the original demo circuit; bypass and reverse-polarity diode '
    'are omitted. Physical layout uses generic verified geometry templates '
    'and needs actual part checks before assembly. No hardware prediction.'
)


def build_powered(drive=.5, tone=.5, level=1., source=1.):
    """Same teaching topology, replacing two independent VCVSs with one DIP8."""
    circuit = build(drive,tone,level,source)
    circuit.parts = [p for p in circuit.parts if p.id not in ('U1','U2')]
    circuit.parts.append(Part(
        id='A1',model='dual-opamp',value=100000,
        a='o1',b='inv',c='n3',d='0',e='n5',f='n6',g='o2',h='vcc',
        x=1010,y=640,
    ))
    circuit.notes = POWERED_NOTES
    return Circuit.model_validate(circuit.model_dump())
