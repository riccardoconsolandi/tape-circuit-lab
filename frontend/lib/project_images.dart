part of 'main.dart';

/// PNG images of what the project holds, drawn off screen for the archive:
/// the schematic, every generated board and every analysis that was run.
const _imageLimit = 1500000, _imageBudget = 7500000;

Future<Uint8List> paintPng(
  Size size,
  void Function(Canvas) paint, {
  double scale = 2,
  double longest = 3200,
}) async {
  var factor = math.min(scale, longest / math.max(size.width, size.height));
  while (true) {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(factor);
    paint(canvas);
    final picture = recorder.endRecording();
    final image = await picture.toImage(
      (size.width * factor).ceil(),
      (size.height * factor).ceil(),
    );
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    picture.dispose();
    image.dispose();
    final bytes = data!.buffer.asUint8List();
    if (bytes.length <= _imageLimit || factor < .3) return bytes;
    factor *= .7;
  }
}

/// A title band above a drawing, on the paper colour of the interface.
Future<Uint8List> titledPng(
  String title,
  Size size,
  Color paper,
  Color inkColour,
  void Function(Canvas) paint,
) {
  const band = 34.0;
  return paintPng(Size(size.width, size.height + band), (canvas) {
    canvas.drawRect(
      Offset.zero & Size(size.width, size.height + band),
      Paint()..color = paper,
    );
    final text = TextPainter(
      text: TextSpan(
        text: title,
        style: TextStyle(fontSize: 16, color: inkColour),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: math.max(0, size.width - 24));
    text.paint(canvas, const Offset(12, 8));
    canvas.save();
    canvas.translate(0, band);
    canvas.clipRect(Offset.zero & size);
    paint(canvas);
    canvas.restore();
  });
}

extension _ProjectImages on _Desk {
  Future<Map<String, String>> projectImages() async {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final paper = theme.colorScheme.surface, text = theme.colorScheme.onSurface;
    final title = projectName ?? 'TAPE Circuit Lab';
    final images = <String, String>{};
    var total = 0;
    void add(String name, Uint8List bytes) {
      // The whole archive is bounded: what does not fit is named, not cut.
      if (total + bytes.length > _imageBudget) {
        throw StateError('Project images are too large for one archive');
      }
      total += bytes.length;
      images[name] = base64Encode(bytes);
    }

    final drawn = List.from(circuit['parts'] as List? ?? const []);
    final box = drawingBounds(drawn, shownNote, annotations, textScale, areas);
    if (box != null) {
      final area = box.inflate(40);
      final board = Board(drawn, null, null, shownNote, null, 0)
        ..regionName = regionName
        ..wireWidth = wireWidth
        ..textScale = textScale
        ..annotations = annotations
        ..areas = areas;
      final sheet = canvasSize;
      add(
        'schematic',
        await titledPng(title, area.size, paper, text, (canvas) {
          canvas.translate(-area.left, -area.top);
          board.paint(canvas, sheet);
        }),
      );
    }

    final layouts = circuit['layouts'] as Map? ?? const {};
    final byId = {for (final p in drawn) p['id']: p};
    for (final kind in layouts.keys.cast<String>()) {
      final layout = layouts[kind] as Map;
      final answer = await send('list_physical_packages', {'kind': kind});
      final catalog = (answer as Map)['packages'] as Map? ?? const {};
      final sides = kind == 'stripboard' || kind == 'perfboard'
          ? const [false, true]
          : const [false];
      for (final copper in sides) {
        final geo = BoardGeometry(layout, copper);
        if (geo.size.isEmpty) continue;
        final painter = PhysicalPainter(
          geo,
          byId,
          catalog,
          null,
          const {},
          copper,
          null,
          offBoard: l.ui3dOffBoard,
        );
        final name = copper ? '$kind-copper' : kind;
        add(
          name,
          await titledPng('$title · $name', geo.size, paper, text, (canvas) {
            painter.paint(canvas, geo.size);
          }),
        );
      }
    }

    final kept = (await send('analyses') as Map)['analyses'] as Map;
    Plot.modeName = (mode) => analysisName(l, mode);
    for (final entry in kept.entries) {
      final data = Map<String, dynamic>.from(entry.value['result'] as Map);
      final stale = entry.value['stale'] == true;
      final mark = stale ? ' · ${l.imageStale}' : '';
      final name = '$title · ${analysisName(l, entry.key as String)}$mark';
      const size = Size(1100, 620);
      void Function(Canvas)? draw;
      if (data['mode'] == 'dynamic_transfer') {
        draw = (canvas) => paintTransfer(canvas, size, data, l);
      } else if (data['rows'] is List && (data['rows'] as List).isNotEmpty) {
        final plot = Plot(
          data,
          null,
          null,
          PlotView(logY: data['mode'] == 'noise'),
        );
        draw = (canvas) => plot.paint(canvas, size);
      }
      // A formula or a report has no curve: its numbers travel as JSON.
      if (draw == null) continue;
      add(
        'analysis-${entry.key}',
        await titledPng(name, size, paper, text, draw),
      );
    }
    return images;
  }

  /// The analyses saved with a project come back with it.
  Future<void> restoreAnalyses() async {
    final kept = (await send('analyses') as Map)['analyses'] as Map;
    if (!mounted) return;
    // ignore: invalid_use_of_protected_member
    setState(() {
      for (final entry in kept.entries) {
        if (entry.value['stale'] == true) continue;
        dashboard[entry.key as String] = {
          ...Map<String, dynamic>.from(entry.value['result'] as Map),
          'revision': rev,
        };
      }
    });
  }
}
