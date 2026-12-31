"""Named rectangles on the schematic. They group the drawing and carry no electrical meaning."""
# Room around the centres of the parts an area is built from, for symbols and names.
SIDE, TOP, BOTTOM = 80, 80, 60
NAME = 130


def around(parts):
    """x, y, width and height of the rectangle that holds these parts."""
    left, top = min(p.x for p in parts)-SIDE, min(p.y for p in parts)-TOP
    # A part standing upright writes its name and value on its right.
    right = max(p.x+(NAME if p.vertical else SIDE) for p in parts)
    return dict(x=left, y=top, width=right-left,
                height=max(p.y for p in parts)+BOTTOM-top)


def holds(area, part):
    return area.x <= part.x <= area.x+area.width and area.y <= part.y <= area.y+area.height


def members(circuit):
    """Every area with the parts whose centre lies in it, and the nets they touch."""
    found = []
    for area in circuit.areas:
        inside = [p for p in circuit.parts if holds(area, p)]
        found.append(dict(area.model_dump(), parts=[p.id for p in inside],
                          nets=sorted({net for p in inside for net in p.pins()})))
    return found
