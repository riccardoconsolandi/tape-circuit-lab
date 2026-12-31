# Local API

Start one instance with `./Start.command` or `./Start.command --headless`. In `--headless` mode the client reads port and token on separate lines in the owner's private `.session`. With the desktop open, `.session` holds only the port and external clients use the revocable credential described in [External access](MCP.md#external-access). POST one JSON object to `http://127.0.0.1:<port>/api/v1/<operation>` with `Authorization: Bearer <token>`. The Flutter route `/api/<operation>` is equivalent. Origins are rejected. Never send or log the token elsewhere. Maximum request size is 8 MiB. No unauthenticated documentation routes are exposed. [openapi.json](openapi.json) is the OpenAPI 3.1 description of these operations, written by `python scripts/openapi.py`; a test fails when it is out of date.

## Operation contract

Read `state` before editing. Include its integer `revision` in **all** operations except the first three rows below. Fields in the table are additional to the revision. HTTP 409 means another client has modified the draft. Read it again and reconcile before retrying. HTTP 401 means missing or revoked credentials or an Origin header, 403 an operation the external mode does not permit, 413 signals a payload size error, 422 indicates invalid input or a synchronous simulation failure. Responses carry an X-Request-ID. Application errors have an error string.

| Operation | Fields | Success response |
|---|---|---|
| health, schema, state | none | FastAPI engine name, Pydantic schemas, or revision and circuit |
| history, list | none | revision numbers or named snapshots, newest first |
| job, cancel | job | Job status and any result or error |
| create, example | none for blank, name for demo | Updated draft and revision |
| replace, value | circuit or id and value | Updated draft and revision |
| transaction | edits | One new revision and draft for all edits |
| undo, redo, recover | target revision only for recover | Restored draft at a new revision |
| read_models | text, name | Entries of a model file: `models` [{name, kind, model, problem, skipped}], `provenance` with the file hash, `ignored` directives. Nothing is stored or run. No revision needed |
| compare_revisions | a, optional b (default the current revision) | Differences from a to b: `added` and `removed` parts, `changed` [{id, fields {name: [before, after]}}], `moved` part names, `sections` (notes, layouts, audio, settings). No revision needed |
| save, open | name; save also `overwrite` (default false) | Named snapshot or reopened circuit with current revision |
| export, import | archive only for import | Base64 ZIP or imported draft |
| auto_layout | none | Draft with tidied schematic positions; nets and values unchanged |
| apply_layout | job (a finished `hum_board` job, same revision) | Draft with the board that job found. One undo step |
| highlight_component, highlight_net, highlight_signal_path | id, net, or probe with optional source | `presentation`: what the editor should show. The project is not changed |
| show_equations, show_plot, show_operating_point, set_presentation_mode | active only for the mode; show_plot also `job`, a finished job of the current revision whose result the editor then draws | `presentation` |
| open_view | view: schematic, simulation, breadboard, perfboard, stripboard, turretboard or assembly; a board must exist | `presentation` |
| set_agent_activity | working, optional `step` (80 characters), `index` and `total` | `working`, `step`. No revision needed |
| get_presentation | none | `presentation`: seq, active, parts, net, show, job, view, last |
| import_netlist | text (SPICE netlist) | Replaced draft, revision and `report` (title, components, renamed, warnings) |
| validate | none | Valid flag and connected node names |
| check | none | `findings`: severity (error, warning, info), code, parts, nets, detail. Never stops at the first problem |
| netlist | mode, probe, optional options | Generated deck for a single SPICE run |
| simulate, start | mode, probe, optional options | Result with its `job`, or asynchronous job descriptor |

A successful mutation returns `{"revision":n,"circuit":{...}}`. Save leaves the revision unchanged and refuses a used name with status 422 unless `overwrite` is true, which replaces that saved copy for good. Names use 1–48 letters, digits, underscores or hyphens, excluding `current`. SQLite stores the current draft, snapshots, version history and undo/redo stacks. Restoring any revision creates a new revision. A fresh edit clears redo but preserves old versions. A transaction that fails validation never changes the stored draft. Unfinished drafts may be saved. Use validate for simulation readiness.

`import_netlist` reads a subset: a title line, R, C, L, V, I, D, Q, J, M (bulk tied to source), E (output to ground), `.model` for D, Q, J and M, comments, `+` continuations and `.end`. Scales follow SPICE (`m` milli, `meg` mega, `f` femto). `.op`, `.ac`, `.dc`, `.tran` and output directives are ignored with a warning, as are AC, SIN, PULSE and PWL stimuli: only the DC value of a source is kept. Any other element or directive, `.include`, `.lib`, `.control` and `.subckt` included, refuses the whole netlist and leaves the draft unchanged. No imported text reaches ngspice: the deck is written again from the validated components. Undo restores the previous draft.

ZIP interchange contains only `circuit.json`, with version, notes, component definitions, layout, named nets and inline model information. Results, original audio, local history and session details stay outside. Import reads a single JSON member in memory with a 2 MB decompressed limit. It does not extract paths. Use JSON for interoperability with other tools.

## Named operations (specification §13.2)

57 operations carry their own typed request. `undo`, `redo`, `auto_layout`,
the `highlight_*` and `show_*` commands and `set_presentation_mode` complete the
list of the specification; they have request models too, and ignore extra fields. An edit needs the current `revision`, is one
transaction and one undo step, and returns the new revision and circuit; a stale
revision is 409, a wrong or unknown field is 422. `run_*` and `simulate_audio`
return a job; `get_simulation_results` returns it with the result. The `schema`
operation returns every request schema, and [openapi.json](openapi.json)
describes all operations.

Every operation is also served at `/api/v1/{group}/{operation}`, with the groups
of §15: health, system, projects, circuits, components, models, nets, commands,
revisions, validation, netlists, simulations, analysis, audio, exports, settings.
The group of an operation is its tag in openapi.json; a wrong group is 404.

| Operation | Required | Optional | What it does |
|---|---|---|---|
| `create_project` | revision | name | Start a blank project, saved at once when named |
| `open_project` | revision, name | — | Open a saved project |
| `save_project` | revision, name | overwrite | Save the draft under a name |
| `duplicate_circuit` | revision, name | — | Save a copy of the draft under a new name |
| `get_project` | — | — | Current draft and the saved project names |
| `list_projects` | — | — | Saved project names |
| `get_circuit` | — | — | Current revision and circuit |
| `get_circuit_revision` | target | — | The circuit as it was at a stored revision |
| `list_revisions` | — | — | Stored revision numbers, newest first |
| `add_component` | revision, part | — | Add one part |
| `remove_component` | revision, id | — | Remove one part |
| `replace_component` | revision, id, part | — | Put another part in the place of one |
| `set_component_value` | revision, id, value | — | Set the value of a part, SI units or 10k, 100n |
| `set_component_parameter` | revision, id, name, value | — | Set one other field of a part |
| `connect_terminals` | revision, id, pin, other, terminal | — | Join the nets of two terminals |
| `disconnect_terminals` | revision, id, pin | — | Take one terminal off its net |
| `create_net` | revision, name, terminals | — | Put terminals on a new named net |
| `rename_net` | revision, old, new | — | Give a net another name |
| `add_ground` | revision, id, pin | — | Connect a terminal, and its net, to ground |
| `add_source` | revision, id, positive, negative, value | x, y | Add a voltage or current source |
| `add_probe` | revision, id, pin | — | Mark a terminal as a test point on the drawing |
| `set_component_position` | revision, id, x, y | — | Move a part on the schematic |
| `set_component_rotation` | revision, id, rotation | — | Turn a part to 0, 90, 180 or 270 degrees |
| `validate_circuit` | revision | — | Topology check and every electrical finding |
| `list_components` | — | kind | Component types and named models |
| `search_components` | query | kind | Find types and models by name or title |
| `get_component_definition` | name | — | One type or named model |
| `get_component_model` | revision, id | — | The model a part uses, and its level |
| `get_model_provenance` | revision, id | — | Where the model of a part comes from |
| `validate_spice_model` | text | file_name | Check the models of a SPICE model file |
| `import_spice_model` | revision, id, text, name | provenance, file_name | Put one model of a file on a part |
| `generate_netlist` | revision, mode, probe | options | The SPICE deck of an analysis |
| `run_dc_operating_point` | revision | probe, options | Start a DC operating point |
| `run_dc_sweep` | revision | probe, options | Start a DC sweep |
| `run_ac_analysis` | revision | probe, options | Start an AC analysis |
| `run_transient_analysis` | revision | probe, options | Start a transient analysis |
| `run_noise_analysis` | revision | probe, options | Start a noise analysis |
| `run_parameter_sweep` | revision | probe, options | Start a parameter sweep |
| `run_temperature_sweep` | revision | probe, options | Start a temperature sweep |
| `run_monte_carlo` | revision | probe, options | Start a Monte Carlo analysis |
| `get_simulation_status` | job | — | State of a job, without its result |
| `get_simulation_results` | job | — | State and result of a job |
| `cancel_simulation` | job | — | Cancel a running job |
| `calculate_fft` | revision | probe, options | Spectrum of the output for a sine input |
| `calculate_thd` | revision | probe, options | Total harmonic distortion for a sine input |
| `calculate_impedance` | revision | probe, options | Driving-point impedance against frequency |
| `calculate_transfer_function` | revision | probe, options | Symbolic transfer function of a linear circuit |
| `calculate_cutoff_frequency` | revision | probe, options | Half-power frequencies within the AC sweep |
| `calculate_gain` | revision | probe, options, frequency | Small-signal gain at one frequency |
| `compare_simulations` | a, b | — | Difference between two finished results |
| `get_node_voltage` | revision, node | — | DC voltage of one net |
| `get_component_current` | revision, id | — | DC current into each terminal of a part |
| `get_component_power` | revision, id | — | DC power absorbed by a part |
| `load_audio` | revision, wav | options | Attach a WAV as the source of the circuit |
| `simulate_audio` | revision | probe, options | Start an offline audio simulation |
| `export_audio` | job | signal | A WAV of a finished audio job, base64 |
| `compare_audio` | a, b | — | Levels and difference of two audio results |

## Jobs and events

Start returns `job`, `revision`, `status`. Poll job using this ID. Status progresses from running to done with result, failed with error or cancelled. The captured revision identifies the simulated circuit even after new edits. Cancellation waits for worker shutdown. A late cancellation cannot retract a completed result. The process permits three active jobs and retains at most twelve records. Copy results before starting many new jobs. Synchronous requests share this capacity.

When `options` is omitted, `simulate`, `start` and `netlist` use the project's
saved `analysis_settings` for the requested mode. An explicit options object,
including `{}`, overrides the saved options. Results requested by `export`
use the saved options from the captured project revision. Audio source bytes
remain in the audio attachment rather than in analysis settings.

`save_file` publishes complete exports without replacing existing names. When
necessary it adds a numeric suffix and returns the actual path in `path`.

AC results include `frequency_features` with the sampled peak and the nearest
observed half-power crossings on either side. Each crossing is interpolated
in the selected frequency scale. Missing crossings and bandwidth are null.
The reference is the peak within the requested sweep, not an extrapolated
passband or an assumed DC gain. `interior_peak` indicates a sampled interior
maximum above both endpoints; it does not prove a physical resonance.

For `op`, `options.details: true` requests a second instrumented DC solve,
for up to 1000 parts. `operating_point_details` contains signed current entering
each measured terminal, signed absorbed power, BJT VBE and VCE, and ngspice's
BJT `gm`, `gpi` and `go` in siemens. It includes
the actual instrumented netlist, its SHA-256 and solver log. Voltage consistency
with the uninstrumented solve is checked. An unmodelled connector is explicitly
unavailable, and ideal or generic amplifier limits are identified. The normal
OP rows and their netlist remain unchanged. Device region is not inferred by
this measurement. The small-signal parameters are reported directly by ngspice.

The WebSocket at `ws://127.0.0.1:<port>/events` uses identical headers. It sends an initial revision, coalesced draft changes and ten-second heartbeats. Fetch state after a newer revision or reconnect. The detailed `/ws/events` stream adds event and job fields for the events below; the plain stream only adds `event` for presentation.updated and assistant.updated.

| Event on `/ws/events` | Sent when | Extra field |
|---|---|---|
| circuit.updated, project.opened, project.saved | a change is stored, a saved copy is opened or written | |
| circuit.revision.created | any change makes a new revision; a save does not | |
| component.added, component.updated, component.removed | the new revision differs in those parts | `components` |
| model.imported | a `.model` or `.subckt` text that was not in the circuit arrives (not on undo, redo, open or recover) | `components` |
| simulation.started, simulation.completed, simulation.failed, simulation.cancelled | a job starts and ends | `job` |
| analysis.completed | after simulation.completed for a job that derives an analysis: every mode except op, dc, ac, tran, noise, temperature and current | `job` |
| presentation.updated | the editor is asked to show something else | |
| assistant.updated | an external client starts or ends a task, or names another step | |

 The queue retains 32 recent events for a slow client. Poll job for authoritative final status.

## Analysis parameters

Specify a non-ground node as probe. DC operating point (op) gives the ngspice scale followed by voltages in nodes order. AC and impedance rows contain Hz, linear magnitude and phase in degrees. Tran and current give seconds and volts or amperes. Current uses ngspice's sign into the driving voltage source. Noise gives frequency and output noise density. DC and temperature use start, stop and steps. Parameter varies part between start and stop. Monte uses part, fractional tolerance, steps and seed, with actual sampled values returned separately. Both ensembles measure operating point voltage and retain per-trial hashes. The included netlist is for the final trial. Extended modes are fft, symbolic and audio. For the WAV payload use a Base64-encoded complete file in options.wav.


`imd` (extended mode, with fft, symbolic and audio): two coherent tones from options `frequency1` and `frequency2` (integers, Hz, f1 < f2, f2 within 1024 times their gcd, which includes the SMPTE pair 60 Hz and 7 kHz), `amplitude`, optional `amplitude2`, `offset`, `warmup_cycles` of the tone spacing. The second tone is a series source inside the drive, so the circuit is not changed. Returns `tones`, `products` (f2-f1, f1+f2, 2f1-f2, 2f2-f1, 2f1+f2, 2f2+f1), `imd_percent` (RSS of the products over RSS of the two tones) and the spectrum rows. `fft` now also returns `snr_db` (fundamental over the residual that is not harmonics 2 to 10, capped at 400 dB; that value means that no residual was left to measure and the editor shows it as such).

Transient `waveform` options: `step`, `sine`, `square` (50 % duty, 1 ns edges) and `triangle` (symmetric ramp). Square and triangle swing between `offset` and `offset + amplitude` at `frequency`, which needs at least 16 steps per cycle.

`export` accepts `include`: any of `op`, `ac`, `tran` (and optional `probe`, default `out`). The ZIP then holds circuit.json, manifest.json (SHA-256 per file, engine, simulation-not-lab note), netlists/<mode>.cir and results/<mode>.csv. `import` accepts only that whitelist, caps members at 12 and 2 MB each, verifies every recorded hash and ignores the records (only circuit.json is loaded).

UI-only operations `probe_layout` and `save_probe_layout` read and write the Smart Probe panel arrangement (at most six panels) without creating a revision; they are not exposed through MCP.

`get_occupied_board_area` is a revision-checked, read-only physical operation
for a single perfboard or stripboard. Supply `revision` and `kind`. A nonempty
result contains `hole_columns`, `hole_rows`, `centre_span_mm`, `envelope_mm`,
`edge_margin_mm`, `bounds_grid`, `exceeds_board` and `incomplete_parts`; an
empty board returns `empty: true`. The values are an indicative estimate, not
a cut plan or proof that copper continuity will survive cutting. The operation
does not modify the layout or revision. Breadboards and multiple boards are
rejected. It is also registered among the named physical MCP tools. A real
isolated MCP client checked it for perfboard and stripboard without modifying
the project or revision.

`propose_board_cut` is read-only. With `revision`, `kind` and optional
`margin_mm` and `tolerance_mm` it returns the occupied holes, the distance between
the centres of the outermost holes, the finished and rough sizes, the retained
region `keep`, whether a cut is needed, and `warnings`. `apply_board_cut` takes
the same `kind` with that `keep` and `confirm: true`. It is one undoable
revision, and is refused when the proposal is out of date or when a hole,
connection, track cut or net would change. Export layer `cut` draws the
proposal. Breadboards are never cut. Sizes are estimates, not a certification.

`external_access` (`status`, `enable` with mode `read` or `edit`, `disable`) is
accepted only from the desktop credential.

## Newer analysis options

All of these run in the existing engine through `simulate` or `start`.

| Mode | Options | Result fields |
|---|---|---|
| tran, current | `waveform` also accepts `pulse` (delay, rise, width), `ramp` (delay, rise) and `points` (list of `[seconds, volts]`, 2–1000) | `waveform_features` per node: minimum, maximum, peak_to_peak, mean, rms, max_rise_per_s, max_fall_per_s, time_near_maximum_percent, time_near_minimum_percent; for step and ramp also settled, transition_10_90_s, overshoot_percent |
| noise | `hum` (options of the hum mode) adds the mains lines; `source`, `amplitude`, `frequency` describe the signal it is compared with | `integrated_noise`: rms_V, from_hz, to_hz; `noise_report` (below) |
| spectrum | as `noise` | rows of [Hz, noise density in V/√Hz]; `noise_report` with harmonics |
| ac | `hum` adds the disturbances; the response does not change | with `hum`: `disturbance` {rows, lines, amplitude}, relative to the signal, and `noise_report` |
| scope | `wave` (sine, square, triangle, note, two_tones), `source`, `amplitude`, `frequency` 10–20000, `frequency2`, `hum` | one settled period: `input`, `output` (512 samples each), `period_s`, `settled`, `lines` [[Hz, input V rms, output V rms]] |
| scope_floor | `source`, `hum` | `noise` (record at `rate` samples per second), `noise_V`, `hum` (one mains period), `hum_lines`, `silent` parts, `warnings` |
| op with `details` | unchanged | `region` and `region_basis` for bipolar transistors |
| family | `part`, `values` (2–12 numbers or model names), `analysis` (ac, dc, tran) and that analysis's own options | `series`, `varied`, `sampling`, rows of abscissa followed by one column per curve |
| curves | `part` (D, Q, J, M or T), optional `control`, `start`, `stop` | `series`, `operating_point`, `region`, `load_line` with `load_line_method`, or `load_line_unavailable` |
| fft | `window` (hann, blackman, flattop, rectangular), `harmonics` 2–100, `scale` (amplitude, power), `band_hz` | adds harmonic_count, spectrum_unit, band_hz, resampling. Defaults and default numbers are unchanged |
| hum | `frequency` (50 or 60), `mains` {source: {rms, phase}}, `board` {kind: turretboard or perfboard, area_mm2} and/or `wires` [{a, b, length_mm, area_mm2, ohms}], `terminals` {"R1.b": point} for every terminal on net 0 not taken from the board, `chassis` {name: {metal, mains_powered, protection: earth/insulated/none, earth_ohms, earth_volts, leakage_ma}}, `joins` [{point, chassis, ohms, farads}], `bonds` [{a, b, ohms}], `reference`, `heater` {rms, amps, spacing_mm, pitch_mm, reference: centre/resistors/side, point}, `cables` [{end: "T1.b", beside: "heater" or terminal, length_mm, distance_mm, return_mm, beside_return_mm, ground, chassis, height_mm, shield: {point, farads_per_m, carries_return}}], `signal` {source, amplitude}, `grid` {region: europe/usa, quality: ideal/typical/poor, and optionally level_percent, harmonics {order: {percent, phase}}, fluctuation_percent, tone {frequency, percent}}; it sets the frequency, `transformers` [{at: [x, y, z] mm, axis: x/y/z or a vector, microtesla (RMS on the axis), measured_mm, radius_mm, reversed}], `pickups` [{end: "T1.b", at, normal, length_mm, width_mm, turns}], `without` [level, harmonics, fluctuation, tone, ground_wiring, earth_loop, cables, transformers]. Voltages between earths and leakage are RMS; the signal amplitude is a peak | `hum_V` (RMS, up to the 20th harmonic), `numerical_floor_V`, `resolved`, `signal_V`, `hum_dB`, `other_V` (fluctuation and foreign tone), `causes`, `wires`, `cables`, `fields` (microtesla and volts per loop, and the volts with the axis along x, y or z), `points`, `warnings`; rows of frequency and RMS volts. A cause with `resolved` false is within the numerical error |
| hum_advice | the options of `hum` | `now` (a `hum` result), `ideas` [{kind, what it changes, hum_V, helps, schematic}] with one change at a time, lowest hum first, and `together` {changes, options, result, lucky} with the best ones, or null. `options` can be sent to `hum` again. Ideas marked `schematic` change a capacitor and are never part of `together`. The project does not change |
| real | the options of `hum`, and `trace` {source, amplitude, frequency, seconds up to 0.2} | the output in time: `series` ideal and real, rows of [seconds, ideal, real] |
| hum_board | `kind` (breadboard, perfboard, stripboard, turretboard), `mains` {source: {rms, phase}}, `frequency` (50 or 60) or `grid`, `transformers` (origin at the first hole of the board), `search` (default false), `seconds` 1–60 (default 20), `seed`, `grow` (true lets a turret board get up to half as wide again) | `supply_V` (hum with ideal wiring), `now` and, after a search, `best`: `hum_V`, `added_V`, `worst_V`, `causes` (capacitance, copper, induction, field), `pairs` [{net, beside, farads, rms_V}], `wire_mm`; `moved` [{id, before, after, wires}] (`wires` true: a chassis part, only its wire ends change), `layout`, `transformers` (rms_V and the value along each axis), `tried`, `made` (the board did not exist and was generated), `warnings`. All voltages are RMS |
| symbolic | unchanged | adds poles, zeros, nodal_equations, input_impedance |

`noise_report`: `lines` [[Hz, V rms, signal/harmonic/hum]], `signal_V`, `noise_V`,
`input_noise_V`, `hum_V`, `distortion_V`, `snr_db`, `snr_hum_db`, `sinad_db`,
`thd_percent`, `parts` [{part, rms_V, percent}] and `silent`, the parts whose
models make no noise. Totals cover `from_hz` to `to_hz`, inside 20 Hz–20 kHz.

Built-in model names: `zener-5v1`, `led-red`, `schottky`, `germanium` for D;
`germanium-pnp`, `germanium-npn` for Q. `library` returns them under `generic`
with their source statement. They are illustrative and describe no commercial
part.

`library` also returns, under `levels`, the reliability level of every named
model: 1 for an ideal or illustrative set, 2 for one with a documented source.

## Hazards and language of exports

`export_physical_layout` puts the hazard warnings of a dangerous circuit first in
every format: a strip above SVG, PNG and PDF drawings, the opening page of the PDF
report, bold lines in Markdown, lines starting with `# ` before a CSV header and a
leading `hazards` list in JSON. Skip the `# ` lines when parsing a CSV. Exports of
other circuits have no such lines.

With `phrases: true` the operation returns `{phrases, steps}`, the English sentences
that the export would print, instead of the file. The editor translates them and
sends them back as `words` ({English: translated}). `words` is refused from an
external client, which therefore always receives the English text.

## Linking transformer records

`search_library` accepts `offset` (default 0), `limit` (1–50), an exact
`manufacturer`, and `own_only` for personal records. With `part: {id, revision}`
it limits the results to records the selected draft part can use. The response
includes the filtered `total`, the count before query and manufacturer filters
(`available`), and the available `manufacturers`. Pass the same part reference to
`get_library_component` to see the linking limitations for its currently linked record.

`search_library` and `get_library_component` list the required missing part fields under
`missing_values`. In `use_library_component`, supply those fields as SI numbers under optional
`values`, along with the usual revision, part ID and record ID. The keys are `value` (primary
inductance in H), `turns_ratio` (Ns/Np), `primary_ohms` and `secondary_ohms` (whole-side Ω).
The service rejects a request that leaves a gap or tries to override a value already available
from the record. The project keeps the resolved numbers. The link account reports each source
and any winding calculations. See [the catalog guide](COMPONENT_LIBRARY.md#transformers-in-a-circuit).
