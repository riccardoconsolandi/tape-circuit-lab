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

## Transformer library linking, source-level checks (30 Dec 2026)

The LL1663, LL1664 and LL1682 were linked and simulated in ngspice 47 with a deterministic 1 V AC
drive, a 1 kΩ source resistor and an open secondary. The tests compared the 1 kHz output against
the recorded turns ratio within 0.2%. At one tenth of the primary RL corner, at the corner and at
1 kHz, they compared the gain against the open-secondary expression
`k × (Ns/Np) × x / sqrt(1 + x²)`, where `x = 2π f Lp / (Rs + Rp)`. The relative tolerance
was 5 × 10⁻⁶. Tests also cover ambiguous and calculated resistance, protection against overwrites,
revision checks and value provenance in the default MCP response.

Flutter static analysis passed. The sandbox denied the localhost binds needed by the Flutter
widget runner, live MCP check and editor check. The new widget test and native flow have no
observed runtime result for this source change.

The full backend run recorded 1,349 passes and 17 passing subtests. The launcher had one
failure and one skip from the socket restriction. The named-operations MCP fixture still
relied on default transformer values during that run. It now supplies the required gaps,
and its targeted rerun passed. The focused final backend run covering the transformer,
revision-checked API, MCP response and OpenAPI recorded 138 passes.
