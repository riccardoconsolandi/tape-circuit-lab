"""Where each part goes on a turret board: uses both placement and turrets."""

from .packages import package_for
from .placement import overlap, placement, refusal, usable
from .turrets import KIND, Claims, apart, body, land, place


def seat(p, layout, data):
    """Place a part at a hole, turning it only when the asked orientation does not fit."""
    first = data.get('rotation', 90)
    refusal = None
    for rotation in dict.fromkeys((first, 90, 270, 0, 180)):
        args = dict(data, rotation=rotation)
        if rotation != first:
            args.pop('span', None)
        try:
            return placement(p, layout, args)
        except ValueError as exc:
            refusal = refusal or exc
    raise refusal


def locate(circuit, board, check):
    """Greedy: each part goes where its leads are nearest to the turrets of their nets."""
    holes = board['holes']
    index = {tuple(v): h for h, v in holes.items()}
    claims = Claims(circuit, board)
    bodies = [body(board, pl) for pl in board['placements'].values() if not pl['external']]
    waiting, chassis = [], []
    for p in circuit.parts:
        if p.id in board['placements']:
            continue
        pkg = package_for(p, board.get('packages', {}).get(p.id))
        if not usable(pkg, KIND):
            raise ValueError(refusal(p, pkg, KIND))
        (chassis if pkg['external'] else waiting).append((p, pkg))
    spots = {}
    while waiting:
        check()
        # Follow the circuit: next comes the part sharing most nets with what is placed.
        nets = set(claims.net.values())
        entry = max(waiting, key=lambda e: len(nets & {n for _, n in e[0].terminal_items()}))
        waiting.remove(entry)
        p, pkg = entry
        wanted = dict(p.terminal_items())
        three = len(pkg['pin_order']) > 2
        best = None
        # Where this package fits, worked out once. Bodies only grow: covered spots leave the list.
        shape = (pkg['package_id'], tuple(p.pin_keys()))
        if shape not in spots:
            fitting, seen = [], 0
            for hole in holes:
                check()
                for rotation in ((0, 180) if three else (90, 270)):
                    for span in ((1, 2, 3) if three else (None,)):
                        try:
                            pl = placement(p, board, dict(hole=hole, rotation=rotation, span=span,
                                                          package=pkg['package_id']), index)
                        except ValueError:
                            continue
                        fitting.append((hole, span, pl, body(board, pl)))
        else:
            fitting, seen = spots[shape]
        fitting = [s for s in fitting if not any(overlap(s[3], other) for other in bodies[seen:])]
        spots[shape] = fitting, len(bodies)
        for hole, span, pl, area in fitting:
            check()
            if not all(claims.free(h, wanted[k]) for k, h in pl['pins'].items()) or not apart(
                    claims, [(h, wanted[k]) for k, h in pl['pins'].items()]):
                continue
            # Wire length counts; ties go to the compact corner and to fresh turrets.
            x, y = holes[hole]
            score = (sum(claims.distance(h, wanted[k]) for k, h in pl['pins'].items())
                     + .02*(x+y) + .1*sum(claims.load[h] for h in pl['pins'].values()) + .05*(span or 0))
            if best is None or score < best[0]-1e-9:
                best = (score, pl, area)
        if best is None:
            raise ValueError(f'Cannot place {p.id}. Check available space and pitch. insufficient space')
        _, pl, area = best
        board['placements'][p.id] = pl
        bodies.append(area)
        for terminal, hole in pl['pins'].items():
            claims.claim(hole, wanted[terminal])
    for p, pkg in chassis:
        check()
        board['placements'][p.id] = placement(
            p, board, dict(pins=land(p, claims, None, pkg['package_type']), package=pkg['package_id']), index)
