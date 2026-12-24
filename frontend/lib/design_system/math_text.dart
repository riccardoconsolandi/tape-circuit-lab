import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Typeset mathematics for a small part of TeX: `\frac`, `\sqrt`, `_`, `^`,
/// `\left( \right)`, `\text`, Greek letters and the usual operators.
/// Letters are italic variables; numbers, units and names are upright.
class MathView extends LeafRenderObjectWidget {
  final String tex;
  final double size;
  final Color color;
  const MathView(
    this.tex, {
    required this.size,
    required this.color,
    super.key,
  });

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderMath(tex, size * MediaQuery.textScalerOf(context).scale(1), color);

  @override
  void updateRenderObject(BuildContext context, RenderMath renderObject) =>
      renderObject.set(
        tex,
        size * MediaQuery.textScalerOf(context).scale(1),
        color,
      );
}

/// Prose with formulas between dollar signs.
class MathProse extends StatelessWidget {
  final String text;
  final TextStyle style;
  const MathProse(this.text, {required this.style, super.key});

  @override
  Widget build(BuildContext context) {
    if (!text.contains(r'$')) return Text(text, style: style);
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          for (final (i, s) in text.split(r'$').indexed)
            if (i.isEven)
              TextSpan(text: s)
            else
              WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: MediaQuery.withNoTextScaling(
                  child: MathView(
                    s,
                    size: (style.fontSize ?? 13) * 1.1,
                    color: style.color ?? const Color(0xff000000),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

const _symbols = {
  'cdot': '·',
  'approx': '≈',
  'pi': 'π',
  'tau': 'τ',
  'mu': 'μ',
  'beta': 'β',
  'omega': 'ω',
  'Sigma': 'Σ',
  'sum': 'Σ',
  'Omega': 'Ω',
  'le': '≤',
  'ge': '≥',
  'times': '×',
  'infty': '∞',
};
const _names = {'sin', 'cos', 'log', 'ln', 'exp'};
const _binary = {'+', '-', '−', '=', '≈', '·', '×', '≤', '≥'};

/// A formula in one line of plain characters, for screen readers and copying.
String plainMath(String tex) => _plain(_Parser(tex).row());

/// [text] with its formulas in plain characters.
String plainProse(String text) => [
  for (final (i, s) in text.split(r'$').indexed) i.isEven ? s : plainMath(s),
].join();

String _plain(List<_Node> row) => [
  for (final n in row)
    switch (n) {
      _Glyphs(:final text) => _binary.contains(text) ? ' $text ' : text,
      _Gap() => '  ',
      _Frac(:final top, :final bottom) => '${_group(top)}/${_group(bottom)}',
      _Root(:final inside) => '√(${_plain(inside)})',
      _Fence(:final open, :final close, :final inside) =>
        '$open${_plain(inside)}$close',
      _Script(:final base, :final sub, :final sup) =>
        '${_plain([base])}${sub == null ? '' : _plain(sub)}'
            '${switch (sup) {
              null => '',
              [_Glyphs(text: '2')] => '²',
              final s => '^${_group(s)}',
            }}',
    },
].join().replaceAll(RegExp(' {3,}'), '   ').trim();

String _group(List<_Node> row) {
  final s = _plain(row);
  return RegExp(r'^[^ +\-−·/]+$').hasMatch(s) ? s : '($s)';
}

sealed class _Node {
  const _Node();
}

class _Glyphs extends _Node {
  final String text;
  final bool italic;
  const _Glyphs(this.text, {this.italic = false});
}

class _Gap extends _Node {
  const _Gap();
}

class _Frac extends _Node {
  final List<_Node> top, bottom;
  const _Frac(this.top, this.bottom);
}

class _Root extends _Node {
  final List<_Node> inside;
  const _Root(this.inside);
}

class _Fence extends _Node {
  final String open, close;
  final List<_Node> inside;
  const _Fence(this.open, this.close, this.inside);
}

class _Script extends _Node {
  final _Node base;
  final List<_Node>? sub, sup;
  const _Script(this.base, this.sub, this.sup);
}

class _Parser {
  final String s;
  int at = 0;
  _Parser(this.s);

  bool get done => at >= s.length;
  Never _fail(String why) => throw FormatException(why, s, at);

  void _skip() {
    while (!done && s[at] == ' ') {
      at++;
    }
  }

  String _command() {
    final m = RegExp(r'\\([a-zA-Z]+|.)').matchAsPrefix(s, at);
    if (m == null) _fail('Expected a command');
    at = m.end;
    return m[1]!;
  }

  List<_Node> _braces() {
    _skip();
    if (done || s[at] != '{') _fail('Expected a group');
    at++;
    final inside = row('}');
    at++;
    return inside;
  }

  /// Nodes up to [end], which is left for the caller.
  List<_Node> row([String? end]) {
    final out = <_Node>[];
    while (true) {
      _skip();
      if (done) {
        if (end != null) _fail('Expected $end');
        return out;
      }
      if (end != null && s.startsWith(end, at)) return out;
      if (s[at] == '}') _fail('Unexpected }');
      out.add(_scripts(_atom()));
    }
  }

  _Node _scripts(_Node base) {
    List<_Node>? sub, sup;
    while (true) {
      _skip();
      if (done || s[at] != '_' && s[at] != '^') break;
      final low = s[at++] == '_';
      _skip();
      if (done) _fail('Expected a script');
      final inside = s[at] == '{' ? _braces() : [_atom()];
      low ? sub = _upright(inside) : sup = inside;
    }
    return sub == null && sup == null ? base : _Script(base, sub, sup);
  }

  /// A subscript of several letters is a name, not a product of variables.
  List<_Node> _upright(List<_Node> row) {
    if (row.length < 2 || row.any((n) => n is! _Glyphs)) return row;
    return [_Glyphs(row.map((n) => (n as _Glyphs).text).join())];
  }

  _Node _atom() {
    final c = s[at];
    if (c == '{') {
      final inside = _braces();
      return inside.length == 1 ? inside.first : _Fence('', '', inside);
    }
    if (c == r'\') {
      final name = _command();
      switch (name) {
        case 'frac' || 'tfrac':
          final top = _braces();
          return _Frac(top, _braces());
        case 'sqrt':
          return _Root(_braces());
        case 'text' || 'mathrm':
          _skip();
          if (done || s[at] != '{') _fail('Expected a group');
          final end = s.indexOf('}', at);
          if (end < 0) _fail('Expected }');
          final text = s.substring(at + 1, end);
          at = end + 1;
          return _Glyphs(text);
        case 'left':
          _skip();
          final open = s[at++];
          final inside = row(r'\right');
          _command();
          _skip();
          if (done) _fail('Expected a delimiter');
          return _Fence(open, s[at++], inside);
        case 'quad':
          return const _Gap();
        case ',' || ';' || ' ':
          return const _Glyphs('\u2009');
      }
      if (_names.contains(name)) return _Glyphs(name);
      final symbol = _symbols[name] ?? _fail('Unknown command $name');
      return _Glyphs(symbol, italic: 'πτμβω'.contains(symbol));
    }
    final number = RegExp(r'[0-9]+([.,][0-9]+)?').matchAsPrefix(s, at);
    if (number != null) {
      at = number.end;
      return _Glyphs(number[0]!);
    }
    at++;
    return c == '-'
        ? const _Glyphs('−')
        : c == '*'
        ? const _Glyphs('·')
        : _Glyphs(c, italic: RegExp('[a-zA-Z]').hasMatch(c));
  }
}

/// A measured piece: its width and its extent above and below the baseline.
class _Box {
  final double width, up, down;
  final void Function(Canvas, Offset baseline) paint;
  const _Box(this.width, this.up, this.down, this.paint);
}

class RenderMath extends RenderBox {
  RenderMath(this._tex, this._size, this._color);
  String _tex;
  double _size;
  Color _color;
  _Box? _cache;
  final _painters = <TextPainter>[];

  void set(String tex, double size, Color color) {
    if (tex == _tex && size == _size && color == _color) return;
    _tex = tex;
    _size = size;
    _color = color;
    _clear();
    markNeedsLayout();
    markNeedsSemanticsUpdate();
  }

  void _clear() {
    for (final p in _painters) {
      p.dispose();
    }
    _painters.clear();
    _cache = null;
  }

  @override
  void dispose() {
    _clear();
    super.dispose();
  }

  _Box get _box => _cache ??= _row(_Parser(_tex).row(), _size);

  Paint _pen(double size) => Paint()
    ..color = _color
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = math.max(1, size * .055);

  _Box _glyphs(_Glyphs g, double size) {
    final p = TextPainter(
      text: TextSpan(
        text: g.text,
        style: TextStyle(
          // The mathematics fonts that come with macOS.
          fontFamily: 'STIX Two Text',
          fontFamilyFallback: const ['STIX Two Math', 'Times New Roman'],
          fontSize: size,
          fontStyle: g.italic ? FontStyle.italic : FontStyle.normal,
          color: _color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    _painters.add(p);
    final base = p.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    // The height of the letters, without the space a line of text adds.
    return _Box(
      p.width,
      size * .72,
      size * .2,
      (c, at) => p.paint(c, at - Offset(0, base)),
    );
  }

  _Box _row(List<_Node> nodes, double size) {
    final items = <(double, _Box)>[];
    var x = 0.0, up = size * .5, down = 0.0;
    _Node? before;
    for (final n in nodes) {
      final operator = n is _Glyphs && _binary.contains(n.text);
      // A sign at the start, or after another operator, belongs to its number.
      final binary =
          operator &&
          before != null &&
          !(before is _Glyphs && _binary.contains(before.text));
      final named = before is _Glyphs && _names.contains(before.text);
      final box = _node(n, size);
      if (binary || named && n is! _Fence) x += size * (binary ? .24 : .16);
      items.add((x, box));
      x += box.width;
      if (binary) x += size * .24;
      up = math.max(up, box.up);
      down = math.max(down, box.down);
      before = n;
    }
    return _Box(x, up, down, (c, at) {
      for (final (dx, box) in items) {
        box.paint(c, at + Offset(dx, 0));
      }
    });
  }

  _Box _node(_Node n, double size) {
    switch (n) {
      case _Glyphs():
        return _glyphs(n, size);
      case _Gap():
        return _Box(size * 1.4, 0, 0, (_, _) {});
      case _Frac(:final top, :final bottom):
        final inner = math.max(size * .82, math.min(size, 9.0));
        final a = _row(top, inner), b = _row(bottom, inner);
        final axis = size * .26, gap = size * .2, side = size * .1;
        final w = math.max(a.width, b.width) + 2 * side + size * .1;
        final rise = axis + gap + a.down, drop = gap - axis + b.up;
        return _Box(w, rise + a.up, drop + b.down, (c, at) {
          c.drawLine(
            at + Offset(side * .5, -axis),
            at + Offset(w - side * .5, -axis),
            _pen(size),
          );
          a.paint(c, at + Offset((w - a.width) / 2, -rise));
          b.paint(c, at + Offset((w - b.width) / 2, drop));
        });
      case _Root(:final inside):
        final body = _row(inside, size);
        final hook = size * .62, over = body.up + size * .16;
        return _Box(hook + body.width + size * .12, over + 1, body.down, (
          c,
          at,
        ) {
          c.drawPath(
            Path()
              ..moveTo(at.dx + size * .06, at.dy - size * .24)
              ..lineTo(at.dx + size * .18, at.dy - size * .32)
              ..lineTo(at.dx + size * .34, at.dy + body.down)
              ..lineTo(at.dx + hook - size * .08, at.dy - over)
              ..lineTo(at.dx + hook + body.width + size * .08, at.dy - over),
            _pen(size),
          );
          body.paint(c, at + Offset(hook, 0));
        });
      case _Fence(:final open, :final close, :final inside):
        final body = _row(inside, size);
        final up = body.up + size * .06, down = body.down + size * .02;
        final wide = open.isEmpty ? 0.0 : size * .34;
        void fence(Canvas c, Offset at, String kind, bool left) {
          if (kind.isEmpty || kind == '.') return;
          final x0 = at.dx + (left ? wide * .75 : wide * .25);
          final x1 = at.dx + (left ? wide * .3 : wide * .7);
          final top = at.dy - up, bottom = at.dy + down;
          c.drawPath(
            kind == '|'
                ? (Path()
                    ..moveTo(at.dx + wide / 2, top)
                    ..lineTo(at.dx + wide / 2, bottom))
                : (Path()
                    ..moveTo(x0, top)
                    ..cubicTo(
                      x1,
                      top + (bottom - top) * .25,
                      x1,
                      top + (bottom - top) * .75,
                      x0,
                      bottom,
                    )),
            _pen(size),
          );
        }
        return _Box(body.width + 2 * wide, up, down, (c, at) {
          fence(c, at, open, true);
          body.paint(c, at + Offset(wide, 0));
          fence(c, at + Offset(wide + body.width, 0), close, false);
        });
      case _Script(:final base, :final sub, :final sup):
        final body = _node(base, size);
        final small = math.max(size * .68, math.min(size, 8.0));
        final low = sub == null ? null : _row(sub, small);
        final high = sup == null ? null : _row(sup, small);
        final fall = math.max(size * .2, body.down - size * .02);
        final rise = math.max(size * .36, body.up - small * .42);
        final lean = base is _Glyphs && base.italic ? size * .05 : size * .02;
        return _Box(
          body.width +
              size * .06 +
              math.max(low?.width ?? 0, (high?.width ?? 0) + lean),
          math.max(body.up, high == null ? 0 : rise + high.up),
          math.max(body.down, low == null ? 0 : fall + low.down),
          (c, at) {
            body.paint(c, at);
            low?.paint(c, at + Offset(body.width + size * .02, fall));
            high?.paint(c, at + Offset(body.width + size * .02 + lean, -rise));
          },
        );
    }
  }

  /// A formula wider than its place is drawn smaller, never cut.
  double _fit(BoxConstraints c) => _box.width <= c.maxWidth
      ? 1
      : math.max(.1, c.maxWidth / math.max(1, _box.width));

  Size _measure(BoxConstraints c) {
    final k = _fit(c);
    return c.constrain(Size(_box.width * k, (_box.up + _box.down + 2) * k));
  }

  @override
  double computeMinIntrinsicWidth(double height) => 0;
  @override
  double computeMaxIntrinsicWidth(double height) => _box.width;
  @override
  double computeMinIntrinsicHeight(double width) =>
      _measure(BoxConstraints(maxWidth: width)).height;
  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeMinIntrinsicHeight(width);
  @override
  Size computeDryLayout(BoxConstraints constraints) => _measure(constraints);
  @override
  double? computeDryBaseline(BoxConstraints constraints, TextBaseline _) =>
      (_box.up + 1) * _fit(constraints);
  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      (_box.up + 1) * _fit(constraints);

  @override
  void performLayout() => size = _measure(constraints);

  @override
  void paint(PaintingContext context, Offset offset) {
    final k = _fit(constraints), c = context.canvas;
    c.save();
    c.translate(offset.dx, offset.dy);
    c.scale(k);
    _box.paint(c, Offset(0, _box.up + 1));
    c.restore();
  }

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config
      ..isSemanticBoundary = true
      ..label = plainMath(_tex)
      ..textDirection = TextDirection.ltr;
  }
}
