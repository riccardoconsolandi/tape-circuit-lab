# TAPE Circuit Lab · product requirements

The complete [original technical brief](specification.md) is normative, including sections 6–16 for interaction, electronics, measurements, audio, control and persistence and sections 18–24 for validation, examples and delivery. Keep its requirements even where this implementation covers only a subset. [Validation and model limits](VALIDATION_REPORT.md) says what was checked and what is not modelled.

A designer must be able to draw, connect, check, simulate, explain and share analog circuits locally. The editor and MCP operate on the same revision. Every electrical result must trace back to a validated deck executed by ngspice. Symbolic expressions need a compatible topology and a numerical cross-check. Signal measurements need explicit sampling, scaling and error bounds. Model identity, provenance, applicable range and experimental evidence must remain distinguishable. Unavailable commercial models stay unavailable.

The target is a native Apple Silicon build with backend startup and shutdown, desktop UI, offline analysis and playback, examples, automation scripts and reproducible evidence. Windows and Linux remain architectural targets. Cloud connectivity, global installers and paid AI accounts are outside the execution path.

The [physical and interactive laboratory extension](physical-specification.md) is normative in full. Phases 11–19 extend the original local release. All four representations share the electrical circuit. Assembly, manufacturing and AI reports must use reconstructed terminal connectivity. PCB manufacturing is excluded.
