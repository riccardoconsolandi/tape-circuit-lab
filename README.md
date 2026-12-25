<div align="center">

# TAPE Circuit Lab

**Draw an analog circuit, simulate it with real ngspice, listen to it, and lay it out on a board.**

A local desktop lab for analog and audio electronics on macOS Apple Silicon.
No cloud, no account, no paid API.

![Status](https://img.shields.io/badge/status-pre--release-orange)
![Platform](https://img.shields.io/badge/macOS-Apple%20Silicon-black?logo=apple)
![Flutter](https://img.shields.io/badge/Flutter-desktop-02569B?logo=flutter)
![Python](https://img.shields.io/badge/Python-3.13-3776AB?logo=python&logoColor=white)
![FastAPI](https://img.shields.io/badge/FastAPI-local%20only-009688?logo=fastapi&logoColor=white)
![ngspice](https://img.shields.io/badge/engine-ngspice%2047-2ea44f)
![MCP](https://img.shields.io/badge/MCP-ready-6E56CF)
[![License](https://img.shields.io/badge/license-GPL--3.0-blue)](LICENSE)

[Features](#-features) · [Tube Screamer](#-showcase-a-tube-screamer-from-schematic-to-board) · [Valves](#-valves-and-high-voltage) · [Screenshots](#-more-windows) · [Getting started](#-getting-started) · [Architecture](#-architecture) · [Docs](#-documentation) · [Status](#-project-status)

<img src="docs/images/ts-waveform.png" alt="Tube Screamer schematic and its clipped output for a 1 kHz sine" width="820">

<sub>A Tube Screamer teaching circuit and its output for a 1 kHz, 1 V sine, computed by ngspice. The interface is available in English and Italian.</sub>

</div>

---

## ✨ Features

### 🔌 Schematic editor
- Place, move, rotate and wire parts, with junctions, net labels, zoom, pan and inspector
- Undo/redo, revision history, autosave and recovery
- Electrical check that explains what is wrong and shows the parts involved
- Resistors, capacitors, inductors, potentiometers, diodes, BJTs, JFETs, MOSFETs, op amps, didactic tube models, switches, connectors and transformers
- Import of numeric `.model` cards and linear three-pin subcircuits, with source and usage terms recorded

### 📈 Simulation and measurement
- Operating point, DC sweep, AC (magnitude and phase), transient, noise
- Parameter and temperature sweeps, Monte Carlo, sensitivity, curve families
- FFT, THD, IMD, input and output impedance, headroom, power and energy
- Symbolic transfer function `H(s)` with poles and zeros for supported linear circuits
- Live simulation while you turn a value, plus probe panels on any net

### 🎧 Audio
- Feed a WAV file into the circuit as an electrical source and render it offline
- A/B comparison between dry and processed signal
- Export 24-bit listening audio, or raw volts for measurement

### 🛠️ From schematic to board
- Breadboard, perfboard, stripboard and turret board layouts checked against the schematic
- 3D view, package and pinout cards, bill of materials, assembly steps
- 208 packages, 154 of them documented from manufacturer datasheets with size and the voltage, current, power or temperature limits those state
- Parts that cannot take the circuit's voltage or power are hidden, and the board and 3D view use the size of the part chosen
- Board size and cut estimate, printable drawings and reports in English or Italian, with the hazard warnings first when a circuit is dangerous

### 🤖 AI-friendly
- A built-in **MCP server** lets an AI assistant read, edit and simulate the same project you see on screen
- Every change goes through revision checks, so two editors cannot silently overwrite each other

## 🎸 Showcase: a Tube Screamer, from schematic to board

Open **Examples → Tube Screamer, powered op amp**, then follow the same circuit all the way.

| Frequency response | Harmonics at 1 kHz |
|:---:|:---:|
| <img src="docs/images/ts-ac.png" alt="Magnitude and phase of the Tube Screamer against frequency" width="420"> | <img src="docs/images/ts-fft.png" alt="Spectrum of the output with its harmonics" width="420"> |

With a 1 V sine at 1 kHz the Signal Lab reports 11.7 % total harmonic distortion.

| On a breadboard | On a perfboard |
|:---:|:---:|
| <img src="docs/images/ts-breadboard-3d.png" alt="3D view of the Tube Screamer on a breadboard" width="380"> | <img src="docs/images/ts-perfboard.png" alt="Top view of the perfboard layout" width="320"> |

<p align="center"><img src="docs/images/ts-perfboard-3d.png" alt="3D view of the Tube Screamer soldered on a perfboard, with its potentiometers beside it" width="700"></p>

> [!IMPORTANT]
> This is a teaching variant: the op amp, diodes and transistors are simplified models, so the curves are not a prediction of the real pedal. Automatic layouts are a starting point, wire routes in 3D are indicative, and the app lists the places where a jumper may collide with a part.

## 🔥 Valves and high voltage

Triodes, pentodes and output transformers have their own symbols and 3D bodies. Choose a documented valve and the board view shows it at its datasheet size.

<p align="center"><img src="docs/images/valve-schematic.png" alt="EL34 output stage at 300 V with the permanent danger alert" width="760"></p>

<p align="center"><img src="docs/images/valve-3d.png" alt="3D view of the stage with the EL34, the 450 V capacitor and the transformer beside the board" width="560"></p>

A circuit like this keeps a large warning on screen, gets no breadboard, and offers only capacitors, resistors, diodes and transistors rated for its voltage: here 109 capacitor packages are hidden for the main filter capacitor and a 450 V part remains. The valve models are generic, not the EL34, so check currents and power around a valve against its datasheet.

## 📸 More windows

| Signal Lab | Live simulation |
|:---:|:---:|
| <img src="docs/images/signal-lab.png" alt="Signal Lab with analysis settings and theoretical preview" width="420"> | <img src="docs/images/live-simulation.png" alt="Live simulation options" width="420"> |
| **Board size and cut** | **Electrical check** |
| <img src="docs/images/board-cut.png" alt="Estimated board size and cutting margins" width="420"> | <img src="docs/images/electrical-check.png" alt="List of problems found in a schematic" width="420"> |

<sub>All pictures on this page are rendered by the automated interface tests, not photographed from the packaged app.</sub>

## 🚀 Getting started

The app is built from source. There is no installer and nothing is downloaded at launch.

### Requirements

| Component | Used for |
|---|---|
| macOS on Apple Silicon | the only platform built and tested so far |
| Python 3.13 | local service |
| ngspice 47 | every simulation |
| Flutter and Xcode | building the editor |
| Packages in [`backend/requirements.txt`](backend/requirements.txt) | expected in `backend/.venv` |

Python is found through the `TAPE_PYTHON` variable, an untracked `.python-path` file, the project environment or the usual install locations.

> [!NOTE]
> A fresh clone builds once the Flutter packages are resolved (`flutter pub get --enforce-lockfile` in `frontend`) and the Python environment is prepared; the build script copies `backend/.venv` and `backend/.local-packages` into the app.

### Build and run

```bash
./scripts/build-local.sh
```

Then open **TAPE Circuit Lab.app**, or run `./Start.command`. Use one launcher at a time and keep the app inside the project folder.

### Your first circuit in one minute

1. **Examples → RC low-pass filter**
2. Select `V(out)` and press **AC**
3. Press **Pin trace**, change `R1` to `20k`, run **AC** again and compare the two curves

There are 53 ready-made teaching circuits in [`examples/teaching`](examples/teaching), from Ohm's law to an overdrive, a Sallen-Key filter and a tube stage.

### Command line

| Command | Purpose |
|---|---|
| `./Start.command --environment` | check versions and simulate a 1 V divider |
| `./Start.command --headless` | run the service without the editor |
| `./Start.command --app` | attach the editor to a running session |
| `./Start.command --mcp` | stdio MCP server for the current session |
| `./Start.command --test` | backend test suite |
| `./Start.command --live-check` | isolated MCP, HTTP, WebSocket and numerical exercises |
| `scripts/verify-local.sh` | tests, analyzer, integrations and native build |
| `scripts/clean-temporary.sh` | list test caches; `--yes` removes them |

## 🏗 Architecture

```mermaid
flowchart LR
    UI["Flutter desktop editor"] <-->|"HTTP + WebSocket<br/>private token, localhost"| API["FastAPI service"]
    AI["AI assistant"] <-->|"MCP (stdio)"| MCP["MCP bridge"]
    MCP <--> API
    API --> DB[("SQLite<br/>revisions")]
    API --> SPICE["ngspice 47"]
```

The backend is the single source of truth: the editor and the MCP bridge use the same validated operations. Project files cannot run arbitrary SPICE directives.

## 📚 Documentation

| | |
|---|---|
| [User guide](docs/USER_MANUAL.md) | [Examples and models](docs/COMPONENT_LIBRARY.md) |
| [MCP configuration](docs/MCP.md) | [HTTP and WebSocket API](docs/API.md) |
| [Architecture](docs/architecture.md) | [Numerical validation](docs/NUMERICAL_VALIDATION.md) |
| [Specification](docs/PRODUCT_SPEC.md) | [Known limits](docs/BUGS.md) |
| [Component datasheets](docs/datasheets/INDEX.md) | [Design decisions](docs/DECISIONS.md) |

## 🚧 Project status

**Version 1.0.** The automated release gate and the native record agree on one build. What was not looked at by hand is listed in the [record](docs/evidence/native-acceptance-ba748275.md). See [acceptance criteria](docs/ACCEPTANCE_CRITERIA.md) and [traceability](docs/TRACEABILITY.md).

Next on the list: more transformers, inductors and wirewound resistors in the component library ([wider plan](docs/COMPONENT_EXPANSION_PLAN.md)).

## ⚠️ Limits and safety

- A simulation is not a laboratory measurement. Models are simplified, and several are generic and describe no commercial part.
- Board checks cover connectivity and nominal ratings only. They do not establish that a real build is mechanically sound or electrically safe.
- **Tube, mains and above-24 V circuits can kill.** The app keeps a large alert on screen and refuses a breadboard for them. Their perfboard, stripboard and turret board layouts are study drawings: solder a real build on a board rated for its voltage and current (see [high-voltage supports](docs/HIGH_VOLTAGE_SUPPORT.md)).
- Never share the `.session` file: it contains the local access token.

## 📄 License

TAPE Circuit Lab is free software under the [GNU General Public License, version 3](LICENSE) (`GPL-3.0-only`). You may use, study, change and share it, also commercially; if you distribute it or a modified version, you must provide the source under the same license. It comes with **no warranty**.

Third-party components keep [their own licenses](docs/THIRD_PARTY_LICENSES.md).
