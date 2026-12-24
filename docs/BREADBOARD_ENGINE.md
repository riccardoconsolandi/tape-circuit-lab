# Breadboard engine

Rows are split into two banks of connected contacts. A physical center gap
separates the banks. Optional rails use their own groups, and a segmented
rail consists of two electrically independent groups by definition.
Additional boards use separate hole IDs and group partitions. Jumper edges,
including between boards, may merge groups explicitly. Placement checks
avoid using rail terminals for component bodies during automatic routing,
and each occupied contact must remain available for its intended lead or jumper.

Device pins are stored as distinct terminal identities. Moving or rotating a
package only changes its physical hole assignment. A topology mismatch is
reported without silently modifying the schematic; an intentional apply
topology action is separate and revision-checked. See
[Board format](BOARD_FORMAT.md) and [Routing baseline](AUTO_PLACEMENT.md).
