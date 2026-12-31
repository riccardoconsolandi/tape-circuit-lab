# Component library and teaching circuits

All circuits in [examples/teaching](../examples/teaching) are original educational
topologies. Load them using the example name or pass the JSON as the circuit
in a revision-checked replace operation. Select node out. A result includes
the generated deck, SHA-256 and ngspice log. All model names are case insensitive.

## Audio and tube examples of specification section 19

Source: `backend/app/classics.py`. The topologies are the usual textbook ones.
**Every value is illustrative**, chosen for this project; none is taken from a
schematic or a datasheet of a commercial unit, and a "style" name says which
family of sounds is meant, not that the circuit is a copy. Schematics of real
pedals differ. Probe `out`. References are calculated in
`backend/tests/test_demos.py` without the simulator.

| Example | What it shows | Equations and reference check | Limits |
|---|---|---|---|
| `germanium_fuzz` | PNP feedback pair on −9 V, positive ground | Q1: Vbe ≈ Vt ln(Ic/Is); Q2: Ie = Ic (β+1)/β, β = 80 | Generic germanium set: no leakage, no temperature drift, the two things that change real units most |
| `big_muff` | Booster, two stages with diodes in feedback, tone blend, recovery | Kirchhoff on each stage; the diode pairs hold one junction drop | Reduced transistor and diode sets |
| `rat` | Op amp gain with a variable feedback resistor, diodes to ground, low-pass | Gain = 1 + Zf/Zg, Zf = P1 ∥ C2, Zg = R2 + C3, after the input high-pass C1 R1 | Ideal op amps: no slew rate or bandwidth limit, both of which shape a real unit |
| `baxandall` | Feedback bass and treble control | Nodal equations; both pots at centre give −1 at every frequency by symmetry | Ideal op amp, linear pots |
| `triode_load_line` | Common-cathode stage for the **Device curves** analysis | Ip = 0.001 (Vgk + Vpk/100)^1.5 and Ip = (V2 − Vpk)/(R1 + R2) | Generic triode, no grid current |
| `single_ended` | Triode, output transformer, 8 Ω load | Bias from the triode law; gain = μ Z/(rp + Rpri + Z) · n · k · RL/(RL + Rsec) | Generic triode and transformer: no core saturation, no capacitances, no output power claim |

`triode_load_line` and `single_ended` run on 250 V: a real build is lethal.

## Pin order and value

| ID | Pins a, b, c in order | SI value | Fidelity |
|---|---|---|---|
| R, L, C | first, second | Ω, H, F | Ideal lumped |
| V, I | positive, negative | V, A | Ideal independent source, positive current from a to b |
| P | end, end, wiper | Ω total | Two ideal resistors. Segment a–c is position × value. Both segments have a 1 µΩ minimum |
| D | anode, cathode | parallel multiplier | ngspice d |
| Q | collector, base, emitter | parallel multiplier | npn or pnp, also reduced teaching sets below |
| J | drain, gate, source | parallel multiplier | njf or pjf |
| M | drain, gate, source | parallel multiplier | nmos or pmos, bulk tied to source |
| U | + input, − input, output | open-loop voltage gain | Ideal VCVS, output referred to ground, no rails, pole, slew rate or saturation |
| T | plate, grid, cathode | parallel multiplier | Generated idealized triode subcircuit |
| X | first, second, third | fixed at 1 | User-supplied restricted linear subcircuit |
| Y | plus, minus | fixed at 1 | Moving-coil loudspeaker in free air, see below |
| G | XLR 1 shield, 2 hot, 3 cold; electret: output, ground | sound pressure, Pa | Microphone, see below |
| N | plus, minus | internal resistance, Ω | Voltmeter, ammeter or VU meter: a resistor whose reading is reported |
| K | jack: tip, (ring), sleeve; XLR: 1, 2, 3 | fixed at 1 | Terminals only, no contact resistance or capacitance |

A microphone, if there is one, is the signal drive. Otherwise the first independent source is. AC excitation is one SI
unit, transient is a step at 1 µs and other sources are held at DC. Current
mode reports the signed current entering the first voltage drive. Impedance
reports its differential driving-point impedance from −1/I, with the unit AC
voltage imposed across a and b. Both ignore the voltage probe location. Noise
reports output voltage density in V/√Hz. These three modes and DC sweep require
a voltage drive. Parameter, temperature and Monte Carlo results are **DC**
probe voltages. Varying an ideal capacitor at DC gives no change. Monte Carlo
varies one selected component uniformly over ±tolerance with seed 42 by default.
The exported ensemble deck corresponds to the last trial. Use values and
trial_hashes to reconstruct and verify each trial.

The generic triode uses Ipk = 0.001 × value × max(Vgk + Vpk / 100, 0)^(3/2)
in amperes, voltages in volts. This illustrative space-charge law applies to
positive plate bias and nonpositive grid bias. It omits grid current,
capacitance, heater effects and reverse operation. Its constants define a
teaching exercise. No commercial tube is implied.

## Integrated circuits and selectors

These models are written for this program from typical datasheet figures. They are not vendor SPICE models and were not compared with measurements of real parts.

| Name | Part id | Terminals a, b, c, … | What it reproduces | What it leaves out |
| --- | --- | --- | --- | --- |
| `tl072` | `A`, value is the gain field of the dual op amp | OUT1, -IN1, +IN1, V-, +IN2, -IN2, OUT2, V+ | gain, 5.25 MHz GBW, 20 V/µs slew, 26 mA limit, output swing, voltage noise, supply current | offset, input current, common mode limits, phase reversal |
| `that2180` | `W`, value 1 | IN, EC+, EC-, SYM, V-, GND, V+, OUT | 6.1 mV/dB control law, current input and output, 2.4 mA limit, output noise | distortion, symmetry trim (SYM), temperature |
| `lm3914` | `W`, value 1 | LED1, V-, V+, RLO, SIG, RHI, REF OUT, REF ADJ, MODE, LED10 … LED2 | 1.28 V reference, ten step divider, LED current, bar or dot mode | cascading, overlap between LEDs |
| `rotary4`, `rotary6`, `rotary12` | `S` | common, then the ways | one closed way, chosen by `position` from 0 to 1 | contact bounce, make before break |

- The THAT 2180 needs at least 4 V on each side of its ground. On a single 9 V supply it needs a virtual ground at half supply, and about 680 Ω in series with V-.
- Texas Instruments lists the LM3914 as no longer in production.
- Sources: [TL07x](https://www.ti.com/lit/gpn/tl072), [THAT 2180](https://thatcorp.com/datashts/THAT_2180-Series_Datasheet.pdf), [LM3914](https://www.ti.com/lit/gpn/lm3914).

## Polarized capacitors

A capacitor with `polarized: true` has its positive terminal in `a` and its negative terminal in `b`. The schematic draws the plus sign and a curved negative plate. The electrical check and the operating point warn when `a` is below `b` in DC. A signal that swings below zero is not checked, and voltage rating and leakage are screened only on a board. Projects without the field are unchanged: their capacitors stay non-polarized until you say otherwise.

The `2n2222` model now gets the PN2222A by default (pins 1, 2, 3 are emitter, base, collector). The onsemi P2N2222A has the mirrored order and can be chosen as package. Check which one you hold before soldering.

## Component records

`library/components` holds records of real part numbers: ratings, characteristics, package drawings and pinouts copied by hand from datasheets, with a link and a page for each source. The format is `library/component.schema.json`. Only records whose datasheet was read and that have a body drawing (and, for transistors and diodes, a documented pinout) are shipped. None is validated against a real part, and the transcription was not checked a second time.

- A linked part keeps its own copy of the pinout, values and simulation card, so the project opens without the library.
- Shipped diodes and discrete transistors with sufficient operating points get a numerical card through the existing SPICE whitelist. A record requiring data exposes `consult_only` and `missing_values`. It can link once those values are supplied in SI units. Devices whose topology or documented points cannot be represented stay available for consultation.
- A single, dual or quad voltage-feedback op amp uses the existing TL072 circuit structure with the given DC gain, gain–bandwidth product, slew rate and output headroom. New links requiring input use an ideal output when impedance is absent and omit noise, supply current and other secondary effects when unavailable. The 88 previously supported op-amp cards retain their original assumptions, reported in `assumed`. Offset and compensation pins do not affect the simulation.
- Comparators (LM393, LM311), the LM13700, the NE555 and TLC555, 78xx, 79xx, 78L05, LM317, LM337 and the TL431 are built-in integrated circuits (`backend/app/chips.py`), each with the pins of its package, its limits in the catalog and reference tests. They add no noise and have no thermal behaviour.
- A linked transistor is mounted only on a package with the same pin order.
- Your own components are saved in the data folder, under `projects/components`, with `origin` `user` or `ai_mcp`. Numbers you guess are marked `ESTIMATED`.
- A record with length, width and height gives the part its own body on the boards and in 3D: the standard shape of its family resized, with leads from the pin spacing. It is a template until the specimen is measured, and SMD packages are not used.
- Not yet done: curves and per value tables.

### Datasheet fits for previously generic records

Use `get_library_component` or `search_library` to read `missing_values`. Pass exactly the requested fields to the revision-checked `use_library_component` operation. Use known typical or measured values at the record's test conditions. When the record specifies the test bias, `value_conditions` shows it beside the requested input. Otherwise the request includes the corresponding current or voltage. Transistor voltages are magnitudes. Required values are saved with the fitted card and reported as `USER_SUPPLIED`. A previously saved part continues to use its saved model until it is linked again.

| Family | Previously generic | Automatic fit | Needs known link values | Consultation only |
| --- | ---: | ---: | --- | ---: |
| Diodes | 214 | 124 | 61 `vf`; 25 `breakdown_voltage`; 2 `breakdown_voltage` and `breakdown_current` | 2 dual diodes |
| BJTs | 105 | 14 | 5 `hfe`; 13 `vbe`; 37 both; 20 both plus `vbe_current` and `vbe_vce` | 12 Darlingtons and 4 incompatible gain curves |
| JFETs | 1 | 0 | MPF102 needs `idss` and `vgs_off` at 2 nA and 15 V | 0 |
| MOSFETs | 2 | 0 | 2SK1058 and 2SJ162 need `vgs_th` at 100 mA and 10 V drain–source bias | 0 |
| Op amps | 9 | 0 | NJM2068 and four NE/SA5532 variants need both output headrooms; LM741 and LM741C also need `gbw`; LM741A needs `open_loop_gain` | 1 current-feedback THS3001 |

The fits below use the ngspice nominal room-temperature reference, with thermal voltage $V_T=kT/q$. Published minimum and maximum values do not identify a typical transistor or diode. The LM741A is fitted to the documented guaranteed swing at ±20 V and the link report labels that boundary. Remaining native SPICE parameters take their simulator defaults. `not_modelled` reports omitted parameters and behavioral limits. These are reduced electrical models for the stated operating points. Temperature behavior, production spread, breakdown ratings, and mechanical suitability require separate evidence.

- **Diodes.** Fit `IS`, `N`, and `RS` to $V=N V_T\ln(1+I/I_S)+IR_S$. One forward point fixes `IS` with default `N` and `RS`. For high forward voltages, including LEDs, solve for `N` with the ngspice default `IS` to avoid an unusably small saturation current. Two points can fix `IS` and `N`, and three or more independent points can additionally fix `RS`. The log-current fit is checked against the exact equation. A reverse voltage at a known reverse current sets `IBV=I_Z` and `BV=V_Z-I_Z R_S`. A typical dynamic impedance at that same bias can set `RS=Z_Z-V_T/I_Z` when forward data have not already constrained the model. This models the local reverse slope. At a known reverse bias, $C_{JO}=C(V_R)(1+V_R/V_J)^M$, using the default junction potential and grading coefficient. Reverse recovery time alone cannot identify `TT`. In an ideal abrupt, constant-current reversal, a measured storage time would give $T_T=t_s/\ln(1+I_F/I_R)$. The records supply recovery limits rather than the necessary storage interval and switched-current conditions. Forward behavior of a breakdown-only fit is reported as unmodelled.
- **BJTs.** At forward-active bias, $I_C\simeq I_S\exp(V_{BE}/(N_F V_T))$ and $h_{FE}\simeq B_F$. Multiple independent VBE points can identify `NF`. Gain roll-off uses $1/h_{FE}=(1+I_C/I_{KF})/B_F$. A low-current gain curve with at least three currents can identify base recombination using $1/h_{FE}=1/B_F + I_{SE}[\exp(V_{BE}/(N_E V_T))-1]/I_C$. A compatible typical VCE(sat) at forced collector and base currents identifies `BR` using the Ebers–Moll currents when the simpler DC fit supports it. A known-bias Cob or Cib provides `CJC` or `CJE` using the default junction grading law. A typical $f_T$ at known collector current and voltage can fix `TF` from unity short-circuit AC current gain, where $C_\pi=C_{JE}(V)+g_m T_F$ and $C_\mu=C_{JC}(V)$. A negative diffusion capacitance or an unsupported bias leaves `TF` at its default. VBE in saturation and avalanche are outside this fit.
- **FETs.** The Level 1 JFET uses $\sqrt{\beta}=(\sqrt{I_{DSS}}-\sqrt{I_{off}})/|V_{GS(off)}|$ and $|V_{TO}|=\sqrt{I_{DSS}/\beta}$. The lateral MOSFET records specify typical transconductance at 3 A. Their Level 1 card fixes $K_P=g_m^2/(2I_D)$ with unity W/L and converts the user's finite-current threshold to $|V_{TO}|=|V_{GS(th)}|-\sqrt{2I_{th}/K_P}$. A threshold that implies a non-positive enhancement threshold magnitude is rejected. Capacitance figures without a usable bias and switching measurement conditions do not identify the model's capacitance coefficients or switching waveform.
- **Op amps.** A dominant pole sets $C=A_0/(2\pi\,GBW\,R)$, with the slew limiter setting $I_{max}=C\,SR$. Known output headroom clamps the swing from the corresponding supply. A guaranteed output swing with an explicitly stated symmetric test supply can give headroom by subtraction. Noise density is optional. Integrated noise is not treated as a density. A known output impedance sets the output resistance. A current limit requires that resistance in this output stage, and load correction requires a stated test load.

`test_library_fits.py` runs each new automatic card through real ngspice against the record's points. The companion library tests exercise all eight voltage-feedback models after known inputs are provided. The API test covers refusal without the required value, optimistic revision conflict, persistence of the supplied value and unlinking.

### Updating the shipped records

```bash
python scripts/import-library.py /path/to/tape-circuit-lab-library/data
```

It rewrites `library/components` and the schema from the collection, prints what it left out and why, and uses the Python environment of the backend. Run the tests afterwards: they simulate every derived op amp.

## Model provenance and import

Blank models select the first standard primitive in each row with ngspice 47
defaults. For Q, 2n3904 and 2n2222 select **reduced DC parameter sets** from
[E. Hellen’s UNCG teaching examples](https://home.uncg.edu/~ehhellen/spice_stuff.html).
The local implementation stores seven numeric properties per transistor
(IS, BF, VAF, IKF, NE, ISE, BR) in app/models.py and regenerates a card.
Other terms use simulator defaults. The teaching source does not establish
redistribution rights for complete vendor libraries. No such file is bundled.
These reductions omit junction capacitances and transit times, so avoid
high-frequency device claims. No model in this release has experimental
validation. Full manufacturer models and other named commercial components
remain unavailable unless supplied by the user in a supported form.

Set provenance first, including source, license and version. Clear a named
preset before changing its provenance. Only import data you may use and share.
The following grammar examples illustrate the parser with generic parameters.

    .model illustrative NPN(IS=10f BF=100)

Card names are replaced by unique internal names. Allowed parameter keys
are listed in models.PARAMS. Supported decimal suffixes are T, G, MEG, K,
M (milli), U, N, P and F. For X provide a multiline definition with distinct
external pins and 1–64 unique R, L, C or E elements. Use SI numbers without
suffixes in subcircuits. Node 0 is global.

    .subckt gain ip im out
    E1 out 0 ip im 100
    .ends gain

Nested macros, arbitrary expressions, includes, executable control blocks and
external files are unsupported. The parser rebuilds cards from validated
tokens. The electrical check tests ground paths and ideal V/L loops. This
conservative connectivity test cannot prove a unique nonlinear operating
point. Inspect the simulator log for warnings.

## Reliability levels

`reliability.py` grades every named model (specification §8.3). Level 2,
documented source: the reduced DC sets of the two named transistors and the
loudspeakers and microphones whose entry records a datasheet. Level 1, ideal or
illustrative: everything else in the catalog. A card imported by the user is
shown as level 2 with the note that the source is as declared and not checked.
No entry is level 3: that needs measured data of the real part, stated
conditions, error figures and a range of validity, and none exists here.

## Loudspeakers, microphones, meters and connectors

Numbers and sources are in [audio.json](../backend/app/audio.json); the networks
are in `audio_parts.py`. Entries marked `datasheet` cite the page they were read
from. Entries marked `illustrative` describe no commercial product. Pages were
read on 22 December 2026 and makers may revise them.

**Loudspeaker.** Re and Le in series with a parallel Res, Lces, Cmes:
Res = Re·Qms/Qes, Cmes = Qes/(2π·fs·Re), Lces = Re/(2π·fs·Qes). Custom form:
`speaker(re=7.2 le=0.9m fs=120 qms=4.85 qes=1.32)`. Omitted: enclosure, sound
output, coil heating, excursion limits, change of Le with frequency. Above about
1 kHz the impedance of a large driver is therefore only approximate. The rated
power of a catalog driver fills the part's power limit and produces a warning.

**Microphone.** The value is a peak pressure: 1 Pa is 94 dB SPL as an RMS value.
AC gain is in V/Pa. In transient, FFT and WAV settings one unit of amplitude is
1 Pa. Forms: `dynamic(z=300 sens=1.6m)`, `condenser(z=50 sens=15.75m iq=3.2m)`,
`electret(rl=2200 sens=6.31m idc=0.5m)`, with sens in V/Pa.
The dynamic type is a floating source between pins 2 and 3, so it may be used
unbalanced. The condenser type has two opposite outputs referred to pin 1, draws
its current through the phantom feeds and goes silent below about 20 V. That
threshold is illustrative, not a device limit. Omitted: frequency response,
self-noise, clipping and maximum SPL, directivity. The KM 184 sensitivity is the
published loaded value converted to open circuit for its 50 Ω. Published R-121
sensitivities differ between documents; the product page value is used.

**P48 phantom power.** 48 V ± 4 V through two equal 6.81 kΩ resistors to pins 2
and 3. With 3.2 mA drawn the pins sit at 48 − 6810 × 1.6 mA = 37.1 V.

**Meters.** DC reading, plus RMS in Power and Energy. The VU reading responds to
the rectified mean and is 0 at 1.228 V RMS of sine. Needle ballistics are omitted.

**Connector contacts.** TS: tip signal, sleeve ground. TRS: tip hot or left, ring
cold or right, sleeve shield. XLR: 1 shield, 2 hot, 3 cold. TRRS is labelled by
position; CTIA headsets use ring 2 as ground and the sleeve for the microphone.
Switched jack contacts are not modelled: use a switch.

**Generic diodes.** Zener voltages hold at 5 mA. LED forward voltages at 20 mA
follow typical values printed by Vishay (document 83012) for red, yellow and
green, and 3.2 V for blue and white. None of these names is a commercial part.

## Examples and checks

| Example | Exercise and numerical reference |
|---|---|
| divider | Equal 1 kΩ arms at 2 V give 1 V. Use this example for DC sweeps and Monte Carlo |
| rc, highpass | Complementary one-pole filters, 1/(2πRC) ≈ 159.155 Hz |
| rl, rlc | 1 ms RL time constant and series resonance at 1/(2π√LC) ≈ 1591.55 Hz |
| pot | Midpoint loaded by 1 MΩ gives about 0.997506 V |
| bjt | Common emitter with collector at 4.95937 V for 2n3904 or 4.84695 V for 2n2222 |
| pnp | Negative rail common emitter with collector at −5.505 V |
| clip | Antiparallel default diodes. A ±2 V DC sweep gives approximately ±0.663 V |
| fuzz | Single-transistor fuzz stage with bypassed emitter, 9 V supply and 1 V step. No commercial pedal replication |
| jfet, mosfet | Common-source stages using generic model defaults. Quiescent outputs 11.255 V and 11.807 V |
| opamp | Inverting gain −10/(1+11/100000) |
| tube | Common cathode. Plate 181.495 V, cathode 1.028 V |

The reference suite in backend/tests/test_engine.py exercises all examples
at OP, AC and transient, with separate physical checks for selected circuits.

## Additional original demonstrations

Use Examples or import the corresponding JSON from examples/teaching. Probe
out and run OP and AC. For transient use Setup → Transient source with
waveform set to sine, frequency 1000 Hz, stop 0.01 s and maxstep 2 µs.
Amplitude defaults to the first voltage source value and offset to zero.
Exceptions are listed below. All examples use the component assumptions
above. Each project embeds its own short teaching note.

| Name | Circuit and reference |
|---|---|
| ohm | 5 V across 1 kΩ draws 5 mA. The drive current plot reads −5 mA. |
| diode | 2 V via 1 kΩ gives 0.66264 V at the anode. Sweep the source and calculate current from the series voltage drop. |
| halfwave | A 5 V peak sine gives a positive peak of 4.307 V and negligible negative conduction. |
| fullwave | A floating input drives a bridge into 1 kΩ. Both half cycles produce 3.623 V peaks. No reservoir capacitor. |
| buffer | Unity feedback gives A/(1+A) at A = 100000. |
| noninverting | Equal feedback resistors give 2/(1+2/A). |
| active_lpf, active_hpf | An isolated 10 kΩ, 10 nF input network feeds the non-inverting stage. Multiply its gain by 1/(1+sRC) or sRC/(1+sRC). Cutoff is 1591.55 Hz. |
| differential | Matched ratios give 2(V1−V2)/(1+3/A). Expect 1.499955 V for V1 = 1 V, V2 = 0.25 V. |
| common_collector | Use 10 mV peak with 2 V offset. Emitter bias is 1.32934 V and AC gain is 0.98025. |
| common_base | Apply 10 mV peak through 1 kΩ to the emitter at fixed 1.5 V base voltage. Positive AC gain is 4.52049 and collector bias is 5.07977 V. |
| treble | A 10 nF input capacitor replaces the 1 µF capacitor in the common-emitter stage. Compare 100 Hz and 10 kHz. |
| pickup | A 6 kΩ and 2.5 H series winding drives a 250 kΩ load shunted by 500 pF. H = 1/[1+(R+sL)(1/Rload+sC)]. Illustrative values omit magnetic losses and mechanical coupling. |
| tone | A 100 kΩ rheostat sets the resistance in series with a 22 nF shunt capacitor. Lower position increases treble loss. |
| asymmetric | With 2 V peak drive, expect about +0.663 V and −1.292 V due to unequal diode counts. |
| overdrive | Diodes across a 100 kΩ feedback resistor compress the gain. At 0.5 V peak drive expect ±0.574 V. Set V1 to zero before checking the incremental gain near −10. |
| cathode_follower | Apply 10 mV peak at zero offset. Expect 1.92853 V cathode bias and gain 0.83272 under the generic 3/2 law. |
| tube_clip | A 4 V peak drive produces cutoff at the 250 V supply and a trough near 53.86 V. Positive grid behavior is illustrative because grid current is omitted. |

The tests in backend/tests/test_demos.py reopen every JSON through Circuit,
compare the new linear networks with complex analytic references at thirteen
frequencies, and check nonlinear behavior in actual ngspice traces. The 1 mV
rectifier peak budget covers a 2 µs time grid at 1 kHz. Incremental gains
use a 1% allowance for curvature at 10 mV. Nonlinear bounds are software
regression checks for the stated models. No commercial pedal replication or
measured hardware response is implied.

## Speakers, valves, magnetics and digital parts

- A speaker record with Re, Le, Fs, Qms and Qes links to a loudspeaker (Y) with those numbers and its rated power.
- A valve with a fit of its plate curves links to a triode (T), a dual triode or pentode (H) or, for one plate of a
  rectifier, a diode (D). The models are in `backend/app/tubes.py`; the range of each fit is in the record and in
  what the link reports. No grid current, warm-up or spread. A vacuum rectifier on a board is drawn as a diode.
- Valve and transformer sheets that survive only as archive copies are shipped, and their source says so.
- Pickups, microphones, cabinets, digital ICs, optocouplers, sensors, crystals and relays are for
  consultation: something needed to simulate them is missing and it is not estimated.
- Electromechanical collection records are copied as supplied when an official source was read, even with missing details.
  The program has no verified models for these connectors, cables, switches and mechanical records, so they are for consultation only and cannot be linked to any part.
  The December 30 import shipped 108 of 171 records. It excluded 38 with no source read, 14 with only unofficial sources read, 10 generics and one duplicate already in the catalog.

### Transformers in a circuit

Select an F part and open the component library. A link needs primary inductance (H), turns ratio (Ns/Np),
and the DC resistance of each whole connected side (Ω). The window asks only for values the record cannot
provide. Enter known values for the same winding connection and transformer variant. The link leaves the
library record intact and reports supplied values under `library.copied` as `USER_SUPPLIED`.

The backend uses the ratio note, its numeric ratio and the documented winding ends before converting a
per-winding resistance. It sums series windings or halves the resistance of two equal parallel windings.
An explicit whole-side exception in the record takes precedence. Calculated values are tagged `CALCULATED`,
with the connection and winding count in `library.assumed`. An ambiguous hookup or a mean across eight
parallel windings requires the whole-side resistance. Bandwidth and power ratings are never used to fill gaps.

The model uses linear coupled inductors and series copper resistance and keeps the F part's coupling setting.
Core saturation, hysteresis and core losses are not simulated. F has four terminals and represents one
effective winding per side. Linking establishes neither mechanical suitability nor safe operating limits.

| Shipped F records | Count | Records |
|---|---:|---|
| Link as shipped | 3 | LL1663, LL1664, LL1682 |
| Need primary inductance | 7 | JT-11-DMPC, JT-110K-HPC, JT-115K-E, JT-11P-1, JT-DB-E, LL1531, LL1538 |
| Need turns ratio | 1 | 125FSE |
| Need both winding resistances | 2 | LL1660, LL1677 |
| Need primary inductance and secondary resistance | 4 | LL1620, LL1623, LL1627, LL9202 |
| Need primary inductance and both winding resistances | 10 | LL1517, LL1527A, LL1530, LL1539, LL1540, LL1545A, LL1550, LL1582, LL1585, LL1588 |
| Need turns ratio and both winding resistances | 7 | 125A–125E, LL1635, LL1689 |
| Need all four values | 2 | 125H, 125J |
| Cannot link with supplied values | 0 | |

## Owner’s component brief §13

| Family | Available in the schematic and ngspice |
|---|---|
| Comparators | LM311, LM393, LM339, LM2903, LM2901, LMV331, LMV393, TLV1701/2/4, TLV3501, MCP6561/2 |
| OTA, VCA, compandors and multipliers | CA3080, CA3280, LM13600, LM13700, NE570, NE571, SA571, SSM2164, V2164, THAT2180/2181, AD633, MPY634 |
| Audio power | LM386N-1, LM380N, LM383, LM1875, LM3875, LM3886, TDA2002, TDA2003, TDA2030, TDA2040, TDA2050, TDA7293/4, TDA2822 (16-pin), TDA7052, PAM8403 |
| Timers, oscillators and PLL | NE555, LM555, TLC555, LMC555, NE556, ICM7555, ICL8038, XR2206, CD4046B |
| Audio delay and clock | MN3005, MN3007, MN3207, V3205, V3207, PT2399, MN3101 and MN3102 (external excitation) |

Select a generic entry on the left and its model on the right. Source links
and package pin order are in the manufacturer records. Consult-only entries
include the missing evidence or model capability. THAT2180 and THAT2181
grades share the nominal gain law. Grade-specific noise and distortion
remain outside that model.

The BBD models use the inspector’s fixed clock frequency in Hz to compute
`stages / (2 × frequency)` and a single-pole approximation fitted at a 40 kHz
clock. The PT2399 uses a fixed delay in milliseconds
between LPF1IN and LPF2OUT. These continuous-time models require external
filtering and omit clock modulation, aliasing, quantization and clock
feedthrough. PAM8403 uses an averaged audio-band bridge output. The 3D view
flags indicative envelopes. SMD parts use illustrative through-hole
adapters in the board editor. Connectivity checks do not establish fit.
CD4046B models rail-level phase comparators and the 5 V R1/C1 VCO with R2 open.

**Italiano.** Scegli una famiglia nella palette e il modello nella colonna
destra. Per i BBD imposta la frequenza fissa in Hz. Per il PT2399 imposta il
ritardo in millisecondi tra LPF1IN e LPF2OUT. I modelli ridotti richiedono
filtri esterni e lasciano fuori modulazione del clock, aliasing,
quantizzazione e residui del clock. Il PAM8403 usa un’uscita media a ponte in
banda audio. La vista 3D segnala gli ingombri indicativi. I modelli SMD sono
rappresentati sulla scheda con adattatori a fori passanti indicativi.
Per il CD4046B usa ingressi ai livelli di alimentazione e il VCO R1/C1 a
5 V con R2 aperto.

[Datasheet records](../library/components/section-13.json) · [Verification and open items](SECTION_13_VALIDATION.md)
