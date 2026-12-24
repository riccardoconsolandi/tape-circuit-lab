# Physical package catalog

The electrical model and the mechanical identity are independent. SPICE terminals
are stable schematic symbols a, b and optionally c. For Q these mean collector,
base, emitter. For J/M they mean drain, gate, source. For P they mean start, end,
wiper. Do not infer the order from the shape of the package.

`library/packages/catalog.json` stores a manufacturer-specific source URL, names,
ordinal terminal labels, schematic-to-physical order, package type, measured or
documented body envelope, pitch, mounting-span bounds, optional polarity and
ratings. The backend expands it to explicit pin numbers and offsets in the
2.54 mm reference grid used by the placement engine.

| Status | Meaning |
|---|---|
| template | Educational fixture; dimensions and actual specimen require verification |
| documented | Identified manufacturer/part and documented pinout. Lead forming, specimen, ratings and SPICE fidelity may still require verification |
| unverified | Reference-only item without a compatible model, footprint or safe placement. Cannot participate in a validated assembly layout |

Reference-only entries expose pin information but no mounting footprint,
pitch or offsets. Three-pin semiconductors have an additional model-polarity
constraint. Actual package compatibility requires the manufacturer and order-code
match, especially for devices with multiple TO-92 variants. Generic SPICE
families are not manufacturer models.

## Consolidation additions

| Catalog ID | Physical pin order | Sources / limitations |
|---|---|---|
| onsemi-2n3906 | Emitter, base, collector | [onsemi 2N3906/D](https://www.onsemi.com/pdf/datasheet/2n3906-d.pdf); PNP only, formed lead fixture |
| interfet-j201 | Source, drain, gate | [InterFET IF35018.R00](https://www.mouser.com/datasheet/2/676/jfet_j201_j202_interfet-2887411.pdf), pp. 1, 4; vendor-specific NJF |
| fairchild-2n7000 | Source, gate, drain | [Fairchild Rev 2.10](https://www.mouser.com/datasheet/2/149/2N7000-932974.pdf), pp. 1–2 and package drawing; vendor-specific NMOS |
| vishay-1n4007 | Anode, cathode | [Vishay 88503](https://www.vishay.com/docs/88503/1n4001.pdf); no permission to bypass low-voltage project limit |
| bourns-pdb181-gtr | 1 end, 2 wiper, 3 end | [Bourns Rev 08/25](https://www.bourns.com/docs/Product-Datasheets/PDB181-GTR.pdf); external, single gang, ordering resistances enforced |
| switchcraft-11 | Tip, sleeve | [Switchcraft catalog](https://www.switchcraft.com/assets/1/6/switchcraft_pab6.pdf); external two-wire fixture |
| ti-tl072-pdip | section A pins 1 output, 2 inverting, 3 non-inverting | [TI SLOS080W](https://www.ti.com/lit/ds/symlink/tl072.pdf); reference only, full DIP power and second-channel model absent |
| alpha-sf12-dpdt | two three-contact switching poles | [Taiwan Alpha SF12](https://www.taiwanalpha.com/downloads?id=237&target=products); reference only |
| alpha-sf17020f-3pdt | three three-contact switching poles | [Taiwan Alpha Rev B](https://www.taydaelectronics.com/datasheets/files/A-4191.pdf); reference only |
| apem-6000-spst | two contacts | [APEM 6000 series](https://www.apem.com/panel-switches/toggles/6000); reference only, verify exact part code |
| belton-vt8-st | eight keyed contacts | [Belton BVT8-1](https://s3.amazonaws.com/tubedepot-com-production/spree/attached_files/00004280-VT8_ST-PT-PTS.pdf); reference only |
| belton-vt9-st-c | nine contacts | [Belton BVT9-1](https://s3.amazonaws.com/tubedepot-com-production/spree/attached_files/00004280-VT9-ST-C1.pdf); reference only |

Package checks do not model real breadboard contact diameter, case height
clearances, cable routing outside the board, temperature, or manufacturing
tolerances. Physical lead forming and enclosure dimensions are independent
bench checks. No supplied vendor model or artwork copied. Source datasheets are
linked rather than embedded.

### Explicit multi-terminal devices

The electrical terminal map for A, S and K parts comes from the ordered
active keys a–i. Package records may use explicit two-dimensional offsets in
units of 2.54 mm. A DIP8 is represented by pins 1–4 down the left row and
5–8 up the right row, with 7.62 mm between rows. A DIP on a breadboard must
straddle the central groove. Both channels and the two supply terminals are
included in the reconstructed conductor graph, assembly and wiring exports.

| Package ID | Supported physical mapping |
|---|---|
| dual-opamp-dip8 | Template for the powered dual behavioral model, eight contacts |
| tl072-pdip8-footprint | TI TL072CP PDIP (P), physical identity and pinout from [SLOS080W, Fig. 4-5](https://www.ti.com/lit/ds/symlink/tl072.pdf). Generic powered behavioral model only; vendor performance is not implied. Nominal documented supply-range screen 7–30 V from [TL072 product information](https://www.ti.com/product/TL072). The board-wide 24 V limit still applies. |
| switch-spst/spdt/dpdt/3pdt | External wire-end fixtures with common/throw groups. All contacts remain distinct physical terminals even when a modeled switch is closed. |
| alpha-sf17020f-3pdt-lugs | External nine-wire mapping of [Alpha SF17020F Rev B](https://www.taydaelectronics.com/datasheets/files/A-4191.pdf). Center common per pole, identify throws and orientation by continuity. Nominal 9 V DC and 1 A contact rating. |
| connector-ts/trs | External tip/sleeve or tip/ring/sleeve fixture, no implicit electrical link. |
| switchcraft-l12b | [Switchcraft L12B](https://www.switchcraft.com/1-4-stereo-3-conductor-jack-w-nut-and-washer-375-long-bushing-double-open-circuit/l12b/), double-open-circuit three-conductor jack. Terminal identities verified by plug continuity. |

External fixture coordinates describe wire endpoints on the board rather
than the mounting geometry of switches or jacks. Mechanical enclosure fit,
transient switching stress and vendor op amp characteristics remain beyond
this model. Legacy reference-only package IDs remain unverified and
unavailable for placement, so old saved data cannot become silently routable.

The transformer-4wire fixture carries independently reconstructed primary
and secondary terminal pairs with dot polarity. Its contacts are external
wire-end allocations only. Generation excludes a nominal voltage-source
sum times either winding-ratio direction above 24 V; actual AC peaks,
transients, insulation and safe isolation require separate verification.

The virtual ECC83S full nine-pin H dual-triode and generic seven-logical-pin
pentode references display terminal identities but have no routable footprint.
The ECC83S uses the [JJ base diagram](https://www.jj-electronic.com/images/stories/product/preamplifying_tubes/pdf/ecc83s.pdf).
Neither generic tube model establishes vendor fidelity. All H and T board generation
remains blocked including at reduced teaching voltages.

For the PDIP8 placement envelope the documented plan dimensions are taken
from the TI product package listing (9.43 mm transverse × 9.81 mm longitudinal).
Height is unspecified in this fixture and is not inferred from a different
ceramic DIP package. Board collision screening uses only the plan dimensions.

Commercial switch choices also include the [APEM 631H/2-6](https://www.apem.com/panel-switches/toggles/600h-600nh/631hspslash2-6) single-pole ON/OFF fixture and
[Alpha SF12020 latching SPDT and DPDT](https://www.taiwanalpha.com/downloads?id=237&target=products),
with terminal 2 common and terminals 1/3 as throws. The Alpha nominal contact
limit is 30 V DC/4 A; APEM DC rating is left unspecified. The board-wide
24 V limit takes precedence. Identify the two active switch positions and verify
the individual poles before installing.
