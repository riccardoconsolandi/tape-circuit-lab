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

* Single local measurement including nominal OP screening; not a hardware performance guarantee. Raw evidence in
[physical-routing-scale.txt](evidence/physical-routing-scale.txt).

The 39-part Tube Screamer demonstrates the opposite constraint: its ideal
three-terminal op amp cannot be converted into a physical DIP with eight pins
and power rails. The regression requires refusal rather than false
equivalence. Extending circuit terminal support and implementing a real
powered op amp is outstanding. The existing routing score cannot model
body clearance around enclosure-mounted components, real wire bend radius,
soldering access, or signal integrity. Crossing metrics are indicative for
insulated wires and need manual assembly review.
