import 'dart:convert';
import 'dart:math' as math;
import 'package:dio/dio.dart';
import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../design_system/pin_names.dart';
import '../design_system/si.dart';
import '../design_system/error_text.dart';
import '../design_system/themes.dart';
import '../design_system/ui_text.dart';
import '../design_system/dialog.dart';
import '../lab.dart' show native;
import 'board_options.dart';
import 'package_catalog.dart';
import 'package_dialog.dart';
import 'board_cut.dart';
import 'board_text.dart';
import 'package_text.dart';
import 'render.dart';
import 'report_text.dart';
import 'step_text.dart';
import 'validation_text.dart';
import '../hum_marks.dart';
import 'viewer_3d/preview.dart';
import 'viewer_split.dart';

typedef BoardCommandData = Map<String, dynamic>;

const _emptyBoard = {
  'pitch_mm': 2.54,
  'holes': {
    'A1': [0, 0],
  },
};

class PhysicalEditor extends StatefulWidget {
  final String kind;
  final Map circuit;
  final String? selected;
  final void Function(String) select;
  final Future<dynamic> Function(String, BoardCommandData) command;
  final bool presenting;
  final Map? result;

  /// The user opened the assembly area: start its steps when they exist.
  final bool assembly;

  /// Part of the area given to the 3D view, and where a new choice goes.
  final double viewerShare;
  final ValueChanged<double>? onViewerShare;

  /// Where the hum comes from, until the board changes or the user closes it.
  final HumMarks? hum;
  final VoidCallback? onHumClosed;
  const PhysicalEditor({
    super.key,
    required this.kind,
    required this.circuit,
    required this.selected,
    required this.select,
    required this.command,
    required this.presenting,
    required this.result,
    this.assembly = false,
    this.viewerShare = 0.4,
    this.onViewerShare,
    this.hum,
    this.onHumClosed,
  });
  @override
  State<PhysicalEditor> createState() => _EditorState();
}

class _EditorState extends State<PhysicalEditor>
    with SingleTickerProviderStateMixin {
  Map get board => widget.circuit['layouts']?[widget.kind] ?? {};
  Map get parts => {for (final p in widget.circuit['parts']) p['id']: p};
  Map? get selected => board['placements']?[widget.selected];
  final view = TransformationController();
  late final pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
  );
  bool busy = false;
  bool show3d = false, only3d = false, fitPending = true;
  Size viewport = Size.zero;
  Matrix4? lastFit;
  String tool = 'Inspect',
      side = 'Top',
      message = 'Select a part or inspect a hole.';
  String? first, hover, dragging, target;
  Offset? start, startGlobal;
  bool moved = false, backgroundDrag = false;
  final boardPointers = <int>{};
  int? boardPointer;
  Map catalog = {};
  // What each component needs and which packages offer it, from the backend.
  Map selection = {};
  int partsGeneration = 0;
  final layers = <String, String>{};
  final chosenPackages = <String, String>{};
  Set<String> lit = {};
  Set<String> jumperHoles = {};
  Rect? occupiedAreaGrid;
  bool cutOutline = false;
  int inspectionGeneration = 0;
  List steps = [];
  int index = 0;
  BoardCommandData settings = {};
  late BoardGeometry geo;
  @override
  void initState() {
    super.initState();
    geo = BoardGeometry(board, false);
    if (widget.assembly) startAssembly();
    if (widget.hum != null) show3d = only3d = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => loadPackages());
  }

  Future<void> loadPackages() async {
    if (!mounted) return;
    final generation = ++partsGeneration;
    try {
      final data = await widget.command('list_physical_packages', {
        'kind': widget.kind,
      });
      if (mounted && generation == partsGeneration && data is Map) {
        setState(() {
          final packages = data['packages'] as Map? ?? {};
          if (catalog.isEmpty && packages.isNotEmpty && view.value == lastFit) {
            fitPending = true;
          }
          catalog = packages;
          selection = data['selection'] ?? {};
        });
      }
    } catch (e) {
      // A newer question replaces this one, whatever its answer.
      if (!mounted || generation != partsGeneration) return;
      if (e is DioException && e.response?.statusCode == 409) {
        // The circuit moved on while asking: ask again for the new revision.
        await Future<void>.delayed(const Duration(milliseconds: 300));
        if (mounted && generation == partsGeneration) await loadPackages();
        return;
      }
      setState(() => message = errorText(e));
    }
  }

  void startAssembly() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || steps.isNotEmpty) return;
      if (board['validation']?['valid'] == true) {
        run('generate_assembly_instructions');
      } else {
        setState(() => message = boardStrings(context).assemblyNeedsBoard);
      }
    });
  }

  /// Keep some of the surrounding board visible for editing.
  void fitBoard() {
    if (viewport.isEmpty || geo.size.isEmpty) return;
    final area = geo.occupiedBounds(catalog);
    final scale = math
        .min(viewport.width / area.width, viewport.height / area.height)
        .clamp(.15, 2.0);
    final offset = viewport.center(Offset.zero) - area.center * scale;
    lastFit = view.value = Matrix4.diagonal3Values(scale, scale, 1)
      ..setTranslationRaw(offset.dx, offset.dy, 0);
  }

  void stopGuide() {
    steps = [];
    index = 0;
    pulse.stop();
  }

  @override
  void didUpdateWidget(PhysicalEditor old) {
    super.didUpdateWidget(old);
    if (widget.assembly && !old.assembly) startAssembly();
    if (widget.hum != null && old.hum == null) show3d = only3d = true;
    if (!identical(old.circuit, widget.circuit) &&
        jsonEncode(old.circuit['parts']) !=
            jsonEncode(widget.circuit['parts'])) {
      // The old answer belongs to other values: show everything until it lands.
      selection = {};
      loadPackages();
    }
    if (old.kind != widget.kind || old.circuit != widget.circuit) {
      inspectionGeneration++;
      occupiedAreaGrid = null;
      final cropped = message == boardStrings(context).cutApplied;
      if (jumperHoles.isNotEmpty || lit.isNotEmpty || cropped) {
        message = 'Circuit changed • select a part or inspect a hole.';
      }
      if (old.kind != widget.kind) {
        tool = 'Inspect';
        side = layers[widget.kind] ?? 'Top';
        settings = {};
        fitPending = true;
      }
      geo = BoardGeometry(board, side != 'Top');
      final oldBoard = old.circuit['layouts']?[old.kind] as Map? ?? {};
      if (oldBoard.isEmpty ||
          oldBoard['holes']?.length != board['holes']?.length ||
          ((oldBoard['placements'] as Map?)?.isEmpty != false &&
              geo.placements.isNotEmpty)) {
        fitPending = true;
      }
      if (steps.isNotEmpty &&
          (old.kind != widget.kind ||
              jsonEncode([
                    oldBoard['placements'],
                    oldBoard['jumpers'],
                    oldBoard['cuts'],
                    oldBoard['solders'],
                    old.circuit['parts'],
                  ]) !=
                  jsonEncode([
                    board['placements'],
                    board['jumpers'],
                    board['cuts'],
                    board['solders'],
                    widget.circuit['parts'],
                  ]))) {
        stopGuide();
      }
      first = null;
      lit = {};
      if (!(board['jumpers'] as List? ?? []).any(
        (pair) =>
            pair is List &&
            pair.length == 2 &&
            jumperHoles.length == 2 &&
            jumperHoles.containsAll(pair),
      )) {
        jumperHoles = {};
      }
      hover = null;
    }
  }

  @override
  void dispose() {
    pulse.dispose();
    view.dispose();
    super.dispose();
  }

  Future<void> run(String op, [BoardCommandData args = const {}]) async {
    if (busy) return;
    final generation = ++inspectionGeneration;
    final kind = widget.kind;
    setState(() {
      busy = true;
      message = 'Working…';
    });
    try {
      final request = {...args, 'kind': kind};
      final l = boardStrings(context);
      if (op == 'export_physical_layout' && l.localeName != 'en') {
        // Reports follow the interface: their sentences are translated here.
        final answer = await widget.command(op, {...request, 'phrases': true});
        if (answer is Map && answer['phrases'] is List) {
          request['words'] = reportWords(l, answer);
        }
      }
      final d = await widget.command(op, request);
      if (mounted &&
          widget.kind == kind &&
          d != null &&
          (op == 'generate_${kind}_layout' || op == 'create_physical_layout')) {
        fitPending = true;
      }
      if (!mounted ||
          widget.kind != kind ||
          generation != inspectionGeneration) {
        return;
      }
      if (d == null) {
        throw StateError('Command not completed. Check the status bar.');
      }
      // A ticked step is a note: the board itself has not changed.
      message = op == 'mark_step'
          ? 'Unpowered continuity checks only • no safety certification'
          : 'Updated • run Validate to check this revision';
      if (op == 'get_board_connectivity') {
        lit = Set<String>.from(d['holes']);
        message =
            '${args["hole"]}  •  ${d["nodes"].join(", ")}  •  ${terminalNames(d["terminals"].join(", "))}  •  ${boardStrings(context).boardContacts(lit.length)}';
      } else if (op == 'generate_assembly_instructions') {
        steps = d['steps'];
        if (steps.isEmpty) throw StateError('No assembly steps');
        final completed = List<int>.from(board['completed'] ?? []);
        final next = List.generate(
          steps.length,
          (i) => i,
        ).where((i) => !completed.contains(i)).firstOrNull;
        index = next ?? steps.length - 1;
        pulse.repeat(reverse: true);
        message = 'Unpowered continuity checks only • no safety certification';
      } else if (op == 'validate_physical_layout') {
        message = validationStatus(d, tr);
        await details(
          'Physical validation',
          validationReport(boardStrings(context), d, message, tr),
        );
      } else if (op == 'get_occupied_board_area') {
        final l = boardStrings(context);
        if (d['empty'] == true) {
          setState(() => occupiedAreaGrid = null);
          message = l.boardAreaEmpty;
          await details(l.boardAreaTitle, l.boardAreaEmpty);
        } else {
          final format = NumberFormat.decimalPatternDigits(
            locale: Localizations.localeOf(context).toString(),
            decimalDigits: 2,
          );
          String measure(dynamic value) => format.format(value as num);
          final span = d['centre_span_mm'] as List;
          final envelope = d['envelope_mm'] as List;
          final incomplete = List<String>.from(d['incomplete_parts']);
          final bounds = List<num>.from(d['bounds_grid']);
          if (bounds.length != 4 ||
              bounds.any((v) => !v.isFinite) ||
              bounds[0] > bounds[2] ||
              bounds[1] > bounds[3]) {
            throw StateError('Invalid occupied-area bounds');
          }
          cutOutline = false;
          setState(
            () => occupiedAreaGrid = Rect.fromLTRB(
              bounds[0].toDouble(),
              bounds[1].toDouble(),
              bounds[2].toDouble(),
              bounds[3].toDouble(),
            ),
          );
          message = l.boardAreaTitle;
          await details(
            l.boardAreaTitle,
            [
              '${l.boardAreaHoles}: ${d["hole_columns"]} × ${d["hole_rows"]}',
              '${l.boardAreaCentres}: ${measure(span[0])} × ${measure(span[1])} mm',
              '${l.boardAreaEnvelope}: ${measure(envelope[0])} × ${measure(envelope[1])} mm',
              '${l.boardAreaMargin}: ${measure(d["edge_margin_mm"])} mm',
              if (incomplete.isNotEmpty)
                '${l.boardAreaUnknown}: ${incomplete.join(", ")}',
              if (d['exceeds_board'] == true) l.boardAreaExceeds,
              '',
              l.boardAreaDisclaimer,
            ].join('\n'),
          );
        }
      } else if (op == 'simulate_physical') {
        final volts = [...(d['rows'].first as List).skip(1)];
        message = 'As wired • operating point';
        await details(
          message,
          '',
          figures: [
            for (final (i, node) in (d['nodes'] as List).indexed)
              TapeFigure('V($node)', siValue(volts[i], 'V', digits: 5)),
          ],
        );
      } else if (op == 'export_physical_layout') {
        if (!mounted) return;
        final strings = boardStrings(context);
        final saved = await native('save', {
          'name': d['name'],
          'bytes': base64Decode(d['bytes']),
        });
        message = saved is String
            ? strings.boardSaved(saved)
            : saved == true
            ? strings.boardSaved('${d["name"]}')
            : 'Save cancelled';
      }
    } catch (e) {
      if (mounted && generation == inspectionGeneration) message = errorText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /// The proposal is computed for this revision only; any change clears it.
  Future<void> measureCut() async {
    final kind = widget.kind, circuit = widget.circuit;
    final outcome = await showDialog<Object>(
      context: context,
      builder: (_) => BoardCutDialog(
        kind: kind,
        command: widget.command,
        export: (options) => run('export_physical_layout', options),
      ),
    );
    if (!mounted || outcome == null || widget.kind != kind) return;
    if (outcome == true) {
      setState(() {
        message = boardStrings(context).cutApplied;
        fitPending = true;
      });
    } else if (outcome is List<num> && identical(circuit, widget.circuit)) {
      setState(() {
        cutOutline = true;
        occupiedAreaGrid = Rect.fromLTRB(
          outcome[0].toDouble(),
          outcome[1].toDouble(),
          outcome[2].toDouble(),
          outcome[3].toDouble(),
        );
      });
    }
  }

  Future<void> inspectJumper((String, String) pair) async {
    final generation = ++inspectionGeneration;
    final kind = widget.kind;
    setState(() {
      jumperHoles = {pair.$1, pair.$2};
      lit = {};
      hover = null;
      message = '${boardStrings(context).boardJumper}: ${pair.$1} → ${pair.$2}';
    });
    try {
      final d = await widget.command('get_board_connectivity', {
        'kind': kind,
        'hole': pair.$1,
      });
      if (!mounted ||
          generation != inspectionGeneration ||
          widget.kind != kind) {
        return;
      }
      if (d is! Map ||
          d['holes'] is! List ||
          d['nodes'] is! List ||
          d['terminals'] is! List) {
        throw StateError('Connectivity unavailable');
      }
      final holes = Set<String>.from(d['holes']);
      if (!holes.containsAll([pair.$1, pair.$2])) {
        throw StateError('Jumper connectivity is inconsistent');
      }
      setState(() {
        lit = holes;
        message =
            '${boardStrings(context).boardJumper}: ${pair.$1} → ${pair.$2}  •  ${d["nodes"].join(", ")}  •  ${terminalNames(d["terminals"].join(", "))}  •  ${boardStrings(context).boardContacts(holes.length)}';
      });
    } catch (e) {
      if (mounted && generation == inspectionGeneration) {
        setState(() => message = errorText(e));
      }
    }
  }

  void inspectPart(String id) {
    inspectionGeneration++;
    widget.select(id);
    setState(() {
      jumperHoles = {};
      lit = {};
      hover = null;
      message = description(id);
    });
  }

  Future<bool> details(
    String title,
    String content, {
    bool confirm = false,
    List<Widget> figures = const [],
  }) async {
    if (confirm) {
      return tapeConfirm(
        context,
        title: tr(title),
        text: tr(content),
        confirm: tr('Apply'),
      );
    }
    await showDialog<void>(
      context: context,
      builder: (ctx) => TapeDialog(
        title: tr(title),
        onClose: () => Navigator.pop(ctx),
        actions: [
          TapeSecondaryButton(
            label: tr('Close'),
            onPressed: () => Navigator.pop(ctx),
          ),
        ],
        children: [
          if (figures.isNotEmpty)
            Column(children: figures)
          else
            Text(
              content.isEmpty
                  ? tr(
                      'No reported issues. Check actual package and ratings before use.',
                    )
                  : tr(content),
              style: TapeTokens.of(ctx).control.copyWith(height: 1.5),
            ),
        ],
      ),
    );
    return false;
  }

  Future<void> options() async {
    final kind = widget.kind;
    final chosen = await showDialog<BoardCommandData>(
      context: context,
      builder: (_) => BoardOptionsDialog(
        kind: kind,
        initial: {
          if (kind == 'turretboard')
            for (final key in ['pitch_mm', 'turret_mm', 'clearance_mm'])
              key: ?board[key],
          ...settings,
        },
      ),
    );
    if (chosen == null || !mounted || widget.kind != kind) return;
    setState(() {
      settings = chosen;
      message = boardStrings(context).boardPending(
        chosen.entries.map((e) => '${e.key} ${e.value}').join(', '),
      );
    });
    // The spacing check needs no new layout.
    if (kind == 'turretboard' &&
        board.isNotEmpty &&
        chosen['clearance_mm'] != board['clearance_mm']) {
      await run('set_turret_clearance', {
        'clearance_mm': chosen['clearance_mm'],
      });
    }
  }

  String description(String id) {
    final p = geo.placements[id], part = parts[id], pkg = catalog[p['package']];
    final pins = (p['pins'] as Map).entries.map((e) {
      final meta = (pkg?['pins'] as List?)
          ?.where((v) => v['terminal'] == e.key)
          .firstOrNull;
      final number = '${meta?["number"] ?? ""}';
      final name = pinText(
        boardStrings(context),
        '${meta?["label"] ?? terminalName(part ?? const {}, '${e.key}')}',
      );
      return '${number.isEmpty || number == name ? name : '$number $name'}  ${e.value} → ${part?[e.key] ?? "?"}';
    });
    return '${[id, partValue(part)].where((s) => s.isNotEmpty).join('  ')}  ${packageName(boardStrings(context), pkg, '${p["package"]}')}  ${p["rotation"]}°  •  ${pins.join("   ")}';
  }

  void tap(Offset at) {
    inspectionGeneration++;
    jumperHoles = {};
    lit = {};
    final id = geo.hit(at, selected: widget.selected), hole = geo.nearest(at);
    if (tool == 'Inspect') {
      if (id != null) {
        widget.select(id);
        setState(() => message = description(id));
      } else {
        final jumper = geo.jumperAt(at);
        if (jumper != null) {
          inspectJumper(jumper);
          return;
        }
      }
      if (hole != null) {
        run('get_board_connectivity', {'hole': hole});
      }
      return;
    }
    if (hole == null) return;
    if (tool == 'Place') {
      if (widget.selected == null) {
        setState(() => message = 'Choose a part first');
        return;
      }
      run(selected == null ? 'place_component' : 'move_component', {
        'id': widget.selected,
        'hole': hole,
        if (selected == null && packageChoices[widget.selected] != null)
          'package': packageChoices[widget.selected],
      });
      return;
    }
    if (first == null) {
      setState(() {
        first = hole;
        message = boardStrings(context).boardFromHole(hole);
      });
      return;
    }
    final from = first;
    setState(() => first = null);
    if (from == hole) return;
    final action = tool.startsWith('Remove') ? 'remove' : 'add';
    final type = tool.endsWith('cut')
        ? 'track_cut'
        : tool.endsWith('solder')
        ? 'solder'
        : 'jumper';
    run('${action}_$type', {'from': from, 'to': hole});
  }

  void clearBoardPointer() {
    setState(() {
      boardPointer = null;
      dragging = null;
      target = null;
      backgroundDrag = false;
      start = null;
      startGlobal = null;
    });
  }

  Widget canvas() {
    final highlight = board['highlight'];
    final step = steps.isEmpty ? null : steps[index];
    return TapeTheme.instrument(
      LayoutBuilder(
        builder: (_, box) {
          viewport = box.biggest;
          if (fitPending && !viewport.isEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted || !fitPending) return;
              fitPending = false;
              fitBoard();
            });
          }
          return Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) {
              boardPointers.add(e.pointer);
              if (boardPointers.length > 1) {
                // Leave a multi-touch gesture to the viewer's zoom recognizer.
                clearBoardPointer();
                return;
              }
              if (busy || tool == 'Pan' || e.buttons != kPrimaryButton) return;
              boardPointer = e.pointer;
              start = view.toScene(e.localPosition);
              startGlobal = e.position;
              moved = false;
              if (tool == 'Inspect' && side == 'Top') {
                dragging = geo.hit(start!, selected: widget.selected);
              }
              backgroundDrag = tool == 'Inspect' && dragging == null;
            },
            onPointerMove: (e) {
              if (e.pointer != boardPointer) return;
              final wasDrag = moved;
              moved |= (e.position - startGlobal!).distance > 6;
              if (!moved) return;
              if (dragging != null) {
                setState(
                  () => target = geo.nearest(view.toScene(e.localPosition)),
                );
              } else if (backgroundDrag) {
                final matrix = view.value.clone();
                final scale = matrix.getMaxScaleOnAxis();
                final delta = wasDrag
                    ? e.localDelta
                    : e.position - startGlobal!;
                // Keep a strip of the board within reach, even when it fits
                // inside the viewport with room to spare.
                final visibleX = math.min(
                  48.0,
                  math.min(viewport.width, geo.size.width * scale) / 2,
                );
                final visibleY = math.min(
                  48.0,
                  math.min(viewport.height, geo.size.height * scale) / 2,
                );
                matrix.setEntry(
                  0,
                  3,
                  (matrix.entry(0, 3) + delta.dx).clamp(
                    visibleX - geo.size.width * scale,
                    viewport.width - visibleX,
                  ),
                );
                matrix.setEntry(
                  1,
                  3,
                  (matrix.entry(1, 3) + delta.dy).clamp(
                    visibleY - geo.size.height * scale,
                    viewport.height - visibleY,
                  ),
                );
                view.value = matrix;
              }
            },
            onPointerCancel: (e) {
              boardPointers.remove(e.pointer);
              if (e.pointer == boardPointer) clearBoardPointer();
            },
            onPointerUp: (e) {
              boardPointers.remove(e.pointer);
              if (e.pointer != boardPointer) return;
              final s = start!, id = dragging;
              final wasDrag = moved || (startGlobal! - e.position).distance > 6;
              final at = view.toScene(e.localPosition);
              clearBoardPointer();
              if (busy) return;
              if (!wasDrag) {
                tap(at);
                return;
              }
              final hole = geo.nearest(at);
              if (id != null && hole != null) {
                widget.select(id);
                run('move_component', {
                  'id': id,
                  'hole': hole,
                  // A chassis part has loose wires: move the one dragged.
                  if (geo.turrets && geo.placements[id]['external'] == true)
                    'terminal': geo.pinAt(id, s),
                });
              }
            },
            child: InteractiveViewer(
              transformationController: view,
              constrained: false,
              minScale: .15,
              maxScale: 5,
              boundaryMargin: const EdgeInsets.all(300),
              panEnabled: tool == 'Pan',
              child: MouseRegion(
                onHover: (e) {
                  final id = geo.hit(e.localPosition);
                  // Drawing commands act on holes, also under a part.
                  final next =
                      id == null || !const ['Inspect', 'Pan'].contains(tool)
                      ? geo.nearest(e.localPosition)
                      : description(id);
                  if (hover != next) setState(() => hover = next);
                },
                onExit: (_) => setState(() => hover = null),
                child: AnimatedBuilder(
                  animation: pulse,
                  builder: (ctx, _) => CustomPaint(
                    size: geo.size,
                    painter: PhysicalPainter(
                      geo,
                      parts,
                      catalog,
                      widget.selected ?? highlight?['id'],
                      {
                        ...lit,
                        ...?widget.hum?.holes,
                        ...jumperHoles,
                        ...List<String>.from(highlight?['holes'] ?? []),
                        ...List<String>.from(step?['holes'] ?? []),
                        ?first,
                        ?target,
                      },
                      side == 'Copper',
                      widget.result,
                      focus: step?['id'],
                      pulse: pulse.value,
                      areaGrid: occupiedAreaGrid,
                      offBoard: boardStrings(context).ui3dOffBoard,
                      areaLabel: cutOutline
                          ? boardStrings(context).cutOutline
                          : boardStrings(context).boardAreaOverlay,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  String tr(String english) => boardText(boardStrings(context), english);

  /// "components svg" reads "componenti svg"; the command keeps the original.
  String itemLabel(String item) {
    if (catalog[item] case final Map package) {
      return packageName(boardStrings(context), package, item);
    }
    final direct = tr(item);
    if (direct != item) return direct;
    final words = item.split(' ');
    const formats = {'svg', 'png', 'pdf', 'csv', 'json', 'md'};
    if (words.length != 2 || !formats.contains(words.last)) return item;
    final layer = tr(words.first);
    final format = words.last == 'md' ? 'Markdown' : words.last.toUpperCase();
    return '${layer[0].toUpperCase()}${layer.substring(1)} · $format';
  }

  Widget humNote(HumMarks hum) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            [for (final m in hum.marks) m.label].join('   •   '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: TapeTheme.warningOf(context)),
          ),
        ),
        IconButton(
          key: const ValueKey('hum-marks-close'),
          icon: const Icon(Icons.close, size: 18),
          tooltip: boardStrings(context).humMarksClose,
          onPressed: widget.onHumClosed,
        ),
      ],
    ),
  );

  Widget button(String text, VoidCallback? action) =>
      TextButton(onPressed: busy ? null : action, child: Text(tr(text)));
  Widget menu(
    String text,
    Iterable<String> items,
    void Function(String) choose,
  ) => PopupMenuButton<String>(
    enabled: !busy,
    onSelected: choose,
    itemBuilder: (_) => [
      for (final s in items)
        PopupMenuItem(height: 30, value: s, child: Text(itemLabel(s))),
    ],
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Center(
        child: Text('${tr(text)} ▾', style: TapeTokens.of(context).control),
      ),
    ),
  );
  bool get turrets => widget.kind == 'turretboard';
  Widget exportMenu() => menu(
    'Export',
    [
      for (final layer in [
        'components',
        if (!turrets) 'solder',
        if (widget.kind != 'breadboard' && !turrets) 'copper',
        if (!turrets) 'cuts',
        'jumpers',
        if (turrets) 'drill',
      ])
        for (final format in ['svg', 'png', 'pdf']) '$layer $format',
      for (final format in ['csv', 'json', 'md', 'pdf']) 'bom $format',
      if (widget.kind != 'breadboard' && !turrets)
        for (final format in ['pdf', 'svg', 'csv']) 'cut $format',
      if (turrets) 'drill csv',
      'project pdf',
      'assembly md',
      'wiring csv',
      'netlist json',
    ],
    (s) => run('export_physical_layout', {
      'layer': s.split(' ').first,
      'format': s.split(' ').last,
    }),
  );
  Future<void> resizeLeads(String s) async {
    await run('move_component', {
      'id': widget.selected,
      'hole': selected!['hole'],
      'span': int.parse(s),
    });
  }

  /// Packages the user already chose here or on another board; this board wins.
  Map<String, String> get packageChoices {
    Map<String, String> placedOn(Map? layout) => {
      for (final e in ((layout?['placements'] as Map?) ?? {}).entries)
        if (e.value['package'] != null) '${e.key}': '${e.value['package']}',
    };
    return {
      for (final other in ((widget.circuit['layouts'] as Map?) ?? {}).values)
        ...placedOn(other),
      ...chosenPackages,
      ...placedOn(board),
    };
  }

  /// Packages that could mount this part and whose ratings suit the circuit;
  /// the backend still checks polarity.
  Iterable<String> packagesFor(String id) {
    final suitable = selection[id]?['suitable'] as List?;
    return catalog.keys.cast<String>().where(
      (s) =>
          catalog[s]['kind'].contains(id[0]) &&
          catalog[s]['compatible'].contains(widget.kind) &&
          (suitable == null || suitable.contains(s)),
    );
  }

  /// Says why the list is shorter than the catalog.
  String? hiddenNote(String id) {
    final entry = selection[id];
    if (entry == null || (entry['hidden'] as num? ?? 0) == 0) return null;
    final l = boardStrings(context);
    final needs = [
      if (entry['demanding'] == true && 'RCDQM'.contains(id[0]))
        '≥ ${siValue(entry['voltage_V'], 'V', digits: 3)}',
      if (entry['demanding'] == true && id[0] == 'R')
        '≥ ${siValue(entry['power_W'], 'W', digits: 2)}',
    ].join(' · ');
    final count = (entry['hidden'] as num).toInt();
    if (id[0] == 'F') return l.packagesHiddenTransformer(count);
    return needs.isEmpty
        ? l.packagesHiddenValue(count)
        : l.packagesHidden(count, needs);
  }

  /// Opens the catalog; with [part] it returns the package chosen for it.
  Future<String?> browse(
    Iterable<String> keys, {
    String? part,
    String? current,
  }) => showDialog<String>(
    context: context,
    builder: (_) => PackageCatalogDialog(
      catalog: catalog,
      keys: keys.toList(),
      part: part,
      current: current,
      note: part == null ? null : hiddenNote(part),
      onDetails: preview,
    ),
  );

  void preview(String key) {
    final pkg = catalog[key];
    showDialog<void>(
      context: context,
      builder: (_) => PackageDialog(
        title: packageName(boardStrings(context), pkg, key),
        package: pkg,
        drawing: SizedBox(
          width: 150,
          height: 120,
          child: TapeTheme.instrument(
            CustomPaint(painter: PackagePreview(pkg)),
          ),
        ),
      ),
    );
  }

  Widget controls() {
    final id = widget.selected, locked = selected?['locked'] == true;
    final pkg = catalog[selected?['package']];
    final bread = widget.kind == 'breadboard';
    return SizedBox(
      height: 40,
      child: _Strip(
        children: [
          KeyedSubtree(
            key: const ValueKey('tut-generate'),
            child: button(
              boardStrings(
                context,
              ).boardGenerate(uiLabel(boardStrings(context), widget.kind)),
              () => run('generate_${widget.kind}_layout', {
                ...settings,
                'packages': {
                  for (final e in packageChoices.entries)
                    if (parts.containsKey(e.key) &&
                        packagesFor(e.key).contains(e.value))
                      e.key: e.value,
                },
              }),
            ),
          ),
          menu(
            'New',
            [
              if (bread) ...['170', '400', '830'],
              'Use options',
            ],
            (v) async {
              if (board.isNotEmpty &&
                  !await details(
                    'Replace layout?',
                    'Current placements and wiring will be cleared.',
                    confirm: true,
                  )) {
                return;
              }
              if (mounted) {
                run(
                  'create_physical_layout',
                  v == 'Use options' ? settings : {'size': int.parse(v)},
                );
              }
            },
          ),
          button('Options', options),
          if (catalog.isNotEmpty)
            button('Packages', () => browse(catalog.keys.cast<String>())),
          if (parts.isNotEmpty)
            menu(id ?? 'Part', parts.keys.cast<String>(), (v) {
              widget.select(v);
              setState(() {
                tool = geo.placements.containsKey(v) ? 'Inspect' : 'Place';
                message = tool == 'Place'
                    ? boardStrings(context).boardClickHole(v)
                    : description(v);
              });
            }),
          if (selected == null && id != null && packagesFor(id).isNotEmpty)
            button(
              packageChoices[id] == null
                  ? 'Package'
                  : itemLabel(packageChoices[id]!),
              () async {
                final s = await browse(
                  packagesFor(id),
                  part: id,
                  current: packageChoices[id],
                );
                if (s == null || !mounted) return;
                setState(() {
                  chosenPackages[id] = s;
                  message = boardStrings(context).boardPackageChosen(id, s);
                });
              },
            ),
          if (board.isNotEmpty) ...[
            KeyedSubtree(
              key: const ValueKey('tut-show3d'),
              child: button(
                show3d ? 'Hide 3D' : 'Show 3D',
                () => setState(() => show3d = !show3d),
              ),
            ),
            if (show3d)
              button(
                only3d
                    ? boardStrings(context).boardShrink3d
                    : boardStrings(context).boardExpand3d,
                () => setState(() => only3d = !only3d),
              ),
            button('Validate', () => run('validate_physical_layout')),
            if (!bread && !turrets)
              button(
                boardStrings(context).boardAreaTitle,
                () => run('get_occupied_board_area'),
              ),
            if (!turrets) button(boardStrings(context).cutTitle, measureCut),
            if (occupiedAreaGrid != null)
              button(
                boardStrings(context).boardAreaHide,
                () => setState(() => occupiedAreaGrid = null),
              ),
            menu(
              tool,
              [
                'Inspect',
                'Pan',
                'Place',
                'Add jumper',
                'Remove jumper',
                if (!bread && !turrets) ...['Add solder', 'Remove solder'],
                if (widget.kind == 'stripboard') ...['Add cut', 'Remove cut'],
              ],
              (s) => setState(() {
                inspectionGeneration++;
                tool = s;
                first = null;
                message = boardStrings(context).boardTool(tr(tool));
              }),
            ),
            menu(
              side,
              ['Top', 'Bottom', if (!bread && !turrets) 'Copper'],
              (s) => setState(() {
                side = s;
                layers[widget.kind] = s;
                geo = BoardGeometry(board, s != 'Top');
                fitPending = true;
              }),
            ),
            if (selected != null) ...[
              button(
                'Rotate',
                locked || (turrets && selected!['external'] == true)
                    ? null
                    : () => run('rotate_component', {'id': id}),
              ),
              button(
                locked ? 'Unlock' : 'Lock',
                () => run(
                  locked
                      ? 'unlock_component_position'
                      : 'lock_component_position',
                  {'id': id},
                ),
              ),
              if (!turrets &&
                  pkg?['min_span'] != null &&
                  pkg?['max_span'] != null &&
                  pkg['min_span'] < pkg['max_span'] &&
                  !locked)
                menu('Span', [
                  for (int i = pkg['min_span']; i <= pkg['max_span']; i++) '$i',
                ], resizeLeads),
              if (!locked && catalog.isNotEmpty && id != null)
                button('Package', () async {
                  final s = await browse(
                    packagesFor(id),
                    part: id,
                    current: '${selected!['package']}',
                  );
                  if (s == null || !mounted || selected == null) return;
                  run('move_component', {
                    'id': id,
                    'hole': selected!['hole'],
                    'package': s,
                  });
                }),
              if (!locked)
                button(
                  'Unplace',
                  () => run('remove_component_placement', {'id': id}),
                ),
              button(
                'Pinout',
                () => details(
                  description(id!),
                  pkg == null
                      ? '${selected?['package']}'
                      : packageCard(boardStrings(context), pkg),
                ),
              ),
            ],
            button('Optimize', () => run('optimize_board_layout')),
            button(
              steps.isEmpty ? 'Assembly' : 'End guide',
              steps.isEmpty
                  ? (board['validation']?['valid'] == true
                        ? () => run('generate_assembly_instructions')
                        : null)
                  : () => setState(stopGuide),
            ),
            exportMenu(),
            button(
              'As wired OP',
              () => run('simulate_physical', {'mode': 'op'}),
            ),
            button('Circuit edit', () async {
              if (await details(
                    'Adopt physical connections?',
                    'Replace schematic connectivity with this layout. Layout edits alone never change the schematic.',
                    confirm: true,
                  ) &&
                  mounted) {
                run('apply_topology', {'confirm': true});
              }
            }),
            button('Reset view', fitBoard),
          ],
        ],
      ),
    );
  }

  Widget guide() {
    final completed = List<int>.from(board['completed'] ?? []);
    final done = completed.contains(index);
    // The instruction wraps: it is what the user is following.
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 96),
      child: Row(
        children: [
          button('Back', index == 0 ? null : () => setState(() => index--)),
          button(
            done ? 'Reopen' : 'Done',
            () => run('mark_step', {'index': index, 'done': !done}),
          ),
          button(
            'Next',
            !done || index + 1 == steps.length
                ? null
                : () => setState(() => index++),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Text(
                boardStrings(context).boardProgress(
                  '${completed.length}',
                  '${steps.length}',
                  '${index + 1}',
                  stepText(boardStrings(context), steps[index]),
                ),
                style: TextStyle(color: TapeTheme.warningOf(context)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final validation = board['validation'];
    final problems = validation?['errors'] ?? [];
    final status = validationStatus(validation, tr);
    final step = steps.isEmpty ? null : steps[index] as Map;
    final stepId = step?['id'];
    final assemblyPart =
        stepId is String &&
            (board['placements'] as Map? ?? {}).containsKey(stepId)
        ? stepId
        : null;
    final assemblyHoles = (step?['holes'] as List? ?? const [])
        .whereType<String>()
        .where((hole) => (board['holes'] as Map? ?? {}).containsKey(hole))
        .toSet();
    final assemblyJumper =
        step?['kind'] == 'under' ||
            step?['kind'] == 'join' && step?['via'] == 'jumper'
        ? assemblyHoles
        : <String>{};
    final viewer = KeyedSubtree(
      key: const ValueKey('tut-3d'),
      child: TapeTheme.instrument(
        PhysicalPreview3D(
          key: ValueKey(widget.kind),
          board: board.isEmpty ? _emptyBoard : board,
          catalog: catalog,
          parts: parts,
          selected: widget.selected,
          select: inspectPart,
          selectJumper: inspectJumper,
          selectHole: (hole) => run('get_board_connectivity', {'hole': hole}),
          selectedJumperHoles: step == null ? jumperHoles : assemblyJumper,
          assemblyPart: assemblyPart,
          assemblyHoles: assemblyHoles,
          netHoles: lit,
          hum: widget.hum,
          solderSide:
              !turrets && step?['kind'] == 'solder' ||
              const {'cut', 'under'}.contains(step?['kind']) ||
              step?['kind'] == 'join' && step?['via'] == 'solder',
        ),
      ),
    );
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxHeight < 75) {
          return Center(child: Text(tr('Expand board')));
        }
        return ColoredBox(
          color: TapeTheme.surfaceOf(context),
          child: Column(
            children: [
              controls(),
              if (steps.isNotEmpty && box.maxHeight > 120) guide(),
              if (widget.hum case final hum? when box.maxHeight > 200)
                humNote(hum),
              Expanded(
                child: board.isEmpty
                    ? Center(
                        child: Text(
                          tr(
                            'Create a board or generate a layout.\nCheck package, polarity and ratings before assembly.',
                          ),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: TapeTokens.of(context).secondary,
                            fontSize: box.maxWidth < 320 ? 12 : 14,
                          ),
                        ),
                      )
                    : !show3d
                    ? canvas()
                    : only3d
                    ? viewer
                    : ViewerSplit(
                        board: canvas(),
                        viewer: viewer,
                        share: widget.viewerShare,
                        onShare: widget.onViewerShare ?? (_) {},
                      ),
              ),
              SizedBox(
                height: 30,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    button(
                      'Info',
                      () => details(
                        'Layout',
                        [
                          if (message != status) tr(message),
                          validationReport(
                            boardStrings(context),
                            validation,
                            status,
                            tr,
                          ),
                        ].join('\n\n'),
                      ),
                    ),
                    Center(
                      child: Text(
                        [
                          // The pointer must not cover what a command asks.
                          if (!const ['Inspect', 'Pan'].contains(tool)) ...[
                            tr(message),
                            ?hover,
                          ] else if ((hover ?? message) != status)
                            tr(hover ?? message),
                          status,
                        ].join('   •   '),
                        style: TextStyle(
                          fontSize: 12,
                          color:
                              problems.isNotEmpty ||
                                  validation?['assembly_verified'] != true
                              ? TapeTheme.warningOf(context)
                              : TapeTheme.accentOf(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The topology result and nominal rating screen have different assurance
/// scopes. Actual specimen assembly is never inferred from either.
String _same(String english) => english;

String validationStatus(Map? report, [String Function(String) tr = _same]) {
  if (report == null) return tr('Unchecked');
  final problems = report['errors'] as List? ?? [];
  if (problems.isNotEmpty) return '⚠ ${terminalNames(tr('${problems.first}'))}';
  if (report['valid'] != true) return tr('Layout needs attention');
  final rating = report['rating_screen']?['status'] ?? 'not-run';
  final physical = report['assembly_verified'] == true
      ? tr('Assembly verified')
      : tr('Assembly unverified');
  final connectivity = report['connectivity_valid'] ?? report['valid'];
  final checked = tr(
    connectivity == true ? 'Connectivity valid' : 'Connectivity unchecked',
  );
  return '$checked • ${tr('Ratings')} ${tr('$rating')} • $physical';
}

class _Strip extends StatefulWidget {
  final List<Widget> children;
  const _Strip({required this.children});
  @override
  State<_Strip> createState() => _StripState();
}

class _StripState extends State<_Strip> {
  final scroll = ScrollController();
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  Widget arrow(String label, int sign) => SizedBox(
    width: 28,
    child: TextButton(
      style: TextButton.styleFrom(padding: EdgeInsets.zero),
      onPressed: () {
        final p = scroll.position;
        scroll.animateTo(
          (p.pixels + sign * p.viewportDimension * .75).clamp(
            0,
            p.maxScrollExtent,
          ),
          duration: const Duration(milliseconds: 170),
          curve: Curves.easeOut,
        );
      },
      child: Text(label),
    ),
  );
  @override
  Widget build(BuildContext context) => Row(
    children: [
      arrow('‹', -1),
      Expanded(
        child: SingleChildScrollView(
          controller: scroll,
          scrollDirection: Axis.horizontal,
          child: Row(children: widget.children),
        ),
      ),
      arrow('›', 1),
    ],
  );
}
