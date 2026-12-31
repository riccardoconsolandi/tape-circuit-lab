# Routing baseline and measured scale

Placement uses bounded deterministic enumeration over legal holes and a nearest
tree connection between conductive groups. Stripboard cuts are emitted before
joining nets. The score accounts for occupied area (grid cells), routing
length (grid units), jumpers, cuts and projected straight-line crossings.
It is a heuristic objective, not a proof of globally minimal cost.

A reproducible electrically meaningful load is implemented in
`backend/tests/test_physical_routing_scale.py`: a 10- or 24-stage passive
unbuffered RC low-pass ladder, driven at 1 V, with R=1 kohm and C=100 nF
per section. There are 21 or 49 components. Every board is routed twice
and the entire output compared for determinism. The reconstructed schematic
must be identical terminal by terminal, and the complete 1201-point ngspice
AC results must be exactly equal before and after the extraction.

| Parts | Technology | Grid rows × cols | Time s* | Jumpers | Cuts | Crossings | Length (grid units) |
|---:|---|---:|---:|---:|---:|---:|---:|
|21|Breadboard|30 × 10|0.0840|32|0|6|122.65|
|21|Perfboard|24 × 20|0.0151|30|0|24|106.43|
|21|Stripboard|24 × 20|0.0187|23|24|15|83.09|
|49|Breadboard|63 × 10|0.1688|74|0|13|289.23|
|49|Perfboard|24 × 20|0.0623|72|0|94|337.77|
|49|Stripboard|24 × 20|0.0785|56|64|50|258.39|

* Single local measurement including nominal OP screening; not a hardware performance guarantee.

The table was measured with the placement of version 1.0. The next section
describes the present one, which gives shorter connections.

## Shape of the arrangement

`backend/app/physical/arrangement.py` decides where the parts of a perfboard or
stripboard go:

1. Parts are ordered along the signal, then by height, so that rows are full.
   On large circuits this is done in groups of 32 or 64 parts, to keep
   neighbours close.
2. About ten widths are tried. Each is filled row after row, and the smallest
   rectangles win; long strips are penalised.
3. Among the best ones, parts with the same body trade places, and two-lead
   parts turn round, while the estimated wire length gets shorter.
4. The arrangement with the shortest connections is routed and checked as before.

On a breadboard every row is already a contact, so there is no rectangle to
fill: several orders are tried and the one with the shortest wires is kept. On a
turret board parts already fill whole rows. Locked parts never move.

Average of seven circuits of 8 to 100 parts (five on the breadboard), version
1.0 and now. The capacitors of the present layouts are larger, because they have
their real size:

| Technology | Rectangle covered by parts | Emptiest quarter | Occupied area | Wire length |
|---|---|---|---|---|
|Perfboard|56 % → 73 %|14 % → 57 %|237 → 203|244 → 179|
|Stripboard|53 % → 74 %|12 % → 54 %|245 → 204|201 → 138|
|Breadboard|24 % → 31 %|11 % → 20 %|672 → 689|294 → 195|

## Room for each part

Bodies come from the catalogue, where each documented entry cites its datasheet.
A capacitor gets the smallest documented body that offers its value and 1.5
times its voltage: film or ceramic up to 1 µF, electrolytic above. A value that
no entry offers uses a generic body, keeps free the space of the next larger
documented value and is reported. No other body may enter that rectangle, and bodies stay within the edges of a
perfboard or stripboard as long as there is room.
Heights are not checked. Measure the real part: another series can be larger.

## Boards that grow

When the parts do not fit, generation takes the next board by itself:

- breadboard: 170, 400, 830 points, then up to ten 830-point boards side by side;
- perfboard and stripboard: 24 × 20 holes, then up to 100 × 26, then more boards side by side;
- turret board: up to 80 rows.

A size sent with the request (`size`, `rows`, `cols`, `copies`), or typed in the
board options, is kept: if it is too small the request fails. Locked parts keep
their holes. Same RC ladder with 500 parts, one local measurement of the whole
operation:

| Technology | Board found | Time |
|---|---|---:|
|Breadboard|nine 830-point boards|12.1 s|
|Perfboard|100 × 26|5.3 s|
|Stripboard|100 × 26|6.8 s|
|Turret board|28 rows|3.8 s|

With 1000 parts the same ladder was placed on every technology (one local measurement, 31 December 2026):
17 breadboards in about 10 s of processor time (the wall time grows on a busy computer), two 100 × 26 perfboards in 17 s, two 100 × 26 stripboards in 22 s and a
60-row turret board in 12 s. Circuits with other packages or higher connectivity can fail to fit or route.

In the editor, redrawing the wires after moving one part or adding a connection at 1000 parts takes
about 0.2 to 0.4 s (Flutter test build, not timed in the released application). Power and energy measurements
allow 2,560 requested steps at 1000 parts. Every edit stores a full copy of the project in the revision
history, about 0.4 to 1.1 MB at 1000 parts.

One request may take 90 s at most. The rating check solves the circuit with
ngspice: if that does not converge, the board is refused whatever its size.

The 39-part Tube Screamer demonstrates the opposite constraint: its ideal
three-terminal op amp cannot be converted into a physical DIP with eight pins
and power rails. The regression requires refusal rather than false
equivalence. Extending circuit terminal support and implementing a real
powered op amp is outstanding. The existing routing score cannot model
body clearance around enclosure-mounted components, real wire bend radius,
soldering access, or signal integrity. Crossing metrics are indicative for
insulated wires and need manual assembly review.
