"""Coupling between parallel wires: stray capacitance and induced voltage.

Geometry only; hum.py writes the result into its netlist. Wires run parallel in air,
all at one height, which is the worst orientation for the voltage they induce.
See docs/HUM_AND_GROUNDING.md for the limits.
"""
import math

EPS0 = 8.8541878128e-12
MU0 = 4e-7*math.pi
SLICES_PER_TURN = 32


def track(length, pitch=None):
    """Middle of each slice along the run and the angle of a twisted pair there."""
    import numpy as np
    count = max(64, math.ceil(SLICES_PER_TURN*length/pitch)) if pitch else 1
    z = (np.arange(count)+.5)*length/count
    return z, (2*math.pi*z/pitch if pitch else np.zeros(count))


def pair(centre, spacing, angle):
    """Both wires of a pair as (across, up) offsets from the victim wire."""
    import numpy as np
    across, up = spacing/2*np.cos(angle), spacing/2*np.sin(angle)
    return (centre-across, -up), (centre+across, up)


def capacitances(places, radii, height=None):
    """Partial capacitances per metre: matrix [i][j] between wires, and to the metal plane.

    Thin wires: the charge on each is taken as uniform around it. Without a plane the
    charges add up to zero, so the result does not depend on a distant reference.
    """
    import numpy as np
    n = len(places)
    potential = np.empty((n, n))
    for i, (x, y) in enumerate(places):
        for j, (u, v) in enumerate(places):
            near = radii[i] if i == j else math.hypot(x-u, y-v)
            image = math.hypot(x-u, 2*height+y+v) if height else 1.
            potential[i, j] = math.log(image/near)/(2*math.pi*EPS0)
    inverse = np.linalg.inv(potential)
    if not height:
        row = inverse.sum(axis=1)
        inverse = inverse-np.outer(row, row)/row.sum()
    between = -inverse
    np.fill_diagonal(between, 0)
    return between, inverse.sum(axis=1) if height else np.zeros(n)


def mutual(length, places, other, slices=2000):
    """Mutual inductance of two loops of parallel wires with the same ends (Neumann).

    `places` are the straight go and return wires of one loop. `other(z)` gives the go and
    return wires of the second at each slice, so that a twisted pair needs no other formula.
    """
    import numpy as np
    z = (np.arange(slices)+.5)*length/slices
    total = 0.
    for sign, (x, y) in zip((1, -1), places):
        for turn, (u, v) in zip((1, -1), other(z)):
            gap = np.hypot(np.asarray(u)-x, np.asarray(v)-y)
            # Integral of 1/r along the straight wire, seen from each slice.
            total += sign*turn*np.mean(np.arcsinh((length-z)/gap)+np.arcsinh(z/gap))*length
    return MU0/(4*math.pi)*total


def coupling(length, distance, victim_return, spacing, radii, pitch=None, height=None):
    """Capacitances in farads and mutual inductance in henries of one stretch, metres in.

    Order of the wires: victim, its return, disturbing wire, its return.
    """
    import numpy as np
    centre = distance+spacing/2
    straight = [(0., 0.), (-victim_return, 0.)]

    def other(z):
        return pair(centre, spacing, 2*math.pi*z/pitch if pitch else np.zeros_like(z))

    z, angle = track(length, pitch)
    between, plane = np.zeros((4, 4)), np.zeros(4)
    for a in angle:
        go, back = pair(centre, spacing, a)
        c, g = capacitances([*straight, go, back], radii, height)
        between += c*length/len(z)
        plane += g*length/len(z)
    slices = max(2000, math.ceil(200*length/pitch) if pitch else 0)
    return between, plane, mutual(length, straight, other, slices)
