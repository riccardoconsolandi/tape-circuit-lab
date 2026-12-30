import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

/// What a schematic part puts on the page, already rotated and placed.
class WireObstacle {
  const WireObstacle(this.body, this.leads);
  final Rect body;
  final List<(Offset, Offset)> leads;
}

/// Wire colours that read on the dark sheet. None is close to the amber of a
/// selection, the blue of what an assistant shows or the white of the symbols.
const netPalette = [
  Color(0xff78deba), // green
  Color(0xfff2e05a), // yellow
  Color(0xffb79cff), // violet
  Color(0xffff8fc7), // pink
  Color(0xff6f8dff), // blue
  Color(0xffa6e35a), // lime
  Color(0xffd9a27e), // tan
  Color(0xff2fbfc4), // teal
];
const groundColour = Color(0xff9aa5b1), supplyColour = Color(0xffff6464);

/// A colour for every net. [nets] holds the nets of each part, in drawing order.
///
/// The name of a net chooses its colour, so it stays while the circuit is
/// edited. A net takes the next colour that no other net has; once all are in
/// use, one that no net on the same parts has. Later parts never recolour the
/// nets drawn before them. Ground and supplies always have their own.
Map<String, Color> netColours(
  List<List<String>> nets, {
  bool Function(String)? isSupply,
}) {
  final near = <String, Set<String>>{};
  for (final part in nets) {
    for (final net in part) {
      near.putIfAbsent(net, () => {}).addAll(part);
    }
  }
  final found = <String, Color>{};
  for (final MapEntry(key: net, value: others) in near.entries) {
    if (net == '0') {
      found[net] = groundColour;
    } else if (isSupply?.call(net) ?? false) {
      found[net] = supplyColour;
    } else {
      final first = net.codeUnits.fold(0, (h, c) => (h * 31 + c) & 0xffffff);
      final turn = [
        for (var i = 0; i < netPalette.length; i++)
          netPalette[(first + i) % netPalette.length],
      ];
      final used = found.values.toSet();
      final beside = {for (final other in others) ?found[other]};
      found[net] = turn.firstWhere(
        (c) => !used.contains(c),
        orElse: () => turn.firstWhere(
          (c) => !beside.contains(c),
          orElse: () => turn.first,
        ),
      );
    }
  }
  return found;
}

/// Drawn wires. Purely visual: connectivity always comes from the net names.
class WireRoutes {
  const WireRoutes(this.wires, this.junctions);
  final List<(String, List<Offset>)> wires;
  final List<(String, Offset)> junctions;
}

/// Orthogonal wires that never touch another net's terminal, never run along
/// another wire and never enter a symbol. Different nets may only cross at a
/// right angle, without a dot. A terminal that cannot be reached keeps just its
/// net name, which is enough to identify the connection. Ground (`0`) is drawn
/// with its own symbol, never with wires.
WireRoutes routeWires(
  Map<String, List<Offset>> nets,
  List<WireObstacle> obstacles,
) {
  final pins = nets.values.expand((v) => v).toList();
  if (pins.isEmpty) return const WireRoutes([], []);
  // Terminals define the lines; the others keep a readable distance from them.
  List<double> lines(Iterable<double> fixed, Iterable<double> free) {
    final all = fixed.toSet();
    for (final v in free) {
      if (!all.any((k) => (k - v).abs() < 10)) all.add(v);
    }
    return all.toList()..sort();
  }

  final grid = _Grid(
    lines(pins.map((p) => p.dx), [
      for (final p in pins) ...[p.dx - 20, p.dx + 20],
      for (final o in obstacles) ...[o.body.left - 10, o.body.right + 10],
    ]),
    lines(pins.map((p) => p.dy), [
      for (final p in pins) ...[p.dy - 20, p.dy + 20],
      for (final o in obstacles) ...[o.body.top - 10, o.body.bottom + 10],
    ]),
  );
  for (final o in obstacles) {
    grid.block(o);
  }
  final names = nets.keys.toList();
  for (final (net, name) in names.indexed) {
    for (final pin in nets[name]!) {
      grid.claimPin(grid.at(pin), net);
    }
  }
  // Short nets first: they have the fewest alternatives.
  double spread(List<Offset> pins) {
    var area = Rect.fromPoints(pins.first, pins.first);
    for (final p in pins) {
      area = area.expandToInclude(Rect.fromPoints(p, p));
    }
    return area.width + area.height;
  }

  final order = [
    for (final (net, name) in names.indexed)
      if (name != '0' && nets[name]!.length > 1) (net, spread(nets[name]!)),
  ]..sort((a, b) => a.$2 != b.$2 ? a.$2.compareTo(b.$2) : a.$1 - b.$1);
  final wires = <(String, List<Offset>)>[], junctions = <(String, Offset)>[];
  for (final (net, _) in order) {
    final pins = {for (final p in nets[names[net]]!) grid.at(p)};
    final waiting = {...pins};
    var tree = <int>{waiting.first};
    waiting.remove(waiting.first);
    final degree = <int, int>{for (final p in pins) p: 1};
    while (waiting.isNotEmpty) {
      final path = grid.search(tree, waiting, net);
      if (path == null) {
        // Start again from a terminal that is still loose.
        tree = {waiting.first};
        waiting.remove(waiting.first);
        continue;
      }
      grid.occupy(path, net);
      for (var i = 0; i < path.length; i++) {
        final inner = i > 0 && i < path.length - 1;
        degree[path[i]] = (degree[path[i]] ?? 0) + (inner ? 2 : 1);
      }
      tree.addAll(path);
      waiting.removeAll(path);
      wires.add((names[net], grid.corners(path)));
    }
    for (final MapEntry(:key, :value) in degree.entries) {
      if (value > 2) junctions.add((names[net], grid.offset(key)));
    }
  }
  return WireRoutes(wires, junctions);
}

class _Grid {
  _Grid(this.xs, this.ys)
    : w = xs.length,
      h = ys.length,
      right = Int32List(xs.length * ys.length),
      down = Int32List(xs.length * ys.length),
      pins = Int32List(xs.length * ys.length)
        ..fillRange(0, xs.length * ys.length, -1),
      lead = Uint8List(xs.length * ys.length),
      turned = Int32List(xs.length * ys.length)
        ..fillRange(0, xs.length * ys.length, -1),
      xIndex = {for (final (i, x) in xs.indexed) x: i},
      yIndex = {for (final (i, y) in ys.indexed) y: i};
  final List<double> xs, ys;
  final int w, h;

  /// Per edge towards the right or down: 0 free, -1 blocked, net + 1 in use.
  final Int32List right, down;

  /// Net owning the terminal at a node, or -1.
  final Int32List pins;
  final Uint8List lead;

  /// Nodes beyond which a search is directed.
  static const largeSheet = 20000;

  /// Work of the last search, cleared where it was used.
  late final cost = Float64List(w * h * 2)
    ..fillRange(0, w * h * 2, double.infinity);
  late final back = Int32List(w * h * 2)..fillRange(0, w * h * 2, -1);
  final _touched = <int>[];

  /// Net with a corner, end or branch at a node, or -1.
  final Int32List turned;
  final Map<double, int> xIndex, yIndex;

  int at(Offset p) => yIndex[p.dy]! * w + xIndex[p.dx]!;
  Offset offset(int node) => Offset(xs[node % w], ys[node ~/ w]);

  void claimPin(int node, int net) =>
      pins[node] = pins[node] == -1 || pins[node] == net ? net : -2;

  void block(WireObstacle o) {
    final body = o.body;
    // Only the lines around the body: one before it and those inside.
    final (firstX, lastX) = _around(xs, body.left, body.right);
    final (firstY, lastY) = _around(ys, body.top, body.bottom);
    for (var j = firstY; j < lastY; j++) {
      for (var i = firstX; i < lastX; i++) {
        final n = j * w + i, x = xs[i], y = ys[j];
        final insideY = y > body.top && y < body.bottom;
        final insideX = x > body.left && x < body.right;
        if (i + 1 < w && insideY && xs[i + 1] > body.left && x < body.right) {
          right[n] = -1;
        }
        if (j + 1 < h && insideX && ys[j + 1] > body.top && y < body.bottom) {
          down[n] = -1;
        }
      }
    }
    for (final (a, b) in o.leads) {
      final flat = a.dy == b.dy;
      final low = flat ? math.min(a.dx, b.dx) : math.min(a.dy, b.dy);
      final high = flat ? math.max(a.dx, b.dx) : math.max(a.dy, b.dy);
      final line = flat ? yIndex[a.dy] : xIndex[a.dx];
      if (line == null) continue;
      final along = flat ? xs : ys;
      for (var i = 0; i < along.length; i++) {
        final n = flat ? line * w + i : i * w + line;
        if (along[i] > low && along[i] < high) lead[n] = 1;
        if (i + 1 < along.length && along[i] < high && along[i + 1] > low) {
          (flat ? right : down)[n] = -1;
        }
      }
    }
  }

  /// Range of lines from the last one at or before [low] to the first beyond [high].
  static (int, int) _around(List<double> lines, double low, double high) {
    int after(double v) {
      var a = 0, b = lines.length;
      while (a < b) {
        final m = (a + b) ~/ 2;
        lines[m] <= v ? a = m + 1 : b = m;
      }
      return a;
    }

    return (math.max(0, after(low) - 1), after(high));
  }

  void occupy(List<int> path, int net) {
    for (var i = 0; i < path.length; i++) {
      final n = path[i];
      if (i > 0) {
        final low = math.min(n, path[i - 1]);
        ((n - path[i - 1]).abs() == 1 ? right : down)[low] = net + 1;
      }
      final straight =
          i > 0 && i < path.length - 1 && n - path[i - 1] == path[i + 1] - n;
      if (!straight) turned[n] = net;
    }
  }

  List<Offset> corners(List<int> path) => [
    for (final (i, n) in path.indexed)
      if (i == 0 || i == path.length - 1 || n - path[i - 1] != path[i + 1] - n)
        offset(n),
  ];

  /// Whether another net has a wire through this node.
  bool foreign(int n, int net) {
    bool other(int e) => e > 0 && e != net + 1;
    final x = n % w;
    return other(right[n]) ||
        other(down[n]) ||
        (x > 0 && other(right[n - 1])) ||
        (n >= w && other(down[n - w]));
  }

  /// Cheapest path from any [from] node to any [to] node: length, then bends,
  /// then crossings. State is node × travel direction.
  List<int>? search(Set<int> from, Set<int> to, int net) {
    for (final state in _touched) {
      cost[state] = double.infinity;
      back[state] = -1;
    }
    _touched.clear();
    // On a large sheet the search leans towards the terminals to reach. The
    // straight distance never exceeds the real cost, so the path stays cheapest.
    var area = Rect.fromPoints(offset(to.first), offset(to.first));
    for (final n in to) {
      area = area.expandToInclude(Rect.fromPoints(offset(n), offset(n)));
    }
    final large = w * h > largeSheet;
    double ahead(double x, double y) => !large
        ? 0
        : math.max(0.0, math.max(area.left - x, x - area.right)) +
              math.max(0.0, math.max(area.top - y, y - area.bottom));
    final queue = _Heap();
    for (final n in from) {
      for (var d = 0; d < 2; d++) {
        cost[n * 2 + d] = 0;
        _touched.add(n * 2 + d);
        queue.add(ahead(xs[n % w], ys[n ~/ w]), n * 2 + d);
      }
    }
    while (queue.isNotEmpty) {
      final (reach, state) = queue.removeFirst();
      final n = state ~/ 2, direction = state % 2;
      final spent = cost[state];
      if (reach > spent + ahead(xs[n % w], ys[n ~/ w])) continue;
      if (to.contains(n)) {
        final path = <int>[];
        for (var s = state; s >= 0; s = back[s]) {
          path.add(s ~/ 2);
        }
        return path.reversed.toList();
      }
      final start = from.contains(n);
      final crossing = !start && (lead[n] == 1 || foreign(n, net));
      for (var way = 0; way < 4; way++) {
        final d = way ~/ 2, step = (way.isEven ? 1 : -1) * (d == 0 ? 1 : w);
        // Only straight across another wire or a lead: a corner looks joined.
        if (d != direction && crossing) continue;
        final x = n % w, next = n + step;
        if (next < 0 || next >= w * h) continue;
        if (d == 0 && (x + step < 0 || x + step >= w)) continue;
        final edge = (d == 0 ? right : down)[math.min(n, next)];
        if (edge != 0 && edge != net + 1) continue;
        if (pins[next] != -1 && pins[next] != net) continue;
        if (turned[next] != -1 && turned[next] != net) continue;
        final toX = xs[next % w], toY = ys[next ~/ w];
        final total =
            spent +
            (toX - xs[x]).abs() +
            (toY - ys[n ~/ w]).abs() +
            (d != direction && !start ? 30 : 0) +
            (lead[next] == 1 ? 200 : 0) +
            (foreign(next, net) ? 60 : 0);
        if (total < cost[next * 2 + d]) {
          if (cost[next * 2 + d] == double.infinity) _touched.add(next * 2 + d);
          cost[next * 2 + d] = total;
          back[next * 2 + d] = state;
          queue.add(total + ahead(toX, toY), next * 2 + d);
        }
      }
    }
    return null;
  }
}

/// Binary heap of states by cost.
class _Heap {
  final _costs = <double>[];
  final _states = <int>[];
  bool get isNotEmpty => _costs.isNotEmpty;

  void add(double cost, int state) {
    _costs.add(cost);
    _states.add(state);
    var i = _costs.length - 1;
    while (i > 0) {
      final up = (i - 1) ~/ 2;
      if (_costs[up] <= cost) break;
      _costs[i] = _costs[up];
      _states[i] = _states[up];
      i = up;
    }
    _costs[i] = cost;
    _states[i] = state;
  }

  (double, int) removeFirst() {
    final first = (_costs.first, _states.first);
    final cost = _costs.removeLast(), state = _states.removeLast();
    final length = _costs.length;
    if (length > 0) {
      var i = 0;
      while (true) {
        var next = 2 * i + 1;
        if (next >= length) break;
        if (next + 1 < length && _costs[next + 1] < _costs[next]) next++;
        if (_costs[next] >= cost) break;
        _costs[i] = _costs[next];
        _states[i] = _states[next];
        i = next;
      }
      _costs[i] = cost;
      _states[i] = state;
    }
    return first;
  }
}

/// One stretch of drawn wire between two terminals or junctions.
class WirePiece {
  const WirePiece(this.net, this.points);
  final String net;
  final List<Offset> points;

  (double, Offset) nearest(Offset at) {
    var best = (double.infinity, points.first);
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1], d = points[i] - a;
      final length = d.distanceSquared;
      final t = length == 0
          ? 0.0
          : (((at.dx - a.dx) * d.dx + (at.dy - a.dy) * d.dy) / length).clamp(
              0.0,
              1.0,
            );
      final q = a + d * t, gap = (at - q).distance;
      if (gap < best.$1) best = (gap, q);
    }
    return best;
  }
}

/// Cuts the drawn wires at every terminal and junction, so that each piece can
/// be picked and removed on its own.
List<WirePiece> wirePieces(WireRoutes routes, Map<String, List<Offset>> pins) {
  final pieces = <WirePiece>[];
  for (final (net, path) in routes.wires) {
    final nodes = {
      ...?pins[net],
      for (final (name, at) in routes.junctions)
        if (name == net) at,
    };
    var current = [path.first];
    for (var i = 1; i < path.length; i++) {
      final a = path[i - 1], b = path[i], length = (b - a).distance;
      final inner = [
        for (final n in nodes)
          if (n != a &&
              n != b &&
              ((n - a).distance + (b - n).distance - length).abs() < .01)
            n,
      ]..sort((p, q) => (p - a).distance.compareTo((q - a).distance));
      for (final n in inner) {
        pieces.add(WirePiece(net, [...current, n]));
        current = [n];
      }
      current.add(b);
      if (i < path.length - 1 && nodes.contains(b)) {
        pieces.add(WirePiece(net, current));
        current = [b];
      }
    }
    if (current.length > 1) pieces.add(WirePiece(net, current));
  }
  return pieces;
}

/// Terminals that leave the net when [cut] is removed: the smaller side, or the
/// far end when both are equal. Empty when the net stays joined another way.
/// Terminals drawn without a wire are never moved.
Set<Offset> detachedBy(
  WirePiece cut,
  List<WirePiece> pieces,
  Map<String, List<Offset>> pins,
) {
  final own = pins[cut.net] ?? const <Offset>[];
  Set<Offset> side(Offset from) {
    final reached = {from}, open = [from];
    while (open.isNotEmpty) {
      final n = open.removeLast();
      for (final p in pieces) {
        if (identical(p, cut) || p.net != cut.net) continue;
        for (final (a, b) in [
          (p.points.first, p.points.last),
          (p.points.last, p.points.first),
        ]) {
          if (a == n && reached.add(b)) open.add(b);
        }
      }
    }
    return reached;
  }

  final near = side(cut.points.first), far = side(cut.points.last);
  if (near.contains(cut.points.last)) return const {};
  int count(Set<Offset> s) => own.where(s.contains).length;
  final less = count(near) < count(far) ? near : far;
  return own.where(less.contains).toSet();
}
