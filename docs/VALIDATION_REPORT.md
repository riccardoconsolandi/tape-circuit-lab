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

### Semiconductor library operating points

The numerical fixtures link all 138 automatic cards to schematic parts and solve
them in ngspice. They compare diode forward and reverse voltages at prescribed
currents, zener dynamic impedance at its rated bias, junction capacitance,
and BJT gain and VBE across the recorded forward-active test points. Where the
card includes the corresponding parameter, they also check VCE(sat), Cob, Cib
and short-circuit current gain at fT. Three FETs and eight op amps are exercised
with explicit link-time fixture values. The HTTP regression checks missing
input, reported test current, revision conflict, stored provenance and unlinking.

These are room-temperature electrical checks of reduced models. They do not
establish laboratory behavior or any physical mounting suitability. See the
[family inventory and derivation rules](COMPONENT_LIBRARY.md#datasheet-fits-for-previously-generic-records).

The full backend run recorded 1,505 passes, 17 passing subtests and one skip.
Its sole failure was the launcher regression at the denied localhost bind.
Flutter static analysis passed. The same localhost restriction blocked the
MCP live check, isolated editor and Flutter test runner. The sandbox
escalation requests failed. No package or fingerprint-bound native check
was run under this task's build restriction.
The final focused run covered the subsequent link-report and JFET cutoff
adjustments and passed 348 tests, including the OpenAPI and MCP guidance checks.

## Right column layout

The focused Flutter tests exercise the production schematic inspector with the
shipped Nichicon UHE record and the Explore widget in Italian and English at
190 and 304 logical pixels. The eight PNGs use the macOS system font and were
inspected for overlap and clipping. The existing inspector and Explore
behavior tests cover filtering, linking, unlinking, clipboard copy and analysis
callbacks. All 15 focused tests passed using the installed Flutter engine
directly, without the standard runner's localhost socket. Flutter static analysis
passed. The standard Flutter runner, live MCP check and isolated editor check
were blocked by localhost bind restrictions. The backend suite recorded
1,505 passes, 17 passing subtests, one skip and the launcher failure at localhost
bind. No packaged build or fingerprint-bound native signoff was performed.

## Component brief section 13 · 31 Dec 2026

The [Section 13 evidence](SECTION_13_VALIDATION.md) records independent ngspice
checks for the added integrated circuits, package pin order, and the six
consultation records. The full backend run recorded 1,619 passes, 17 passing
subtests and one skip. The launcher regression failed at the sandbox’s
localhost bind. Localization generation, Flutter static analysis and 24
focused Flutter tests passed. The focused run used the installed Flutter engine
directly. The standard Flutter runner, live MCP
check and isolated editor check require localhost sockets. Native acceptance
remains open.

## Full shipped-library sweep · 2026-12-31

With ngspice 47, 655 of 1,410 catalog records passed numerical checks, 230 require
an input and 525 are consultation-only. The reconstructed layout matched the
schematic for 517 breadboard, 649 stripboard and 430 turret-board runs.
157 packages passed the record-level 3D data checks. The report retains numerical
conditions, unavailable layouts, package-data gaps and individual reasons.
See [Library sweep](LIBRARY_SWEEP.md) and [per-record evidence](library-sweep.csv).

The requested backend command returned 1,620 passes, 17 passing subtests, one
skip and one launcher failure at localhost bind. The subsequent Start.command
run returned 1,625 passes with the same subtests, skip and bind failure. A
164-case focused run covered the final catalog classification and package
fixture. The installed headless Flutter engine passed 816 tests and 10
suite setup or teardown callbacks with five skips. A separate 24-test focused
run covered production palette tiles, body geometry and hazard alerts. Dart
analysis of lib and test passed. The standard Flutter runner hit SDK cache restrictions. The live MCP
check and isolated editor check hit loopback restrictions. No native build or
fingerprint-bound signoff was produced.

## MCP pin reconnection and astable operating point · 2026-12-31

The named MCP HTTP operations restored the opened output conductor of a
1 kΩ / 100 nF RC circuit on breadboard, perfboard, stripboard and turretboard.
The tests compare the selected landing points to the independently reconstructed
groups before the edit. An occupied explicit breadboard landing returns HTTP
422 with the original project revision and board. A fully excluded terminal
group also refuses the edit. The localized error preserves the endpoint name.

The reported bench passes structural validation and reproduces the ngspice 47
OP and stripboard nominal-screen failures. Removing either the TL072 followers
or the NE555 astable group allows the remaining bench to solve. The reduced
pair still fails OP after the other groups are removed. A 15 ms transient on
the reduced pair measures 2.08207–2.08234 ms per cycle, compared with 2.07944 ms
from the ideal resistor-capacitor timing equation. The enabled astable has no
stable DC latch state. The nominal screen still requires a solved DC point,
and no solver or component model was changed.

`./Start.command --test` completed with 1,632 passes, 17 passing subtests,
one skip and one failure at the launcher's loopback bind. The isolated live
MCP and editor runs hit the same socket restriction. The standard Flutter
commands could not write the SDK cache. Approval requests for the restricted
checks were rejected. Direct Dart analysis and the three bilingual message
checks passed. The running app and its bundle were left in place.

## Automatic external analysis display

The focused external-access tests passed, including an MCP adapter call with
the RC gain checked against its closed form, background completion and failure,
explicit presentation, revocation, as-wired OP, power and a symbolic report.
The combined external-access and hum regression run passed 47 tests, and the
latest external-access run passed 28 tests. The broad backend run had 1,632
passes, 17 passing subtests, one skip and one failure at the launcher's loopback
bind. Flutter analysis passed. Flutter widget execution and the isolated MCP
and editor checks hit the same socket restriction. Approval requests did not
succeed.

Native verification remains open on a separately authorized build. With a dialog
containing typed input, run an external analysis against a different probe,
then verify the AI panel, the preserved input and probe, failure reporting and
revocation. The running app was left in place.
