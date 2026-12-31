"""Spatial lookup for rectangles in board pitch units."""
from math import floor


class RectangleGrid:
    """Bucket rectangles by the cells they touch, including cell boundaries."""

    def __init__(self):
        self.cells = {}

    @staticmethod
    def keys(area):
        x0, y0, x1, y1 = (floor(edge / 4) for edge in area)
        for x in range(x0, x1 + 1):
            for y in range(y0, y1 + 1):
                yield x, y

    def add(self, area):
        for key in self.keys(area):
            self.cells.setdefault(key, []).append(area)

    def candidates(self, area):
        seen = set()
        for key in self.keys(area):
            for candidate in self.cells.get(key, ()):
                if candidate not in seen:
                    seen.add(candidate)
                    yield candidate
