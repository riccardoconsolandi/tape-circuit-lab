# Stripboard engine

The board definition groups all consecutive pads on a horizontal or vertical
strip. A track cut is an adjacency removal between two consecutive pads
belonging to the same strip. Cuts have no meaning on an isolated perfboard
pad or breadboard contact group. The resulting conductive sections are
unioned with explicit wire and solder links, then compared to the schematic.

Automatic routing identifies terminal labels along each strip, inserts cuts
between incompatible adjacent sections, and then routes required connections.
The exported copper/cut/jumper layers use the same validated assignments.
A missing cut may cause a short; adding the correct cut restores equivalence
in the tested RC example. See [Routing baseline](AUTO_PLACEMENT.md).
