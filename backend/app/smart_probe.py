"""Numerical helper for computing transfer-function metrics from complex voltage samples.

This module provides :func:`transfer_samples`, which computes gain, gain in dB,
and phase (in degrees) from paired complex input/output voltage samples at
given frequencies.

.. note::
   Provenance warning: the raw complex voltages passed to this helper **must**
   originate from the same simulation revision and run.  This function performs
   no provenance verification; it simply computes ratios and logarithms from the
   data it receives.  Mixing samples from different simulation runs or revisions
   will silently produce incorrect results.

Numerical robustness
--------------------
The helper never returns NaN or infinity and never mutates its inputs.
Intermediate quantities that cannot be represented by Python floats
(overflowing magnitudes, overflowing gains, or nonzero gains that underflow
to zero) are reported as :class:`ValueError` instead of being silently
corrupted.

Two overflow pitfalls are handled explicitly:

* ``math.hypot`` returns ``inf`` (instead of raising :class:`OverflowError`)
  for operands such as ``1.7e308``, so a non-finite magnitude is rejected
  directly rather than being mistaken for a valid (zero) gain.
* ``math.isfinite`` raises :class:`OverflowError` for integer arguments too
  large to convert to float (e.g. ``10 ** 1000``), so such numerical
  overflows are converted into :class:`ValueError`.

The relative phase is computed as the *difference of the two individual phasor
angles* rather than as the angle of the complex quotient, so that huge but
finite operands cannot overflow a complex division.
"""

import math


def _require_finite(value, context):
    """Return ``value`` if it is a finite real number, else raise ValueError.

    ``math.isfinite`` raises :class:`OverflowError` for integers that are too
    large to be converted to a float (for example ``10 ** 1000``); that
    numerical overflow is reported as a :class:`ValueError`.
    """
    try:
        finite = math.isfinite(value)
    except OverflowError as exc:
        raise ValueError(
            f"{context} is too large to be represented as a float"
        ) from exc
    if not finite:
        raise ValueError(f"{context} must be finite")
    return value


def _phasor_magnitude(value, context):
    """Return ``abs(value)`` as a float, rejecting non-finite results.

    ``math.hypot`` is used instead of the builtin ``abs`` so that magnitudes of
    huge-but-finite phasors are computed with internal scaling.  ``math.hypot``
    can silently return ``inf`` for operands that ``abs`` would reject with
    :class:`OverflowError` (e.g. ``1.7e308``), so a non-finite result is
    explicitly rejected as a :class:`ValueError`.
    """
    try:
        magnitude = math.hypot(value.real, value.imag)
    except OverflowError as exc:
        raise ValueError(
            f"{context} has a magnitude that is not representable as a float"
        ) from exc
    if not math.isfinite(magnitude):
        raise ValueError(
            f"{context} has a magnitude that is not representable as a float"
        )
    return magnitude


def _phasor_angle_degrees(value):
    """Return the angle of ``value`` in degrees, in the interval (-180, 180]."""
    return math.degrees(math.atan2(value.imag, value.real))


def _wrap_degrees(angle_deg):
    """Wrap an angle in degrees into the closed interval [-180, 180]."""
    while angle_deg > 180.0:
        angle_deg -= 360.0
    while angle_deg < -180.0:
        angle_deg += 360.0
    return angle_deg


def transfer_samples(frequencies, input_voltages, output_voltages, *, min_input=1e-12):
    """Compute per-sample transfer-function metrics.

    Parameters
    ----------
    frequencies : sequence of float
        Strictly increasing, finite, positive frequencies in Hz.
    input_voltages : sequence of complex
        Complex input voltages (finite real and imaginary parts).
    output_voltages : sequence of complex
        Complex output voltages (finite real and imaginary parts).
    min_input : float, optional
        Positive finite threshold.  When ``abs(Vin) <= min_input`` the
        metrics for that sample are set to ``None``.

    Returns
    -------
    list of dict
        One dict per sample with keys ``frequency_hz``, ``gain``,
        ``gain_db``, ``phase_deg``.

    Raises
    ------
    ValueError
        On empty sequences, mismatched lengths, non-finite, non-positive or
        unrepresentable frequencies, non-finite voltage components, an invalid
        ``min_input``, or on any intermediate result that cannot be represented
        by a float (unrepresentable magnitude, non-finite gain, or a nonzero
        gain that underflows to zero).
    """
    # --- Validate min_input ---
    if not isinstance(min_input, (int, float)):
        raise ValueError("min_input must be a real number")
    _require_finite(min_input, "min_input")
    if min_input <= 0.0:
        raise ValueError("min_input must be finite and positive")

    # --- Validate sequences are non-empty and equal length ---
    if len(frequencies) == 0 or len(input_voltages) == 0 or len(output_voltages) == 0:
        raise ValueError("All input sequences must be non-empty")
    if not (len(frequencies) == len(input_voltages) == len(output_voltages)):
        raise ValueError("All input sequences must have the same length")

    # --- Validate frequencies: finite, positive, strictly increasing ---
    prev_freq = None
    for i, f in enumerate(frequencies):
        if not isinstance(f, (int, float)):
            raise ValueError(f"frequencies[{i}] must be a real number")
        _require_finite(f, f"frequencies[{i}]")
        f = float(f)
        if f <= 0.0:
            raise ValueError(f"frequencies[{i}] must be positive")
        if prev_freq is not None and f <= prev_freq:
            raise ValueError("frequencies must be strictly increasing")
        prev_freq = f

    # --- Validate input voltages ---
    for i, v in enumerate(input_voltages):
        if not isinstance(v, complex):
            raise ValueError(f"input_voltages[{i}] must be complex")
        if not math.isfinite(v.real) or not math.isfinite(v.imag):
            raise ValueError(
                f"input_voltages[{i}] must have finite real and imaginary parts"
            )

    # --- Validate output voltages ---
    for i, v in enumerate(output_voltages):
        if not isinstance(v, complex):
            raise ValueError(f"output_voltages[{i}] must be complex")
        if not math.isfinite(v.real) or not math.isfinite(v.imag):
            raise ValueError(
                f"output_voltages[{i}] must have finite real and imaginary parts"
            )

    # --- Compute results ---
    results = []
    for i in range(len(frequencies)):
        freq = float(frequencies[i])
        vin = input_voltages[i]
        vout = output_voltages[i]

        abs_vin = _phasor_magnitude(vin, f"input_voltages[{i}]")
        abs_vout = _phasor_magnitude(vout, f"output_voltages[{i}]")

        # If |Vin| <= min_input, all metrics are None
        if abs_vin <= min_input:
            results.append({
                "frequency_hz": freq,
                "gain": None,
                "gain_db": None,
                "phase_deg": None,
            })
            continue

        # If Vout is zero, gain is 0.0, dB and phase are None
        if abs_vout == 0.0:
            results.append({
                "frequency_hz": freq,
                "gain": 0.0,
                "gain_db": None,
                "phase_deg": None,
            })
            continue

        # Compute gain as a ratio of magnitudes (never via complex division)
        gain = abs_vout / abs_vin
        if not math.isfinite(gain):
            raise ValueError(
                f"Computed gain is not finite at sample {i} "
                f"(overflow or non-representable)"
            )
        if gain == 0.0:
            # A nonzero output over a nonzero input cannot have zero gain:
            # the true ratio underflowed to zero and would be silently wrong.
            raise ValueError(
                f"Computed gain at sample {i} underflows to zero and is not "
                f"representable as a float"
            )

        # Compute gain in dB
        if gain > 0.0:
            gain_db = 20.0 * math.log10(gain)
            if not math.isfinite(gain_db):
                raise ValueError(
                    f"Computed gain_db is not finite at sample {i}"
                )
        else:
            gain_db = None

        # Relative phase: difference of the individual phasor angles, so that
        # huge-but-finite operands cannot overflow a complex division.
        phase_deg = _phasor_angle_degrees(vout) - _phasor_angle_degrees(vin)
        phase_deg = _wrap_degrees(phase_deg)
        if not math.isfinite(phase_deg):
            raise ValueError(
                f"Computed phase_deg is not finite at sample {i}"
            )

        results.append({
            "frequency_hz": freq,
            "gain": gain,
            "gain_db": gain_db,
            "phase_deg": phase_deg,
        })

    return results
