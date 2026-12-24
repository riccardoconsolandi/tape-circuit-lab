# Independent physical consistency checks

Run `./Start.command --test` from the checkout. The six cases in
[tests/test_physics.py](../backend/tests/test_physics.py) passed locally on
2026-12-17 with ngspice 47. The fixtures come from app.demos. The numbers
below are numerical results on ideal or reduced models. No bench or
manufacturer accuracy is inferred.

## Linear filters

For C = 100 nF, request the first AC point at the calculated corner
1/(2πRC). This checks gain independently of the threshold interpolation on
the ordinary 200 points/decade grid. Both resistances gave −3.01029995664 dB
and −45° at the requested frequency (10 kΩ, 159.1549430919 Hz and 20 kΩ,
79.57747154595 Hz). The closed-form transfer is 1/(1+jωRC). The well-conditioned
direct complex solve allows 1e−9 dB and degree absolute tolerances and 1e−12
relative frequency tolerance, leaving margin for text serialization.

The series RLC network uses 10 Ω, 10 mH and 1 µF. The capacitor transfer
has magnitude 1/hypot(1−r², r/Q) with r=f/f₀ and Q=√(L/C)/R=10. The
undamped natural frequency f₀=1/(2π√LC) is 1591.549431 Hz. Differentiating
the squared denominator places the voltage maximum at
f₀√(1−1/(2Q²)) = 1587.565571 Hz. The largest sampled magnitude was
10.01195857 at 1586.718919 Hz, within one logarithmic interval at 2000
points/decade. Compare gain at the actual sample to 1e−9 relative tolerance,
so frequency quantization cannot bias that comparison.

## Nonlinear operating regions

For antiparallel unit-emission diodes with Is = 10 fA, the net current
equals 2 Is sinh(Vout/Vt), with Vt=kT/q at 300.15 K. Compare to the
current through the series 1 kΩ resistor. Across the ±2 V sweep, 283 points
at |Vin| ≥ 0.59 V had worst relative residual 0.000190925. The 0.001 limit
allows the default nonlinear solver relative convergence criterion. Excluding
near-zero currents avoids amplifying absolute residuals.

The common-emitter demo uses the reduced 2N3904 parameters. At 1 kHz AC
gain was 4.521702614 V/V at −178.834359°. A 1 mV peak sine transient,
90 ms long with 1 µs maximum step, gave 4.521684413 V/V at −178.834363°
from quadrature projection of the final ten cycles. A 0.1% gain and 0.05°
phase tolerance covers nonlinear curvature, settling and time interpolation.
With the nominal 47 kΩ upper bias resistor the base lies between emitter
and collector. At 10 kΩ both junctions were forward biased above 0.5 V
and Vce fell to 54.221 mV. At 1 MΩ the collector reached 8.999999915 V
against 9 V supply, within 10 µV (about 2 nA through 4.7 kΩ).

## Fuzz settling

A sustained 1 kHz, 1 V peak sine overdrives the bypassed common-emitter
stage. Each row uses 16 measured cycles after the indicated warm-up, 512
samples/cycle. Drift is the L2 norm of the last two cycles' difference divided
by the L2 norm of the AC component of the last cycle.

| Warm-up cycles | Relative drift | THD H2–H10 (%) | H1 (V peak) |
|---:|---:|---:|---:|
| 24 | 0.002528535 | 139.380756 | 2.200265 |
| 256 | 0.000007468 | 136.033178 | 2.335869 |
| 384 | 0.000000315 | 136.023772 | 2.336269 |

Use 384 settling cycles for this demo. The initial reading includes a
charging transient. The two longest captures agree within 0.05 percentage
point THD and 0.1% fundamental amplitude. The final drift must be below
1e−5. Together these gates test stability over both adjacent cycles and
widely separated captures. Distortion above 100% is possible because summed
harmonic power exceeds fundamental power. These thresholds do not establish
settling in arbitrary circuits.
