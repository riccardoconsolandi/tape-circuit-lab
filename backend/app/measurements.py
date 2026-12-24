"""Quantities read from solver samples. Every definition is stated in the result."""
import math

import numpy as np

EDGE_WAVEFORMS = ('step', 'ramp')


def _crossing(t, y, level):
    """First time the samples pass `level`, linearly interpolated."""
    side = y >= level
    change = np.flatnonzero(side[1:] != side[:-1])
    if not len(change):
        return None
    i = change[0]
    return float(t[i]+(level-y[i])*(t[i+1]-t[i])/(y[i+1]-y[i]))


def waveform_features(t, y, waveform):
    t, y = np.asarray(t, dtype=float), np.asarray(y, dtype=float)
    dt = np.diff(t)
    span = t[-1]-t[0]

    def average(v):
        return float(np.sum((v[1:]+v[:-1])*.5*dt)/span)
    low, high = float(y.min()), float(y.max())
    swing = high-low
    slope = np.diff(y)/dt
    result = dict(minimum=low, maximum=high, peak_to_peak=swing, mean=average(y),
                  rms=math.sqrt(max(0., average(y*y))),
                  max_rise_per_s=float(max(0., slope.max())),
                  max_fall_per_s=float(max(0., -slope.min())))
    if swing > 1e-9*max(abs(low), abs(high), 1e-9):
        # Share of the record spent within 1 % of the swing from each extreme.
        near = .01*swing
        middle = (y[1:]+y[:-1])/2
        result['time_near_maximum_percent'] = float(100*dt[middle >= high-near].sum()/span)
        result['time_near_minimum_percent'] = float(100*dt[middle <= low+near].sum()/span)
    if waveform in EDGE_WAVEFORMS:
        first, last = float(y[0]), float(y[-1])
        change = last-first
        # An edge is measured only once the output has settled on a new level.
        tail = y[t >= t[0]+.9*span]
        settled = abs(change) > .5*swing and np.ptp(tail) <= .01*abs(change)
        result['settled'] = bool(settled)
        if settled:
            a, b = (_crossing(t, y, first+f*change) for f in (.1, .9))
            if a is not None and b is not None:
                result['transition_10_90_s'] = b-a
                result['transition'] = 'rise' if change > 0 else 'fall'
            beyond = (high-last if change > 0 else last-low)/abs(change)
            result['overshoot_percent'] = float(100*max(0., beyond))
    return result


def integrated_noise(rows):
    """RMS over the simulated band: square root of the trapezoidal integral of density squared."""
    f, density = np.asarray(rows, dtype=float).T[:2]
    power = np.sum((density[1:]**2+density[:-1]**2)*.5*np.diff(f))
    return dict(rms_V=float(math.sqrt(power)), from_hz=float(f[0]), to_hz=float(f[-1]))
