"""Stray field of mains transformers: vector potential, field and voltage in wires and loops.

Each transformer is a thin ring of current in air. Its strength comes from one field value
measured on its axis: the schematic cannot give it. No steel chassis, no shielding.
See docs/HUM_AND_GROUNDING.md for the limits.
"""
import math
from typing import Literal

import numpy as np
from pydantic import Field

from .grid import Strict

MU0 = 4e-7*math.pi
SIDES = 96
Place = tuple[float, float, float]
AXES = dict(x=(1., 0., 0.), y=(0., 1., 0.), z=(0., 0., 1.))


class Transformer(Strict):
    """Millimetres. For a board the origin is its first hole and z points to the component side."""
    at: Place
    axis: Literal['x', 'y', 'z'] | Place = 'z'
    # RMS, on the axis, at `measured_mm` from the centre. None: the result is per microtesla.
    microtesla: float | None = Field(default=None, gt=0, le=1e5)
    measured_mm: float = Field(default=100, ge=10, le=2000)
    radius_mm: float = Field(default=25, ge=2, le=300)
    reversed: bool = False


class Pickup(Strict):
    """A loop in series with one terminal: wires, or the coil of a pickup, choke or transformer."""
    end: str = Field(pattern=r'^[A-Z][1-9][0-9]{0,5}\.[a-z]$')
    at: Place
    normal: Literal['x', 'y', 'z'] | Place = 'z'
    length_mm: float = Field(default=50, gt=0, le=5000)
    width_mm: float = Field(default=10, gt=0, le=5000)
    turns: float = Field(default=1, ge=1, le=1e5)


def unit(axis):
    v = np.array(AXES.get(axis, axis) if isinstance(axis, str) else axis, float)
    size = np.linalg.norm(v)
    if not size:
        raise ValueError('A direction needs a length above zero')
    return v/size


def across(axis):
    """Two directions at right angles to `axis` and to each other, right-handed."""
    helper = np.eye(3)[np.argmin(abs(axis))]
    u = np.cross(helper, axis)
    u /= np.linalg.norm(u)
    return u, np.cross(axis, u)


class Ring:
    """RMS vector potential and field of one transformer at the mains frequency, SI units."""

    def __init__(self, t, axis=None):
        self.axis, self.centre, self.radius = unit(axis or t.axis), np.array(t.at)*1e-3, t.radius_mm*1e-3
        u, v = across(self.axis)
        turn = 2*math.pi*np.arange(SIDES+1)/SIDES
        # A little larger, so that the polygon has the area of the circle.
        r = self.radius*math.sqrt(2*math.pi/SIDES/math.sin(2*math.pi/SIDES))
        corner = self.centre+r*(np.cos(turn)[:, None]*u+np.sin(turn)[:, None]*v)
        self.step, self.middle = np.diff(corner, axis=0), (corner[1:]+corner[:-1])/2
        d = t.measured_mm*1e-3
        amps = (t.microtesla or 1)*1e-6*2*(self.radius**2+d**2)**1.5/(MU0*self.radius**2)
        self.scale = MU0/(4*math.pi)*amps*(-1 if t.reversed else 1)

    def potential(self, points):
        points = np.atleast_2d(points)
        gap = np.linalg.norm(points[:, None]-self.middle, axis=2)
        return self.scale*(self.step/gap[..., None]).sum(axis=1)

    def field(self, points):
        r = np.atleast_2d(points)[:, None]-self.middle
        return self.scale*(np.cross(self.step, r)/np.linalg.norm(r, axis=2)[..., None]**3).sum(axis=1)

    def inside(self, points):
        """Points within the coil, where a thin ring says nothing."""
        r = np.atleast_2d(points)-self.centre
        along = r@self.axis
        return np.any((abs(along) < self.radius) & (np.linalg.norm(r-along[:, None]*self.axis, axis=1) < 1.2*self.radius))

    def along(self, path, piece=4e-3):
        """Line integral of the potential over a polyline in metres: webers."""
        total = 0.
        for a, b in zip(path, path[1:]):
            count = max(1, math.ceil(np.linalg.norm(b-a)/piece))
            nodes = np.array([.5-math.sqrt(.15), .5, .5+math.sqrt(.15)])
            at = ((np.arange(count)[:, None]+nodes)/count).ravel()
            weight = np.tile(np.array([5, 8, 5])/18, count)/count
            total += (weight@self.potential(a+at[:, None]*(b-a)))@(b-a)
        return total


def corners(p):
    u, v = across(unit(p.normal))
    c, l, w = np.array(p.at)*1e-3, p.length_mm*5e-4*u, p.width_mm*5e-4*v
    return [c-l-w, c+l-w, c+l+w, c-l+w, c-l-w]


def flux(transformers, pickup, axis=None):
    """RMS webers through all turns of a loop. `axis` turns every transformer that way."""
    path = corners(pickup)
    total = 0.
    for t in transformers:
        ring = Ring(t, axis)
        if ring.inside(path+[np.array(pickup.at)*1e-3]):
            raise ValueError(f'{pickup.end}: the loop is inside a transformer')
        total += ring.along(path)
    return total*pickup.turns
