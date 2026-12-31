part of 'main.dart';

const _timeModes = {'tran', 'audio', 'current', 'power', 'energy', 'headroom'};
const _spectrumModes = {'fft', 'imd'};
const _pairModes = {'ac', 'impedance', 'zout'};
const _frequencyModes = {
  ..._pairModes,
  ..._spectrumModes,
  'noise',
  'spectrum',
  'hum',
  'group_delay',
};
const plotColors = [
  mint,
  amber,
  Color(0xff8ab4ff),
  Color(0xffff8fa3),
  Color(0xffd7a6ff),
  Color(0xfffff28a),
  Color(0xff9be7ff),
  Color(0xffffffff),
];

/// How a result is looked at. Never changes the result.
@immutable
class PlotView {
  const PlotView({
    this.x,
    this.y = (0, 1),
    this.logX,
    this.logY = false,
    this.hidden = const {},
    this.colors = const {},
    this.a,
    this.b,
  });

  /// Visible abscissa in axis units (decades when logarithmic); null fits all.
  final (double, double)? x;

  /// Visible part of the automatic vertical range, from bottom (0) to top (1).
  final (double, double) y;
  final bool? logX;
  final bool logY;
  final Set<int> hidden;
  final Map<int, Color> colors;

  /// Cursors, as abscissae in the units of the result rows.
  final double? a, b;

  PlotView copy({
    (double, double)? Function()? x,
    (double, double)? y,
    bool? logX,
    bool? logY,
    Set<int>? hidden,
    Map<int, Color>? colors,
    double? Function()? a,
    double? Function()? b,
  }) => PlotView(
    x: x == null ? this.x : x(),
    y: y ?? this.y,
    logX: logX ?? this.logX,
    logY: logY ?? this.logY,
    hidden: hidden ?? this.hidden,
    colors: colors ?? this.colors,
    a: a == null ? this.a : a(),
    b: b == null ? this.b : b(),
  );
}

/// Lines drawn over a curve: frequency, size in the unit of the curve, kind.
List<(double, double, String)> plotLines(Json data) {
  final source = data['mode'] == 'ac'
      ? data['disturbance']
      : data['noise_report'];
  return [
    if (source case {'lines': final List lines})
      for (final e in lines)
        ((e[0] as num).toDouble(), (e[1] as num).toDouble(), '${e[2]}'),
  ];
}

const lineColors = {
  'signal': Color(0xffffffff),
  'harmonic': Color(0xff8ab4ff),
  // Not the amber of the phase, which can stand beside it.
  'hum': Color(0xffff8fa3),
};

/// The analysis behind a result: a family is read like its member curves.
String resultKind(Json data) =>
    data['mode'] == 'family' ? data['analysis'] : data['mode'];

/// The drawn channels of a result: column index and short name.
List<(int, String)> plotChannels(Json data) {
  final List rows = data['rows'];
  if (rows.isEmpty || data['mode'] == 'op') return const [];
  final mode = data['mode'];
  if (_pairModes.contains(mode)) {
    return [(1, mode == 'ac' ? 'dB' : 'Ω'), (2, '°')];
  }
  if (data['series'] case final List series) {
    final unit = '${data['control_unit'] ?? unitOf('${data['part']}')}';
    String name(Object? text) {
      final value = num.tryParse('$text');
      return value == null ? '$text' : siValue(value, unit, digits: 4);
    }

    return [
      for (final (i, text) in series.indexed)
        (i + 1, series.length == 1 ? 'I' : name(text)),
    ];
  }
  if (mode == 'tran' && rows.first.length > 2) {
    return [
      for (var j = 1; j < rows.first.length; j++)
        (j, 'V(${data['probes'][j - 1]})'),
    ];
  }
  return [(1, mode == 'current' ? 'I' : 'V(${data['probe']})')];
}

/// Abscissa geometry, shared by the painter and the pointer.
class PlotAxis {
  PlotAxis(this.data, List<List> traces, PlotView view, double plotWidth)
    : mode = resultKind(data),
      width = plotWidth - 178 {
    final spectrum = _spectrumModes.contains(mode);
    log =
        _frequencyModes.contains(mode) &&
        (view.logX ?? data['frequency_scale'] != 'linear');
    shift = spectrum && log
        ? traces
              .map<double>((t) => t.length > 1 ? t[1][0].toDouble() : 1.0)
              .reduce(math.min)
        : 0;
    time = _timeModes.contains(mode);
    // ngspice sweeps, time rows and FFT bins have increasing abscissae.
    full = (
      traces.map((t) => of(t.first[0])).reduce(math.min),
      traces.map((t) => of(t.last[0])).reduce(math.max),
    );
    final (low, high) = view.x ?? full;
    left = low;
    right = high;
  }
  final Json data;
  final String mode;
  final double width;
  late final bool log, time;
  late final double shift, left, right;
  late final (double, double) full;

  double of(num raw) => log
      ? math.log(math.max(1e-30, raw + shift)) / math.ln10
      : raw.toDouble() * (time ? 1000 : 1);
  double raw(double axis) => log
      ? math.max(0, math.pow(10, axis) - shift).toDouble()
      : axis / (time ? 1000 : 1);
  double pixel(num raw) =>
      88 + (of(raw) - left) / math.max(1e-14, right - left) * width;
  double axisAt(double px) => left + (px - 88) / width * (right - left);
}

/// Row nearest to a raw abscissa, on the stored samples.
List? plotRow(List rows, double x) {
  if (rows.isEmpty) return null;
  var lo = 0, hi = rows.length - 1;
  while (lo < hi) {
    final mid = (lo + hi) ~/ 2;
    if (rows[mid][0] < x) {
      lo = mid + 1;
    } else {
      hi = mid;
    }
  }
  if (lo > 0 && (rows[lo - 1][0] - x).abs() < (rows[lo][0] - x).abs()) lo--;
  return rows[lo];
}

double _decibel(num v) => 20 * math.log(math.max(1e-15, v)) / math.ln10;

/// Zoom, cursors, scales and traces around a result.
class PlotPanel extends StatefulWidget {
  const PlotPanel({
    super.key,
    required this.data,
    this.reference,
    this.repaintKey,
  });
  final Json data;
  final Json? reference;
  final Key? repaintKey;

  @override
  State<PlotPanel> createState() => _PlotPanelState();
}

class _PlotPanelState extends State<PlotPanel> {
  late PlotView view = PlotView(logY: spread);

  /// Noise covers many decades: only a logarithmic scale shows all of it.
  bool get spread => widget.data['mode'] == 'noise';
  double? hover;
  bool placeB = false;
  double width = 0, pinch = 1;
  (double, double)? dragX;
  (double, double) dragY = (0, 1);
  Offset dragStart = Offset.zero;

  @override
  void didUpdateWidget(PlotPanel old) {
    super.didUpdateWidget(old);
    final a = old.data, b = widget.data;
    if (a['mode'] != b['mode'] ||
        jsonEncode(a['probes']) != jsonEncode(b['probes']) ||
        jsonEncode(a['series']) != jsonEncode(b['series'])) {
      view = PlotView(colors: view.colors, logY: spread);
      placeB = false;
    } else if (!identical(a, b)) {
      // Same analysis again: keep the scales, drop a window outside the data.
      view = view.copy(x: () => null, y: (0, 1));
    }
  }

  List get rows => widget.data['rows'];
  PlotAxis get axis => PlotAxis(
    widget.data,
    Plot.tracesOf(widget.data, widget.reference),
    view,
    width,
  );
  bool get plottable => rows.length > 1 && widget.data['mode'] != 'op';

  void zoom(double factor, [double? at]) {
    final g = axis;
    final centre = at == null ? (g.left + g.right) / 2 : g.axisAt(at);
    final (low, high) = g.full;
    final span = ((g.right - g.left) * factor)
        .clamp((high - low) * 1e-5, high - low)
        .toDouble();
    double left = centre - (centre - g.left) / (g.right - g.left) * span;
    left = left.clamp(low, high - span).toDouble();
    setState(
      () => view = view.copy(
        x: () => span >= (high - low) * .9999 ? null : (left, left + span),
      ),
    );
  }

  void zoomY(double factor, double fraction) {
    final (low, high) = view.y;
    final at = low + (high - low) * fraction;
    final span = ((high - low) * factor).clamp(1e-3, 1.0);
    final bottom = (at - fraction * span).clamp(0.0, 1 - span);
    setState(() => view = view.copy(y: (bottom, bottom + span)));
  }

  void pan(Offset delta, double height) {
    final start = dragX ?? axis.full;
    final (low, high) = axis.full;
    final span = start.$2 - start.$1;
    final double left = (start.$1 - delta.dx / axis.width * span).clamp(
      low,
      math.max(low, high - span),
    );
    final tall = dragY.$2 - dragY.$1;
    final bottom = (dragY.$1 + delta.dy / height * tall).clamp(0.0, 1 - tall);
    setState(
      () => view = view.copy(
        x: () => dragX == null ? null : (left, left + span),
        y: (bottom, bottom + tall),
      ),
    );
  }

  void place(double px) {
    if (px < 88 || px > width - 90) return;
    final row = plotRow(rows, axis.raw(axis.axisAt(px)));
    if (row == null) return;
    final x = (row[0] as num).toDouble();
    setState(() {
      view = placeB ? view.copy(b: () => x) : view.copy(a: () => x);
      placeB = !placeB;
    });
  }

  String get abscissaUnit => axis.time
      ? 's'
      : _frequencyModes.contains(axis.mode)
      ? 'Hz'
      : switch (axis.mode) {
          'dc' || 'curves' => 'V',
          'temperature' => '°C',
          _ => '',
        };

  String ordinate(int column, num? v) {
    if (v == null) return '–';
    final mode = widget.data['mode'];
    if (mode == 'family' && widget.data['analysis'] == 'ac') {
      return '${v.toStringAsFixed(3)} dB';
    }
    if (_pairModes.contains(mode)) {
      if (column == 2) return '${v.toStringAsFixed(2)}°';
      return mode == 'ac'
          ? '${v.toStringAsFixed(3)} dB'
          : siValue(v, 'Ω', digits: 5);
    }
    if (mode == 'fft' && widget.data['spectrum_unit'] == 'V² rms') {
      return '${v.toStringAsPrecision(5)} V²';
    }
    return switch (mode) {
      'current' || 'curves' => siValue(v, 'A', digits: 5),
      'power' => siValue(v, 'W', digits: 5),
      'energy' => siValue(v, 'J', digits: 5),
      'noise' => siValue(v, 'V/√Hz', digits: 5),
      'hum' => siValue(v, 'V rms', digits: 5),
      'spectrum' => '${v.toStringAsFixed(1)} dBV',
      'group_delay' => siValue(v, 's', digits: 5),
      'sensitivity' => v.toStringAsPrecision(5),
      _ => siValue(v, 'V', digits: 5),
    };
  }

  num? level(int column, double? x) {
    if (x == null) return null;
    final num? v = plotRow(rows, x)?[column];
    final mode = widget.data['mode'];
    return v != null &&
            (column == 1 && mode == 'ac' ||
                mode == 'spectrum' ||
                mode == 'family' && widget.data['analysis'] == 'ac')
        ? _decibel(v)
        : v;
  }

  /// Every visible channel at one horizontal value, with units.
  String reading(double x) {
    // The channels of a gain or impedance are named after their unit.
    final named = !_pairModes.contains(widget.data['mode']);
    final values = [
      for (final (j, label) in plotChannels(widget.data))
        if (!view.hidden.contains(j))
          '${named ? '$label ' : ''}${ordinate(j, level(j, x))}',
    ];
    return '${siValue(x, abscissaUnit, digits: 5)}: ${values.join(', ')}';
  }

  /// The line under the pointer, or the value of the curve there.
  String pointed(double x) {
    (double, double, String)? nearest;
    final at = axis.pixel(x);
    for (final line in plotLines(widget.data)) {
      if ((axis.pixel(line.$1) - at).abs() < 6 &&
          (nearest == null || line.$2 > nearest.$2)) {
        nearest = line;
      }
    }
    if (nearest == null) return reading(x);
    final (f, size, kind) = nearest;
    final l = AppLocalizations.of(context);
    final name = switch (kind) {
      'signal' => l.lineSignal,
      'hum' => l.lineHum,
      _ => l.lineHarmonic,
    };
    final db = '${_decibel(size).toStringAsFixed(1)} dB';
    return '$name · ${siValue(f, 'Hz', digits: 5)}: ${switch (widget.data['mode']) {
      'ac' => db,
      'spectrum' => '${db}V · ${siValue(size, 'V', digits: 4)} RMS',
      _ => '${siValue(size, 'V', digits: 4)} RMS',
    }}';
  }

  /// Values at the cursors and their differences.
  String readout(AppLocalizations l) {
    final a = view.a, b = view.b;
    if (a == null && b == null) return l.plotCursorHint;
    final shown = [
      for (final c in plotChannels(widget.data))
        if (!view.hidden.contains(c.$1)) c,
    ];
    String at(String name, double? x) => x == null ? '' : '$name ${reading(x)}';
    final parts = [at('A', a), at('B', b)];
    if (a != null && b != null) {
      final dx = b - a;
      parts.add(
        'Δ ${siValue(dx, abscissaUnit, digits: 5)}: ${[for (final (j, label) in shown) '$label ${ordinate(j, level(j, b)! - level(j, a)!)}'].join(', ')}',
      );
      if (axis.time && dx != 0) {
        parts.add('1/Δt ${siValue(1 / dx.abs(), 'Hz', digits: 5)}');
      }
    }
    return parts.where((s) => s.isNotEmpty).join('   ·   ');
  }

  Widget tool(IconData icon, String tip, VoidCallback? press, [bool? on]) =>
      IconButton(
        icon: Icon(icon, size: 18),
        tooltip: tip,
        isSelected: on,
        visualDensity: VisualDensity.compact,
        color: on == true ? amber : mint,
        onPressed: press,
      );

  Widget toolbar(AppLocalizations l) {
    final channels = plotChannels(widget.data);
    final frequency = _frequencyModes.contains(resultKind(widget.data));
    return SizedBox(
      height: 34,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            tool(Icons.zoom_in, l.plotZoomIn, () => zoom(.5)),
            tool(Icons.zoom_out, l.plotZoomOut, () => zoom(2)),
            tool(
              Icons.fit_screen,
              l.plotFit,
              () => setState(() => view = view.copy(x: () => null, y: (0, 1))),
            ),
            if (frequency)
              TextButton(
                onPressed: () => setState(
                  () => view = view.copy(x: () => null, logX: !axis.log),
                ),
                child: Text(axis.log ? 'X log' : 'X lin'),
              ),
            if (Plot.positive.contains(widget.data['mode']))
              TextButton(
                onPressed: () =>
                    setState(() => view = view.copy(logY: !view.logY)),
                child: Text(view.logY ? 'Y log' : 'Y lin'),
              ),
            for (final (j, name) in channels) ...[
              PopupMenuButton<Color>(
                tooltip: l.plotColour(name),
                padding: EdgeInsets.zero,
                icon: Icon(
                  Icons.circle,
                  size: 14,
                  color: Plot.colourOf(j, view),
                ),
                onSelected: (c) => setState(
                  () => view = view.copy(colors: {...view.colors, j: c}),
                ),
                itemBuilder: (_) => [
                  for (final (i, c) in plotColors.indexed)
                    PopupMenuItem(
                      height: 30,
                      value: c,
                      child: Row(
                        children: [
                          Icon(Icons.circle, size: 16, color: c),
                          Text('  ${i + 1}'),
                        ],
                      ),
                    ),
                ],
              ),
              if (channels.length > 1)
                Tooltip(
                  message: l.plotTrace(name),
                  child: TextButton(
                    onPressed: () => setState(() {
                      final hidden = {...view.hidden};
                      if (!hidden.remove(j) &&
                          hidden.length < channels.length - 1) {
                        hidden.add(j);
                      }
                      view = view.copy(hidden: hidden);
                    }),
                    child: Text(
                      name,
                      style: TextStyle(
                        color: Plot.colourOf(j, view),
                        decoration: view.hidden.contains(j)
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                  ),
                ),
            ],
            if (view.a != null || view.b != null)
              tool(
                Icons.clear,
                l.plotClearCursors,
                () => setState(() {
                  view = view.copy(a: () => null, b: () => null);
                  placeB = false;
                }),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                readout(l),
                key: const ValueKey('plot-readout'),
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Plot.say = (text) => backendText(l.localeName, text);
    Plot.lineNames = {
      'signal': l.lineSignal,
      'harmonic': l.lineHarmonics,
      'hum': l.lineHum,
    };
    Plot.modeName = (mode) => analysisName(l, mode);
    return LayoutBuilder(
      builder: (context, box) {
        width = box.maxWidth;
        final interactive = plottable && width > 200;
        final height = box.maxHeight - (interactive ? 34 : 0) - 68;
        final plot = RepaintBoundary(
          key: widget.repaintKey,
          child: CustomPaint(
            size: Size.infinite,
            painter: Plot(widget.data, widget.reference, hover, view, pointed),
          ),
        );
        if (!interactive) return plot;
        return Column(
          children: [
            ColoredBox(color: ink, child: toolbar(l)),
            Expanded(
              child: Listener(
                onPointerSignal: (e) {
                  if (e is! PointerScrollEvent) return;
                  final step = e.scrollDelta.dy == 0
                      ? e.scrollDelta.dx
                      : e.scrollDelta.dy;
                  final factor = math.exp((step / 300).clamp(-.5, .5));
                  if (HardwareKeyboard.instance.isShiftPressed) {
                    zoomY(
                      factor,
                      (1 - (e.localPosition.dy - 40) / height).clamp(0.0, 1.0),
                    );
                  } else {
                    zoom(factor, e.localPosition.dx.clamp(88.0, width - 90));
                  }
                },
                // Trackpad: two fingers pan, a pinch zooms.
                onPointerPanZoomStart: (e) {
                  dragX = view.x;
                  dragY = view.y;
                  pinch = 1;
                },
                onPointerPanZoomUpdate: (e) {
                  if (e.scale != 1 || pinch != 1) {
                    zoom(
                      pinch / e.scale,
                      e.localPosition.dx.clamp(88.0, width - 90),
                    );
                    pinch = e.scale;
                  } else {
                    pan(e.pan, height);
                  }
                },
                child: MouseRegion(
                  onHover: (e) => setState(() => hover = e.localPosition.dx),
                  onExit: (_) => setState(() => hover = null),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    supportedDevices: const {
                      PointerDeviceKind.mouse,
                      PointerDeviceKind.touch,
                      PointerDeviceKind.stylus,
                    },
                    onTapUp: (d) => place(d.localPosition.dx),
                    onPanStart: (d) {
                      dragStart = d.localPosition;
                      dragX = view.x;
                      dragY = view.y;
                    },
                    onPanUpdate: (d) =>
                        pan(d.localPosition - dragStart, height),
                    child: plot,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
