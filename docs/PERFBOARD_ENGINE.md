# Perfboard engine

Every pad begins electrically isolated. Wire edges and explicit solder
connections create the conductor partition. No assumed row connections
exist. Pads may connect multiple insulated jumpers and solder edges.
Package bodies must fit without overlapping other package envelopes.

The bottom/copper-side renderer uses a mirrored horizontal view of the
same hole assignments. Exported solder/jumper coordinates and terminal IDs
remain those in the top-side board definition; use reference labels to
distinguish a mirrored view from a different circuit. See
[Board format](BOARD_FORMAT.md).
