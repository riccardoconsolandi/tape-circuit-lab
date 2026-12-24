# Architecture decisions

* Keep the local service authoritative. SQLite transactions and monotonically increasing revisions serialize editor and AI changes. WebSocket is an invalidation channel. A missed event can be recovered by polling.
* Retain existing v1 JSON by defaulting extra fields. A flat ZIP member avoids path extraction. Snapshots are immutable. Reopening increments the draft revision. History consumes disk until an explicit retention policy exists.
* Select FastAPI 0.136.1 for compatibility with the project's installed Starlette. Only FastAPI and annotated-doc were added locally. Xcode uses the already resolved Flutter packages. AppKit handles native file panels, prompts and playback. CustomPainter controls trace units and wiring.
* Isolate each batch deck and bound execution. Restrict imports to typed numeric cards and flat subcircuits. This limits compatibility but prevents arbitrary control scripts.
* Use a signed local launcher alongside the checkout and a sandboxed Flutter client. The launcher supervises Start.command. The package depends on the checkout, the workspace Python, local modules and system ngspice. No claim of independent redistribution.

## 3D renderer evaluation, provisional

An initial proof of concept uses existing Flutter canvas primitives and a small
local 3D scene, without fetching a renderer dependency. The scene uses XYZ
vertices in millimetres, projects individual faces, sorts them by depth and
derives terminal positions and jumper endpoints from the current board. The
macOS build demonstrated orbit, zoom and selecting a component. This is a
technology experiment, not the finished physical viewer or a renderer decision.

| Candidate | Local assessment | Open work |
|---|---|---|
| Flutter canvas with local scene and projection | Existing toolchain, offline, no additional package. Camera, picking and meshes are application code. | Correct depth handling for wires, model fidelity, large-scene performance and actual Windows/Linux tests remain unverified. |
| Flutter desktop plugin with GPU scene rendering | May provide depth buffer, mesh import and camera facilities. | No candidate is approved or installed. Evaluate actual platform support, distribution, API maintenance and licenses before selection. |
| Embedded external graphics engine | Could offer comprehensive scene tools. | Integration and distribution cost is unmeasured; assess against the lightweight alternatives before adding a runtime. |

The current prototype draws indicative solids and paths and visibly labels
their uncertainty. It lacks holes, solder and copper geometry, physical body
models, accurate wire occlusion, continuous edit synchronization, inspection
modes, perspective, assembly integration and performance evidence. Do not use
it as evidence that 3D01–3D10 or the full extension is complete.

Follow-up prototype: the scene now appears beside the 2D editor, reads package
envelopes when available, and draws hole markers and stripboard underside
features. Projected wire segments are clipped against face depth planes. The
body shape and clearance, hole sizes, wire routes and depth ordering of
intersecting faces remain approximate. Scene selection and edits share the
existing physical layout; full bidirectional synchronization and performance
must be verified across all board types and edit operations.

## 3D renderer

The 3D view is a Flutter `CustomPainter` that projects low-poly procedural
solids. No 3D package was added: dependencies are frozen for this release, and
the scene (one board, tens of parts) is small. Drawing uses painter's order by
part, with a face index for occlusion of wires. Consequences: no lighting model
beyond face shading, and intersecting solids may sort imperfectly. Interference
is therefore computed from geometry in `scene.dart`, not judged from pixels.
Sizes are labelled documented, indicative or unknown. Headless CPU cost per
frame in a debug build was 9–15 ms at 21 parts, 17–21 ms at 51 and 39–43 ms at
101. These are not native frame-rate measurements.

## External credential

External clients get a separate credential that exists only while the user keeps
the switch on. Reusing the internal token was rejected because it could not be
revoked without stopping the editor.

## Routing around bodies

Links pay a cost of six holes for passing through a component body, so a detour
is preferred but never required. On the stripboard fuzz this reduced crossings
from ten to four. Remaining ones are reported in the 3D view.

## 2026-12-22 · Dangerous circuits: warn, never breadboard

Decided by the project owner: the program must analyse any circuit. It replaces
the earlier refusal of every board for tube, mains and above-24 V circuits.

- A large alert that cannot be closed stays on the page.
- Breadboard layouts are refused (physical specification, section 13).
- Perfboard and stripboard layouts are generated as study drawings, with the
  hazards first among the warnings and `assembly_verified` false.
- A turret-board layout is available since 2026-12-23
  (`docs/HIGH_VOLTAGE_SUPPORT.md`).

## 2026-12-23 · Turret board

Requested by the project owner for tube and high-voltage circuits.

- The minimum distance between nets has no default and no suggestion. Without it
  the validation says that spacing was not checked.
- It compares the edges of turrets in use. Wires, leads, bodies and the chassis
  are excluded, and the report says so.
- A turret holds several leads of one net, so sharing a turret is not an error.
- Wires of chassis parts are stored terminal by terminal, because their body has
  no position on the board.
- The hazard alert stays; `assembly_verified` is false as on every board.

## 2026-12-22 · Datasheet parts and selection by circuit conditions

Asked directly by the project owner: real parts with real sizes, voltage,
current, power and temperature limits; parts that cannot work in the circuit
disappear from the list; board and 3D sizes follow the chosen part. This is
separate from `docs/COMPONENT_EXPANSION_PLAN.md`, still awaiting approval.

- 133 entries added to `library/packages/catalog.json`; none renamed or changed.
  Each has a source link and ratings read from that datasheet. Humidity is left
  out on the owner's request.
- What a part needs comes from the DC operating point. Margins are project
  choices, not datasheet rules: voltage ×1.5, power ×2, current ×1.25. A part
  touching a node above 60 V, in a circuit spanning more than 60 V, is rated for
  the whole span (start-up and faults).
- "Demanding" parts (span above 24 V or 0.25 W and more) must have a stated
  rating; templates stay available otherwise. An unsolvable circuit hides nothing.
- Automatic choice covers resistors, capacitors and diodes. Transistors and
  tubes are only filtered: the type is a design decision.
- A package chosen by the user is never replaced while it still suits; a part
  without the needed rating is reported as a warning.
- Parts marked external are wired off the board: an outline in 2D, the body
  beside the board in 3D.
- A source above 24 V peak that feeds a diode is read as a winding in RMS volts.
  Its rectifier diodes need twice the peak in reverse (the half-wave and
  centre-tap case; a bridge gets the same margin) and its capacitors at least
  the peak, twice after a doubler, at either polarity. Validate reports a mounted part rated below the need. Every
  export carries the hazards first: reports, drawings, tables and JSON lists.
- Reports and drawings follow the interface language: the editor asks for their
  sentences, translates them with its own catalogue and sends them back. Field
  names in CSV and JSON stay English; an external client cannot send sentences.
- Limits: apart from that peak, no AC, ripple current, surge or thermal derating
  is computed. Multipliers beyond a doubler are not recognised.
  No inductors or wirewound resistors were sourced. The EPCOS B43504 datasheet
  is dated 10/2002.
- Transformers: only the Hammond 125H (datasheet supplied by the owner). It is
  offered when the turns ratio is within 5 % of a datasheet tap and no more than
  1 mA of direct current crosses the primary; the app's transformer has no centre
  tap, so a real push-pull stage cannot be drawn yet.

## API description without a documentation route (23 December 2026)

Specification §15 asks for OpenAPI documentation. The live `/openapi.json`,
`/docs` and `/redoc` routes stay closed: they would answer without a credential,
so any local process or page could read the operation list, and the interactive
pages load their scripts from the network. The description is instead the file
`docs/openapi.json`, written by `scripts/openapi.py` from the operation lists and
Pydantic models of the service, and checked by `test_openapi.py`. It holds no
port and no credential. Physical commands share one open request schema; their
fields are described with the MCP tools.

The same section names endpoint groups (`/api/v1/projects`, `/circuits` and so
on). The service keeps one route per operation, `/api/v1/{operation}`, because
every change goes through the same revision check and the MCP adapter maps one
tool call to one operation.

## Differences from the specification text (23 December 2026)

Recorded after a section-by-section review. These are engineering choices made
during development, open to the owner; none was asked for or refused by them.

**Libraries of §2.** Riverpod and Dio are used. `flutter_svg`, `fl_chart`,
`file_picker` and `window_manager` are not: the plots need their own painter for
cursors, logarithmic axes and envelopes that keep peaks, schematic SVG is written
by the app, and file panels and extra windows go through a small native channel
in `macos/Runner`. No new dependency is added without authorization.

**Project storage, §16.** The draft, the saved projects and their history live in
SQLite. A portable project is one ZIP (`circuit.json` with the layouts and
imported cards, the attached WAV, and on request netlists, results and a
manifest of SHA-256 hashes), not a `.tapeproject` directory. It can be copied to
another computer and imported, and the importer reads members in memory without
unpacking paths to disk.

**Solver output, §9.3.** Results are read from the text tables ngspice writes
with `wrdata`, not from RAW files: one parser for every analysis, and the CSV
export and the ZIP record hold the same rows. No RAW file is kept.

**Job states, §9.4.** A job is `running`, `done`, `failed` or `cancelled`
(`done` is the section's Completed). There is no `pending`: a job starts as soon
as it is accepted, at most three run at once and a fourth request is refused with
"All simulation slots busy", so nothing ever waits in a queue.

**Repository tree, §5.** The tree of the section is indicative. Interface rules
are in `UI_UX_3D_SPECIFICATION.md` and `design_system/tokens.dart`, so there is
no separate `UI_GUIDELINES.md`. `.env.example` lists the optional variables; the
app does not load a `.env` file.

**Setup script, §17.** `./Start.command --environment` verifies the runtime,
libraries and ngspice. No script installs anything: dependencies are added only
with the owner's authorization.

**AI panel, §13.5.** No model is called by the app, so there is no AI provider
interface or conversation store: the conversation stays in the external client.
The other roles of the section are separate modules: tool registry
(`agent_api.py`, `workbench.py`, `bridge.py`), command executor
(`main.dispatch` and `commands.py`), circuit context (`get_circuit`, `state`),
simulation context (`jobs.py`). The panel is the External access window:
connection, the last 20 requests with time, operation, outcome, parts changed,
analysis started, final job state and a short error. An interface without a
provider behind it would only be an empty shell, so none was written.

**Named operations, §13.2.** They are typed requests over the operations the
editor already used, so there is one circuit representation and one revision
check. Each edit is one transaction and one undo step.

**Endpoint groups, §15.** `/api/v1/{group}/{operation}` serves the sixteen
groups through the same handler as `/api/v1/{operation}`. Results are JSON, not
a binary format: a run is bounded to 250000 output rows, and audio travels as
base64 WAV.

**SQLite, §16.** SQLite holds the draft, saved projects, versions, undo
history and attached audio. The component library and model index ship as code
and JSON files, preferences are macOS user defaults (the probe panel
arrangement is a JSON file), and simulations are neither indexed nor cached on
disk. The only cache is the editor's, in memory, six entries: nothing from a
different configuration survives a restart. There is one project format
version, so no migration code exists yet; older saves load because every added
field has a default.

**Import cycles, §20.** `backend/app` and the hand-written Dart sources have no
import cycles, deferred imports included. The Dart files generated by
`flutter gen-l10n` import each other, as Flutter writes them.


**Live oscilloscope, 24 Dec 2026.** Each move is a short ngspice solve of the
settled wave, not a second engine. One request runs at a time and only the
newest position is asked next. Noise and hum are computed apart, once per
circuit, and added on the screen: they do not follow the generator.

**Rest point with an alternating winding.** At rest a mains winding is 0 V and
the circuit would be off. Noise, response and oscilloscope with `hum` hold each
winding at its peak, where the reservoir capacitors charge. The result says so.

**Signoff after the last interface requests, 24 Dec 2026.** The owner asked to
finish without repeating the native tests already done, and to test the
application itself instead of driving the screen. Requirements whose code did
not change therefore keep the native observation of builds dbc4022e and
d5ae4b5f, named in each entry, together with the automated run on the final
build. What changed is covered by tests that run the real editor against the
real backend and ngspice.
