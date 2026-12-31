# Saving and exporting a project

**Save** keeps the circuit, the generated boards and the analyses that were run, the latest one of each kind.
Opening the project brings them back. An analysis run before an electrical change is kept and marked out of date.

**File > Export ZIP** writes one archive:

| Member | Content |
|---|---|
| `circuit.json` | the project, with its boards; this is what Import ZIP reads |
| `results/<mode>.json`, `.csv` | the analyses, each JSON saying whether it is out of date |
| `netlists/<mode>.cir` | the netlist that produced a result |
| `images/*.png` | the schematic, every generated board (and its copper side for stripboard and perfboard) and a plot per analysis |
| `manifest.json` | SHA-256 of every file |

Export ZIP + results also runs the operating point and AC analysis again first. Images are drawn by the window, so
an export asked for over MCP has the circuit and the analyses but no images. Results over 1.5 MB, audio samples
and results with no curve have no plot or are left out. Archives made by earlier versions still open.
