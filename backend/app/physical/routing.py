"""Bounded deterministic placer, strip splitting and nearest-tree routing."""
import math
import time

from collections import defaultdict
from .arrangement import FINALISTS, SLACK, bodies, plan, rank, trade
from .boards import blank, definition, larger
from .connectivity import Conductors, intended, contacts
from .placement import placement, validate, exclusions, geometry, box, overlap, usable, refusal
from .packages import CATALOG, package_for
from .selection import needs, recommend, suits
from .spatial import RectangleGrid


def locate(circuit, board, check, parallel):
    """Fill the most compact rectangle; without one, take any free place on the board."""
    index = {tuple(v):h for h,v in board['holes'].items()}
    along = board['kind']=='stripboard' and board['direction']=='vertical'
    linewise = 90 if along else 0
    rotation = linewise if parallel else 90-linewise
    fixed = dict(board['placements'])
    body_mm = bodies(circuit,board)
    found = []
    attempted = set()
    for order, width in plan(circuit,board,rotation,index,body_mm):
        candidate = tuple(p.id for p in order), width
        if board['kind']=='breadboard' and candidate in attempted:
            continue
        attempted.add(candidate)
        board['placements'] = dict(fixed)
        try:
            fill(order,board,check,rotation,index,body_mm,width)
        except ValueError:
            continue
        found.append((rank(board),len(found),board['placements']))
    if not found:
        board['placements'] = dict(fixed)
        fill(circuit.parts,board,check,rotation,index,body_mm)
        return
    # Among rectangles of nearly the same size, the one with the shortest connections.
    found.sort(key=lambda f:f[:2])
    slack = math.inf if board['kind']=='breadboard' else found[0][0]*(1+SLACK)
    best = None
    for size, _, placements in found[:FINALISTS]:
        if size>slack:
            break
        board['placements'] = placements
        wires = trade(circuit,board,fixed,index,check,body_mm)
        if best is None or wires<best[0]:
            best = wires,board['placements']
    board['placements'] = best[1]


# The board ends this many pitches beyond its outer holes.
EDGE = .51


def fill(parts, board, check, rotation, index, body_mm, width=None):
    """First free place for each part: by rows within `width` columns, or diagonally from the corner."""
    holes = board['holes']
    used = RectangleGrid()
    for i, v in board['placements'].items():
        used.add(box(board,v,body_mm[i]))
    graph = Conductors(board)
    claimed = {graph.root(h):None for h in contacts(board).values()}
    rail = {h for group in board['power'].values() for h in group}
    # Fill one board before the next, each from its top left corner.
    each = (max(x for x,_ in holes.values())+3)//board['copies']
    candidates = sorted((h for h in holes if h not in rail),
                        key=lambda h:(holes[h][0]//each,holes[h][1]+holes[h][0]) if width is None else
                        (holes[h][0]//each,holes[h][1],holes[h][0]))
    if width is not None and board['copies']==1 and board['kind']!='breadboard':
        candidates = [h for h in candidates if holes[h][0]<width]
    # Bodies stay on the board. Without room for that, the last resort lets them reach over its edge.
    inside = width is not None and board['kind']!='breadboard'
    # Bodies and claimed contacts only grow: a spot refused once to a package stays refused.
    tried, causes = {}, {}
    for p in parts:
        if p.id in board['placements']:
            continue
        pkg = package_for(p,board.get('packages',{}).get(p.id))
        if not usable(pkg, board['kind']):
            raise ValueError(refusal(p, pkg, board['kind']))
        shape = (pkg['package_id'],tuple(p.pin_keys()),tuple(body_mm[p.id] or ()))
        cause = causes.get(shape,'insufficient space')
        rotations = [0,180] if pkg['package_type']=='DIP' and board['kind']=='breadboard' else [rotation]
        for n in range(tried.get(shape,0),len(candidates)*len(rotations)):
            h, candidate_rotation = candidates[n//len(rotations)], rotations[n%len(rotations)]
            tried[shape] = n+1
            check()
            try:
                pl = placement(p,board,dict(hole=h,rotation=candidate_rotation,package=pkg['package_id']),index)
            except ValueError as exc:
                cause = str(exc)
                causes[shape] = cause.removeprefix(p.id+': ')
                continue
            if rail.intersection(pl['pins'].values()):
                continue
            if width is not None and board['cols']>width and any(holes[a][0]>=width for a in pl['pins'].values()):
                continue
            area = box(board,pl,body_mm[p.id])
            if inside and not pl['external']:
                left = holes[h][0]//each*each
                if not (area[0]>=left-EDGE and area[2]<=left+board['cols']-1+EDGE
                        and area[1]>=-EDGE and area[3]<=board['rows']-1+EDGE):
                    continue
            if any(overlap(area,b) for b in used.candidates(area)):
                continue
            if board['kind']=='breadboard':
                roots = [graph.root(a) for a in pl['pins'].values()]
                if len(set(roots)) != len(roots) or any(r in claimed for r in roots):
                    continue
                claimed.update(dict.fromkeys(roots))
            board['placements'][p.id] = pl
            used.add(area)
            break
        else:
            raise ValueError(f'Cannot place {p.id}. Check available space and pitch. {cause}')


# A link through a body is kept only when the alternative is this many pitches longer.
DETOUR = 6


def through(a, b, area):
    """Whether the straight link a-b enters the open rectangle of a body."""
    lo, hi = 0., 1.
    for axis in (0, 1):
        start, delta = a[axis], b[axis]-a[axis]
        near, far = area[axis]+1e-6, area[axis+2]-1e-6
        if abs(delta) < 1e-12:
            if not near < start < far:
                return False
            continue
        t0, t1 = sorted(((near-start)/delta, (far-start)/delta))
        lo, hi = max(lo, t0), min(hi, t1)
        if lo >= hi:
            return False
    return True


def body(board, pl):
    """Rectangle of the body alone, without the leads that reach the holes."""
    size = CATALOG[pl['package']]['body_mm']
    if not size:
        return box(board, pl)
    x0, y0, x1, y1 = box(board, pl)
    half = [side/board['pitch_mm']/2 for side in size[:2]]
    if pl['rotation']%180:
        half.reverse()
    x, y = (x0+x1)/2, (y0+y1)/2
    return (x-half[0], y-half[1], x+half[0], y+half[1])


def bounds_tree(areas):
    """Split bodies into spatial groups with conservative integer bounds."""
    bounds = (math.floor(min(a[0] for a in areas)), math.floor(min(a[1] for a in areas)),
              math.ceil(max(a[2] for a in areas)), math.ceil(max(a[3] for a in areas)))
    if len(areas) <= 4:
        return bounds, (), areas
    axis = int(bounds[3]-bounds[1] > bounds[2]-bounds[0])
    areas.sort(key=lambda a: a[axis]+a[axis+2])
    mid = len(areas)//2
    return bounds, (bounds_tree(areas[:mid]), bounds_tree(areas[mid:])), ()


def covered(here, there, tree):
    """Prune groups whose bounds miss the segment, then test the exact bodies."""
    ax, ay = here
    bx, by = there
    x0, x1 = min(ax,bx), max(ax,bx)
    y0, y1 = min(ay,by), max(ay,by)
    # Project onto the line's normal to reject bounds wholly on either side.
    nx, ny = ay-by, bx-ax
    line = nx*ax + ny*ay
    stack = [tree]
    while stack:
        (left, top, right, bottom), branches, areas = stack.pop()
        if right<x0 or left>x1 or bottom<y0 or top>y1:
            continue
        low_x, high_x = (left,right) if nx>=0 else (right,left)
        low_y, high_y = (top,bottom) if ny>=0 else (bottom,top)
        if nx*low_x+ny*low_y > line or nx*high_x+ny*high_y < line:
            continue
        for area in areas:
            if (area[0]<=x1 and area[2]>=x0 and area[1]<=y1 and area[3]>=y0
                    and through(here,there,area)):
                return True
        stack.extend(branches)
    return False


def route(circuit,b,check):
    terminals = contacts(b)
    expected = intended(circuit)
    labels = {h:expected[t] for t,h in terminals.items()}
    if b['kind']=='stripboard':
        for line in b['groups']:
            last = None
            for i,h in enumerate(line):
                if h in labels:
                    if last is not None and last!=labels[h]:
                        b['cuts'].append([line[i-1],h])
                    last = labels[h]
    graph = Conductors(b)
    by_net = defaultdict(set)
    owners = {}
    for h,n in labels.items():
        r = graph.root(h)
        if owners.setdefault(r,n)!=n:
            raise ValueError('Locked pins shorted at '+h)
        by_net[n].add(r)
    if b['power']:
        by_net['0'].add(graph.root(b['power']['L-'][0]))
        supply = next((p.a for p in circuit.parts if p.id[0]=='V' and p.b=='0' and p.value>0),None)
        if supply:
            by_net[supply].add(graph.root(b['power']['L+'][0]))
    available = graph.groups()
    # Wires of a turret board run underneath, clear of the bodies.
    bodies = [] if b['kind']=='turretboard' else [
        body(b,v) for v in b['placements'].values() if not v['external']]
    obstacles = bounds_tree(bodies) if bodies else None
    used = set(b['unused'])
    if b['kind']=='breadboard':
        used.update(labels)
    holes = b['holes']
    available = {r: [(h, holes[h]) for h in group if h not in used]
                 for r, group in available.items()}
    # Original bounds stay conservative as jumper endpoints are consumed.
    bounds = {}
    for r, group in available.items():
        if group:
            xs, ys = zip(*(point for _, point in group))
            bounds[r] = min(xs), min(ys), max(xs), max(ys)
    def nearest(a,d,best):
        """The shortest free link between groups a and d, when it beats `best`."""
        if not available[a] or not available[d]:
            return best
        if best is not None:
            ax0, ay0, ax1, ay1 = bounds[a]
            dx0, dy0, dx1, dy1 = bounds[d]
            if math.dist((0,0), (max(0,ax0-dx1,dx0-ax1), max(0,ay0-dy1,dy0-ay1))) > best[0]:
                return best
        for x, here in available[a]:
            for y, there in available[d]:
                edge = (math.dist(here,there),x,y)
                if best is not None and edge>=best:
                    continue
                if obstacles and covered(here,there,obstacles):
                    edge = (edge[0]+DETOUR,x,y)
                if best is None or edge<best:
                    best = edge
        return best
    for n,roots in sorted(by_net.items()):
        tree = [min(roots)]
        roots.discard(tree[0])
        # The best link from the tree to each group still outside it.
        links = {}
        for d in roots:
            check()
            links[d] = nearest(tree[0],d,None)
        while roots:
            reachable = [(*links[d],d) for d in roots if links[d] is not None]
            if not reachable:
                raise ValueError('No free contact for '+n)
            _,x,y,d = min(reachable)
            # A consumed contact can only make an old link worse. Refresh it
            # when its lower bound reaches the front, before committing to it.
            if x in used or y in used:
                check()
                links[d] = None
                if available[d]:
                    for a in reversed(tree):
                        links[d] = nearest(a,d,links[d])
                continue
            b['jumpers'].append([x,y])
            roots.remove(d)
            tree.append(d)
            if b['kind']=='breadboard':
                used.update((x,y))
                a = graph.root(x)
                available[a] = [(h, point) for h, point in available[a] if h != x]
                available[d] = [(h, point) for h, point in available[d] if h != y]
            for e in roots:
                check()
                links[e] = nearest(d,e,links[e]) if available[e] else None


def cost(b,weights):
    holes=b['holes']
    xy=[holes[h] for h in contacts(b).values()]
    xs,ys=zip(*xy)
    edges = [(holes[a],holes[d]) for a,d in b['jumpers']]
    def side(a,d,c):
        return (d[0]-a[0])*(c[1]-a[1])-(d[1]-a[1])*(c[0]-a[0])
    crossings = sum(side(a,d,e)*side(a,d,f)<0 and side(e,f,a)*side(e,f,d)<0
                    for i,(a,d) in enumerate(edges) for e,f in edges[:i])
    metrics = dict(area=(max(xs)-min(xs)+1)*(max(ys)-min(ys)+1),
                   length=sum(math.dist(*edge) for edge in edges),
                   jumpers=len(edges),cuts=len(b['cuts']),crossings=crossings)
    score = 0
    for key,default in dict(area=.1,length=1,jumpers=3,cuts=2,crossings=4).items():
        w = float(weights.get(key,default))
        if not 0<=w<=10000:
            raise ValueError('Invalid routing weight')
        score += w*metrics[key]
    return dict(metrics,score=score)


# Time for one layout. Only circuits of hundreds of parts come near it.
MAX_SECONDS = 90.


def too_small(errors):
    """Whether a larger board may help: the parts or the links found no room."""
    return any(e.startswith(('Cannot place','No free contact')) and 'pitch mismatch' not in e for e in errors)


def generate(circuit,previous,data):
    timeout = min(MAX_SECONDS,max(.01,float(data.get('timeout',MAX_SECONDS))))
    limit = time.monotonic()+timeout
    cancel = data.get('cancel')
    def check():
        if time.monotonic()>limit:
            raise TimeoutError('Routing time limit reached')
        if cancel is not None and cancel.is_set():
            raise TimeoutError('Routing cancelled')
    check()
    circuit.validate_network()
    if exclusions(circuit,data):
        raise ValueError('; '.join(exclusions(circuit,data)))
    same = previous and previous['kind']==data['kind']
    opts = {**(previous if same else {}),**data}
    sizes = [opts.get('size',830)]
    if opts['kind']=='breadboard' and 'size' not in opts and 'rows' not in opts:
        sizes=[170,400,830]
    errors = []
    parts = {p.id:p for p in circuit.parts}
    wanted, recommended = needs(circuit), recommend(circuit)
    turrets = opts['kind']=='turretboard'
    if turrets:
        from . import turrets as board
        from .turret_locate import locate as locate_turrets
        kept = {k:v['package'] for k,v in (previous['placements'] if same else {}).items()}
        fixed = any(v['locked'] for v in previous['placements'].values()) if same else False
        # A locked part keeps the row spacing it was placed with.
        limits = dict({'gap':previous['gap']} if fixed else {},**data)
        sizes = board.sizes(circuit,opts,limits,{**recommended,**kept,**data.get('packages',{})})
        if not data.get('unused'):
            sizes = [dict(s,unused=[]) for s in sizes]
        boards = sizes
    else:
        boards = [dict(opts,size=size) for size in sizes]
    asked = len(boards)
    if not turrets:
        boards += larger(boards[-1],data)
    # Every terminal needs its own contact: smaller boards cannot do.
    pins = sum(len(p.pin_keys()) for p in circuit.parts)
    for turn,shape in enumerate(boards):
        best = None
        if turn>=asked:
            # The board asked for is too small. The next ones replace its message.
            if not too_small(errors):
                break
            plan = definition(shape)
            spots = plan['rows']*plan['copies']*(2 if plan['kind']=='breadboard' else plan['cols'])
            if pins>spots and turn<len(boards)-1:
                continue
            errors = []
        for parallel in ([False] if opts['kind'] in ('breadboard','turretboard') else [False,True]):
            check()
            try:
                b = blank(shape)
            except ValueError as exc:
                if not turrets:
                    raise
                errors.append(str(exc))
                continue
            if same:
                b['placements'] = {k:v for k,v in previous['placements'].items() if v['locked']}
                b['packages'] = {k:v['package'] for k,v in previous['placements'].items()}
            # Bodies that do not suit the voltages or power give way to documented ones;
            # a choice made now, or a locked part, stays.
            choices = b.setdefault('packages',{})
            for name,key in recommended.items():
                old = choices.get(name)
                if name not in b['placements'] and (not old or not suits(parts[name],old,wanted.get(name))):
                    choices[name] = key
            choices.update(data.get('packages',{}))
            try:
                problems,_ = geometry(circuit,b)
                if problems:
                    raise ValueError('; '.join(problems))
                if turrets:
                    locate_turrets(circuit,b,check)
                    if not data.get('cols'):
                        b = board.trim(b,blank)
                else:
                    locate(circuit,b,check,parallel)
                route(circuit,b,check)
                report = validate(circuit,b)
                if not report['valid']:
                    raise ValueError('; '.join(report['errors']))
                b['cost']=cost(b,data.get('weights',{}))
                check()
                if not best or b['cost']['score']<best['cost']['score']:
                    best=b
            except ValueError as exc:
                errors.append(str(exc))
        if best:
            return best
    raise ValueError('Routing failed. '+' / '.join(dict.fromkeys(errors)))
