# Numerical validation · ngspice 47

The historical baselines were rerun. Use the [verbose regression](evidence/regression.txt), [live measurements](evidence/live.txt) and [independent derivations](PHYSICS.md) together. Values below are circuit-model predictions. Bench accuracy, part spread beyond the configured experiment and listening quality require independent measurements.

## What these tests validate

Four different things, which a passing test does not mix:

- **Software implementation**: netlist text, unit parsing, revisions, parsing of the
  solver output. Covered by the backend and Flutter suites.
- **Numerical solver**: ngspice against a closed form for the same ideal circuit.
  The tables below.
- **Physical model**: the result follows the stated model equations (Shockley,
  Gummel-Poon, the ideal triode law). It does not show that a model describes a
  given commercial part or specimen.
- **Experimental validation on a built circuit**: none. Nothing was measured on a
  bench; the owner has set measurements aside for now.

## Reference circuits of §18

Values computed with ngspice 47 at 300.15 K on 23 December 2026. Each row names the
tolerance of its own test, chosen for what that quantity can vary by.

| § | Circuit and relation | Expected | Obtained | Test tolerance and file |
|---|---|---|---|---|
| 18.1 | 10 V over 1 kΩ and 2 kΩ, Vout = Vin·R2/(R1+R2) | 6.6666666667 V | 6.6666666667 V | 1e−6 relative (`test_core.py::test_divider`, other values) |
| 18.2 | RC low-pass, 10 kΩ and 100 nF | 159.154943 Hz, −45°, τ = 1 ms | see the next table | 30 ppm and 0.001° (`test_core.py::test_rc`) |
| 18.3 | RC high-pass, same parts, at fc/10, fc, 10·fc | gain 0.0995037, 0.7071068, 0.9950372; phase 84.2894°, 45°, 5.7106° | the same to 1e−12 | gain 1e−6 relative, phase 1e−7° (`test_core.py::test_hp`) |
| 18.4 | RL, 10 Ω and 10 mH, τ = L/R = 1 ms, inductor voltage at 1.000025 ms | 0.36823825 V | 0.36823831 V | 1e−5 V (`test_core.py::test_rl_and_rlc`) |
| 18.5 | Series RLC, 10 Ω, 10 mH, 1 µF: f0 = 1591.549 Hz, Q = 10; capacitor peak f0·√(1−1/2Q²) | peak 1587.566 Hz, below f0 | 1586.719 Hz on a 2000 points/decade grid; gain 10.0120 there, 10.0000 at f0 | one grid step in frequency, 1e−9 in gain (`test_physics.py::test_rlc_capacitor_peak`) |
| 18.6 | Diode IS = 1e−14 A, n = 1, from 5 V through 1 kΩ | resistor current equals Is·(e^(Vd/Vt)−1) | Vd = 0.692891 V, 4.30711 mA against 4.30764 mA (0.012 %) | 0.1 % in the clipper, 0.5 % on the curve (`test_physics.py`, `test_extended_analysis.py`) |
| 18.7 | `bjt` example: currents, operating point, region, gain | Ic + Ib + Ie = 0, forward active | Ic 859.709 µA, Ib 6.3446 µA, Ie −866.053 µA, sum below 1e−11 A; Vce 4.093 V; gain 4.522 V/V, −178.83° at 1 kHz | transient and AC gain within 0.1 %, phase within 0.05° (`test_physics.py::test_bjt_slope_and_regions`) |
| 18.8 | Harmonics of known amplitude, window and resampling | 5 % THD from 0.700, 0.021, 0.028 V | see Spectral and WAV calibration | 1e−12 V and 1e−10 percentage points (`test_lab.py`) |

## Time and frequency

For the single pole H(s) = 1/(1+sRC), C = 100 nF, the corner is 1/(2πRC). Interpolate the first downward crossing of linear magnitude 1/√2 in frequency and interpolate phase across the same samples. At 200 points/decade the relative spacing is 1.158%. Local interpolation error is second order in this spacing. The bounds of 30 ppm and 0.001° allow this curvature. An independent solve at the exact corner removes grid error.

| R | Analytic Hz | Sampled crossing Hz | Relative error ppm | Phase degrees | Step V at sampled time |
|---|---:|---:|---:|---:|---:|
| 10 kΩ | 159.15494309 | 159.15616885 | 7.70 | −44.999781 | 0.631762 at 1.000025 ms |
| 20 kΩ | 79.57747155 | 79.57782587 | 4.45 | −44.999874 | 0.631941 at 2.000025 ms |

Both exact-corner solves gave −3.01029995664 dB and −45°. Use the actual source delay when comparing the step with 1−exp(−t/RC). See [network tests](../backend/tests/test_core.py) for HP, RL, RLC and divider regressions and [physics](PHYSICS.md) for peak versus natural frequency.

## Operating regions and ensembles

The 2 V divider with two 1 kΩ resistors gives 1 V, input impedance 2 kΩ and −1 mA entering the source. Its noise density is √(4kT·500 Ω) at 300.15 K. A relative 1e−4 allowance covers simulator constant differences. Each parameter and seeded Monte Carlo trial uses the actual R in 2000/(R+1000) V. Repeating seed 12 yields identical rows and the tested 5% distribution stays inside 950–1050 Ω. These checks cover one varying element and DC response. Diode forward voltage decreased from 0.775945 V at −40 °C to 0.491618 V at 125 °C.

The ideal triode uses Ip = 0.001 max(0,Vpk/100+Vgk)^1.5 A. Plate resistor and cathode resistor currents agree with that law within 1 nA for the test bias, small relative to 685 µA. The [device tests](../backend/tests/test_engine.py) also require active-region transistor bias, correct polarity and symmetry of the clipping circuit. [Physical consistency](PHYSICS.md) covers Shockley residual, collector saturation, cutoff and AC versus time-domain gain.

## Spectral and WAV calibration

FFT uses 16 coherent cycles at 512 samples/cycle, mean removal and a periodic Hann window. Interior one-sided peak amplitudes scale by 2/sum(window). Read H1–H10 at multiples of bin 16. THD is 100 × √Σ(H2²…H10²)/H1. THD+N uses the time-domain residual norm relative to the fitted fundamental after centering. This includes in-band numerical residue. It does not characterize hardware noise. Known amplitudes 0.700, 0.021 and 0.028 V yield exactly 5% analytically. Bounds of 1e−12 V and 1e−10 percentage point allow floating-point roundoff. This calibration signal tests the estimator only. The simulated RC gave 0.15717435 V peak at 1 kHz within 0.01% of 1/√(1+4π²), THD below 0.001%. See [calibration tests](../backend/tests/test_lab.py).

WAV samples scale to volts, undergo 2× polyphase resampling and become a piecewise-linear source. Adaptive output is interpolated onto a uniform grid and filtered back to the original rate. The listening streams share gain and optional wet DC removal. The double-precision raw WAV matched the voltage rows exactly, including a 3 V DC fixture. Divider gains of 0.500468, 0.500406 and 0.500114 at 44.1, 48 and 96 kHz meet 0.5% relative tolerance for finite filters and boundary effects. The 20 kΩ RC round trip gave 0.079394 vs 0.079327 at 1 kHz. A 2% bound includes startup, finite capture and resampling. These tests do not establish an alias-free nonlinear bandwidth.

## Noise report and live oscilloscope

`test_noise_report.py`: a divider gives √(4kTRB) of its parallel resistance; the
shares of the parts add to 100 % of the power; harmonics equal those of the FFT
mode; with `hum` the AC response equals the one without, on the same rest point.

`test_scope.py`: the RC filter at 20, 160 and 5000 Hz matches the closed form
sample by sample within 0.4 % of the amplitude. A square wave has harmonics
4/(nπ) and each leaves the filter with the gain of the formula within 1 %. Two
tones give new lines in the diode clipper and none in the RC. The third
harmonic of the clipper agrees with the FFT mode within 1 %. The noise record
has the RMS value of the analysis within 1 %, and the hum record that of its
lines.

## Release-candidate audit: fuzz spectrum

The reproducible 136.0237715% measurement is for the single common-emitter
`fuzz` example, rather than the two-transistor `feedback_fuzz` variant.
It drives V1 with a 1 V peak, 1 kHz sine, zero DC offset. V2 holds 9 V DC.
The 47 µF emitter bypass and input coupling capacitor charge during settling.
The current measurement uses 384 warm-up cycles, followed by 16 coherent
cycles. Ngspice transient samples are linearly interpolated to 8192 uniformly
spaced points at 512 kHz. Nyquist is 256 kHz, bin spacing is 62.5 Hz, and the
periodic Hann coherent gain is 0.5. The DC mean is removed before the FFT.
Each interior amplitude is 2|X[k]|/Σw, in volts peak. H1–H10 are the bins
16,32,…,160. The THD denominator is H1 alone, not the peak or RMS of the
distorted waveform.

| Harmonic | Frequency (Hz) | Application V peak | Independent 2048 samples/cycle V peak |
|---|---:|---:|---:|
| H1 | 1000 | 2.336269 | 2.336337 |
| H2 | 2000 | 2.090063 | 2.090200 |
| H3 | 3000 | 1.718749 | 1.718963 |
| H4 | 4000 | 1.273016 | 1.273275 |
| H5 | 5000 | 0.810135 | 0.810373 |
| H6 | 6000 | 0.384907 | 0.385046 |
| H7 | 7000 | 0.068628 | 0.068649 |
| H8 | 8000 | 0.227125 | 0.227363 |
| H9 | 9000 | 0.363393 | 0.363818 |
| H10 | 10000 | 0.403827 | 0.404377 |

The output settled near the 9 V rail for much of the cycle, with narrow
excursions down to 0.456 V and a mean of 7.789 V. This asymmetry explains
the large even-order component. The combined H2–H10 amplitude is about
3.178 V peak-equivalent while H1 is only 2.336 V peak, giving 136.024%.
The application THD+N is 138.981%, computed with a time-domain fundamental
least-squares projection. Its 10.897 dB SNR is specifically the residual
after subtraction of H2–H10, which still includes higher harmonics. It is
not an estimate of stochastic hardware noise.

An independent Fourier projection uses no Hann window or FFT. With the
same circuit deck, finer integration steps and an output recording starting
just before the settled interval, the direct complex coefficients at the
harmonic frequencies are calculated as 2|mean(x exp(−j2πkft))|.

| Samples/cycle | Solver maximum step (µs) | THD H2–H10 (%) | THD+N (%) |
|---:|---:|---:|---:|
| 512, application | 1.953125 | 136.023772 | 138.981373 |
| 1024, independent | 0.976563 | 136.038366 | 139.019068 |
| 2048, independent | 0.488281 | 136.042166 | 139.028414 |

The application adjacent-cycle relative drift is 3.146e−7. The independent
2048-point result differs from the application by 0.0184 percentage point
THD. The regression allows 0.03 percentage point THD, 0.06 THD+N and 1 mV
per harmonic. Increasing the fine grid from 1024 to 2048 changes THD by
0.0038 percentage point. No normalization or clipping of the result was
applied. The conclusion is valid for this model and operating point only.
Higher-order distortion beyond H10 remains outside the reported THD.

The Signal Lab now accepts the explicit voltage source selection already
used by AC/transient. Its netlist and result identify the driven source.
A source-order regression verifies FFT and WAV rendering leave V2 at 9 V
when V1 is selected.

## Release-candidate audit: power and energy

Independent resistor and capacitor equations are checked alongside the
instrumented netlist. The 1 V step into the RC fixture stores 50 nJ
in its 100 nF capacitor and consumes about 100 nJ from the source after
10 ms, with the other half dissipated in the resistor. The 2 V two-1 kΩ
divider consumes 2 mW and each resistor dissipates 1 mW. The load efficiency
is 50%, while a constant 1 mA drain gives an ideal 500 h estimate for a
500 mAh battery. These figures are analytic, not hardware battery predictions.
A current-source fixture of 1 mA into 1 kΩ supplies and absorbs 1 mW.

Current and voltage ratings on generic three-terminal components now use
the maximum magnitude across every terminal branch and pair respectively.
The zero-volt current sensors measure all exposed terminals, and terminal
power is the sum of voltage to ground times current entering each terminal.
This also accounts for a macro with an implicit ground return. The ideal
VCVS retains its special output-current measurement and has no physical
supply model. The checked BJT collector/emitter data agree with the
independent resistor-drop bounds. Average power is the trapezoidal integral
of instantaneous power over the simulated interval. Reactive stored energy
uses ½CV² or ½LI², distinguished from dissipated energy. Ratings supplied by
the user are generic limits, and this calculation does not qualify thermal,
frequency-dependent, pulsed or device-specific safe operating areas.

The signed power-balance residual was approximately −2e−16 W for the BJT,
8.87e−16 W for the feedback fuzz, 2.78e−23 W for the triode and zero for the
potentiometer. Regression commands for the dedicated audit are:

```sh
cd backend
export PYTHONPATH="$PWD/.local-packages:$PWD/.venv/lib/python3.13/site-packages"
python3.13 -m pytest -q -s tests/test_energy.py tests/test_lab.py tests/test_imd.py tests/test_physics.py
```

The focused suite passed after instrumentation changes (24 existing checks),
and the three new regressions passed with the previous energy and signal
tests (13 checks in that focused run). The release gate reruns the full
suite separately.
