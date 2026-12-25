# Board representation

The canonical board uses a technology-specific generated grid. Holes have
stable identifiers scoped by optional board-copy prefixes, and coordinates
in grid pitch units. Actual millimetres are obtained by multiplying by
`pitch_mm`. The JSON includes `kind`, row/column counts, pitch, copy count,
breadboard rail/segmentation and gap settings, strip direction, and excluded
hole identifiers. The derived `holes`, `groups`, `power` and
`dimensions_mm` must reproduce exactly from the canonical parameters.

`placements` maps component IDs to an identified catalog package and a
rotation, anchor hole, lock/external flags, optional flexible span, derived
ordinal terminal map and hole assignment. `jumpers`, `solders` and `cuts`
contain pairs of hole IDs. On perfboard, each hole starts isolated. On
stripboard, a cut removes the adjacency of a specific consecutive pair in a
strip. Crossing insulated jumpers do not connect merely by intersecting.
`layout_revision` advances on mutations, while the parent circuit revision
covers both electrical and physical edits.

Derived validation and score cannot be trusted from imported JSON. Every
command validates the canonical definition and reconstructs physical
connectivity, orientation and applicable nominal ratings. Exporting assembly
instructions revalidates the layout. Open, recover, undo, redo and the start of
the program do the same with the stored boards, without a new revision. See [Physical validation](PHYSICAL_VALIDATION.md).
