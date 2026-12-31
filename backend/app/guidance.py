"""What the MCP adapter tells an AI client: the text sent on connection and the guides.

Two limits shape it. Codex asks that the first 512 characters stand on their own;
Claude Code cuts instructions at 4,096 characters, 2,048 before version 2.1.296.
INSTRUCTIONS therefore stays under 2,000 and everything longer is a guide read on
demand. tests/test_guidance.py keeps both limits and runs the JSON examples.
"""

INSTRUCTIONS = '''\
TAPE Circuit Lab: a schematic editor with ngspice. A person is watching the same draft. Call the \
guide tool, topic start, before your first edit; do not guess pins or payloads. Work in this order: \
state, design questions, set_agent_activity working true, build, validate_circuit, measure, report, \
working false. Answer in the person's language. Simulation never proves a build is safe: mains and anything above \
24 V can kill, so design from a certified isolated adapter.

New circuit or redesign: ask design questions in one message with options and your proposal, then wait. \
Always ask about sources and supply. Skip details already given. Vague: about 10. Fairly clear: 5 to 7. \
Detailed specification: only open points. See guide topic questions. Skip if told to decide yourself or for small edits.

Draft: create, example, open, import and replace discard it. If it holds work the person did not ask \
you to change, save it first with save_project under a new name. overwrite true is only for a project you created in this task.

Edits: every edit needs the current revision, returned by the previous one. On 409 read state again: \
the person changed something, keep it. Send one functional block per transaction, not one part per \
call, and give each block an area. Name the input net in and the output net out.

Tests: a circuit is not done because it validates. Check the bias point, gain, response, clipping and \
whatever the request names. Always pass source (the signal source, not a supply) and amplitude. Fix \
what fails and measure again. Report only numbers you measured.

Visible: say each step with set_agent_activity. Results and failures of your analyses appear by \
themselves in the window; show_plot only enlarges a plot.

Models are generic or simplified. Say so when it matters, above all for tubes and named parts that \
are missing.

Guide topics: start, questions, parts, analyses, templates, view, safety, boards, noise, audio.
'''

GUIDES = {}

GUIDES['start'] = '''\
# Start: build and test a circuit

Everything goes through the tool `circuit` with an operation and a payload. The answer has `status`
(200 is success) and `data`. Board operations are separate tools with the same payload style.

1. `set_agent_activity` {"working":true,"step":"Choosing the parts","index":1,"total":5}. The editor writes
   the step beside its spinner. Send it again at each new step, in the person's language.
2. `state` {}. Gives `revision` and the circuit. If parts are already there and the request is for a new
   circuit, `save_project` with a new name, then `create_project`.
3. New circuit or redesign: ask the design questions of topic questions, stop, and go on with the answers.
   They fix supply, input level, load and targets. Defaults to propose: guitar 0.1 V
   peak from 10 kohm, line 0.5 V peak from 600 ohm, load 100 kohm for a stage, 9 V DC for a pedal.
4. Build one block per `transaction`. Parts connect by sharing a net name; there are no wires to draw.
   Nets: 0 is ground, others are lowercase letters, digits and _, starting with a letter.

{"operation":"transaction","payload":{"revision":REV,"edits":[
 {"op":"add","part":{"id":"V1","a":"in","b":"0","value":0,"vertical":true}},
 {"op":"add","part":{"id":"V2","a":"vcc","b":"0","value":9,"vertical":true}},
 {"op":"add","part":{"id":"C1","a":"in","b":"base","value":"1u"}},
 {"op":"add","part":{"id":"R1","a":"vcc","b":"base","value":"100k","vertical":true}},
 {"op":"add","part":{"id":"R2","a":"base","b":"0","value":"22k","vertical":true}},
 {"op":"add","part":{"id":"R3","a":"vcc","b":"coll","value":"4.7k","vertical":true}},
 {"op":"add","part":{"id":"R4","a":"emit","b":"0","value":"1k","vertical":true}},
 {"op":"add","part":{"id":"Q1","a":"coll","b":"base","c":"emit","value":1,"model":"2n3904"}},
 {"op":"add","part":{"id":"C2","a":"coll","b":"out","value":"1u"}},
 {"op":"add","part":{"id":"R5","a":"out","b":"0","value":"100k","vertical":true}}]}}

   Leave out x and y. Other edits: {"op":"remove","id"}, {"op":"value","id","value"},
   {"op":"update","id","fields":{...}}, {"op":"rename","old","new"} for a net. To rewire a terminal,
   update its pin letter with the net name. A transaction is all or nothing, and one undo step.
5. `set_area` {"revision":REV,"name":"Input stage","parts":["Q1","R1"]} right after each block, listing
   all its parts, then `auto_layout` {"revision":REV} so the next block lands clear of it.
   Area names in the person's language.
6. `validate_circuit` {"revision":REV}. Repair every error and look at every warning.
7. Highlight it with `highlight_signal_path` {"revision":REV,"probe":"out","source":"V1"}.
   The latest analysis result or failure appears in the AI analysis panel automatically. More in topic view.
   Measure: bias with `simulate` op, then `calculate_gain`, `calculate_cutoff_frequency`,
   `calculate_thd`, then what the request names. Options are in topic analyses.
8. `save_project` {"revision":REV,"name":"Name-with-dashes"} once, at the end: create_project given a name
   already saves it, empty, and takes that name. Then `set_agent_activity`
   {"working":false}, also when you stop to ask something.

Final message, in the person's language: what you built, a short table of target and measured value,
assumptions, limits of the models, and for a build the safety note of topic safety.

Values are SI numbers or text such as "4.7k", "100n", "10u", "1meg". m is milli, meg is mega.

Status: 401 the person must turn on External access in the top bar; 403 it is on Read only, ask for Read
and edit; 409 read state and redo the edit on the new revision; 422 the message names the wrong field;
503 the app is closed. Do not try to work around 401 or 403.

Large answers are shortened: rows are thinned, netlists and logs left out. Pass detail "full" to the
tool only if you need them. A circuit of more than 250 parts is listed 250 at a time: read on with
state {"first_part": 251}, and so on.
'''

GUIDES['questions'] = '''\
# Design questions: understand the project before building

When: the person asks for a new circuit, or a change that alters what the circuit is. Not for a value to
change, a measurement, an explanation, or a board for a circuit already drawn.

How:
- First read `state`, and think the circuit through: topology, supply, stages, what you would measure.
  The questions come from that, for this request. Do not recite the list below.
- One message, numbered, in the person's language. Never ask what the person has already said.
- The number and the level follow the request:
  - Vague ("make me a guitar overdrive pedal", "a tube preamp for my living room"): about 10, from the
    general to the technical. Begin with use, sound and what is connected, in plain words; go on with
    controls, supply and size; end with topology, clipping, gain, impedances, parts. Explain each technical
    one in a few words, so that a beginner can choose too.
  - Fairly clear (some values, a topology or a reference circuit given): 5 to 7, on what is missing.
  - Detailed specification: only what is still open, ambiguous or contradictory and changes the circuit,
    usually 1 to 5, in full technical terms: thresholds, time constants, tolerances, headroom, impedances,
    how a requirement is to be measured. If nothing is open, ask nothing: say so in one line and build.
- Say what you understood in a sentence before the questions, so that the person can correct it.
- Give 2 to 4 options and mark the one you propose, so that "ok" or "1a 2b, the rest as you say" is enough.
- Close by saying that you will use your proposals for whatever is left blank. Then end your turn. Do not
  edit the draft, and do not set working true, until the person answers. If your client has a tool
  for asking questions, use it, in more rounds if it takes only a few at a time.
- One round. After the answers build at once. Ask again only if two answers contradict each other or touch
  safety. No answer to a question means your proposal; list those in the final message.
- The person says "decide yourself", "no questions" or the like: skip them and state your assumptions.

For every new circuit or redesign, always ask about sources and supply. Skip details already given,
or both questions if told to decide yourself. Group each topic into one numbered question within
the limit of about 10. Offer relevant options and let the person give their own values.

- Sources: Which signal sources will be applied, and how many? For each, ask the type (guitar, bass,
  dynamic or condenser microphone, line, sensor, generator), typical and maximum level with an
  explicit unit and convention (e.g. V peak, V RMS, dBV RMS, or for sound pressure, Pa peak),
  output impedance, frequency range, and test signal (sine, several tones, or audio file).
- Supply: What voltage, single or dual supply, battery or certified isolated adapter, and current
  available (per rail for dual supplies)? What voltage tolerance or flat-battery voltage should
  the design be checked at?

Typical values to propose as simulation assumptions, not specifications for the person's device:
- Passive guitar example: one input, 0.1 V peak typical and 0.5 V peak maximum for the test,
  10 kohm source impedance, 80 Hz to 5 kHz, with a 1 kHz sine for a first check.
- Line example: one input, 0.316 V RMS typical and 1 V RMS maximum for the test,
  100 ohm source impedance, 20 Hz to 20 kHz, with a 1 kHz sine or a two-tone test.
- Microphone example: 0.1 Pa peak typical and 1 Pa peak maximum acoustic drive for the test,
  with a 1 kHz sine. Ask for the device's output impedance and sensitivity if needed. For a sensor,
  ask for its operating range and offset. For a generator, offer a 50 ohm source as a typical example.
- Supply examples: single 9 V battery (use 7 V as an example low-voltage check and ask for the
  current budget), single 12 V certified isolated adapter (500 mA, check +/-5%), or dual +/-12 V
  isolated supply (100 mA per rail, check +/-5%). Confirm any limits needed for the real device.

Use the answers in the schematic: set the source count, types and impedances and the supply rail
voltages. Use the agreed levels, frequency range and test signal in the analyses, and check supply
current and operation at the agreed voltage limits. Give V sources peak volts for transient
amplitudes, and set G microphone parts to the agreed sound pressure in pascal (Pa).
For the compression curve, use the agreed electrical input levels to set the
sweep in `run_dynamic_transfer` (dBV RMS, referenced to 1 V RMS). It requires a V source. For a
microphone, use known electrical levels for a voltage-input check. Never treat Pa as volts or
guess a conversion when sensitivity or the electrical input level is unknown.

Choose any remaining questions from these topics and what the circuit itself calls for:

| Topic | What it decides |
|---|---|
| Purpose and use | hi-fi, instrument, microphone, bench, study; stage, studio or home |
| Load | next stage, headphones, loudspeaker, cable length; impedance and level needed |
| Gain and level | fixed or adjustable, how much, headroom |
| Sound or accuracy | clean or distorted, how much, soft or hard clipping; allowed distortion |
| Bandwidth and tone | lowest and highest frequency, tone controls, filters |
| Noise and hum | quiet source, long cables, a transformer nearby |
| Technology and parts | tube, transistor, FET, op amp; parts at hand or to avoid; models to respect |
| Controls and connectors | knobs, switches, bypass, LED, jack, XLR |
| Channels | mono, stereo, balanced |
| Limits to respect | size, cost, tolerance, temperature, a standard or a reference circuit |
| Result wanted | schematic and simulation only, or also a board, which type, and a parts list |

Tubes, mains or more than 24 V: propose the low voltage or a certified isolated adapter.
Topic safety holds whatever the answer is.
'''

GUIDES['parts'] = '''\
# Parts: terminals in order a, b, c ...

The first letter of the id is the type. The keys of a part are always the letters a, b, c ... in the order
of the table, never the names in it: {"id":"T1","a":"plate","b":"grid","c":"cath","value":1}. A dual triode
uses a to i. Give exactly the terminals listed. `value` is required and,
unless noted, positive. Set `model` only where a list is given.

| id | Terminals | value | model |
|---|---|---|---|
| R C L | two ends | ohm, F, H | |
| V I | plus, minus | DC volts, amperes. Use 0 for a signal source | |
| P potentiometer | end, end, wiper | ohm. position 0 to 1: a to wiper is position x value | law linear, log, reverse-log |
| D | anode, cathode | 1 | silicon-signal, rectifier, schottky, germanium, led-red, led-green, led-orange, led-yellow, led-blue, led-white, led-infrared, zener-3v3 4v7 5v1 6v2 9v1 12v 15v 24v |
| Q | collector, base, emitter | 1 | 2n3904, 2n2222 (NPN), pnp, npn, germanium-pnp, germanium-npn |
| J | drain, gate, source | 1 | njf, pjf |
| M | drain, gate, source | 1 | nmos, pmos |
| U ideal op amp, no supply | + in, - in, out | gain, 100000 | |
| A dual op amp, DIP-8 order | out1, -in1, +in1, V-, +in2, -in2, out2, V+ | 100000 | tl072, or empty for an ideal one |
| A single op amp, DIP-8 order | nc, -in, +in, V-, nc, out, V+, nc (nc: a net of its own each) | 100000 | single-opamp |
| A quad op amp, DIP-14 order | out1, -in1, +in1, V+, +in2, -in2, out2, out3, -in3, +in3, V-, +in4, -in4, out4 | 100000 | quad-opamp |
| T triode, no heater | plate, grid, cathode | 1 | |
| H dual triode | p1, g1, k1, h1, h2, p2, g2, k2, heater tap | 1 | dual-triode |
| H pentode | plate, g1, g2, g3, cathode, h1, h2 (g3 on the same net as cathode) | 1 | pentode |
| F transformer | primary, primary, secondary, secondary | primary inductance, H | turns_ratio = secondary / primary, coupling, primary_ohms, secondary_ohms |
| S switch | spst: 2 contacts. spdt: common, b, c. dpdt, 3pdt: the same three for each pole. rotary4, rotary6, rotary12: common, then positions | contact resistance, 0.01 | the name. position under 0.5 joins common to b, otherwise c; a rotary goes from 0 (first) to 1 (last) |
| K connector | ts: tip, sleeve. trs: tip, ring, sleeve. xlr3: 1 shield, 2 hot, 3 cold. rca: signal, shield | 1 | ts, trs, ts-3.5, trs-3.5, trrs-3.5, xlr3, rca |
| N meter | plus, minus | internal ohm: voltmeter 10meg, ammeter 0.01 | voltmeter, ammeter, vu |
| Y loudspeaker | plus, minus | 1 | visaton-frs8, headphone-32 and others from list_components |
| G microphone | 1 shield, 2 hot, 3 cold; electret: output, ground | sound pressure, Pa | dynamic, condenser, electret, shure-sm58 |
| W VCA THAT 2180 | in, ec+, ec-, sym, v-, gnd, v+, out | 1 | that2180 |
| W LED driver LM3914 | the 18 pins in package order | 1 | lm3914 |
| W lm393 | out1, in1-, in1+, gnd, in2+, in2-, out2, vcc | 1 | lm393 |
| W lm311 | emit, in+, in-, v-, bal, strb, col, v+ | 1 | lm311 |
| W lm13700 | iabc1, diode1, in1+, in1-, out1, v-, bufin1, bufout1, bufout2, bufin2, v+, out2, in2-, in2+, diode2, iabc2 | 1 | lm13700 |
| W ne555 | gnd, trig, out, reset, cont, thres, disch, vcc | 1 | ne555 |
| W 7805 | in, gnd, out | 1 | 7805 |
| W 7905 | gnd, in, out | 1 | 7905 |
| W 78l05 | out, gnd, in | 1 | 78l05 |
| W lm317 | adj, out, in | 1 | lm317 |
| W lm337 | adj, in, out | 1 | lm337 |
| W tl431 | cathode, anode, ref | 1 | tl431 |
| W others | tlc555 as ne555, 7812 7815 7824 as 7805, 7912 7915 as 7905 | 1 | |

Rules that avoid most refusals:
- Unused op amp half: tie its output to its - input and its + input to the reference voltage.
- Every net needs a DC path to ground. After a coupling capacitor put a resistor to ground or bias.
- A connector carries no signal by itself: put the V source and the K jack on the same net.
- No loop made only of V sources and inductors.
- With a single supply make a half-supply bias with two resistors and a capacitor.
- LED: always a series resistor.

Missing part (a named tube, transistor or chip not listed): say so, use the nearest generic one, or
`import_spice_model` when the person gives a .model text. Never invent the numbers of a model.
THAT 2180: pin V- goes to the negative rail through a resistor, never straight to it or to ground:
R = (|V rail| - 2.85) / 2.4 mA, 5.1k at -15 V. Without it the chip draws tens of mA.

A 1N4148 has no typical values in its datasheet: use the model silicon-signal and say it is illustrative,
or import the maker's SPICE file. 2n3904, 2n2222 and lm3914 have built-in models.

`search_components` {"query":"zener"} looks up names. Tolerance and ratings are part fields:
tolerance (0.05), watts, volts, amps. A polarized capacitor is a C with polarized true: a is +.

Real part numbers, op amp models and integrated circuits from the component library: guide topic library.
'''

GUIDES['library'] = '''\
# Component library

Component library (real part numbers, data read from datasheets, not validated):
search_library* {"query":"2n3904","kind":"Q"}, get_library_component* {"component":ID}, then
use_library_component {"id":"Q1","component":ID}. It keeps the pinout for boards. Its answer says under
library.simulation whether a card of that device is used or a generic model: tell the person which.
For D Q J M and voltage-feedback A records, use missing_values and consult_only. A record with
missing values needs the known SI operating points at link time. Never use a rating or a guess
as a typical value. library.not_modelled lists omitted effects. An A part must match the channel count.
Comparators, the LM13700, timers, regulators and the TL431 are W parts with built-in
models: place the W, then link its record. Instrumentation amplifiers are reference data only.
Valves with fitted curves and speakers with their parameters link to T H D Y parts. Pickups, microphones,
cabinets, digital ICs, optocouplers and sensors are for consultation: consult_only says why.
Transformers link to F parts. Read missing_values from search_library or get_library_component.
For an F part, send only the missing keys in values: value (primary inductance in H), turns_ratio
(Ns/Np), primary_ohms and secondary_ohms (whole connected side in ohms). Ask the person for known
values for the connection the ratio describes. Never estimate from bandwidth or power. library.copied
names the provenance of each value and library.assumed reports calculated winding connections.
Core saturation, hysteresis and core losses are not simulated.

The person's own SPICE files: validate_spice_model, then import_spice_model on a D Q J M part, or on an X part
for a subcircuit (pins gives the order). Ask for included files; never invent a model.
A part the person describes: save_library_component {"record":{"id":"my-transformer",
"record_type":"device","kind":"F","category":"magnetics","name":"...","origin":"ai_mcp",
"electrical_characteristics":{"turns_ratio":{"typ":0.05,"unit":"1","provenance":"USER_MEASURED"}}}}
then use it the same way. Only these six fields are needed. Measurements give it its own body on the
boards and in 3D: "packages":[{"id":"body","shape":"film","mounting":"THT","body_mm":[13,5,11],
"pin_pitch_mm":10}]. body_mm is length, width, height. Shapes: axial, ceramic, film, electrolytic,
inductor, diode, to-92, to-18, to-220, transformer; mounting wire puts it off the board. A transistor
also needs "terminal_map":{"a":3,"b":2,"c":1} and "pinout_status":"documented". Every number has provenance:
MANUFACTURER_SPECIFIED (with source and locator), USER_MEASURED, ESTIMATED (with method) or UNKNOWN
(no number). SI units without prefixes. Never present a guess as data. remove_library_component
removes one of the person's own.
'''

GUIDES['analyses'] = '''\
# Analyses

`simulate` waits for the result; `start` returns a job for `job` {"job":ID}. Both take revision, mode,
probe (a net) and options. Use start when a run may take more than some seconds: circuits over 40 parts,
audio, imd, scope, hum_board. At most three jobs at once. One call at a time is enough for small circuits.

Always pass "source": the V or G that carries the signal. Without it the program guesses.

{"operation":"simulate","payload":{"revision":REV,"mode":"op","probe":"out","options":{"details":true}}}
{"operation":"calculate_gain","payload":{"revision":REV,"probe":"out","frequency":1000,"options":{"source":"V1"}}}
{"operation":"calculate_cutoff_frequency","payload":{"revision":REV,"probe":"out","options":{"source":"V1","start":1,"stop":1000000}}}
{"operation":"calculate_thd","payload":{"revision":REV,"probe":"out","options":{"source":"V1","amplitude":0.1,"frequency":1000}}}

| Question | mode or operation | Options besides source |
|---|---|---|
| Bias, currents, power at rest, transistor region | op | details true |
| Gain at one frequency | calculate_gain | frequency is a payload field |
| Frequency response | ac | start, stop, points_per_decade |
| Bandwidth | calculate_cutoff_frequency | as ac |
| Waveform, clipping, attack and release | tran | waveform sine, step, square, triangle, pulse, ramp, points; amplitude, offset, frequency, stop, maxstep; probes [nets] |
| Distortion | calculate_thd or fft | amplitude (peak V, default 1), frequency, warmup_cycles 1 to 384 |
| Intermodulation | imd | frequency1, frequency2 (whole Hz), amplitude |
| Noise, signal to noise | spectrum | amplitude, frequency; noise_report in the answer |
| Input, output impedance | impedance, zout | as ac |
| Compressor curve: threshold, knee, ratio | run_dynamic_transfer | min_dbv, max_dbv, step_db (dBV RMS); frequency; or view overlay with frequencies_hz (5), or view 3d with frequency_min_hz, frequency_max_hz, frequency_count; min_settle_s, max_settle_s |
| Transfer curve, clipping limits | dc | start, stop, steps (volts of the source) |
| Effect of a knob or value | family | part, values [2 to 12], analysis ac, dc or tran. For a pot use set_potentiometer_position and repeat |
| Tolerances | monte | tolerances {"R1":0.05,"Q1.bf":0.5,"A1.offset":0.006,"temperature":30}, steps, seed, metric |
| Which part matters most | sensitivity | parts, metric |
| Temperature | temperature | start, stop, steps |
| Margin before clipping | headroom | low, high (volts of the usable range), amplitude, waveform |
| Dissipation and supply current | power | amplitude, waveform, stop; load "R5" gives efficiency |
| Device curves and load line | curves | part |
| Formula of a small RLC circuit | symbolic | |
| Hum, audio | topics noise and audio | |

monte: each tolerance may be {"tolerance":0.05,"distribution":"uniform|normal|gaussian"} or
{"distribution":"empirical","values":[measured]}; method "worst" tries every corner (6 numbers at most).
Model numbers: D is rs n cjo bv; Q bf br is vaf; J vto beta idss lambda; M vto kp lambda. A tolerance does
not say its distribution: report the one used and the seed.

Reading the numbers:
- Gain is a ratio of voltages, V/Pa for a microphone. Amplitude is a peak value, not RMS.
- ac, gain and noise are linear around the bias point: they never show clipping. A wrong bias makes
  them meaningless, so read op first: is each active device conducting, is the output away from the rails?
- fft with cycle_drift above 0.001 has not settled: raise warmup_cycles (coupling capacitors, envelopes).
- The sweep of ac, cutoff and impedance needs stop well above start, at least a decade.
- tran starts from the DC point; stop / maxstep at most 100000 and 16 steps per cycle.
- An "ideal" result (0 % THD, no noise) usually comes from an ideal part, not from a good design.
- Measure controls at both ends and in the middle, switches in every position.
- "did not converge": try a smaller maxstep, then look for ideal parts, missing resistances, floating nets.

run_dynamic_transfer is a job: follow it with job until done. A point marked unsettled or no_convergence is
a gap, not a value: raise max_settle_s. Report not_determinable as such.
Choose levels for the source, in dBV RMS: microphone -70 to -20, guitar pickup -40 to 0, line -30 to +10,
step 2 to 5. threshold is the input level where the gain starts to fall, knee the width of the bend,
ratio the input change over the output change above the knee (4 means 4:1). range_end_dbv, when set, is
the input level above which the compression stops and the output follows the input again: threshold and
ratio describe the region below it. When they are not determinable, reason says why (unsettled_points,
too_few_points, starts_low, ends_high, irregular): say so and change the range, step or settling time.
The shape of each circuit type to test: guide topic templates.

After a change repeat the tests it can affect. compare_simulations takes two finished jobs a and b.
'''

GUIDES['templates'] = '''\
# Analysis templates

Run op first, then these in order. Report measured numbers with level, frequency and load.

Preamplifier: ac 10 Hz to 100 kHz (gain, -3 dB points); impedance (input) and zout; calculate_thd at the
nominal level and 6 dB above; headroom; spectrum for noise and signal to noise. Test each gain setting.

Compressor or limiter: ac below threshold; run_dynamic_transfer (threshold, knee, ratio) at each setting;
tran with a stepped amplitude (points) for attack and release; calculate_thd above and below threshold;
spectrum for noise; power.

Filter or equaliser: ac with stop at least ten times the highest corner; calculate_cutoff_frequency;
family over each control at minimum, middle, maximum; monte on the parts that set the corner.

Distortion or overdrive: ac; tran to see the waveform at guitar levels (peak 0.05, 0.1, 0.3 V); fft for the
harmonics at those levels; dc for the clipping curve; imd when asked; power.

Power supply: op with details; power; tran long enough to settle, to read ripple on each rail at full load;
a load step with points; temperature; check the ratings and dissipation of regulators and capacitors.
'''

GUIDES['view'] = '''\
# View: let the person follow the work

The person sees the schematic change at each transaction. They do not see your messages in the window,
nor the results of the analyses you run until you show them.

- `set_agent_activity` {"working":true,"step":"Checking the bias","index":3,"total":5} at each step: one short
  line, at most 80 characters, in the person's language. index and total are optional. {"working":false} at
  the end removes it.
- Before testing a stage: `highlight_signal_path` {"revision":REV,"probe":"out","source":"V1"}, or
  `highlight_component` {"revision":REV,"id":"Q1"}, or `highlight_net` {"revision":REV,"net":"out"}.
  Rewiring clears a highlight.
- `show_operating_point` {"revision":REV} makes the editor run and show its own DC analysis.
- External analyses show their latest result or failure in the AI analysis panel while access is on,
  even in Read only. Background jobs appear when they finish, without a polling or presentation call.
  The panel leaves open dialogs and the editor's selected probe alone. Another revision needs a fresh result.
- To enlarge a plot on request, call `show_plot` {"revision":REV,"job":JOB}. Use the `job` from the
  analysis answer, on the same revision. Hum, scope and symbolic results appear in the automatic panel.
  Without job, the command enlarges the last result of the editor.
- `open_view` {"revision":REV,"view":"schematic"} opens a workspace: schematic, simulation, breadboard,
  perfboard, stripboard, turretboard, assembly. A board must exist first. Open the board you have just laid
  out; do not switch while the person is working in another view.
- The tool `enable_live_simulation` {"revision":REV,"modes":["op","ac"]} makes the editor repeat those
  analyses after each change. It is saved in the project: only if the person wants live plots.
  Modes: op ac dc tran fft impedance zout power energy headroom audio; [] turns it off.
- `show_equations` {"revision":REV} opens the symbolic analysis, for small RLC circuits only.
- `set_presentation_mode` changes the window to full screen: only if the person asks.

Say in the chat, in a few words, which block you are about to build and which test you are running. One
line for each is enough. Do not undo what the person moves or edits while you work.

Not available to a client: theme, language, panel sizes, menus, the oscilloscope window. For these tell
the person what to press.
'''

GUIDES['safety'] = '''\
# Safety: mains, tubes and more than 24 V

What the program knows: ideal voltages in a simulation. It knows nothing about insulation, creepage,
fuses, earth, heat or workmanship. Never write that a circuit is safe, ready to build or certified.

Request that names the wall socket (220, 230, 120 V):
- Read "12 V plugged into the wall" as a bought, certified, isolated 12 V DC adapter. Draw the 12 V DC
  source and stop there. Do not draw the mains side.
- If the circuit needs more, say it before building: a certified isolated supply made by others, and a
  person competent with high voltage. Do not give steps to wire the mains, defeat the protective earth,
  or work on a live chassis. Never propose a supply without isolation (capacitor dropper,
  autotransformer, live chassis).
- A mains winding may be simulated to study hum or a rectifier: draw the isolated secondary as a V
  source, and say it is for study.

Tubes:
- The generic triode follows Ip = value x 0.001 x (Vgk + Vpk / 100)^1.5, mu 100, no grid current. It is
  not a 12AX7. It fits stages at 150 to 300 V in outline. With 12 V on the plate the numbers are only
  indicative: say so, and that a real tube there must be measured.
- 12 V plate supply: keep the plate load high (100k to 470k), little or no cathode bias, small input
  signals, and expect low gain and output. It avoids lethal voltage. Prefer it when the person says 12 V.
- 200 to 300 V plate supply: the usual tube sound with a generic model, and lethal. Use it only if the
  person asked for it or accepts it. Capacitors stay charged after switching off.
- Heaters: type H has heater pins. In a dual triode h1 to h2 is 12.6 V, or h1 with h2 to the tap is
  6.3 V. On type T say that the heater is not drawn.

Above 24 V, or with any tube, the program shows a hazard banner and refuses a breadboard. Do not look
for a way around it, for example by hiding the supply or splitting the project.

Closing note for such circuits, in the person's language: this is a simulation for study; the voltages
present; what a competent person must check before power is applied.
'''

GUIDES['boards'] = '''\
# Boards: from schematic to layout

Tools of their own, payload with revision and usually kind: breadboard, perfboard, stripboard or
turretboard. Finish and test the schematic first. A later change of parts makes the layout stale.

1. `generate_breadboard_layout` {"revision":REV,"size":830} (or perfboard, stripboard, turretboard with
   rows and cols). Places and wires every part. It can take tens of seconds.
2. `validate_physical_layout` and `compare_physical_and_schematic` {"revision":REV,"kind":"breadboard"}:
   both must pass before you call the layout correct.
3. `generate_bill_of_materials`, `generate_assembly_instructions`, `export_physical_layout`.

Tubes, mains and more than 24 V are refused on a breadboard. Use turretboard for tubes.
To improve: `optimize_board_layout`; to move by hand: `move_component` with id and hole, after
`lock_component_position` on what must stay. `get_component_footprint` {"revision":REV,"id":"R1"}
gives the package of one part; `list_physical_packages` is very long, avoid it.
`propose_board_cut`, then `apply_board_cut` with its keep and confirm true, trims a board.
Ask before `apply_topology`: it rewrites the schematic from the board.

A valid layout means that the connections match. It says nothing about mechanical fit or safety.
'''

GUIDES['noise'] = '''\
# Noise and hum

Noise without mains: mode spectrum with source, amplitude and frequency. Read noise_report: snr_db,
thd_percent, parts (who makes the noise) and silent (parts whose model makes none, so the figure is
optimistic).

{"operation":"simulate","payload":{"revision":REV,"mode":"spectrum","probe":"out","options":{"source":"V1","amplitude":0.1,"frequency":1000}}}

Hum: mode hum. The supply winding must be a V source other than the signal, named in mains.

{"operation":"simulate","payload":{"revision":REV,"mode":"hum","probe":"out","options":{"frequency":50,"mains":{"V2":{"rms":9}},"terminals":{"V1.b":"star","V2.b":"star","R2.b":"star","R4.b":"star","R5.b":"star"},"reference":"star","signal":{"source":"V1","amplitude":0.1}}}}

V2 above stands for the transformer winding before a rectifier, not for a DC supply. A circuit on a
battery has no mains: use pickups or cables for what stands near it. terminals gives a ground point name
to every terminal on net 0 (the error lists those you forgot) and reference is the one the output is
measured from. One name for all means ideal ground wiring; wires between names describe a real one.
Options: grid {"region":"europe","quality":"typical"}, wires, cables, chassis, transformers, heater,
without [effects to leave out]. Read hum_V, hum_dB and causes, and trust a cause only if resolved is true.

hum_advice, same options: tries corrections and gives ideas and together. real: output over time, ideal
and with disturbances. hum_board: hum caused by part positions; options kind, mains, search true; run it
with start, then apply_layout with the job.

None of these suggestions may touch the protective earth.
'''

GUIDES['audio'] = '''\
# Audio: listen through the circuit

`load_audio` {"revision":REV,"wav":BASE64,"options":{"amplitude":0.1,"source":"V1"}} attaches a WAV (mono or
stereo, at most 48000 frames, about one second). amplitude is the peak voltage of full scale.
`simulate_audio` {"revision":REV,"probe":"out"} returns a job; it can take a minute or more.
`export_audio` {"job":ID,"signal":"wet"} gives the WAV: wet and dry share one volume, raw holds volts.
`compare_audio` {"a":JOB,"b":JOB} compares levels.

The person can listen in the program: tell them to open Signal Lab. Base64 audio fills your context, so
fetch it only if you can write it to a file.
'''

TOPICS = tuple(GUIDES)

GUIDE_TOOL = ('How to use TAPE Circuit Lab. Read topic start before the first edit, questions before a new '
              'circuit (what to ask the person), then only what the '
              'task needs: parts (terminals and models of every component), library (real part numbers and '
              'components of the person), analyses (which test answers '
              'which question, with options), templates (test plans per circuit type), view (what the person sees), safety (mains, tubes, more '
              'than 24 V), boards, noise, audio.')

CIRCUIT_TOOL = '''\
Read, edit, simulate and show the circuit open in TAPE Circuit Lab. First time: read guide topic start.
Before a new circuit ask the person the design questions of guide topic questions, up to 10 if the request is vague.
Returns status (200 is success) and data. Every payload needs revision, from state or the previous
edit, except where marked *.

Read: state* schema* list* history* library* list_components* search_components* (query) check
validate_circuit netlist.
Edit: transaction (edits), set_component_value (id, value), set_component_parameter (id, name, value),
auto_layout, undo, redo. set_area (name, parts), list_areas*, remove_area (name).
Whole draft: create_project, open_project (name), example (name), save_project (name).
Measure: simulate or start (mode, probe, options), job* (job), cancel* (job), calculate_gain,
calculate_thd, calculate_cutoff_frequency, calculate_impedance (probe, options), get_node_voltage (node),
get_component_current, get_component_power (id).
Modes: op ac tran dc noise fft imd spectrum scope impedance zout power headroom family curves parameter
monte sensitivity temperature symbolic hum hum_advice real hum_board audio; options in guide analyses.
Show the person: set_agent_activity* (working, step, index, total), highlight_component (id), highlight_net (net),
highlight_signal_path (probe, source), show_operating_point, show_plot (job), open_view (view), show_equations.
Library: search_library* (query, kind), get_library_component* (component), use_library_component
(id, component, values), save_library_component* (record), remove_library_component* (component).
Files: import_netlist (text), import_spice_model, export, load_audio, simulate_audio, export_audio*.

create_project, open_project, example, import, import_netlist and replace discard the current draft: save
it first. 409 means that the person or another client changed the draft: read state and redo your edit.
detail brief (default) thins long results; full returns everything and can be very large.
'''

DESIGN_PROMPT = '''\
Design this circuit in TAPE Circuit Lab, test it and tell me the measured results: {request}

Read the guide topics start and questions, ask me the design questions and wait for my answers. Before
building read parts and analyses, and safety if it involves tubes, the mains or
more than 24 V.'''


def guide(topic):
    if topic not in GUIDES:
        raise ValueError('Topics: ' + ', '.join(TOPICS))
    return GUIDES[topic]
