# TAPE Circuit Lab architecture

## Current runtime

```text
Finder → TapeLauncher → Start.command → scripts/start.py
                                      ├─ Uvicorn → FastAPI → SQLite
                                      └─ Flutter client ↔ HTTP + WebSocket
MCP client ↔ stdio → app.bridge → same FastAPI session
FastAPI → app.jobs → app.spice → ngspice -n -b → result parser
                  ↘ app.lab ↗                  → DSP / symbolic check
```

The launcher owns its children. The POSIX supervisor holds a file lock, prebinds a loopback socket and passes its descriptor to Uvicorn. It publishes the private session only after authenticated health succeeds. A second owner is refused. A recognized stale session with a free port is archived. Unsafe files are left untouched. Shutdown terminates owned children and removes only the owned session file. A separate --app never terminates the headless owner.

The sandboxed Flutter client uses Riverpod, Dio and dart:io. AppKit handles native input, user-selected files, full screen and AVAudioPlayer. The UI displays an editable snapshot. Successful writes or newer revision events replace it. A three-second poll recovers missed changes. A running job retains its input revision. A late result must never replace a newer draft.

## Backend modules

```text
main ─┬─ agent_api  named operations of the specification, typed requests
      ├─ api_groups /api/v1/{group}/{operation}
      ├─ access     external credential and activity list
      ├─ persistence SQLite draft, projects, versions
      └─ jobs ── spice ──┬─ analysis  power, energy, operating point
                         ├─ families  curve families and device curves
                         └─ engine    SPICE deck and ngspice run
models, audio_parts, model_text, taper, units, core   the circuit model
physical/      boards, placement, routing, turret_locate
manufacturing/ BOM, instructions, drawings
logs           one JSON line per request, job and solver run
```

Imports point downwards only.

## Model and trust boundaries

* app.core validates parts, pin counts and DC paths. Equal net names define connectivity. Layout and orientation are independent. app.units converts values to SI. app.models emits validated model cards and flat subcircuits. app.demos names the shipped teaching examples.
* app.commands applies a list of changes to a private copy. app.persistence guards the final revision inside BEGIN IMMEDIATE. The current snapshot, immutable versions and undo/redo stacks live in projects/state.sqlite. No cache of scientific results is reused across revisions.
* app.main rejects browser origins, requires the session bearer token and caps JSON requests at 8 MiB. app.bridge only calls enumerated API operations. ZIP import reads circuit.json without extracting filesystem paths. Imported strings cannot specify simulator commands or filenames.
* app.jobs admits three simultaneous workers, keeps twelve job records and propagates cancellation. Each ngspice call receives its own temporary directory and a 15-second deadline. Errors propagate with diagnostics. Deck hashes identify exact inputs. The WAV and FFT paths generate numeric sources from validated values.
* Results and graph references are session data. Export a report for durable provenance. See [API](API.md), [MCP](MCP.md), [model library](COMPONENT_LIBRARY.md) and [decisions](DECISIONS.md).

## Deployment limits

The release target is this Apple Silicon Mac. The native package is a checkout-local launcher plus a signed Flutter bundle. The Python interpreter, dependencies and ngspice remain external. Standalone redistribution, Windows socket handoff, other native picker implementations and notarization are separate work. There is no mandatory cloud service.
