<div align="center">

<h1><img src="docs/images/banner.png" alt="TAPE Circuit Lab" width="100%"></h1>

**Draw an analog circuit, simulate it with real ngspice, listen to it, and lay it out on a board.**

A local desktop lab for analog and audio electronics on macOS Apple Silicon.
No cloud, no account, no paid API.

[![Version](https://img.shields.io/badge/version-1.2-f07820)](CHANGELOG.md)
![Platform](https://img.shields.io/badge/macOS-Apple%20Silicon-13204a?logo=apple)
![Engine](https://img.shields.io/badge/engine-ngspice%2047-189090)
![Flutter](https://img.shields.io/badge/Flutter-desktop-02569B?logo=flutter)
![Python](https://img.shields.io/badge/Python-3.13-3776AB?logo=python&logoColor=white)
![MCP](https://img.shields.io/badge/MCP-ready-6E56CF)
[![License](https://img.shields.io/badge/license-GPL--3.0-blue)](LICENSE)

[**Download**](../../releases/latest) · [Features](#features) · [Tube Screamer](#from-schematic-to-board-a-tube-screamer) · [Valves](#valves-and-high-voltage) · [Getting started](#getting-started) · [Install](docs/INSTALL.md) · [Architecture](#architecture) · [Documentation](#documentation) · [Safety](#limits-and-safety)

<img src="docs/images/oscilloscope.png" alt="Tube Screamer schematic with the live oscilloscope: input, clipped output and spectrum" width="860">

<sub>A Tube Screamer teaching circuit under the live oscilloscope: 440 Hz, 1 V in, 20.7 % distortion out, computed by ngspice.</sub>

</div>

## Support the project

If you like TAPE Circuit Lab, you can support me through my music:

- **YouTube:** follow [Tape Music Stories](https://www.youtube.com/@tapemusicstories), where I talk about music
- **Spotify:** [listen to my songs](https://open.spotify.com/intl-it/artist/1RcOYTtSspj76TU4nYK5gu), a new album is coming soon

[![YouTube](https://img.shields.io/badge/YouTube-Tape%20Music%20Stories-FF0000?logo=youtube&logoColor=white)](https://www.youtube.com/@tapemusicstories)
[![Spotify](https://img.shields.io/badge/Spotify-Listen-1DB954?logo=spotify&logoColor=white)](https://open.spotify.com/intl-it/artist/1RcOYTtSspj76TU4nYK5gu)

## At a glance

| Draw | Measure | Build |
|---|---|---|
| Schematic editor with undo, revisions and an electrical check that explains itself | Live oscilloscope, frequency response, spectrum, distortion, noise and hum | Breadboard, perfboard, stripboard and turret board, in 2D and 3D |
| 53 teaching circuits, from Ohm's law to a two-tube amplifier | WAV files played through the circuit, with A/B listening | Parts list, step-by-step assembly, cut size and printable drawings |

The interface is in English and Italian, with light and dark themes, a Beginner and an Expert mode, and a guided tutorial.

## Features

### Schematic editor

- Place, move, rotate and wire parts, with supply rails, test points, notes and net labels
- Up to 1000 components in a project; **Arrange** continues a very long schematic on several lines
- Undo and redo, revision history, autosave and recovery
- Resistors, capacitors, inductors, potentiometers, transformers, diodes, BJTs, JFETs, MOSFETs, op amps and teaching valve models
- Loudspeakers, microphones, jacks, XLR, RCA and meters
- Comparators, timers, regulators, logic, analog switches, optocouplers, temperature sensors and cables
- Every net has its own wire colour, and parts can be grouped in named, coloured areas drawn with the mouse
- Import of `.model` files, SPICE subcircuits and a documented subset of SPICE netlists; no pasted directive is ever run
- **Information** on any part opens a short lesson: theory, formulas, types and use

### Component library

- About 1400 records of real components with the sources they were read from: semiconductors, integrated circuits, valves, loudspeakers, pickups, transformers, connectors and more
- Search by maker or part number and link a record to a part: it brings its values, pinout and board body where the record has them
- Not every record can be simulated: some are there to be consulted, and the models are approximations
- Save components of your own

### Simulation and measurement

- **Live oscilloscope**: turn frequency and amplitude, and ngspice solves the circuit again
- Eighteen analyses, each with its own square in the right column: it opens the options, and **Run** starts it. A missing signal amplitude is pointed out on its field
- Operating point, DC sweep, AC magnitude and phase, transient, noise
- **Real conditions**: TRAN adds the noise of the parts to the real trace and draws it also alone; AC, spectrum and noise take hum, noise and the real mains supply into account, the other analyses the mains supply. Each result says what was applied and what was not
- Spectrum with signal, harmonics and noise together, THD, IMD, impedance, headroom, power and energy
- **Compression curve**: output level against input level, with threshold, knee and ratio when they can be determined
- The compression curve at one frequency, up to five frequencies overlaid, or a **3D view** across a frequency range with 2 to 24 frequencies on a logarithmic scale
- Parameter and temperature sweeps, Monte Carlo and worst case on tolerances, sensitivity, curve families
- Symbolic transfer function `H(s)` with poles and zeros for supported linear circuits
- **Smart Probe** panels on any net, in frequency or in time
- Analyses are saved with the project, and boards and plots can be exported as images

<p align="center"><img src="docs/images/compression-3d.png" alt="3D compression curve of a 9 V compressor at five frequencies, with threshold and ratio for each" width="760"></p>

<p align="center"><sub>The compression curve of a 9 V VCA compressor from 100 Hz to 3.3 kHz: threshold near −23 dBV and ratio about 4:1, simulated with simplified models.</sub></p>

### Hum and grounding

- Mains supply and signal solved together, with real ground wires, earth loops, nearby wires and transformer fields
- Ranks where the hum comes from, tries the corrections one by one and compares before and after

### Audio

- Feed a WAV file into the circuit as an electrical source and render it offline
- Compare dry and processed sound at the same loudness
- Export 24-bit listening audio, or raw volts for measurement

### From schematic to board

- Four board types checked against the schematic, with a 3D view, pinout cards and assembly steps
- **Generate** takes a larger board when the parts do not fit, up to ten breadboards side by side
- Perfboards and stripboards are filled as a compact rectangle; capacitors take the datasheet size for their value and voltage
- 208 packages, 154 of them documented from datasheets
- Parts that cannot take the circuit's voltage or power are hidden
- Board size and cut estimate, printable drawings and reports, hazard warnings first when a circuit is dangerous

### Saving your work

- A new project takes a name and a folder; its file there is a ZIP that **Import ZIP** reads, and every later save rewrites it
- Closing the app with unsaved work asks whether to save, not to save or to cancel

### Works with AI assistants

- A built-in **MCP server** lets an assistant read, edit and simulate the project you see on screen
- Access is off until you turn it on, read-only or with editing, and can be revoked at any time
- The assistant asks about sources and supply before a new circuit, and its analyses are shown in the window
- Every change goes through revision checks, so two editors cannot silently overwrite each other

| Hum, with its causes | A short lesson on every part |
|:---:|:---:|
| <img src="docs/images/hum.png" alt="Hum and grounding window with total hum, causes and spectrum" width="430"> | <img src="docs/images/lesson.png" alt="Triode lesson with its typeset formulas" width="370"> |

## From schematic to board: a Tube Screamer

Open **Examples → More examples → Tube Screamer, powered op amp**, then follow the same circuit all the way.

| Frequency response | Harmonics at 1 kHz |
|:---:|:---:|
| <img src="docs/images/ts-ac.png" alt="Magnitude and phase of the Tube Screamer against frequency" width="420"> | <img src="docs/images/ts-fft.png" alt="Spectrum of the output with signal, harmonics and noise" width="420"> |
| **On a breadboard** | **On a perfboard** |
| <img src="docs/images/ts-breadboard-3d.png" alt="3D view of the Tube Screamer on a breadboard" width="380"> | <img src="docs/images/ts-perfboard.png" alt="Top view of the perfboard layout" width="320"> |

<p align="center"><img src="docs/images/ts-perfboard-3d.png" alt="3D view of the Tube Screamer soldered on a perfboard, with its potentiometers beside it" width="700"></p>

> [!IMPORTANT]
> This is a teaching variant: the op amp, diodes and transistors are simplified models, so the curves are not a prediction of the real pedal. Automatic layouts are a starting point, wire routes in 3D are indicative, and the app lists the places where a jumper may collide with a part.

### Larger circuits

<p align="center"><img src="docs/images/large-boards.png" alt="3D view of a circuit of more than two hundred parts on breadboards side by side" width="760"></p>

<p align="center"><sub>A 70-section RC ladder, 213 parts, laid out by <b>Generate</b> on breadboards side by side.</sub></p>

## Valves and high voltage

Triodes, pentodes and output transformers have their own symbols and 3D bodies. A circuit like this one keeps a large warning on screen, gets no breadboard, and offers only parts rated for its voltage.

<p align="center"><img src="docs/images/valve-schematic.png" alt="Two-tube amplifier with its 200 V supply winding and the permanent danger alert" width="800"></p>

<p align="center"><img src="docs/images/valve-3d.png" alt="3D view of the two-tube amplifier on a turret board, with its valves, output transformer and supply capacitor" width="700"></p>

<p align="center"><sub>The two-tube amplifier of the examples: its schematic, then its turret board.</sub></p>

The valve models are generic, not a commercial type, so check currents and power around a valve against its datasheet.

## Getting started

### Install

Step-by-step guide for Mac, and what to know on Windows: [English](docs/INSTALL.md) · [Italiano](docs/INSTALL.it.md). In short:

Requires Apple Silicon and macOS 12.3 or later. The app includes Python
3.13, ngspice and their libraries: nothing else to install.

1. Get the zip from the [latest release](../../releases/latest) and open it.
2. Open **TAPE Circuit Lab.app**. The app is unnotarized. If macOS blocks
   it, choose **Open Anyway** in **System Settings → Privacy & Security**.
   On macOS Monterey, use **System Preferences → Security & Privacy → General**.

### Your first circuit in one minute

1. **Examples → RC low-pass filter**
2. Select `V(out)` and press **AC**
3. Press **Pin trace**, change `R1` to `20k`, run **AC** again and compare the two curves

New to electronics? Press **Tutorial**: it lights what to click, from an empty sheet to a mounted board.

### Build from source

| Component | Used for |
|---|---|
| macOS on Apple Silicon | the only platform built and tested so far |
| Python 3.13 | local service |
| ngspice 47 | every simulation |
| Flutter and Xcode | building the editor |
| Packages in [`backend/requirements.txt`](backend/requirements.txt) | expected in `backend/.venv` |

Python is found through the `TAPE_PYTHON` variable, an untracked `.python-path` file, the project environment or the usual install locations. A fresh clone builds once the Flutter packages are resolved (`flutter pub get --enforce-lockfile` in `frontend`) and the development Python environment is prepared.

Prepare `build/deps` with `scripts/fetch_macos_deps.sh` when you intend to
download and stage the pinned runtime. The packaging step works offline from
that directory.

```bash
./scripts/build-local.sh
python3.13 scripts/verify_packaged_runtime.py "TAPE Circuit Lab.app"
```

Set `TAPE_APP_OUT` to build a separate copy. Set `TAPE_EDITOR_PREBUILT` to an
existing editor bundle to skip building Flutter. The optional
`TAPE_BUNDLE_PYTHON` and `TAPE_BUNDLE_NGSPICE` overrides point to an expanded
Python framework payload and an ngspice installation prefix, respectively.
The build reports the highest ARM64 minimum macOS version and records it in
both application plists.

Open the built app from Applications, or use `./Start.command` for development.

<details>
<summary><b>Command line</b></summary>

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

</details>

## Architecture

```mermaid
flowchart LR
    UI["Flutter desktop editor"] <-->|"HTTP + WebSocket<br/>private token, localhost"| API["FastAPI service"]
    AI["AI assistant"] <-->|"MCP (stdio)"| MCP["MCP bridge"]
    MCP <--> API
    API --> DB[("SQLite<br/>revisions")]
    API --> SPICE["ngspice 47"]
```

The backend is the single source of truth: the editor and the MCP bridge use the same validated operations. Project files cannot run arbitrary SPICE directives.

## Documentation

| | |
|---|---|
| [Installation](docs/INSTALL.md) | [Validation and model limits](docs/VALIDATION_REPORT.md) |
| [User guide](docs/USER_MANUAL.md) | [Examples and models](docs/COMPONENT_LIBRARY.md) |
| [MCP configuration](docs/MCP.md) | [HTTP and WebSocket API](docs/API.md) |
| [Architecture](docs/architecture.md) | [Numerical validation](docs/NUMERICAL_VALIDATION.md) |
| [Specification](docs/PRODUCT_SPEC.md) | [Hum and grounding](docs/HUM_AND_GROUNDING.md) |
| [Component datasheets](docs/datasheets/INDEX.md) | [Design decisions](docs/DECISIONS.md) |

## Project status

**Version 1.2**, for Mac with Apple Silicon. Before the release 1695 backend tests and 874 Flutter tests passed. See the [changelog](CHANGELOG.md) and the [model limits](docs/VALIDATION_REPORT.md).

## Limits and safety

- A simulation is not a laboratory measurement. Models are simplified, and several are generic and describe no commercial part.
- Board checks cover connectivity and nominal ratings only. They do not establish that a real build is mechanically sound or electrically safe.
- **Tube, mains and above-24 V circuits can kill.** The app keeps a large alert on screen and refuses a breadboard for them. Their perfboard, stripboard and turret board layouts are study drawings: solder a real build on a board rated for its voltage and current (see [high-voltage supports](docs/HIGH_VOLTAGE_SUPPORT.md)).
- Never share the `.session` file: it contains the local access token.

## Credits

Designed and directed by its author, who used artificial intelligence tools to help write the code, the tests and the documentation. The checks behind the results are in the [validation report](docs/VALIDATION_REPORT.md).

## License

TAPE Circuit Lab is free software under the [GNU General Public License, version 3](LICENSE) (`GPL-3.0-only`). You may use, study, change and share it, also commercially; if you distribute it or a modified version, you must provide the source under the same license. It comes with **no warranty**.

Third-party components keep [their own licenses](docs/THIRD_PARTY_LICENSES.md). The component library quotes figures from datasheets, which remain [their owners'](docs/THIRD_PARTY_LICENSES.md#component-library-data).
