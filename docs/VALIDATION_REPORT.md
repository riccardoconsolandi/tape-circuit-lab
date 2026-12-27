# Validation and model limits

Version 1.0 was checked on macOS, Apple Silicon, with ngspice 47 and Python 3.13. The release gate,
`scripts/verify_release.py`, ran 1085 backend tests and 787 Flutter tests, live checks against ngspice and a
relocated copy of the signed application. The app was also used by hand. A build on a Mac without the Flutter package
cache was not tried.

## Numerical results

| Quantity | Theory or reference | Measured | Tolerance |
|---|---|---|---|
| RC cutoff, R1 = 10 kΩ, C1 = 100 nF | 159.1549 Hz | 159.156169 Hz | 0.003 % |
| RC cutoff, R1 = 20 kΩ | 79.5775 Hz | 79.577826 Hz | 0.003 % |
| RC phase at cutoff | −45° | −44.99978°, −44.99987° | 0.001° |
| Scenario A, breadboard, perfboard, stripboard equivalence and R1 edit | 159.155 Hz → 79.577 Hz | test_physical_scenarios::test_a | 1 % |
| Common-emitter collector voltage, 2N3904 / 2N2222 | Different documented parameter sets | 4.9594 V / 4.8469 V | Directional |
| Diode clipper at ±2 V, THD | Clipping near ±0.66 V | 29.06 % THD | Observed, not a laboratory value |
| Fuzz, last-cycle relative drift | Below 1e-6 | 3.1e-07 | 384 cycles |
| Symbolic H(s) | 1/(1+sRC) | Matches, residual 3.4e-16 | Exact |
| Triode plate / cathode | Reduced ideal-triode model | 181.50 V / 1.028 V | Model dependent |

More references are in [NUMERICAL_VALIDATION](NUMERICAL_VALIDATION.md).

## Limits

- A result is a simulation, not a laboratory measurement. Many models are generic: see [COMPONENT_LIBRARY](COMPONENT_LIBRARY.md).
- Board checks cover connections and nominal ratings. Mechanical tolerance, insulation, heating and general
  parasitics are not modelled. Hum and coupling between wires are estimated only by the hum analysis, with the
  simplifications in [HUM_AND_GROUNDING](HUM_AND_GROUNDING.md).
- Connectivity checks are not a safety certification. High-voltage and mains circuits are study layouts with a
  permanent warning, never verified assemblies: see [HIGH_VOLTAGE_SUPPORT](HIGH_VOLTAGE_SUPPORT.md).
