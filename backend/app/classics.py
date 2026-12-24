"""The audio and tube examples of specification section 19.

Every value is illustrative and chosen for this project: the topologies are the
usual textbook ones and none is a copy of a commercial unit.
docs/COMPONENT_LIBRARY.md states equations, references and limits.
"""
from .core import Part

_V = {'vertical': True}

# Rows are (id, terminal a, terminal b, value, x, y, other fields).
_GERMANIUM_FUZZ = [
    # A PNP pair needs a negative rail: the pedal's positive-ground supply.
    ('V1', 'vin', '0', .1, 100, 520, _V),
    ('V2', 'rail', '0', -9, 100, 260, _V),
    ('C1', 'base', 'vin', 2.2e-6, 240, 460, {'reversed': True}),
    ('R1', 'rail', 'link', 33000, 380, 260, _V),
    ('Q1', 'link', 'base', 1, 380, 460, {'c': '0', 'model': 'germanium-pnp'}),
    ('R2', 'emit', 'base', 100000, 500, 600, {'reversed': True}),
    ('Q2', 'collect', 'link', 1, 600, 420, {'c': 'emit', 'model': 'germanium-pnp'}),
    ('R3', 'rail', 'tap', 470, 620, 200, _V),
    ('R4', 'tap', 'collect', 8200, 620, 320, _V),
    ('P1', '0', 'emit', 1000, 620, 600, {'vertical': True, 'reversed': True, 'c': 'wiper'}),
    ('C2', '0', 'wiper', 20e-6, 780, 600, {'vertical': True, 'reversed': True}),
    ('C3', 'tap', 'vol', 10e-9, 780, 260),
    ('P2', '0', 'vol', 500000, 920, 380,
     {'vertical': True, 'reversed': True, 'c': 'out', 'law': 'log'}),
]


def _clipper(base, resistor, capacitor, diode, x, ids):
    """One common-emitter stage with antiparallel diodes in its feedback."""
    r_in, r_c, r_fb, r_b, r_e, q, c_fb, d1, d2 = ids
    collector, emitter, feedback = f'c{base}', f'e{base}', f'f{base}'
    node = f'b{base}'
    return [
        (r_in, resistor, node, 8200, x, 440),
        (r_c, 'rail', collector, 10000, x + 140, 200, _V),
        (r_fb, collector, node, 470000, x + 60, 320),
        (r_b, node, '0', 100000, x + 60, 580, _V),
        (r_e, emitter, '0', 100, x + 160, 580, _V),
        (q, collector, node, 1, x + 160, 440, {'c': emitter, 'model': '2n3904'}),
        (c_fb, collector, feedback, capacitor, x + 240, 320),
        (d1, feedback, node, 1, x + 320, 260, {'reversed': True, 'model': diode}),
        (d2, node, feedback, 1, x + 320, 180, {'model': diode}),
    ]


_BIG_MUFF = [
    ('V1', 'vin', '0', .05, 100, 560, _V),
    ('V2', 'rail', '0', 9, 100, 200, _V),
    # Input booster.
    ('R1', 'vin', 'in1', 39000, 200, 440),
    ('C1', 'in1', 'b1', 100e-9, 320, 440),
    ('R2', 'rail', 'c1', 10000, 480, 200, _V),
    ('R3', 'c1', 'b1', 470000, 420, 320),
    ('R4', 'b1', '0', 100000, 420, 580, _V),
    ('R5', 'e1', '0', 100, 520, 580, _V),
    ('Q1', 'c1', 'b1', 1, 520, 440, {'c': 'e1', 'model': '2n3904'}),
    # Two clipping stages.
    ('C2', 'c1', 'b2a', 1e-6, 640, 440),
    *_clipper('2', 'b2a', 1e-6, 'silicon-signal', 780,
              ('R6', 'R7', 'R8', 'R9', 'R10', 'Q2', 'C3', 'D1', 'D2')),
    ('C4', 'c2', 'b3a', 1e-6, 1100, 440),
    *_clipper('3', 'b3a', 1e-6, 'silicon-signal', 1240,
              ('R11', 'R12', 'R13', 'R14', 'R15', 'Q3', 'C5', 'D3', 'D4')),
    # Tone: a low pass and a high pass blended by one potentiometer.
    ('R16', 'c3', 'lp', 39000, 1600, 340),
    ('C6', 'lp', '0', 10e-9, 1680, 580, _V),
    ('C7', 'c3', 'hp', 4e-9, 1600, 460),
    ('R17', 'hp', '0', 22000, 1780, 580, _V),
    ('P1', 'hp', 'lp', 100000, 1800, 380, {'vertical': True, 'reversed': True, 'c': 'tone'}),
    # Recovery stage.
    ('C8', 'tone', 'b4', 100e-9, 1940, 380),
    ('R18', 'rail', 'c4', 10000, 2140, 200, _V),
    ('R19', 'rail', 'b4', 390000, 2040, 200, _V),
    ('R20', 'b4', '0', 100000, 2040, 580, _V),
    ('R21', 'e4', '0', 2700, 2140, 580, _V),
    ('Q4', 'c4', 'b4', 1, 2140, 380, {'c': 'e4', 'model': '2n3904'}),
    ('C9', 'c4', 'out', 1e-6, 2280, 300),
    ('R22', 'out', '0', 100000, 2380, 440, _V),
]

_RAT = [
    ('V1', 'vin', '0', .1, 100, 440, _V),
    ('C1', 'vin', 'plus', 22e-9, 220, 340),
    ('R1', 'plus', '0', 1e6, 340, 480, _V),
    ('U1', 'plus', 'fb', 100000, 480, 320, {'c': 'amp'}),
    # The distortion control is the feedback resistance of the first op amp.
    ('P1', 'amp', 'fb', 100000, 480, 180, {'c': 'fb'}),
    ('C2', 'amp', 'fb', 100e-12, 480, 100),
    ('R2', 'fb', 'g1', 560, 360, 240, {'vertical': True, 'reversed': True}),
    ('C3', 'g1', '0', 4.7e-6, 240, 240, _V),
    # Diodes to ground, then the filter control.
    ('C4', 'amp', 'k', 4.7e-6, 640, 320),
    ('R3', 'k', 'clip', 1000, 780, 320),
    ('D1', 'clip', '0', 1, 860, 440, {'vertical': True, 'model': 'silicon-signal'}),
    ('D2', '0', 'clip', 1, 940, 440, {'vertical': True, 'reversed': True, 'model': 'silicon-signal'}),
    ('R4', 'clip', 'flt', 1500, 1040, 320),
    ('P2', 'flt', 'tail', 100000, 1180, 320, {'c': 'tail', 'position': .2}),
    ('C5', 'tail', '0', 3.3e-9, 1280, 440, _V),
    ('R5', 'flt', '0', 1e6, 1140, 480, _V),
    ('U2', 'flt', 'out', 100000, 1420, 320, {'c': 'out'}),
    ('R6', 'out', '0', 100000, 1560, 440, _V),
]

_BAXANDALL = [
    ('V1', 'vin', '0', .5, 100, 400, _V),
    # Bass.
    ('R1', 'vin', 'bl', 10000, 240, 240),
    ('P1', 'bl', 'br', 100000, 440, 240, {'c': 'bw'}),
    ('C1', 'bl', 'bw', 47e-9, 360, 140),
    ('C2', 'bw', 'br', 47e-9, 520, 140),
    ('R2', 'br', 'out', 10000, 640, 240),
    ('R3', 'bw', 'sum', 10000, 440, 360, _V),
    # Treble.
    ('C3', 'vin', 'tl', 3.3e-9, 240, 560),
    ('P2', 'tl', 'tr', 100000, 440, 560, {'c': 'tw'}),
    ('C4', 'tr', 'out', 3.3e-9, 640, 560),
    ('R4', 'tw', 'sum', 3300, 560, 460, _V),
    ('U1', '0', 'sum', 100000, 780, 400, {'c': 'out'}),
    ('R5', 'out', '0', 100000, 920, 460, _V),
]

_TRIODE_LOAD_LINE = [
    ('V1', 'gate', '0', 0, 120, 340, _V),
    ('V2', 'rail', '0', 250, 120, 180, _V),
    ('R1', 'rail', 'out', 100000, 380, 160, _V),
    ('T1', 'out', 'gate', 1, 380, 300, {'c': 'bias'}),
    ('R2', 'bias', '0', 1500, 380, 440, _V),
]

_SINGLE_ENDED = [
    ('V1', 'vin', '0', 0, 100, 420, _V),
    ('R1', 'vin', '0', 470000, 240, 420, _V),
    ('V2', 'hv', '0', 250, 100, 200, _V),
    ('T1', 'plate', 'vin', 20, 420, 360, {'c': 'cathode'}),
    ('R2', 'cathode', '0', 39, 420, 500, _V),
    ('C1', 'cathode', '0', 470e-6, 540, 500, _V),
    ('F1', 'hv', 'plate', 10, 620, 240,
     {'c': 'out', 'd': '0', 'turns_ratio': .04, 'primary_ohms': 300, 'secondary_ohms': .5}),
    ('R3', 'out', '0', 8, 800, 360, _V),
]

CLASSICS = {
    'germanium_fuzz': _GERMANIUM_FUZZ,
    'big_muff': _BIG_MUFF,
    'rat': _RAT,
    'baxandall': _BAXANDALL,
    'triode_load_line': _TRIODE_LOAD_LINE,
    'single_ended': _SINGLE_ENDED,
}


def classic_parts(name):
    parts = []
    for ref, a, b, value, x, y, *rest in CLASSICS[name]:
        parts.append(Part(id=ref, a=a, b=b, value=value, x=x, y=y, **(rest[0] if rest else {})))
    return parts
