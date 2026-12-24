"""A pentode loaded by an output transformer: transient convergence and an independent solution."""
import math

import numpy as np
import pytest

from app.core import Circuit, Part
from app.models import PENTODE_PLATE_FARADS
from app.physical.selection import needs
from app.spice import simulate

SUPPLY, SCREEN, BIAS = 250.0, 200.0, -4.0
LP, RATIO, COUPLING, RP, RS, LOAD = 5.0, 0.05, 0.98, 100.0, 1.0, 8.0


def part(ident, a, b, value, **fields):
    return Part(id=ident, a=a, b=b, value=value, x=100, y=100, **fields)


def stage(load=LOAD):
    return Circuit(parts=[
        part('V1', 'grid', '0', BIAS), part('V2', 'hv', '0', SUPPLY), part('V3', 'screen', '0', SCREEN),
        part('V4', 'heat', '0', 6.3),
        part('H1', 'plate', 'grid', 1, c='screen', d='0', e='0', f='heat', g='0', model='pentode'),
        part('F1', 'hv', 'plate', LP, c='out', d='0', turns_ratio=RATIO, coupling=COUPLING,
             primary_ohms=RP, secondary_ohms=RS),
        part('R1', 'out', '0', load)])


def plate_current(grid, plate):
    return 1e-3 * max(grid + SCREEN / 20, 0) ** 1.5 * math.tanh(max(plate, 0) / 20)


def integrate(grid, stop, step):
    """Runge-Kutta solution of the stage, written from its equations and not from the netlist."""
    ls = LP * RATIO ** 2
    mutual = COUPLING * math.sqrt(LP * ls)
    inverse = np.linalg.inv([[LP, mutual], [mutual, ls]])
    rest = plate_current(grid(0), SUPPLY)
    for _ in range(50):
        rest = plate_current(grid(0), SUPPLY - RP * rest)

    def slope(t, y):
        primary, secondary, plate = y
        rates = inverse @ np.array([SUPPLY - plate - RP * primary, -(RS + LOAD) * secondary])
        return np.array([*rates, (primary - plate_current(grid(t), plate)) / PENTODE_PLATE_FARADS])

    y = np.array([rest, 0.0, SUPPLY - RP * rest])
    times, plates, outputs = [0.0], [y[2]], [0.0]
    for n in range(round(stop / step)):
        t = n * step
        k1 = slope(t, y)
        k2 = slope(t + step / 2, y + step / 2 * k1)
        k3 = slope(t + step / 2, y + step / 2 * k2)
        k4 = slope(t + step, y + step * k3)
        y = y + step / 6 * (k1 + 2 * k2 + 2 * k3 + k4)
        times.append(t + step)
        plates.append(y[2])
        outputs.append(-LOAD * y[1])
    return np.array(times), np.array(plates), np.array(outputs)


def test_sine_matches_an_independent_integration():
    # 100 ns resolves the 110 kHz leakage ringing at the start; the difference falls with the step squared.
    options = dict(waveform='sine', amplitude=1, offset=BIAS, frequency=1000, stop=.001, maxstep=1e-7,
                   probes=['out', 'plate'])
    rows = np.array(simulate(stage(), 'tran', 'out', options)['rows'], dtype=float)
    times, plates, outputs = integrate(lambda t: BIAS + math.sin(2 * math.pi * 1000 * t), .001, 1e-7)
    plate = np.interp(rows[:, 0], times, plates)
    output = np.interp(rows[:, 0], times, outputs)
    assert np.ptp(plate) > 20
    assert np.abs(rows[:, 2] - plate).max() < .005 * np.ptp(plate)
    assert np.abs(rows[:, 1] - output).max() < .005 * np.ptp(output)


@pytest.mark.parametrize('load', [8, 1e6])
@pytest.mark.parametrize('options', [
    {}, dict(waveform='step', amplitude=5), dict(waveform='step', amplitude=-30),
    dict(waveform='square', amplitude=2, offset=BIAS, frequency=1000),
    dict(waveform='sine', amplitude=6, offset=BIAS, frequency=1000)])
def test_fast_edges_and_cutoff_converge(load, options):
    rows = simulate(stage(load), 'tran', 'plate', options)['rows']
    assert rows[-1][0] == pytest.approx(.01)


def test_part_ratings_are_available_for_the_stage():
    wanted = needs(stage())
    assert set(wanted) == {p.id for p in stage().parts}
    assert wanted['F1']['primary_A'] > .001


def test_capacitance_leaves_the_audio_band_unchanged():
    # Above the magnetizing corner: |gain| = gm * reflected load, within the leakage error.
    rows = simulate(stage(), 'ac', 'plate', {'start': 100, 'stop': 1000})['rows']
    current = plate_current(BIAS, SUPPLY)
    transconductance = 1.5 * current / (BIAS + SCREEN / 20)
    omega = 2 * math.pi * rows[-1][0]
    ls = LP * RATIO ** 2
    mutual = COUPLING * math.sqrt(LP * ls)
    impedance = RP + 1j * omega * LP + (omega * mutual) ** 2 / (RS + LOAD + 1j * omega * ls)
    assert rows[-1][1] == pytest.approx(transconductance * abs(impedance), rel=.01)
