# TAPE Circuit Lab user guide

## Guided tutorial

Press **Tutorial** at the top of the window, or **Guided tutorial** on Home. It dims the window, lights the control, pin or spot to click, and moves on when the action is done: building an RC low-pass, OP, AC and transient analyses, comparing two traces, Undo, breadboard layout, 3D, assembly, examples, Signal Lab, probes, saving and settings. Nothing is blocked: every step can be skipped, the card can be dragged, and the close button ends it. The first card starts any of the five chapters. If the sheet lacks the circuit a chapter needs, an example is loaded (Undo removes it): the RC filter from chapter 2, the preamplifier on mains or battery for chapter 5.

Chapter 5 is about hum, mains and battery. It opens **Simulation → Hum and grounding**, where a second guide explains one group of settings at a time: mains or battery, mains quality, which source is the winding, how to read total, causes and spectrum, the switches for each imperfection, ground wires, chassis, connected devices, nearby wires, transformers, corrections and positions on the board. The **Guide** button in that window starts it at any time. The chapter ends with **Real conditions** and a transient that shows the ideal and the real curve together.

Two examples are made for it. In both, V2 is the supply winding: **Preamplifier on mains or battery** (9 V, one transistor) and **Two-tube amplifier** (200 V winding, two generic triodes, output transformer). The second has lethal voltages if built.

## First circuit

1. Open the root application. Use **Save** for a named copy of any work you want to keep. **New** clears the active draft. **Undo** restores the previous revision.
2. Press V (or open **Sources** and choose the voltage source), press Space until its positive terminal is at the top, then click the canvas. Press R and place the resistor to its right; press C, turn it with Space and place it farther right. The symbol follows the pointer and every click places another part: press Escape or the right button to put it down. Drag any body to adjust placement. Dragging a part from the library places just one.
3. Select R1 and click its value. Enter 10k. C1 defaults to 100 nF. V1 defaults to 1 V. The first independent source drives AC and transient analyses. Other sources supply DC bias.
4. Name V1 terminal a **vin**, and R1 terminal b **out**. Choose **GND** and click the bottom terminals of V1 and C1. Choose **Wire**, click the top terminal of V1 and then the left terminal of R1. Join the right terminal of R1 to the top terminal of C1. The first selected name survives a merge unless one net is ground.
5. Choose **Select** and click the out terminal. **File → Validate** lists every electrical finding as error, warning or information; Show selects the part. A clean list does not describe the safety of a real build. **OP** gives both nodes at 1 V. **AC** plots gain and phase. **TRAN** gives the step response. The expected corner is 159.154943 Hz. Try 20k, which halves it.

## The right column and the bottom bar

The right column has three parts. **Analysis** holds the measured node, one square for each analysis (OP, AC, TRAN, FFT and the others: hold the pointer over one to read what it does). A square opens the options of that analysis, and **Run** at the bottom starts it. **Component** shows the selected part: its values and nodes in boxes that open with a click, then the buttons to edit, measure and check the real part. **Results** holds the figures of the last analysis. Drag its left edge to make it wider.

**Information**, under the name of the part, opens a short lesson in plain words: what the component is, the formulas with a graph, the kinds of the same family and how it is used. It opens on the kind you placed, for example the Zener among the diodes. The graphs are drawn from the formula written beside them, not from your circuit.

The bottom bar shows the revision of the project, the tool in use and what a click does, the last operation and the simulator. Rest the pointer on an item to read what it means.

## Reading a plot

The buttons above a plot zoom in, zoom out and fit. The wheel zooms at the pointer and Shift with the wheel zooms vertically; drag to move a zoomed view. Click to place cursor A, click again for B: the row gives both values, their difference and, for times, 1/Δt. X and Y switch between linear and logarithmic where that makes sense. Click a trace name to hide it and the dot to change its colour. Cursors read the stored ngspice samples.

Transient measurements include mean, RMS, peak to peak, largest slopes, 10–90 % transition time and overshoot (only once the output has settled) and the share of time spent within 1 % of each extreme, which rises when a signal is clipped. Noise adds the RMS value integrated over the simulated band.

## Live oscilloscope

**Live oscilloscope**, in the Analysis part of the right column, opens a screen where the results are drawn. On the left is the generator, on the right two pictures: input (blue) and output (green) over time, and their spectrum.

1. Choose the **Measured node**: its voltage is the output.
2. Choose the wave: sine, square, triangle, musical note or two sines. The musical note is a fixed set of six harmonics and its slider moves by semitones.
3. Move **Frequency** and **Amplitude**. The picture follows. Change the value of a part or the measured node and it follows too.
4. Turn on **Noise and hum**. Noise is always computed; hum needs the settings of **Simulation → Hum and grounding**. Both move, because they do not follow the generator. **Show 50 ms** makes the mains visible.

The figures below the picture are peak-to-peak values, gain of the first line, THD for a sine and signal to noise.

What it is: at each move ngspice solves the circuit until waiting longer no longer changes the result, for at most 480 cycles, and the screen repeats that period. While it computes, the older picture is dimmed. It is not a sound-card instrument and it does not show how a circuit starts or settles: use TRAN for that. If the wave has not settled, a line says so and the distortion shown can be far from the final one: use FFT with more settling cycles. Two sines are moved to the nearest eighth of the first frequency, so that they repeat together. Noise and hum are computed at the rest point and added to the output: how they mix with a distorted signal is not shown. The noise trace is a random record with the density computed by ngspice.

## Noise, hum and signal to noise

**FFT / Spectrum** draws everything at the measured node in dB relative to 1 V RMS:

- white, the signal; blue, its harmonics, which appear when the circuit distorts;
- green, the noise of resistors and semiconductors. It is a density: each point is the noise in a band 1 Hz wide;
- pink, the hum at 50 or 60 Hz and its multiples, when **Real conditions** is on. It includes what you described in **Hum and grounding**: supply ripple, ground wires, close wires, magnetic fields.

**Results** gives signal to noise, signal to noise and hum, distortion, and which parts make the noise. Noise, hum and harmonics are added between 20 Hz and 20 kHz.

With **Real conditions** on, AC shows the same disturbances in pink under the response. Hum adds to the signal and does not bend the response, so the curve stays the same: the distance between the two is what matters.

Limits: ideal op amps, tubes and transformers make no noise in their models, and the result names them; a real part adds some. Low-frequency (1/f) noise appears only if the model of the part contains it. Noise and gain are computed at the rest point; when a winding feeds the circuit, the rest point is taken with the winding at its peak, slightly above the average supply. A voltage doubler stays below its real voltage.

## Generic components

The parts list is grouped by purpose and has ready-made Zener, red LED, Schottky, germanium, rectifier, varicap, PNP and comparator entries. **Type** in the inspector offers the other diode models. Their parameters are illustrative and describe no commercial part. The comparator is the powered dual op amp used without feedback.

## Integrated circuits and selectors

The palette also holds the THAT 2180 voltage controlled amplifier, the LM3914 LED bar driver and a rotary selector with 4, 6 or 12 ways (choose the number in the right column). Their models follow typical datasheet figures and are approximations; see [the component library](COMPONENT_LIBRARY.md).

Under **Logic and sensors** the palette has a logic circuit, an analog switch, an optocoupler and a temperature sensor, and under **Connections** a cable. Place one and choose the exact part with **Type** in the right column; connections follow the pin names. The logic covers CD4000 and 74HC gates, buffers, decoders, a multiplexer, flip-flops, counters and shift registers with up to 16 pins. A sensor asks for the temperature in degrees, a cable for its length in metres; link a cable of the library to use its resistance, capacitance and inductance per metre.

These are analogue approximations. Logic inputs switch at half the supply and outputs are a resistance to a rail; supply current is not modelled. Counters and flip-flops have no defined start unless you reset them, and very fast or long runs of them may take long to solve. A Schmitt trigger is given a push at 1 µs so that an oscillator starts. Optocouplers have a constant transfer ratio. A cable has no reflections or skin effect.

For section 13, place the generic family entry, then choose the model in the
right column. The **Waveform generator / PLL** entry includes ICL8038, XR2206
and CD4046B. Open-collector outputs
need a pull-up. For BBDs set **Clock frequency (Hz)**. For PT2399 set
**Delay (ms)** and use LPF1IN and LPF2OUT with external filters. For MN3101
and MN3102, drive pin 7 with the external oscillator.

**Italiano.** Inserisci la famiglia dalla palette e scegli il modello nella
colonna destra. **Generatore di forme d’onda / PLL** include ICL8038, XR2206
e CD4046B. Le uscite a collettore aperto richiedono un pull-up. Imposta
**Frequenza di clock (Hz)** per i BBD e **Ritardo (ms)** per il PT2399. Usa
LPF1IN e LPF2OUT con filtri esterni. Per MN3101 e MN3102 collega il clock
esterno al pin 7. [Modelli e limiti](COMPONENT_LIBRARY.md#owners-component-brief-13)

## Polarized capacitors

The palette has a polarized (electrolytic) capacitor, drawn with a plus sign. In the right column you can make a capacitor polarized or not, and swap its plus and minus. After an operating point, or in the electrical check, a capacitor biased the wrong way round is reported.

## Component library and your own components

Place a generic part and select it. In the right inspector, **Component library** shows the currently linked component and lets you filter by manufacturer or search by part number. Use **Next models** and **Previous models** to browse the results. Only compatible, linkable records appear. Match the transistor polarity, amplifier count, built-in IC or tube type when placing the part. To use a different H tube type, change the tube type in the inspector and confirm the terminal-map change first.

Choose a result to link it. The inspector shows the manufacturer, recorded specifications and units, datasheet reference when available, and limits of the simulation model. Linking uses any applicable model, pinout and board body from the record. **Back to generic** removes the library link. Part values, including known transformer winding values, remain editable. Library data and simulations do not validate a physical component.

Open **My components** to remove a personal record or select **New, my own**. Enter the values you know and mark estimates as such. If you enter the shape and all three dimensions in millimetres, the component can have its own body on boards and in 3D.

## Speakers, microphones and connectors

Pick the part in the palette, then use **Type** in the inspector to choose a model. For a driver or capsule that is not listed, edit Model with the numbers of its datasheet; the formats are in [COMPONENT_LIBRARY.md](COMPONENT_LIBRARY.md).

- **Ready-made microphone on XLR:** place the microphone, connect pin 1 to ground and pins 2 and 3 to a balanced input. The example *Dynamic microphone, balanced preamp* shows the whole chain. A condenser also needs 48 V through two equal 6.81 kΩ resistors and a capacitor on each leg, as in *Condenser microphone, 48 V phantom*.
- **Capsule in your own circuit:** use the electret capsule with a bias resistor and a coupling capacitor.
- **Guitar or line jack:** TS is unbalanced. TRS carries either a balanced signal or stereo left and right, depending on what you connect.
- **Meters:** voltmeter and VU meter go in parallel, ammeter in series. Run OP to see the reading beside the symbol.

A speaker cannot be driven by an op amp alone in a real build. The ideal op amp in the examples has no current limit.

## Editor conventions

Wheel or pinch to zoom around the pointer. Two fingers on the trackpad, or a drag with the right or middle button, move the sheet. ⌘+, ⌘− and ⌘0 (fit the circuit) are also at the bottom right of the sheet, with the current zoom. View resets zoom and toggles the two side panels. Drag panel dividers to resize the inspector or result area. Click a body to inspect it. Double-click to edit its SI value. Space or ⌘R rotates, Delete removes, ⌘S saves, ⌘Z undoes and ⇧⌘Z redoes. Escape leaves a tool or presentation. On a board, R alone rotates too.

Letters take a tool while the schematic is in view: the letter of the reference for each part (R, C, L, V, I, D, Q, J, M, P, U, A, T, H, X, F, Y, G, N, K, S), W for a wire and 0 for ground. The palette shows them next to the names and groups the parts in folders that open and close with a click.

Wire stays active: click two terminals, then the next two, or drag from one terminal to another. A wire can also start or end on a drawn wire. A part dropped with a terminal exactly on another terminal is connected to it. With Select, click a stretch of wire, or a ground symbol, and press Delete to remove that connection only: the terminals on the smaller side get a net of their own. Duplicate assigns separate nets.

Net names are lowercase identifiers beginning with a letter, up to 31 characters. The only numeric name is 0 for ground. Set one pin to a fresh name to disconnect it. Setting two pins to the same name connects them. A filled junction marks a net with at least three terminals. Crossing lines do not merge. Rotation and motion preserve pin identity.

Use SI decimals, exponent notation or scales such as 4.7k, 1Meg, 100n, 220pF, 47µF, 2.2mH and 9V. **M means milli**. For capacitors F means farad and lowercase f is the femto prefix. Use the dot as the decimal separator.

## Supply rails, test points, annotations and sheet settings

Under the drawing tools are three marks. **Supply rail (VCC)**: click a terminal or a wire and its whole net is renamed vcc; nets called vcc, vdd, vee, vss or vbb carry the supply symbol. Ground cannot become a supply. **Test point**: click a terminal to add a numbered TP mark, click it again to remove it. **Text**: click an empty spot to write an annotation, click an annotation to change it, and empty its text to remove it. Marks are saved with the project, appear in the SVG and PNG exports and never reach the simulator.

**View → Sheet settings** chooses the grid step (10, 20 or 40), the wire width and the size of notes and annotations. The settings last until the app is closed. **View → Arrange schematic** places the parts again, left to right from the source, without changing any connection; Undo brings the previous drawing back.

An MCP client can highlight a component, a net or the signal path from a source to a net, and ask the editor to show equations, the plot or the operating point. The project does not change. Escape clears the highlight, and the status bar says so while one is shown. It also goes with undo and redo, when another drawing comes in or the wiring changes, and when external access is switched on or off. The signal path follows connections only; it does not say how much signal takes each branch.

## Device models

Choose **Models** to inspect the two documented reduced DC sets and unavailable parts. Select Q before applying a set. Read [model limits and terminal order](COMPONENT_LIBRARY.md) before interpreting results. **Import model** accepts one UTF-8 numeric card or a supported three-pin subcircuit up to 4096 bytes. Enter source, usage terms and version. Only use data you may use and share. The editor stores accepted model data inside project JSON. Unrecognized syntax, executable commands and external references are rejected.

**Simulation → Simulation console** shows what ngspice printed for the result in
view, the netlist it was given and, after a failure on the current revision, the
message with the end of that log. **Copy log** and **Copy netlist** take the
whole text.

Every model has a reliability level, shown under the part's name in the
inspector and in **Simulation → Models**: 1 for an ideal or illustrative set, 2
for one with a documented source. A card you paste or import is level 2 on your
word for its source, and says so. No model is level 3, which would need a
comparison with measurements of the real part.

## Importing a SPICE netlist

**File → Import SPICE netlist** (or `import_netlist` through the API and MCP) replaces the current sheet with the components of a netlist; Undo brings the previous one back. The first line is the title. R, C, L, V, I, D, Q, J, M and E are read, with `.model` cards. The report lists renamed parts and what was left out: analysis directives are not run, and of a source only the DC value is kept, so choose the stimulus in the analysis setup. Anything else in the netlist refuses the import and names the line. The components are placed on a grid: connections are by net name, and you can move them as usual. The limits are listed in [the API](API.md).

## Experiments

Use the probe menu for node voltage. OP lists operating voltages. AC shows magnitude in dB and phase in degrees. TRAN plots voltage against milliseconds. Hover for the value under the pointer, with its unit. Pin trace retains one reference for comparison with a subsequent run in the same mode. A circuit edit clears the active graph. Stop cancels a running job.

**Simulation → AC range** and **Simulation → Transient source** open a form with labelled fields and units. For a 1 kHz sine choose the Sine waveform and enter frequency, amplitude, offset, duration and maximum time step. You can write 10k, 2.5m, 1u or 1Meg; m is milli and Meg is mega, and a lone capital M is refused. An empty optional field keeps the automatic value. Conditions are saved with the project and can be undone.

The transient waveforms are step, sine, square, triangle, single pulse, ramp and a list of time and voltage pairs. A pulse much shorter than the circuit's time constant approximates an impulse of area amplitude × width.

In the analysis dropdown choose a mode, use **Options** to fill in its form and press **Run**.

| Mode | Measurement |
|---|---|
| DC | Voltage transfer vs first drive voltage. Try clip from −2 to 2 V in 401 steps |
| Noise | Output voltage noise density in V/√Hz, with the share of each part |
| Current | Signed current into the positive terminal of the first voltage drive |
| Impedance | Input impedance magnitude and phase across that drive |
| Temperature | DC probe voltage vs degrees Celsius |
| Parameter | One value (DC voltage, gain at a frequency or falling cutoff) while varying one part |
| Monte Carlo | The same values with random tolerances and a repeatable seed |
| Output impedance | Impedance seen from the chosen node, with the drive's AC amplitude set to zero |
| Curve family | Frequency response, DC sweep or transient for 2–12 values, or models, of one part |
| Device curves | Output characteristics of a diode, transistor or triode, its operating point and, for three-terminal parts, the load line |

The load line replaces the device with a current source and solves the rest of the circuit with ngspice. It neglects the base, gate or grid current. PNP and P-channel curves show magnitudes. Transient families are interpolated on 4,001 common points; the result says so.

Ensembles are limited to 100 trials. At DC a capacitor sweep may have no effect. An ideal infinite input impedance can produce a division error. Inspect Copy log or the error message when a solve fails.

## Signal lab

Open **Signal Lab**. Set sine frequency, peak voltage, offset and settling cycles. **FFT + THD** measures the next 16 cycles. For fuzz use 1 kHz, 1 V peak, zero offset and 384 settling cycles. Window (Hann, Blackman, flat top, rectangular), number of harmonics, THD+N band and power spectrum can be changed; the defaults are Hann, 10 harmonics and the full band. Watch the drift warning. Compare longer captures before interpreting nonlinear distortion. **Symbolic H(s)** accepts one grounded voltage drive and up to eight ideal RLC/source parts on at most five non-ground nodes. It checks the expression against ngspice and lists poles, zeros, input impedance and nodal equations.

For a WAV, **Source resistance** puts a resistor between the signal and the circuit; 0 is an ideal source. **Oversampling** sets how many points are computed for each sample: 2×, 4× or 8×. More points reduce aliasing from distortion and take longer; at 8× a segment holds up to 24,000 samples. **Output sample rate** is the rate of the resulting WAV, filtered against aliasing.

Choose mix, left or right, a starting frame and up to 48,000 frames. The full length takes about 20 seconds of calculation on an Apple Silicon Mac, half of it about 5; the run can be cancelled. **Load & simulate** accepts a WAV up to 5 MB with one or two channels, 8–192 kHz. The peak setting converts a digital full-scale sample to volts. Start with examples/calibration.wav on the rc circuit. The signal replaces the chosen source; when none is chosen, a microphone, then a source left at 0 V, then one that does not feed a supply rail. The offline render can take several seconds.

A and B start dry and wet playback with a common gain. Begin with low volume. Pause, Resume, Stop, Loop and the slider control the player. Wet WAV is 24-bit listening audio. Remove wet DC applies to the next render. **Raw volts WAV** stores floating-point voltages including DC and can exceed digital full scale. Use it for measurement, never directly for monitoring. CSV and plots retain the electrical values.

In the audio section of the Signal lab, **Same loudness** turns the louder of A and B down during playback, so that they compare at the same RMS level. The exported files do not change.

## Hum and grounding

Choose **Simulation → Hum and grounding** to compute the hum with the mains running. The schematic does not change.

1. **Real conditions**: one switch turns every imperfection off, for a perfect mains and ideal wires. Below it, each effect has its own switch: mains voltage, distortion, fluctuation, foreign tone, ground wires, earth loop, close wires, transformer fields.
2. **Mains**: choose household mains or battery, then Italy and Europe (230 V, 50 Hz) or USA and Canada (120 V, 60 Hz), and a perfect, household or disturbed quality. The last two are examples inside published limits, not a measurement of your house. Turn on each voltage source that stands for the mains or a transformer winding, with its RMS voltage. For a centre-tapped winding set the second half to **Opposite phase**.
3. **Ground wires**: with a turret board or perfboard the wires come from the layout, measured in a straight line. **Star** and **Chain** give every ground terminal a wire of the length you enter, for a quick comparison. Along a chain you can change the order: an input ground between the supply and its filter capacitor picks up the charging pulses.
4. **Chassis**: metal and earthed, plastic and insulated, or none. Choose where signal ground meets the chassis, directly or through 10 Ω and 100 nF.
5. **Another device**: the source of the signal has its own mains supply. Enter the cable, its shield resistance and the voltage between the two earths. If you have not measured it, leave it empty: that cause is reported as not computed.
6. **Wires close together**: add each stretch where the wire to a grid or input runs beside the heater wires or another wire. Enter length, distance, the distance of its return wire and, above an earthed chassis, the height. Compare a twisted pair, a centre tap or a shielded cable. For heaters enter the current of all valves on that pair.
7. **Transformer fields**: enter position and coil axis of each transformer, in millimetres from the first hole of the board, and the field if you have measured it. Without it the result is for 1 µT and only compares positions. Add the wire loops and coils outside the board; the result names the quietest direction for the transformer. The search for positions uses the wires of the board by itself.
8. **Signal** is optional and gives the hum in dB below the tone.
9. **Positions on the board** uses the real places of parts, tracks and wires on a breadboard, perfboard, stripboard or turret board. **Analyse this board** computes their hum and names the nets to keep apart. **Find quieter positions** tries other places for the time you set. Locked parts do not move. **Use these positions** changes the board; Undo restores it. After that, check the insulation distances again. An AI connected through External access can run the same search and apply it.

The result shows the hum in volts RMS, its spectrum, supply ripple, shared ground wires and earth loop, and the ground wires that matter with the total without each one. A value below the numerical limit is not shown as a cause. After a change, compute again: the previous result stays for comparison.

After a result, **What to change** tries each possible correction in the simulation: star ground, thicker ground wires, a 10 Ω link between ground and chassis, twisted or balanced heaters, shielded or more distant wires, a transformer turned or moved away, a larger filter capacitor. It lists the hum with each one and then with the best ones together. **Use these changes** copies them into the window and calculates again; larger capacitors must be changed in the schematic. The protective earth is never touched.

Each cause then shows its value before and after. The first result stays as the reference until you press **Compare the next results with this**.

**Show on the board** closes the window and opens the 3D view with the worst places marked: orange where the hum enters, red where it comes from. Transformers appear at the position you entered. The marks go away when the circuit changes or when you close them.

In the analysis panel, **Real conditions** makes TRAN draw the output twice, ideal and real, with these settings. The signal is a sine with the amplitude and frequency of the TRAN options.

Wires are taken as straight, parallel and in air; insulation raises the capacitance somewhat. Fields spread in air: a steel chassis changes them. Radio noise and mains spikes are not included. The result is not a safety check. Never remove protective earth to cure hum.

## Present and exchange

Enter **Present**, click a component or pin to highlight it, and use **Annotate** to display text or an equation. OP places voltages on the schematic. TRAN enables a time slider and Play transient. The readout comes from the actual adaptive ngspice samples. Use the inspector to change a parameter and rerun. Exit returns to the editor.

Save keeps a named copy: it proposes the name of the open project and asks before replacing an existing copy, which cannot be undone. **Save as…** starts from an empty name. Open restores one by name. File → Recover lists earlier revisions, shows what each would change in the current circuit and restores it as a new edit. The latest draft and undo stack persist across restarts. ZIP and JSON transfer the circuit, notes, inline models and layout. Original audio and results are separate. Signal Lab → Export offers vector SVG, 3× PNG, circuit JSON, CSV, the generated netlist and an analysis report. Plot SVG uses raw linear axes. In ensemble mode the deck describes the final trial. Keep the report for the trial values and hashes.

See [MCP](MCP.md) for controlled external edits. If a revision conflicts, inspect the new state before trying again.

## Where exports are saved

Exports normally open the macOS save panel. Two ways avoid it:

- **File > Export folder…** remembers one folder you choose. Later exports are written there with no panel. **File > Ask where to save** returns to the panel.
- Start the app with `TAPE_EXPORT_DIR` set to any folder, for example `TAPE_EXPORT_DIR=/path/to/folder ./Start.command`. The backend creates the folder if needed and writes plain file names only, never a path from the request.

Two more settings choose the simulator. Set them before `./Start.command`:

- `TAPE_NGSPICE`: absolute path of the ngspice to use instead of the first one on `PATH`. A wrong path is reported as "ngspice unavailable"; no other copy is used in its place.
- `TAPE_NGSPICE_SECONDS`: time limit of each ngspice run, 1 to 3600 seconds. Without it a run stops after 15 seconds, a WAV after 60 seconds for each unit of oversampling; large circuits get up to eight times longer.

The local service writes one line per change or simulation to `logs/tape.log` in the project folder (`TAPE_DATA`), at most four files of 1 MB. A line holds the operation, its outcome, its duration and identifiers, never a circuit, a netlist, a name you typed or a credential, so the file can be sent with a fault report.


## Selecting several parts

On the schematic: **Shift+click** adds or removes a part, a drag on empty space selects an area (with **Shift** it adds to the selection), **Cmd+A** selects everything and **Escape** clears. With two or more parts selected the side panel shows **Duplicate**, **Rotate**, **Flip H**, **Flip V**, **Delete** and **Clear**. Dragging one selected part moves the whole group by the same snapped step.

- **Duplicate** copies the group 80 px right and 100 px down with new ids. Every non-ground net of a copy is new, so a copy shares only ground with the original and has to be wired in by hand.
- **Flip** mirrors positions about the group's centre. A part whose pin axis lies along the flipped axis is also turned 180 degrees, so its pin ends swap places on screen. Net names do not change, so the circuit is electrically the same (checked with real ngspice).

## Smart Probe

Select a component on the schematic and press **Probe** for one of its terminals. The panel compares that node with the source: the frequency view shows gain and phase computed by ngspice, the time view shows both voltages from the same transient. Move a panel by its title and resize it from its corner. Up to six stay open, and each is measured again when the circuit changes.

Both views have round values on every axis, with one vertical line per decade of frequency. **Compared with** at the top of the panel sets the node the probed one is compared with: the source, any node of the list, or a node you click on the schematic. The source still drives the circuit, and the choice is saved with the probe.

Below the node names the panel may suggest a block, such as "Possible RC low-pass (R1, C1)". The suggestion comes from the connections only and proves nothing about behaviour; no text means that the block was not recognised or that more than one fits. The frequency view assumes small signals and cannot show clipping, so use the time view for diode clippers and fuzz stages.

## Language, theme, mode and layout

**Language** (system, Italian, English) and **Theme** (system, light, dark) change at once and keep the project and its results. The notes of the bundled examples are shown in the chosen language; your own notes stay as you wrote them. Drawing areas and plots stay dark in both themes. **Mode** switches between Beginner, which explains a chosen part and its results in words, and Expert, which shows every analysis. Both use the same project and the same engine. **View** has ready-made layouts for circuit design, analysis, audio, assembly and presentation, and **Reset layout**.

## Live Laboratory, persistent audio and dedicated views

Use Simulation > Live settings to choose active measurements and a debounce delay. The current dashboard clears on electrical revision or probe changes. Freeze A retains the previous measurements as an explicit comparison. The label cached identifies an electrically identical solve reused after a geometry-only change. Reports retain the original computed revision.

In Signal Lab, select the voltage drive and WAV settings, then Load & simulate. Closing the Signal Lab stores the accepted WAV and configuration with the circuit. Reopen it and select Resimulate WAV, or enable audio in Live settings. The original source is held in the local database by its SHA-256 digest and travels with the project ZIP. File > Clear stored WAV removes the current attachment and creates a revision that can be undone. The file selection is bounded to 5 MB WAV; the rendered range is at most 48,000 frames.

Open the schematic or a board from its tab, then **View → Open dedicated window** for a separate macOS window. It opens slightly offset, with the name of the workspace in its title. Each window reads and edits the same revision-controlled local backend. Use Split view on or off for the schematic and the chosen physical board side by side.

The workspace row also opens the schematic and each board directly. The schematic component palette is shown with the schematic, including in split view. In a physical layout choose **Show 3D**; **3D only** gives it the whole area and **2D and 3D** brings the board back. Drag the border between the two to resize the 3D view (when the area is narrow the view is below the board and the border moves up and down); double-click it for the default size. The size is remembered, and **View > Reset layout** restores it too. Drag to orbit, scroll to zoom. **View** has the isometric view and the six sides, **Projection** switches between orthographic and perspective, and **Mode** offers normal, X-ray, copper, wiring, component focus, net highlight, exploded and pinout. Selecting a part or a jumper in either view selects it in the other; **Focus selection** centres it. The line above the view counts documented, indicative and unknown body sizes. Moving the camera never starts a simulation.

**Turrets** is the board for tube and high-voltage circuits. **Generate** puts parts with two or three leads between turrets and wires tubes, transformers, controls and connectors from the chassis. In **Options**, enter the minimum distance between different nets, taken from the applicable standard: the program suggests no value, and says so while it is missing. Changing it checks the current board at once; the other fields apply at the next New or Generate, and empty ones are chosen by the program. Drag a part to another turret, or select a chassis part and drag the end of one wire. **Export** offers the plan, the wires under the board, the drilling template (print at 100 % and check the 10 mm bar), the wire list and the parts list. The check covers turret edges only, and the hazard alert stays: the layout is not a safety certification. See [High-voltage circuits](HIGH_VOLTAGE_SUPPORT.md).

Jumpers, solder bridges and track cuts are drawn between two holes: choose the tool, then click both holes. The line under the board says which hole comes next.

Board drawings and reports are printed in the language of the interface; field names in CSV and JSON files stay English. For a circuit above 24 V, with tubes or on the mains, every export opens with its hazard warnings: a strip above a drawing, the first page of a PDF report, lines starting with `#` in a CSV, a `hazards` entry in JSON. The turret board drawing marks A and K of each diode and + and - of each polarized capacitor.

**Signal Lab** groups its existing tools into Analysis, Audio and Export. Source, amplitude and offset are shared between the relevant sections. An operation's message appears in its own section; switching sections does not change the stored circuit or audio.

Physical validation reports connectivity, nominal rating screening and actual assembly verification separately. Unknown specimen properties require independent checking. The software blocks nominal overvoltage or incompatible packages and cannot certify a real assembly. The Assembly guide resumes at the first incomplete step. Mark each step **Done** before using **Next**; reopening a step requires confirming it again. When the 3D preview is open, it highlights the current step's component, target holes and jumper where applicable. These highlights are guidance derived from the layout, not proof that the physical work was performed correctly.

In a perfboard or stripboard layout, **Occupied area** reports the span in holes and between hole centres, plus an indicative envelope based on the stored component dimensions and an illustrative half-pitch margin. It includes jumper, solder and cut endpoints and flags unknown/external parts and an envelope outside the board. It does not modify the layout. **Board size and cut** proposes a finished size from the margin and tolerance you enter, shows it as a preview and can export it; applying it is a separate confirmed action that Undo reverses, and it is refused when a hole, connection or cut would be lost. A changed layout clears the proposal. These are estimates, not a certification: verify dimensions, material and connections before cutting. A breadboard shows only its occupied area.

The report also draws a dashed **indicative outline** on the board, including in the mirrored bottom view. Choose **Hide outline** to remove it. Any circuit or layout change clears the estimate; choose **Occupied area** again to recalculate. The outline is not a verified cut plan.

**Examples** presents a short selection of basic circuits by descriptive name. Choose **More examples…** to open the remaining catalog. Selecting an example loads it into the current draft; save the current project first if needed.

Open the guide from **View → Open guide** or from Home. It is searchable, follows the selected language and covers every workspace. Reading it never changes the project or starts a simulation.

**External access** in the workspace row lets a local AI or MCP client work on the open project. It is off by default; see [MCP](MCP.md).

Nominal ratings are checked only when the simulation provides the required finite measurements. If a current or power limit is specified for a connector whose current is not modelled, validation reports the limit as unverified instead of treating its current as zero. Transient stress, temperature, derating and the actual parts still require independent checks.

## Expanded multi-terminal and analysis controls

The A palette entry is a generic powered dual op amp with eight explicit
terminals. S selects SPST, SPDT, DPDT or 3PDT and changes the contact position.
K selects TS/TRS connector contacts. F models coupled inductors with winding
resistances, ratio and coupling. H is a virtual dual-triode or pentode with
heater terminals. Tube, mains and above-24 V circuits
show a permanent danger alert. They get no breadboard; their soldered-board
layouts are for study, with unverified tube socket pinouts. These
behavioral simulations and physical package records have different validation
scopes.

For a linear AC sweep, choose AC options and set scale to linear, start and
stop in Hz and points to a number between 2 and 20000. Group delay is an
analysis mode in the dropdown (seconds, calculated from unwrapped phase).
Transient options accept probes, an array of up to 16 distinct node names
including the selected primary probe. Monte Carlo supports a tolerances map
per component and seeded variations. Sensitivity accepts component
references, relative delta and metric (op, ac_gain or cutoff_hz).

Analysis options are saved with the current project revision. They return when
the project or application is reopened and participate in undo and redo.
Exports containing simulation results use the saved options for each analysis.
Audio source files use the separate Signal Lab attachment workflow.

AC results display the observed half-power limits relative to the highest
sampled magnitude in the selected sweep. Limits outside the sweep are omitted.
When both sides are observed, the displayed bandwidth is their difference.
These are small-signal results around the operating point. The sampled peak
and interpolated limits depend on the sweep range and resolution.

The transistor region (active, saturation, cutoff or reverse) is written on the schematic with the node voltages. It follows from the solved junction voltages; below 1 µA of collector current the part is called cut off.

Choose **OP + currents**, then select a component on the schematic to inspect
terminal currents and absorbed power. Positive terminal current enters the
component, and negative absorbed power indicates delivered power. BJT results
also include VBE, VCE and ngspice's gm, gpi and go in siemens. These values come from a second operating-point solve
with ideal zero-volt current sensors. The editor checks its node voltages against
the uninstrumented solve. Generic ideal amplifiers and connectors have stated
model limits, and this calculation covers a whole project, up to 1000 components.

When exports are sent directly to a configured folder, an existing filename is
preserved and a numbered name is chosen for the new file. The editor reports
the name used. A save dialog lets you choose a destination explicitly.

## Model files and datasheets

Select a diode, transistor or subcircuit and press **Import model**. Files `.lib`,
`.mod`, `.cir`, `.spice` and `.sub` up to 1 MB are read. The list shows the models
that fit the part; choose one and complete its source and licence. The proposed
source holds the file name and its SHA-256.

- Accepted: `.model` for D, NPN/PNP, NJF/PJF and level 1 NMOS/PMOS, and
  `.subckt` with three terminals made of R, L, C and E.
- Refused with the reason: other model types such as VDMOS, unknown parameters,
  subcircuits with more terminals. No parameter is dropped in silence.
- `.include`, `.control` and every other directive are ignored and never run.

**Add datasheet** notes the name and SHA-256 of a PDF next to the source of an
imported model. The file is not copied into the project.

## Tolerances and worst case

In the Monte Carlo analysis choose random trials or the worst case (both bounds of the tolerance). For random
trials choose the distribution: uniform, normal cut at the tolerance, or Gaussian with 3 sigma equal to the
tolerance. A guaranteed tolerance does not say how parts spread, so the result records the distribution and the
seed. Through the AI (MCP) several components can vary at once, also BJT gain, JFET IDSS and pinch-off,
saturation currents (leakage), op amp input offset, temperature, and lists of measured values. Mechanical
tolerances and tube parameters are not covered.

## Your own SPICE models

"Import model" reads .lib .cir .sub .mod .model .spi .sp .inc and .txt files: `.model` cards for diodes and
transistors, `.subckt` of up to 18 pins for a subcircuit part (X). Included files are asked for one at a time and
never read from their path. PSpice VALUE, TABLE, IF, LIMIT, STP and VSWITCH are rewritten for ngspice, and each
subcircuit is tried in ngspice before it can be used. Encrypted files are refused. Elements that read files or run
code (code models, .control blocks) never reach the circuit. LTspice-only devices and many vendor features do not
run in ngspice: the list says why. Imported models stay in your project on this computer; check their license
before sharing it. An imported model has not been checked against the real component.
