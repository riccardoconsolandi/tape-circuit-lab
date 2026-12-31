# Dynamic transfer

In the schematic analysis selector, choose **Compression curve** and open the
sweep dialog. Select a connected independent voltage source and an output node.
The level presets are editable starting ranges, with input values also shown in
volts. The reference is **1 V RMS** (dBV). The selected ideal source supplies a
single sine per solve, between its two terminals. Its nominal DC value is the
default offset. The output is voltage to ground with the mean removed, measured
as total AC RMS, including harmonics. The dashed line represents equal input and
output levels where it crosses the visible range.

Levels start at the minimum and advance by the requested step while within the
maximum. Every point starts from the circuit's DC operating point, so the curve
describes independent steady states and does not model a continuous envelope,
attack/release timing, hysteresis between level steps, or a mixture of tones.

The solver compares the last eight phase-aligned periods and checks the waveform
against the end of an earlier transient. It doubles the run duration until the
RMS waveform disagreement (including DC drift, relative to output AC RMS) is at
most 0.2%. The minimum and maximum settling times are editable. A run is capped
at 20,000 periods per point and saves only the final periods. Very slow changes
can remain below the observed tolerance. Increase the minimum observation time
for circuits with a long release. A timeout, solver convergence failure,
unsettled response or signal below the 100 pV numerical floor leaves a gap.

Threshold is estimated by intersecting the observed near-unity low-level slope
and a stable compressed upper slope. The reciprocal of the latter estimates
the ratio. When the curve returns to near-unity slope at the top, the estimate
uses the steady compressed region and reports the level where compression ends.
A missing estimate carries its reason. Knee width is resolved only when the transition spans multiple
sampled intervals. Estimates depend on the sampled range and level step.
A near-unity slope throughout is reported as no compression in the tested range.
Severe flattening or distortion during gain reduction is flagged as likely
clipping or saturation. The inference cannot distinguish every distorted
compressor from a clipper. Missing estimates are reported as not determinable.
Component models and finite simulation bounds limit the result. These are
simulation results without laboratory validation.
