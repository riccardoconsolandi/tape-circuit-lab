"""The mains as it is: level, harmonics, slow fluctuation and a foreign tone.

The profiles are illustrative examples inside published limits, not measurements of a
given house. EN 50160 (Europe): 230 V ±10 %, total distortion below 8 %, limits per order.
ANSI C84.1 (USA): 120 V service between 114 and 126 V; IEEE 519: 5 % per order, 8 % total.
"""
import math
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field, model_validator

NOMINAL = dict(europe=(230, 50), usa=(120, 60))
FLUTTER = .2  # the fluctuation, in multiples of the mains: whole periods in ten cycles
SWITCHES = ('level', 'harmonics', 'fluctuation', 'tone')


class Strict(BaseModel):
    model_config = ConfigDict(extra='forbid', allow_inf_nan=False)


class Harmonic(Strict):
    percent: float = Field(ge=0, le=20)
    phase: float = Field(default=0, ge=-360, le=360)


class Tone(Strict):
    """A frequency that is no multiple of the mains, such as a control signal of the supplier."""
    frequency: float = Field(ge=20, le=950)
    percent: float = Field(gt=0, le=20)


def flat(**percents):
    """Rectifiers load the crests: each odd harmonic lowers the peak of the wave."""
    return {int(n[1:]): Harmonic(percent=p, phase=0 if int(n[1:]) % 4 == 3 else 180) for n, p in percents.items()}


PROFILES = dict(
    ideal=dict(),
    typical=dict(harmonics=flat(h3=1, h5=2.5, h7=1.2, h9=.4, h11=.4, h13=.3), fluctuation_percent=.3),
    poor=dict(harmonics=flat(h3=4, h5=5, h7=3.5, h9=1.2, h11=2, h13=1.5), fluctuation_percent=1))
HIGHEST = dict(europe=10, usa=5)


class Grid(Strict):
    region: Literal['europe', 'usa'] = 'europe'
    quality: Literal['ideal', 'typical', 'poor'] = 'typical'
    # Values given here replace those of the profile.
    level_percent: float | None = Field(default=None, ge=-20, le=20)
    harmonics: dict[int, Harmonic] | None = Field(default=None, max_length=19)
    fluctuation_percent: float | None = Field(default=None, ge=0, le=10)
    tone: Tone | None = None

    @model_validator(mode='after')
    def fill(self):
        profile = PROFILES[self.quality]
        if self.level_percent is None:
            self.level_percent = HIGHEST[self.region] if self.quality == 'poor' else 0
        if self.harmonics is None:
            self.harmonics = profile.get('harmonics', {})
        if self.fluctuation_percent is None:
            self.fluctuation_percent = profile.get('fluctuation_percent', 0)
        if any(not 2 <= n <= 20 for n in self.harmonics):
            raise ValueError('harmonics go from 2 to 20')
        return self

    @property
    def frequency(self):
        return NOMINAL[self.region][1]


class Wave:
    """One shape shared by every voltage and field that follows the mains."""

    def __init__(self, frequency, grid=None, without=()):
        self.frequency = frequency
        on = {k: grid is not None and k not in without for k in SWITCHES}
        self.level = 1+grid.level_percent/100 if on['level'] else 1.
        self.harmonics = {n: (h.percent/100, math.radians(h.phase)) for n, h in sorted(grid.harmonics.items())
                          if h.percent} if on['harmonics'] else {}
        self.flutter = grid.fluctuation_percent/100 if on['fluctuation'] else 0.
        self.tone = None
        if on['tone'] and grid.tone:
            # Placed on a line that ten mains cycles tell apart from the harmonics.
            order = grid.tone.frequency/frequency
            places = [k+x for k in range(20) for x in (.2, .3, .7, .8)]
            self.tone = (min(places, key=lambda p: abs(p-order)), grid.tone.percent/100)

    @property
    def pure(self):
        return not (self.harmonics or self.flutter or self.tone)

    @property
    def ideal(self):
        return self.pure and self.level == 1

    def volts(self, peak, phase=0, slope=False):
        """ngspice expression in `time`. `slope` gives the derivative divided by 2πf.

        A phase of 180° is the same winding connected the other way round, so everything changes sign.
        """
        sign, shift = (-1, 0.) if abs(phase) == 180 else (1, math.radians(phase))
        w = 2*math.pi*self.frequency
        angle, f = f'({w:.17g}*time+{shift:.17g})', 'cos' if slope else 'sin'
        terms = [f'{f}({angle})']+[f'{h*(n if slope else 1):.17g}*{f}({n}*{angle}+{p:.17g})'
                                  for n, (h, p) in self.harmonics.items()]
        text = '('+'+'.join(terms)+')'
        if self.flutter:
            text += f'*(1+{self.flutter:.17g}*sin({FLUTTER*w:.17g}*time))'
        if self.tone:
            order, size = self.tone
            text = f'({text}+{size*(order if slope else 1):.17g}*{f}({order:.17g}*{angle}))'
        return f'{sign*peak*self.level:.17g}*{text}'

    def phasors(self, orders, phase=0):
        """The harmonics of a one volt RMS supply, with the convention of hum.lines_of."""
        import numpy as np
        sign, shift = (-1, 0.) if abs(phase) == 180 else (1, math.radians(phase))
        size = {1: (1., 0.), **self.harmonics}
        return np.array([-1j*sign*self.level*size[n][0]*np.exp(1j*(n*shift+size[n][1])) if n in size else 0
                         for n in orders], complex)
