"""Read-only occupied-area estimate; it is not a validated cutting plan."""
from math import isfinite

from .boards import check_board
from .packages import CATALOG
from .placement import box


def occupied_area(layout):
    check_board(layout)
    if layout['kind'] not in ('perfboard', 'stripboard'):
        raise ValueError('Occupied area estimate is only available for cuttable boards')
    if layout['copies'] != 1:
        raise ValueError('Occupied area estimate requires a single board')
    pitch = layout['pitch_mm']
    holes = layout['holes']
    used = set()
    for placement in layout['placements'].values():
        used.update(placement['pins'].values())
    for name in ('jumpers', 'solders', 'cuts'):
        for pair in layout[name]:
            used.update(pair)
    if not used:
        return {'empty': True}
    if not used <= holes.keys():
        raise ValueError('Unknown occupied hole')
    points = [holes[h] for h in used]
    min_x = min(p[0] for p in points)
    max_x = max(p[0] for p in points)
    min_y = min(p[1] for p in points)
    max_y = max(p[1] for p in points)
    # Include half a pitch around each terminal as a provisional edge margin.
    bounds = [min_x - .5, min_y - .5, max_x + .5, max_y + .5]
    incomplete = []
    for name, placement in layout['placements'].items():
        package = CATALOG.get(placement.get('package'))
        if not package or not package.get('body_mm'):
            incomplete.append(name)
            continue
        if placement.get('external'):
            incomplete.append(name)
            continue
        left, top, right, bottom = box(layout, placement)
        if not all(isfinite(v) for v in (left, top, right, bottom)):
            raise ValueError('Non-finite package geometry')
        bounds = [min(bounds[0], left - .5), min(bounds[1], top - .5),
                  max(bounds[2], right + .5), max(bounds[3], bottom + .5)]
    return {
        'empty': False,
        'hole_columns': int(max_x - min_x + 1),
        'hole_rows': int(max_y - min_y + 1),
        'centre_span_mm': [(max_x - min_x) * pitch, (max_y - min_y) * pitch],
        'envelope_mm': [(bounds[2] - bounds[0]) * pitch,
                        (bounds[3] - bounds[1]) * pitch],
        'edge_margin_mm': pitch / 2,
        'bounds_grid': bounds,
        'exceeds_board': (bounds[0] < -.5 or bounds[1] < -.5 or
                          bounds[2] > layout['cols'] - .5 or
                          bounds[3] > layout['rows'] - .5),
        'incomplete_parts': sorted(incomplete),
    }
