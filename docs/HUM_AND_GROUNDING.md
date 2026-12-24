# Hum, grounds, chassis and distances

Italian original: [HUM_AND_GROUNDING.it.md](HUM_AND_GROUNDING.it.md).

State (23 December 2026): stages **1** (grounds, chassis and earth), **2**
(cables), **3** (transformers and real mains) and **4** (guided comparison) have
the calculation engine and the **Hum and grounding** window. Stage 5 (comparison
with real measurements) is **optional and future**: for now the program stays in
simulation. Chapter 5 of the tutorial and the **Guide** button of the window
explain every setting on two ready examples.
It comes from the remark of a technician who works with high voltage: hum depends
on how the chassis are connected to each other, to ground and to earth, and on
the distances between transformers, chassis and cables.

## Why the plain simulation does not see it

- Ground is one ideal point (node `0`): every ground wire has zero resistance, so
  a star, a bus or random connections give the same result.
- Signal ground, chassis and protective earth are not distinguished.
- Positions and lengths serve assembly and do not enter the simulation.
- A time-domain simulation varies a single source: mains and signal cannot be
  present together.

## Three different things called "ground"

| Name | What it is | Rule |
|---|---|---|
| Signal ground | return of the circuit currents, made of real wires | every run has resistance and inductance |
| Chassis | metal enclosure, screen | not used as a return wire; one joining point with signal ground, normally near the input |
| Protective earth (PE) | safety conductor of the mains | **always** connected to the metal chassis, with its own screw |

Hum is fought between signal ground and chassis, never by removing the earth.

## Where hum comes from

| Cause | What matters | Model |
|---|---|---|
| 1. Common impedance | charging pulses of the smoothing capacitor passing through a ground wire also used by the signal | each wire run: R = ρ·length/cross-section, plus inductance |
| 2. Ground loop | two ground paths: several chassis points, or two earthed devices joined by a cable | potential difference between earths, shield resistance, voltage induced in the loop area |
| 3. Transformer field | distance, orientation, area of the loop that picks it up | magnetic dipole: voltage = 2πf·B·area; B falls with the cube of distance |
| 4. Capacitance between cables | heaters, mains and anodes near grid wires | capacitance between parallel wires; the impedance of the receiving node counts |
| 5. Heater current | twisted or open pair, distance from the grid | mutual inductance between the two loops |
| 6. Supply ripple | filter, load, rejection of the stage | time-domain simulation with the mains on |

Causes 1 and 6 produce mainly 100 Hz and multiples (full-wave rectifier, 50 Hz
mains); causes 3, 4 and 5 mainly 50 Hz. The frequency therefore helps to
recognise the cause.

## Checks already made on the models

Minimal circuits solved with ngspice. They are examples, not predictions for a
real device.

| Case | Result |
|---|---|
| Charging current (0.52 A peak) through 5 cm of 0.5 mm² wire between input and cathode | 298 µV peak at 100 Hz on the input |
| Same parts and wire, but the rectifier loop closed on the capacitor | below 0.01 µV |
| Two earthed devices, 50 mV between earths, 0.1 Ω on the earth conductors, 3 m of cable with a 47.6 Ω/km shield | 29 mV on the input |
| As above, with 10 Ω between signal ground and chassis (earth always connected) | 0.7 mV |
| 6.3 V 50 Hz wire running 10 cm parallel to a grid wire, 10 mm away | 0.86 mV across 470 kΩ; 0.018 mV across 10 kΩ |
| 10 µT field at 10 cm on a 50 × 20 mm loop | 2.9 µV; at 20 cm 0.39 µV (−18 dB) |
| The same transformer turned by 90° | cancels, in the ideal case of perfect symmetry |
| Untwisted heater pair at 1.5 A, 5 mm from a 10 mm loop 10 cm long | 2.0 µV; 10.4 µV with a single wire |

The ground-loop and capacitance rows agree with the closed formula. The field
rows are numerical integrals, not ngspice simulations; the point-dipole formula
differs by 2 % at 20 cm and by 29 % at 5 cm, so close up the integral over the
loop is needed.

## What the program has to know

**Schematic:** unchanged. Node `0` is split into physical runs only in the hum
simulation.

**Assembly (new):**

- One or more chassis: dimensions, material, connection to earth and to each
  other.
- Position and rotation on the chassis of transformers, tubes, inductors and
  sockets. The ones in the 3D view are decorative: here they become editable
  data.
- Ground points and the wires between them: length and cross-section.
- Joining point or points between signal ground and chassis: direct, resistor
  with capacitor, or none.
- Cables: route, cross-section, distance from the chassis, twisted or shielded,
  and at which end the shield is connected.
- Mains: voltage, 50 or 60 Hz.
- Other connected devices: with or without earth, connecting cable, voltage
  between earths.

**Data the program cannot invent:** stray field of the transformer at a known
distance, voltage between earths, shield resistance. Without the field, the
program compares two layouts in dB but gives no microvolts. Without the other
data, it says the cause was not computed: it does not count it as zero.

## Calculation

1. Time-domain simulation with the mains on, until steady state: currents and
   voltages at 50, 100, 150 Hz and multiples.
2. The parasitic elements are added to the netlist: R and L of the ground runs,
   capacitance between cables, mutual inductances, induced voltages.
3. The hum at the output is computed with the input closed on its source.
4. It is repeated removing one cause at a time, to say how much each weighs.
   Causes add with their phase: they can also partly cancel.

**Result:** hum at the output in mV and in dB relative to the signal, spectrum,
ranking of the causes, wire run or pair of objects responsible. Then the "before
and after" comparison when a transformer is moved, the ground point changes or a
cable is twisted, with the critical connections highlighted in 3D.

## Safety

- A mains-powered metal chassis without earth is a blocking error, never a
  suggestion, even if the computed hum falls.
- The program proposes changes only between signal ground and chassis. That
  connection must carry the fault current according to the applicable standard:
  a single 10 Ω resistor is not enough to show it.
- Moving cables apart for hum does not replace insulation distances.
- The hazard warning stays.

## Limits to declare

- A steel chassis, saturated laminations and eddy currents bend the field: the
  dipole in air is an estimate. The uncertainty has to be measured on a real
  build before it can be declared.
- The model is more reliable when comparing two layouts than in absolute value.
- Radio interference, arcing, microphonic tubes and faulty solder joints are not
  included.

## Stage 1: what the program does

- Keeps mains and signal on together. Hum is measured with the signal off, after
  two consecutive windows of 10 periods agree.
- Takes the ground wires from the turret board or the perfboard (straight line,
  cross-section chosen by the user), or compares star and chain.
- Separates supply ripple, shared wires and earth loop. The three parts, added
  with phase, give the total. It tries removing, one at a time, the sixteen wires
  with the largest drop.
- Declares its own numerical error and does not blame a cause that does not
  exceed it three times over.
- Refuses a mains-powered metal chassis without earth.

Approximations: chassis without internal resistance, inductance of the straight
wire without its return, joints and solder without resistance, sinusoidal voltage
between earths. Breadboard and stripboard are not read here: their tracks enter
the calculation of positions, below.

## Stage 2: what the program does

- You give a stretch where the wire reaching a terminal runs beside the heaters
  or another wire of the circuit: length, distance, return, optional height above
  the chassis and shield.
- **Capacitance:** full matrix between the two wires and the two returns, with
  the chassis as a metal plane. It goes into the netlist, so the true impedance
  of the receiving node counts.
- **Induced voltage:** mutual inductance between the two loops, with the finite
  length. For heaters the stated current is used, for a circuit wire the
  simulated current, pulses included.
- Twisted pair, centre tap, two 100 Ω resistors, one wire to ground.
- The result adds the two causes to the ranking and states the total hum without
  each stretch.

| Check | Difference |
|---|---|
| Capacitance of two wires, exact formula | 0.05 % at 25 radii of spacing, 1.5 % at 6 radii, 12 % at 3 radii |
| Capacitance of four wires, independent numerical calculation, with and without chassis | up to 5 % |
| Mutual inductance, finite-wire formula against flux computed separately | below 0.001 % |
| Twisted pair, direct double integral | below 0.01 % |
| Voltage on a 320 kΩ node, hand calculation | below 0.5 % |

Example: two-tube amplifier with a 47 kΩ source, first grid wire running beside
for 10 cm at 10 mm.

| Beside the grid | Hum at the output |
|---|---|
| no wire | 2.29 mV |
| heaters with one wire grounded | 2.48 mV |
| heaters with centre tap, twisted | 2.29 mV |
| 200 V winding wire | 31.8 mV |
| the same, with shielded cable | 2.29 mV |

Approximations: straight parallel wires at the same height, in air. Insulation
raises the capacitance and is not included. The shield is perfect and connected
at one end only. One stretch does not affect the others. The reaction on the
disturbing wire is neglected.

## Positions on the board: what the program does

- Reads the true positions of parts, tracks, jumpers and wires on breadboard,
  perfboard, stripboard and turret board.
- Computes three effects: capacitance between all nodes, copper resistance,
  voltage induced between the current paths. Mains voltages and currents and the
  circuit response come from ngspice.
- Lists the node pairs that are too close, the most harmful first.
- Searches for better positions: moves, rotates and swaps parts, redoes the
  connections and discards every invalid board. Locked parts do not move. The
  turret board may get longer, if the user allows it.
- The search lowers the **worst case**, the disturbances added without
  cancellation. A minimum due to two disturbances that cancel would not hold on a
  real build.
- A connected AI uses the same commands: `hum_board` and `apply_layout`
  ([MCP.md](MCP.md)).

| Check | Difference |
|---|---|
| Linear circuit, every wire written in ngspice with all couplings, four boards | up to 0.25 % |
| Two-tube amplifier, capacitance, time-domain simulation | 0.5 % perfboard, 2.2 % turret |
| Capacitance between two wires, exact formula | within 2 % |

The first check verifies the fast method, not the geometry: it uses the same
capacitance and inductance matrices.

Example: same amplifier, 47 kΩ source. The supply alone gives 2.29 mV. Search of
10 seconds.

| Board | Hum before | Hum after | Worst case, before → after |
|---|---|---|---|
| Perfboard | 7.14 mV | 2.29 mV | 9.06 → 0.24 mV |
| Stripboard | 20.5 mV | 2.28 mV | 33.8 → 0.64 mV |
| Turret, longer | 5.42 mV | 2.28 mV | 37.3 → 0.64 mV |

"Before" is the automatic layout, which ignores hum. The result changes with the
length of the search and is not the absolute minimum.

Approximations: straight wires, in air; no insulating material or board support.
On a breadboard the true capacitance is larger. Parts on the chassis and their
wires are not included. The search does not replace the check of insulation
distances.

## Stage 3: transformers, real mains and switches

**Mains.** A 9 V circuit on a battery and one connected to the house mains are
different cases. You choose battery or mains, then the installation:

| Installation | Nominal | "Disturbed" quality |
|---|---|---|
| Italy and Europe | 230 V, 50 Hz | +10 %, distortion 7.8 % |
| USA and Canada | 120 V, 60 Hz | +5 %, distortion 7.8 % |

The "domestic" quality has nominal voltage, 3 % distortion and slight
fluctuation. These are **examples** within published limits, not the measurement
of an installation. Limits used: EN 50160 (±10 %, total distortion below 8 %,
3rd 5 %, 5th 6 %, 7th 5 %, 9th 1.5 %, 11th 3.5 %, 13th 3 %), ANSI C84.1
(114–126 V), IEEE 519 (5 % per harmonic, 8 % total). The harmonics flatten the
crest, as household rectifiers do. A foreign tone can be added.

**Transformers.** Each is a loop in air with position, axis and radius. Its
strength comes from **a measured value** on the axis: the program does not invent
it. Without a measurement the result holds for 1 µT and serves only for
comparisons. The field induces a voltage in the stated loops and, on the board,
in all connections. The result says which axis direction disturbs least.

**Switches.** "Consider real conditions" turns everything on or off. Each effect
then has its own switch. In the analysis panel, "Real conditions" makes TRAN
draw the ideal and the real output together.

| Check | Difference |
|---|---|
| Potential of the loop, elliptic integrals | up to 0.2 % |
| Flux in a loop, line and surface integrals | 0.1 % |
| Double distance, cube law | 2 % |
| Loop in a divider, hand calculation | 0.1 % |
| Four boards in a field, every connection written in ngspice | 0.5 % |

Approximations: no steel chassis, screens or eddy currents; the field follows the
mains voltage and not the rectifier current pulses. Radio interference, arcing
and spikes are not included. The foreign tone is moved to the nearest line that
can be told apart from the harmonics, a few hertz away. Tone and fluctuation do
not enter the position search.

## Stage 4: guided comparison

- **What to change.** The program tries each possible correction in simulation,
  one at a time: star ground, 2.5 mm² ground wires, 10 Ω and 100 nF between
  ground and chassis, twisted or centre-tapped heaters, shielded or more distant
  cable, transformer turned or moved by 100 mm, doubled filter capacitor.
- **The best together.** It adds the useful corrections one after another and
  keeps only those that still lower the hum by more than 2 %. If part of the
  reduction comes from causes that cancel, it says so.
- **Before and after.** Each cause shows both values. The comparison stays fixed
  until the user chooses another.
- **In 3D.** Orange where hum enters, red where it comes from; transformers
  appear at the entered position.
- The protective earth is never changed. The capacitor stays a suggestion,
  because it changes the schematic and the peaks in the rectifier.

| Check | Difference |
|---|---|
| Star, thicker wires and capacitor, against changes made by hand | 0.1 % |
| Proposed options, recomputed from scratch | 0.1 % |
| Double capacitor, half the ripple | within 6 % |
| 10 Ω between ground and chassis, divider by hand | within 10 % |

Example, two-tube amplifier:

| Situation | Correction chosen | Hum before | After |
|---|---|---|---|
| Two earthed devices, 20 mV between earths | 10 Ω between ground and chassis | 217 mV | 7.6 mV |
| Grid wire beside a 200 V winding | shielded cable | 3.00 mV | 2.29 mV |

Only corrections of things already described in the window are tried. The search
does not try all combinations. Positions on the board have their own separate
search.

## Stages

| Stage | Content | Accepted when |
|---|---|---|
| 1. Grounds, chassis and earth | mains always on, ground runs, chassis, ground–chassis joint, several devices (causes 1, 2 without field, 6) | ngspice agrees with hand solutions; star and bus give different and justified values; chassis without earth is blocked |
| 2. Cables | routes, capacitance, heaters, shields (4, 5) | agrees with the parallel-wire formulas and with an independent integral |
| 3. Transformers | position, rotation, field (3 and part of 2) | behaviour with distance and angle against an independent integral |
| 4. Guided comparison | ranking of causes, before and after, highlight in 3D | tried in the app on a complete amplifier |
| 5. Calibration (optional, future) | comparison with measurements on a real device | difference measured and written in the limits |

Stage 1 comes first: it covers the technician's main remark, needs only wire
lengths and cross-sections and also applies at low voltage, on every board. One
cannot start from the transformer field without first having true positions on
the chassis.

## Sources

- Merlin Blencowe, *Designing Valve Guitar Amplifiers*, ch. 14 "Layout and
  Grounding", <http://www.valvewizard.co.uk/Grounding.pdf>: rectifier loop as a
  closed block, chassis not used as ground, single joint near the input,
  separate protective earth, transformer axes at 90°, twisted heaters.
- Rob Maher, *Principles of Audio System Grounding and Signal Integrity*, Montana
  State University,
  <https://nios.montana.edu/rmaher/eele217_fl19/Grounding%20for%20audio.pdf>:
  the protective earth is never removed; shield resistance (Belden 8451:
  47.6 Ω/km).
- EN 50160, general characteristics: Siemens, *Influence of modern technology on
  harmonics in the distribution grid*, table 1. Per-harmonic limits: Schneider
  Electric PM8000 technical note and A. Eberle, *Study on Harmonics and Quality
  of Power in Western Europe*
- ANSI C84.1, service voltages: LADWP, *Power quality standards and guidelines*,
  <https://ladwp.com/who-we-are/power-system/power-quality/standards-guidelines>
- IEEE 519-2022, table 1, from a secondary source:
  <https://powerquality.blog/2023/06/01/power-quality-ieee-519-2022/>
