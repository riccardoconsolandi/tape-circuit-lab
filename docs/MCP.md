# Codex and local MCP

Launch TAPE first, then turn on **External access** in the top bar and choose *Read only* or *Read and edit*. While the switch is off every external call is refused. The stdio adapter joins the running desktop session. It neither owns the database nor starts a second simulation service. The client settings are the same on every Mac. For Codex:

```toml
[mcp_servers.tape_circuit_lab]
command = "/bin/sh"
args = ["-c", "exec \"$HOME/Library/Application Support/TAPE Circuit Lab/mcp\""]
```

For Claude, `command` is `/bin/sh` with the same two `args`. The app writes that small launcher when you turn external access on, pointing it at its own current location, so moving the app only requires turning access on again. It holds no credential, and no token belongs in the configuration. The adapter calls the same authenticated [HTTP operations](API.md) as the UI, with a credential of its own.

## External access

- The desktop uses an internal credential that external clients never receive. The `.session` file of a desktop launch holds only the port.
- Enabling access creates a random external credential in `.external-access`, readable only by the owner. Enabling again, or changing mode, rotates it. Disabling, quitting or starting the app removes it. The adapter reads it for each call, so it needs no restart.
- *Read only* permits state, history, simulation, validation, BOM, instructions and exports. Edits return 403. *Read and edit* adds the project and board edits.
- Off or revoked access returns 401. The switch itself, the export-folder writer and the desktop's panel layout are never available to a client.
- The service listens on loopback only and refuses requests that carry an Origin header. Credentials do not enter logs, exports or projects.
- Limit: a process running as the same macOS user can read that user's files and process environment. The switch separates and revokes capabilities. It is not a sandbox against other software of the same user.
- `--headless` serves a client without the desktop, and there one session credential is used.

## Activity indicator

While external access is on, the **External access** button shows a spinner as long as a client is at work. The service sees requests, not a client that is thinking between them, so a client should call `set_agent_activity` with `{"working": true}` when it starts a task and `{"working": false}` when it finishes. The adapter tells it so in its MCP instructions. It needs no revision and is allowed in *Read only*.

With `working` true a client can also send `step`, a line of at most 80 characters, and `index` with `total`: the editor writes `2/5 · Checking the bias` beside the spinner until the next step or the end. The text is shown as it is and is never stored nor listed among the requests.

Without the declaration the spinner stays for 45 seconds after the last request, so a longer pause looks like the end. A client that declares the start and disappears is forgotten after 10 minutes without requests. A running job or request always shows. The editor reads the state every 3 seconds.

The spinner is information, not a lock. Both sides can still edit: every edit carries the revision it was based on, and the one that arrives second on the same revision is refused with 409 and has to be made again.

## What the client is told

The adapter gives every client the same English instructions: what the program is, the order of work, how to treat a vague request and mains voltages. They travel in three ways, because clients treat them differently: as the MCP `instructions` on connection, again inside the first successful answer of a session, and through the `guide` tool, which holds the details by topic (start, questions, parts, analyses, view, safety, boards, noise, audio). For a new circuit the client is told to ask the person design questions before building, chosen for that request and each with options and a proposed answer, and to wait: about 10 for a vague request, from general to technical, and only a few technical ones, or none, for a detailed specification; whoever wants none says so in the request. The text is in `backend/app/guidance.py`. It is not a secret: it is only not shown in the window.

Answers are shortened by default: long rows are thinned evenly, netlists and logs are left out, and an edit returns revision, part count and nets. The field `shortened` says what was cut. Pass `"detail": "full"` beside the payload for the complete answer.

## Showing the work to the person

The window shows the latest external analysis automatically in **AI analysis**, in either access
mode. This includes synchronous analyses, named measurements, power, as-wired simulation,
hum, audio and jobs that finish in the background. Analysis errors appear in the same panel.
The panel identifies the analysis and its probe when available. It keeps dialogs, draft data,
the editor's selected probe and local results in place. A result stays tied to its circuit
revision. Turning external access off clears the panel.

- `highlight_component`, `highlight_net` and `highlight_signal_path` mark the drawing.
- For explicit presentation, `show_plot` with the `job` found in the answer draws that very result enlarged in the regular results panel, without running it again. The circuit must still be at the same revision.
- `open_view` opens a workspace, `show_operating_point` and `show_equations` run the editor's own analysis.

These explicit presentation operations need *Read and edit* and change no project data.

## Tool calls

The single tool `circuit` receives operation and payload, returning status and data. A successful tool transport may carry a non-200 HTTP status. Check it. Read state to obtain revision, schema to inspect valid parts and transaction edits, and history for recovery.

```json
{"operation":"state","payload":{}}
```

Example for a blank draft at revision 4. Substitute your actual revision and existing nodes. All three components are added or none are.

```json
{"operation":"transaction","payload":{"revision":4,"edits":[
  {"op":"add","part":{"id":"V1","a":"vin","b":"0","value":1,"x":160,"y":240,"vertical":true}},
  {"op":"add","part":{"id":"R1","a":"vin","b":"out","value":10000,"x":320,"y":160}},
  {"op":"add","part":{"id":"C1","a":"out","b":"0","value":1e-7,"x":480,"y":240,"vertical":true}}
]}}
```

Other edits include remove with id, update with id and fields, value with id and value, rename with old and new net names, ground with id and pin, connect with id, pin, other and terminal. Pins are lettered a to i, as many as the part has. Ground and connect merge whole nets. To disconnect a single terminal, update its field to a fresh name. A part added without x and y is drawn on a free spot of the sheet; replace keeps the old place. Use schema to inspect accepted fields. Layout coordinates never determine connectivity.

```json
{"operation":"value","payload":{"revision":5,"id":"R1","value":20000}}
```

```json
{"operation":"simulate","payload":{"revision":6,"mode":"ac","probe":"out"}}
```

The operations of the specification are available by name (`create_project`,
`add_component`, `connect_terminals`, `run_ac_analysis`, `calculate_thd`,
`get_node_voltage`, `load_audio`, `compare_audio` and the others): fields and
results are listed in [API.md](API.md#named-operations-specification-132).

`connect_physical_pins` takes the board kind, the project revision, and two
endpoints (`from` and `to`). On breadboards, a placed terminal such as `R1.b`
selects a free contact on its connected conductor group. A hole ID selects that
exact hole. If a legal landing is unavailable, the request fails without
advancing the project revision. Soldered boards allow a jumper to share a
component landing.

```json
{"operation":"add_component","payload":{"revision":5,"part":{"id":"R2","a":"out","b":"0","value":"10k"}}}
```

```json
{"operation":"calculate_gain","payload":{"revision":6,"probe":"out","frequency":1000}}
```

Errors come back as status and `data.error`: 401 switch off or credential
revoked, 403 an edit while *Read only*, 409 the draft changed, 422 a wrong field
or a simulation that failed, 503 the app is not running. The External access
window lists each request with what it changed or why it was refused.

### Place parts with little hum

A client can ask the program where parts should go on a board, instead of guessing. Name the mains sources with their RMS voltage and choose the board:

```json
{"operation":"start","payload":{"revision":6,"mode":"hum_board","probe":"out","options":{
  "kind":"turretboard","mains":{"V2":{"rms":200},"V3":{"rms":200,"phase":180}},"search":true,"grow":true}}}
```

A circuit fed from the house can add `"grid":{"region":"europe","quality":"typical"}` (or `usa`) and `"transformers"` with their position from the first hole of the board. A 9 V battery circuit has no mains source: use `hum` with `pickups` or `cables` for what stands nearby.

To know what to change in the wiring, start mode `hum_advice` with the same options as `hum`. Report `ideas` and `together` to the user; none of them touches the protective earth.

Poll `job` with the returned identifier. Compare `now` and `best`: `hum_V` is the computed hum, `worst_V` the hum added by the positions if every disturbance adds up, `pairs` names the nets that are too close. Then apply the board that was found, while the revision is unchanged:

```json
{"operation":"apply_layout","payload":{"revision":6,"job":"<job ID>"}}
```

`undo` restores the previous positions. To keep a part in place, lock it first with the tool `lock_component_position`. To judge positions the client chose with the placement tools, run `hum_board` with `search` false. The search needs *Read only* access, applying it needs *Read and edit*.

For long runs call start with the same payload. Pass the returned job identifier to job or cancel. Simulation responses can be large. On 409 read state again before deciding whether the edit still applies. Flutter receives changes by WebSocket and also refreshes by polling. Every accepted transaction is one undo step.

## Compression curve

`run_dynamic_transfer` starts a background job that measures the steady output level for each input level of a
single sine. The options and the limits of the measurement are in [DYNAMIC_TRANSFER.md](DYNAMIC_TRANSFER.md).

## Project export

`export` returns the project archive with the circuit and the analyses run on it. Images of the schematic and the
boards are drawn by the window only: see [PROJECT_EXPORT.md](PROJECT_EXPORT.md).

## Wiring integrated circuits and switches

`list_components` gives the terminals of the named parts in the order of the fields `a`, `b`, `c` and so on. Use `W` with model `that2180` or `lm3914` (value 1), `A` with model `tl072`, and `S` with model `rotary4`, `rotary6` or `rotary12`. The ideal op amp `U` has no supply pins and cannot be mounted on a board.

## Polarized capacitors

Add `"polarized": true` to a `C` part to make `a` the positive and `b` the negative terminal. The `check` operation reports `reverse_polarity` when the DC bias is the wrong way round.

## Component library

`search_library`, `get_library_component`, `use_library_component`, `save_library_component` and `remove_library_component`. The guide topic `library` explains them to the AI.

For an F part, read `missing_values` from the search result or record lookup. Pass only those
fields under `values` in the revision-checked `use_library_component` payload. The fields are
`value` (primary inductance in H), `turns_ratio` (Ns/Np), `primary_ohms` and `secondary_ohms`
(whole connected side in Ω). For example, a record missing only primary inductance accepts
`{"revision":7,"id":"F1","component":"jensen-jt-11-dmpc","values":{"value":2}}` if 2 H is known.
The link returns value provenance, winding assumptions and the model limits in `library`.

## Verification

Run `./Start.command --live-check` for a disposable database, ephemeral loopback socket, separate Uvicorn process, official MCP SDK stdio client/server and independent WebSocket subscriber. This path does not use or change the current desktop session. Run `./Start.command --check-rc` for the live desktop demonstration **only after loading the factory RC demo**. It intentionally changes R1 to 20 kΩ. Observe the updated revision and value in Flutter, then rerun AC. The isolated check alone cannot verify the screen.

`validate_spice_model` and `import_spice_model` also take `files` (name to text, for `.include`); the import takes
`pins` (terminal order of a subcircuit) and `nets` (one net per pin). A subcircuit changes the pin count of its X part.
