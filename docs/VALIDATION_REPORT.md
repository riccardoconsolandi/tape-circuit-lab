# Validation report

Platform: macOS Apple Silicon, ngspice 47, workspace Python 3.13, Flutter from the local toolchain. Raw output of each run is in [evidence](evidence). `scripts/verify_release.py` regenerates the `release-*.txt` files. Simulation is not laboratory validation: every result comes from ngspice with the documented model limits in [COMPONENT_LIBRARY](COMPONENT_LIBRARY.md).

## Run of 2026-12-17 (session 2)

| Check | Result | Observation |
|---|---|---|
| Backend suite (`./Start.command --test`) | 172 passed | Real ngspice. Adds scenario A and six manufacturing and export tests |
| Flutter analyzer | No issues | Fixed an unlinked part file and lint in the live-lab integration |
| Flutter tests | 12 passed, 1 skipped by design | The skipped test is the isolated live test below |
| Editor integration (`scripts/test-editor.sh`) | Passed | Real backend, WebSocket, MCP change of R1 observed in Flutter, export bytes |
| MCP live check (`--live-check`) | PASS, 16 revisions over real WebSocket | Includes the physical workflow: three layouts, validation, comparison, pinout, BOM, 14 assembly steps, four exports, a wrong jumper detected then repaired, as-wired OP |

### Numerical results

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

## Physical extension status

Scenarios B to G and the negative assembly cases have backend tests (`test_physical.py`, `test_physical_scenarios.py`, `test_energy.py`). The Flutter physical editor and live panels are integrated into the main window as of this run and covered by `physical_test.dart` against real generated layouts. Native interaction with the physical views is recorded in [manual checks](evidence/manual-checks.md); anything absent there is not verified.

Limits that apply to every physical result: mechanical tolerance, insulation, temperature, noise, electromagnetic coupling and parasitics are not modelled. Connectivity checks are not a safety certification. High-voltage and mains circuits are study layouts with a permanent warning, never verified assemblies; the owner's decision of 22 December 2026 is in [DECISIONS](DECISIONS.md) and [HIGH_VOLTAGE_SUPPORT](HIGH_VOLTAGE_SUPPORT.md).

## Consolidation run 2026-12-19

This run is a candidate gate, not final native release signoff.

- Backend: 275 tests passed, including original regressions, nominal ratings,
  multi-port physical extraction, archive media/concurrent-edit, async API
  responsiveness, and new advanced analysis checks.
- Flutter ordinary suite: 14 passed. The isolated suite exercised the real
  ngspice/HTTP/WebSocket backend and the MCP integration with three passed
  scenarios, including rapid changes and geometry-only reuse of AC and WAV
  results (revision 29 from computed revision 28).
- Linear RC group delay at 200 Hz compared to tau/(1+(2 pi f tau)^2) to 1 ppm.
  Multi-node transient checked against the analytic step. Seeded multivariate
  divider tolerance reproduced independently, and normalized sensitivity was
  -0.5 and +0.5 within 1 ppm.
- Powered 38-part Tube Screamer teaching variant: actual layout runs on
  breadboard, perfboard and stripboard took 0.1434 s, 0.0455 s and 0.0519 s.
  Both OP and AC extracted rows exactly matched the candidate schematic.
  Layout remains a template with documented part substitution and nominal
  screening, not verified hardware. See test_powered_screamer.py.
- Native intermediate breadboard and stripboard interaction and assembly
  guide recovery in evidence/rc-native-intermediate.md. Final native build
  and fingerprint acceptance must be established separately.

## Candidate build 6c0bb2f7, 2026-12-23

| Check | Kind | Result |
|---|---|---|
| Backend suite, real ngspice | Automated | 924 passed, 17 subtests |
| Flutter suite and analyzer | Automated | 706 passed, 4 skipped; no issues |
| Editor, jumper, 3D assembly, presentation and MCP live suites | Real backend | Passed |
| Bundle, signature, relocated runtime, external access | Packaged app | Passed |
| 48000-sample WAV, divider | Packaged backend | RMS ratio 0.50002, expected 0.5; 19.5 s |
| 48000-sample WAV, fuzz | Packaged backend | Peak 9.000 V, equal to the supply; 17.5 s |
| Cancelled WAV run | Packaged backend | Stopped after 4.1 s, no solver process left |
| Native window | Real interaction | Superseded by the later candidates |


## Candidate builds of 24 December 2026

| Build | Automated gate | Native window |
|---|---|---|
| 4f40de57 (source e75dd7c6) | Every row passed: 1018 backend tests and 17 subtests, 715 Flutter tests | Editor half with real keyboard and mouse: three interface defects, RC-B68 to RC-B70 |
| cce7ed77 (source 03c0dbb4) | Not run, superseded | Boards, assembly, 3D and external access: seven defects, RC-B71 to RC-B74 |
| e2ec8136 (source 5c21ee76) | Not run, superseded | Smart Probe, Live, Beginner and Expert: RC-B75, RC-B76 |
| 059e2d14 (source 1db61593) | Every row passed: 1019 backend tests and 17 subtests, 719 Flutter tests | Earlier defects confirmed fixed; RC-B77 to RC-B80 found |
| b984b7b2 (source 27e59f6b) | Every row passed: 1021 backend tests and 17 subtests, 720 Flutter tests | Failed: rectifier diodes rated too low (RC-B81) |
| 20ec7d23 (source 861a5228) | Every row passed: 1033 backend tests and 17 subtests, 720 Flutter tests | Rectifiers confirmed; plot cut off in the smallest window with the alert (RC-B84) |
| 19ee5979 (source 8813c62b) | Every row passed: 1033 backend tests and 17 subtests, 722 Flutter tests | Hazards missing in most exports, reports in English only, raw error on a missing jumper: RC-B85 to RC-B88 |
| d5ae4b5f (source 1af80bac) | Every row passed: 1041 backend tests and 17 subtests, 726 Flutter tests | Background and full-screen halves done ([record](evidence/native-acceptance-d5ae4b5f.md)). RC-B89 open: a redundant audio run, correct result. Listening and trackpad open |
| dbc4022e | Every row passed: 1041 backend tests and 17 subtests, 728 Flutter tests | Nearly every requirement seen in the background ([record](evidence/native-acceptance-dbc4022e.md)). Superseded by the owner's interface request |
| c1449186 | Every row passed: 1063 backend tests and 17 subtests, 782 Flutter tests | Signed: noise, spectrum, live oscilloscope, typeset formulas. Native rows carried from dbc4022e and d5ae4b5f by the owner's decision ([record](evidence/native-acceptance-c1449186.md)) |
| 7011fc20 | Every row passed: 1067 backend tests and 17 subtests, 782 Flutter tests | Signed: stored boards checked again when opened, axis label. Cmd+Q, frame rate, oscilloscope and spectrum tried in a native probe ([record](evidence/native-acceptance-7011fc20.md)) |
| ba748275 | Every row passed: 1067 backend tests and 17 subtests, 784 Flutter tests | Signed: 3D view of large boards from 11 to 59 frames per second ([record](evidence/native-acceptance-ba748275.md)) |
| 9e6a102b | Every row passed: 1085 backend tests and 17 subtests, 784 Flutter tests | Signed: session with mouse and keyboard on the signed application, oscilloscope settling corrected ([record](evidence/native-acceptance-9e6a102b.md)) |
| cb9c651a | Every row passed: 1085 backend tests and 17 subtests, 787 Flutter tests | Signed: names kept inside the flat boards; the wide session by hand was held on 9e6a102b ([record](evidence/native-acceptance-cb9c651a.md)) |

Measured on a WAV exported from the native window, away from the app: 220 Hz
through 10 kohm of source resistance, 20 kohm and 100 nF gives a ratio of
0.23454; the formula gives 0.23442. Details in
[the native record](evidence/native-editor-final.md).

The release is signed off on cb9c651a. What was not done is listed in its record.
