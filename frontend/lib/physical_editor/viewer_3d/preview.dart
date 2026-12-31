import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/foundation.dart' show mapEquals, setEquals;
import 'package:material_ui/material_ui.dart';
import '../../design_system/si.dart';
import '../../design_system/tokens.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/app_localizations_en.dart';
import 'bodies.dart';
import 'face_index.dart';
import '../package_text.dart';
import 'pin_labels.dart';
import '../../hum_marks.dart';
import 'scene.dart';
import 'view_mode.dart';
import 'visibility.dart';
import 'jumper_picking.dart';

/// Interactive 3D view of the stored board, drawn without extra dependencies.
/// The two faces of a coil around its axis, for drawing only.
List<List<Point3>> coilRings(HumBody t) => [
  for (final side in const [-.6, .6])
    [
      for (var i = 0; i < 24; i++)
        () {
          final u = t.radius * math.cos(math.pi * i / 12);
          final v = t.radius * math.sin(math.pi * i / 12);
          final w = t.radius * side;
          final (x, y, z) = switch (t.axis) {
            'x' => (w, u, v),
            'y' => (u, w, v),
            _ => (u, v, w),
          };
          return Point3(t.x + x, t.y + y, t.z + z);
        }(),
    ],
];

class PhysicalPreview3D extends StatefulWidget {
  final Map board, catalog, parts;
  final String? selected;
  final ValueChanged<String> select;
  final ValueChanged<(String, String)>? selectJumper;
  final Set<String> selectedJumperHoles;
  final String? assemblyPart;
  final Set<String> assemblyHoles;

  /// Holes of the net being inspected, from the backend's connectivity.
  final Set<String> netHoles;

  /// Where the hum comes from, asked by the hum window.
  final HumMarks? hum;
  final ValueChanged<String>? selectHole;

  /// The current step works on the solder side.
  final bool solderSide;
  const PhysicalPreview3D({
    super.key,
    required this.board,
    this.catalog = const {},
    this.parts = const {},
    required this.selected,
    required this.select,
    this.selectJumper,
    this.selectedJumperHoles = const {},
    this.assemblyPart,
    this.assemblyHoles = const {},
    this.netHoles = const {},
    this.hum,
    this.selectHole,
    this.solderSide = false,
  });

  @override
  State<PhysicalPreview3D> createState() => _PhysicalPreview3DState();
}

class _PhysicalPreview3DState extends State<PhysicalPreview3D>
    with SingleTickerProviderStateMixin {
  /// 1 when the part of the current step hovers, 0 when it is seated.
  late final insertion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late PreviewScene scene;
  late String sceneSignature;
  double yaw = -.65, pitch = .8, zoom = 1;
  Offset pan = Offset.zero;

  /// Counts the camera moves made by hand: they redraw the view, not its menus.
  final moved = ValueNotifier(0);
  bool perspective = false;
  String? selected;
  String? selectedJumper;
  ViewMode mode = ViewMode.normal;
  final viewportKey = GlobalKey();

  void syncJumper() {
    if (widget.selectedJumperHoles.length != 2) {
      selectedJumper = null;
      return;
    }
    selectedJumper = null;
    for (final wire in scene.wires) {
      if (wire.jumperKey != null &&
          widget.selectedJumperHoles.contains(wire.fromHole) &&
          widget.selectedJumperHoles.contains(wire.toHole)) {
        selectedJumper = wire.jumperKey;
        break;
      }
    }
  }

  void focusSelection() {
    final box = viewportKey.currentContext?.findRenderObject() as RenderBox?;
    final points = [
      for (final face in scene.faces)
        if (face.part == selected && selected != null) ...face.vertices,
    ];
    if (box == null || !box.hasSize || points.isEmpty) return;
    final camera = PreviewCamera(
      yaw: yaw,
      pitch: pitch,
      zoom: 2,
      perspective: perspective,
    );
    final projected = [
      for (final p in points) camera.project(p, scene, box.size).position,
    ];
    final left = projected.map((p) => p.dx).reduce(math.min);
    final right = projected.map((p) => p.dx).reduce(math.max);
    final top = projected.map((p) => p.dy).reduce(math.min);
    final bottom = projected.map((p) => p.dy).reduce(math.max);
    setState(() {
      zoom = 2;
      pan = Offset(
        box.size.width / 2 - (left + right) / 2,
        box.size.height / 2 - (top + bottom) / 2,
      );
    });
  }

  void setView(String view) {
    final angles = switch (view) {
      'Top' => (0.0, 0.0),
      'Bottom' => (0.0, math.pi),
      'Front' => (0.0, math.pi / 2),
      'Back' => (math.pi, math.pi / 2),
      'Left' => (-math.pi / 2, math.pi / 2),
      'Right' => (math.pi / 2, math.pi / 2),
      _ => (-.65, .8),
    };
    setState(() {
      yaw = angles.$1;
      pitch = angles.$2;
    });
  }

  String signature(PhysicalPreview3D w) => jsonEncode([
    for (final key in [
      'kind',
      'pitch_mm',
      'holes',
      'groups',
      'placements',
      'jumpers',
      'solders',
      'cuts',
    ])
      w.board[key],
    w.catalog,
    // Resistor bands show the value; nothing else in the scene is electrical.
    [
      for (final p in w.parts.values)
        if (p is Map) [p['id'], p['value'], p['tolerance']],
    ],
  ]);

  PreviewScene build3d() {
    final made = PreviewScene.fromBoard(
      widget.board,
      catalog: widget.catalog,
      parts: widget.parts,
    );
    return made..include([
      for (final t in widget.hum?.transformers ?? const <HumBody>[])
        for (final ring in coilRings(t)) ...ring,
    ]);
  }

  @override
  void initState() {
    super.initState();
    sceneSignature = signature(widget);
    scene = build3d();
    selected = widget.selected;
    syncJumper();
    if (widget.solderSide) turnToSolderSide();
  }

  @override
  void dispose() {
    insertion.dispose();
    moved.dispose();
    super.dispose();
  }

  void turnToSolderSide() {
    yaw = -.65;
    pitch = math.pi - .8;
  }

  @override
  void didUpdateWidget(PhysicalPreview3D old) {
    super.didUpdateWidget(old);
    final nextSignature = signature(widget);
    if (sceneSignature != nextSignature || !identical(old.hum, widget.hum)) {
      scene = build3d();
      if (!scene.wires.any((w) => w.jumperKey == selectedJumper)) {
        selectedJumper = null;
      }
      sceneSignature = nextSignature;
    }
    if (old.selected != widget.selected) selected = widget.selected;
    if (old.solderSide != widget.solderSide) {
      if (widget.solderSide) {
        turnToSolderSide();
      } else {
        yaw = -.65;
        pitch = .8;
      }
    }
    if (old.assemblyPart != widget.assemblyPart) {
      if (widget.assemblyPart == null ||
          widget.solderSide ||
          (MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
        insertion.value = 0;
      } else {
        insertion.reverse(from: 1);
      }
    }
    if (widget.selectedJumperHoles.isNotEmpty ||
        old.selectedJumperHoles.isNotEmpty) {
      syncJumper();
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => content(context, box.maxHeight >= 260),
  );

  /// A low area keeps the drawing and its commands, without the notes.
  Widget content(BuildContext context, bool notes) {
    final l =
        Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        AppLocalizationsEn();
    final counts = {
      for (final source in BodySource.values)
        source: scene.sources.values.where((s) => s == source).length,
    };
    // Parts drawn with a body that is not theirs, named so the manual can be checked.
    final notReal = [
      for (final MapEntry(:key, :value) in scene.sources.entries)
        if (value != BodySource.documented) key,
    ]..sort();
    final interference = [
      for (final (a, b) in scene.collisions) '$a / $b',
      for (final (a, b) in scene.crossings) l.ui3dWireThrough(a, b),
    ];
    return Column(
      children: [
        if (selectedJumper != null)
          for (final wire in scene.wires)
            if (wire.jumperKey == selectedJumper)
              Text(l.ui3dJumper(wire.fromHole ?? "", wire.toHole ?? "")),
        if (notes)
          Padding(
            padding: EdgeInsets.all(8),
            child: Column(
              children: [
                Text(
                  scene.turretTop == null ? l.ui3dNotice : l.ui3dTurretNotice,
                  textAlign: TextAlign.center,
                  style: TapeTokens.of(context).label,
                ),
                if (scene.sources.isNotEmpty)
                  Text(
                    l.ui3dSizes(
                      '${counts[BodySource.documented]}',
                      '${counts[BodySource.indicative]}',
                      '${counts[BodySource.unknown]}',
                    ),
                    textAlign: TextAlign.center,
                    style: TapeTokens.of(context).description,
                  ),
                if (notReal.isNotEmpty)
                  Text(
                    l.ui3dNotReal(notReal.join(', ')),
                    key: const ValueKey('not-real-sizes'),
                    textAlign: TextAlign.center,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TapeTokens.of(context).description,
                  ),
                if (interference.isNotEmpty)
                  Text(
                    '⚠ ${l.ui3dInterference}: ${interference.take(4).join(", ")}'
                    '${interference.length > 4 ? " +${interference.length - 4}" : ""}',
                    textAlign: TextAlign.center,
                    style: TapeTokens.of(
                      context,
                    ).description.copyWith(color: TapeTokens.of(context).error),
                  ),
              ],
            ),
          ),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TextButton(
              onPressed: () => setState(() {
                yaw = -.65;
                pitch = .8;
                zoom = 1;
                pan = Offset.zero;
              }),
              child: Text(l.ui3dReset),
            ),
            TextButton(
              onPressed:
                  selected != null && scene.faces.any((f) => f.part == selected)
                  ? focusSelection
                  : null,
              child: Text(l.ui3dFocus),
            ),
            PopupMenuButton<String>(
              tooltip: l.ui3dChoose,
              onSelected: setView,
              itemBuilder: (_) => [
                for (final name in [
                  'Isometric',
                  'Top',
                  'Bottom',
                  'Front',
                  'Back',
                  'Left',
                  'Right',
                ])
                  PopupMenuItem(
                    height: 30,
                    value: name,
                    child: Text(switch (name) {
                      'Isometric' => l.ui3dIsometric,
                      'Top' => l.ui3dTop,
                      'Bottom' => l.ui3dBottom,
                      'Front' => l.ui3dFront,
                      'Back' => l.ui3dBack,
                      'Left' => l.ui3dLeft,
                      _ => l.ui3dRight,
                    }),
                  ),
              ],
              child: Padding(
                padding: const EdgeInsets.all(TapeSpace.md),
                child: Text(
                  '${l.ui3dView} ▾',
                  style: TapeTokens.of(context).control,
                ),
              ),
            ),
            PopupMenuButton<bool>(
              tooltip: l.ui3dProjection,
              onSelected: (value) => setState(() => perspective = value),
              itemBuilder: (_) => [
                CheckedPopupMenuItem(
                  height: 30,
                  value: false,
                  checked: !perspective,
                  child: Text(l.ui3dOrthographic),
                ),
                CheckedPopupMenuItem(
                  height: 30,
                  value: true,
                  checked: perspective,
                  child: Text(l.ui3dPerspective),
                ),
              ],
              child: Padding(
                padding: const EdgeInsets.all(TapeSpace.md),
                child: Text(
                  '${l.ui3dProjection} ▾',
                  style: TapeTokens.of(context).control,
                ),
              ),
            ),
            PopupMenuButton<ViewMode>(
              tooltip: l.ui3dModeTip,
              onSelected: (value) => setState(() => mode = value),
              itemBuilder: (_) => [
                for (final value in ViewMode.values)
                  CheckedPopupMenuItem(
                    height: 30,
                    value: value,
                    checked: mode == value,
                    child: Text(switch (value) {
                      ViewMode.normal => l.ui3dModeNormal,
                      ViewMode.xray => l.ui3dModeXray,
                      ViewMode.copper => l.ui3dModeCopper,
                      ViewMode.net => l.ui3dModeNet,
                      ViewMode.exploded => l.ui3dModeExploded,
                      ViewMode.wiring => l.ui3dModeWiring,
                      ViewMode.focus => l.ui3dModeFocus,
                      ViewMode.pinout => l.ui3dModePinout,
                    }),
                  ),
              ],
              child: Padding(
                padding: const EdgeInsets.all(TapeSpace.md),
                child: Text(
                  '${l.ui3dMode} ▾',
                  style: TapeTokens.of(context).control,
                ),
              ),
            ),
            TextButton(
              onPressed: () => setState(() => zoom = (zoom / 1.2).clamp(.3, 5)),
              child: const Text('−'),
            ),
            TextButton(
              onPressed: () => setState(() => zoom = (zoom * 1.2).clamp(.3, 5)),
              child: const Text('+'),
            ),
          ],
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => ListenableBuilder(
              listenable: moved,
              builder: (context, _) {
                final camera = PreviewCamera(
                  yaw: yaw,
                  pitch: pitch,
                  zoom: zoom,
                  pan: pan,
                  perspective: perspective,
                );
                final painter = _ScenePainter(
                  scene,
                  camera,
                  selected,
                  selectedJumper,
                  mode,
                  widget.assemblyPart,
                  widget.assemblyHoles,
                  mode == ViewMode.pinout
                      ? pinLabels(
                          widget.board,
                          widget.catalog,
                          only: widget.assemblyPart ?? selected,
                          name: (label) => pinText(l, label),
                        )
                      : const [],
                  widget.netHoles,
                  widget.hum,
                  insertion,
                  {
                    for (final id in scene.external)
                      id: [
                        id,
                        if (partValue(widget.parts[id]) case final String s
                            when s.isNotEmpty)
                          s,
                        if (scene.turretTop == null) l.ui3dOffBoard,
                      ].join(' · '),
                  },
                );
                // Turning the view must not draw the flat board beside it again.
                return RepaintBoundary(
                  child: ClipRect(
                    child: Listener(
                      onPointerMove: (event) {
                        if (event.buttons & kSecondaryMouseButton != 0) {
                          pan += event.delta;
                          moved.value++;
                        }
                      },
                      onPointerSignal: (event) {
                        if (event is PointerScrollEvent) {
                          zoom = (zoom * math.exp(-event.scrollDelta.dy * .001))
                              .clamp(.3, 5);
                          moved.value++;
                        }
                      },
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onPanUpdate: (event) {
                          yaw += event.delta.dx * .01;
                          pitch = (pitch + event.delta.dy * .01).clamp(
                            -math.pi,
                            math.pi,
                          );
                          moved.value++;
                        },
                        onTapUp: (event) {
                          final jumper = painter.pickJumper(
                            event.localPosition,
                            Size(constraints.maxWidth, constraints.maxHeight),
                          );
                          if (jumper != null) {
                            final wire = scene.wires.firstWhere(
                              (w) => w.jumperKey == jumper,
                            );
                            setState(() => selectedJumper = jumper);
                            widget.selectJumper?.call((
                              wire.fromHole!,
                              wire.toHole!,
                            ));
                            return;
                          }
                          final id = painter.pick(
                            event.localPosition,
                            Size(constraints.maxWidth, constraints.maxHeight),
                          );
                          if (id != null) {
                            widget.select(id);
                            setState(() {
                              selected = id;
                              selectedJumper = null;
                            });
                            return;
                          }
                          final hole = painter.pickHole(
                            event.localPosition,
                            Size(constraints.maxWidth, constraints.maxHeight),
                          );
                          if (hole != null) widget.selectHole?.call(hole);
                        },
                        child: CustomPaint(
                          key: viewportKey,
                          painter: painter,
                          size: Size.infinite,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _VisibleLine {
  final Offset a, b;
  final double depth, width;
  final Color color;
  const _VisibleLine(this.a, this.b, this.depth, this.width, this.color);
}

class _ScenePainter extends CustomPainter {
  final PreviewScene scene;
  final PreviewCamera camera;
  final String? selected;
  final String? selectedJumper;
  final ViewMode mode;
  final String? assemblyPart;
  final Set<String> assemblyHoles;
  final List<PinLabel> labels;
  final Set<String> netHoles;
  final HumMarks? hum;
  final Animation<double> insertion;

  /// Names of the parts drawn beside the board, by component.
  final Map<String, String> offBoard;
  _ScenePainter(
    this.scene,
    this.camera,
    this.selected,
    this.selectedJumper,
    this.mode,
    this.assemblyPart,
    this.assemblyHoles,
    this.labels,
    this.netHoles,
    this.hum,
    this.insertion,
    this.offBoard,
  ) : super(repaint: insertion);

  /// Drawing offset only: the stored placement and its holes never move.
  double lift(String? part) {
    if (part == null || scene.external.contains(part)) return 0;
    if (mode == ViewMode.exploded) return 14;
    return part == assemblyPart ? insertion.value * 14 : 0;
  }

  Point3 raised(Point3 p, double z) => z == 0 ? p : Point3(p.x, p.y, p.z + z);

  String? pickHole(Offset point, Size size) {
    final index = FaceIndex(splitFaces(_faces(size), mode, null).occluders);
    final z = scene.holeZ(math.cos(camera.pitch) >= 0);
    String? nearest;
    var best = 10.0;
    for (final entry in scene.holes.entries) {
      final p = camera.project(
        Point3(entry.value.x, entry.value.y, z),
        scene,
        size,
      );
      final distance = (p.position - point).distance;
      if (distance < best &&
          !isOccluded(
            p,
            index.near(Rect.fromPoints(p.position, p.position).inflate(.01)),
          )) {
        best = distance;
        nearest = entry.key;
      }
    }
    return nearest;
  }

  String? pickJumper(Offset point, Size size) => pickVisibleJumper(point, [
    for (final wire in scene.wires)
      if (wire.jumperKey != null)
        ProjectedJumper(
          key: wire.jumperKey!,
          width: wire.width,
          points: [for (final p in wire.points) camera.project(p, scene, size)],
        ),
  ], _faces(size));

  List<ProjectedFace3> _faces(Size size) {
    final above = math.cos(camera.pitch) >= 0;
    final view = camera.view(scene, size);
    ProjectedFace3 show(Face3 face) {
      final z = lift(face.part);
      return ProjectedFace3(
        [for (final p in face.vertices) view.project(raised(p, z))],
        view.lit(face.normal, face.color),
        face.part,
        smooth: face.smooth,
      );
    }

    if (scene.turretTop != null) return _chassisFaces(show, above);
    // The board plane separates it from every body, so the side the camera is
    // on decides the order exactly. Bodies are then drawn from far to near.
    return _farToNear([
      for (final face in scene.faces)
        (
          face.part != null
              ? 1
              : above
              ? 0
              : 2,
          face.part,
          show(face),
        ),
    ]);
  }

  /// Tier by tier, then whole bodies from far to near, then their faces.
  static List<ProjectedFace3> _farToNear(
    List<(int, String?, ProjectedFace3)> entries,
  ) {
    final bodies = <(int, String?), List<ProjectedFace3>>{};
    for (final (tier, body, face) in entries) {
      (bodies[(tier, body)] ??= []).add(face);
    }
    final order = [
      for (final MapEntry(:key, value: faces) in bodies.entries)
        (
          key.$1,
          faces.fold(0.0, (sum, f) => sum + f.depth) / faces.length,
          faces..sort((a, b) => a.depth.compareTo(b.depth)),
        ),
    ]..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2.compareTo(b.$2));
    return [for (final (_, _, faces) in order) ...faces];
  }

  /// Planes keep a chassis in order: the floor is under everything, and the
  /// parts on it stand in front of the plate or behind it, never across.
  /// From below the chassis is left out, or it would hide the wiring.
  List<ProjectedFace3> _chassisFaces(
    ProjectedFace3 Function(Face3) show,
    bool above,
  ) {
    final viewerInFront = math.cos(camera.yaw) * math.sin(camera.pitch) >= 0;
    int tier(Face3 face) {
      final part = face.part;
      if (part != null && scene.external.contains(part)) {
        final inFront =
            (scene.externalAnchors[part]!.y > scene.plateY) == viewerInFront;
        return inFront ? 6 : 2;
      }
      return switch (face.group) {
        '#chassis' => 0,
        '#standoff' => above ? 1 : 5,
        '#plate' => 4,
        // Turrets and the parts between them share one side of the plate.
        _ => above ? 5 : 3,
      };
    }

    return _farToNear([
      for (final face in scene.faces)
        if (above || face.group != '#chassis')
          (tier(face), face.part ?? face.group, show(face)),
    ]);
  }

  String? pick(Offset point, Size size) {
    final faces = _faces(size);
    ProjectedFace3? closest;
    var depth = double.negativeInfinity;
    for (final face in faces) {
      if (!face.covers(point)) continue;
      final z = face.depthAt(point);
      if (z != null && z > depth) {
        closest = face;
        depth = z;
      }
    }
    return closest?.part;
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, -.3),
          radius: .9,
          colors: [Color(0xff223142), Color(0xff0c1218)],
        ).createShader(Offset.zero & size),
    );
    final focus = assemblyPart ?? selected;
    final split = splitFaces(_faces(size), mode, focus);
    final faces = split.occluders;
    final index = FaceIndex(faces);
    final view = camera.view(scene, size);
    final clashing = <String?>{
      for (final (a, b) in scene.collisions) ...[a, b],
      for (final (_, b) in scene.crossings) b,
    };
    // Shadows go on the board, before the first body standing on it.
    var shade = math.cos(camera.pitch) >= 0 && mode != ViewMode.copper;
    // One outline and two brushes serve every face: a large board has thousands.
    final outline = Path();
    final brush = Paint(), pen = Paint()..style = PaintingStyle.stroke;
    final screen = (Offset.zero & size).inflate(2);
    for (final face in split.drawn) {
      if (shade && face.part != null) {
        shade = false;
        _drawShadows(canvas, size);
      }
      if (!face.bounds.overlaps(screen)) continue;
      final opacity = faceOpacity(mode, face.part, focus);
      final base = face.part != null && face.part == focus
          ? Color.lerp(face.color, const Color(0xffffb662), .7)!
          : face.color;
      // Outlines report clashes and unknown sizes; otherwise they only mark
      // the hard edges. A clashing curved surface is tinted instead, so that
      // its facets do not hide the markings. Glass has no outline.
      final clash = clashing.contains(face.part);
      const red = Color(0xffff5252);
      final fill = (clash && face.smooth ? Color.lerp(base, red, .22)! : base)
          .withValues(alpha: base.a * opacity);
      outline
        ..reset()
        ..addPolygon([for (final p in face.points) p.position], true);
      canvas.drawPath(outline, brush..color = fill);
      if (!clash && base.a < 1) continue;
      final Color edge;
      if (face.smooth) {
        edge = fill;
      } else if (clash) {
        edge = red.withValues(alpha: opacity);
      } else if (scene.sources[face.part] == BodySource.unknown) {
        edge = const Color(0xffd9a441).withValues(alpha: opacity * .6);
      } else {
        edge = Color.lerp(fill, const Color(0xff05090c), .3)!;
      }
      canvas.drawPath(
        outline,
        pen
          ..color = edge
          ..strokeWidth = clash && !face.smooth ? 1.4 : .6,
      );
    }
    final top = math.cos(camera.pitch) >= 0;
    final holeZ = scene.holeZ(top);
    // Holes never overlap: one path for each colour costs far less to draw.
    final rims = Path(), marked = Path();
    final corners = [
      for (var i = 0; i < 10; i++)
        Offset.fromDirection(2 * math.pi * i / 10, scene.pitch * .18),
    ];
    for (final entry in scene.holes.entries) {
      final hole = entry.value;
      final point = view.project(Point3(hole.x, hole.y, holeZ));
      if (!(Offset.zero & size).contains(point.position) ||
          isOccluded(
            point,
            index.near(
              Rect.fromPoints(point.position, point.position).inflate(.01),
            ),
          )) {
        continue;
      }
      final target =
          assemblyHoles.contains(entry.key) || netHoles.contains(entry.key);
      (target ? marked : rims).addPolygon([
        for (final c in corners)
          view.project(Point3(hole.x + c.dx, hole.y + c.dy, holeZ)).position,
      ], true);
    }
    final rim = Paint()
      ..color = const Color(0xff1a252b)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final (path, color) in [
      (
        rims,
        scene.breadboard && top
            ? const Color(0xff25313f)
            : const Color(0xffb78650),
      ),
      (marked, const Color(0xff70e0b0)),
    ]) {
      canvas.drawPath(path, Paint()..color = color);
      canvas.drawPath(path, rim);
    }
    final lines = <_VisibleLine>[];
    for (final wire in scene.wires) {
      final z = lift(wire.part);
      final points = [for (final p in wire.points) view.project(raised(p, z))];
      final inNet = netHoles.contains(wire.net);
      final width = inNet ? wire.width + 1.5 : wire.width;
      final color = selectedJumper != null && wire.jumperKey == selectedJumper
          ? const Color(0xffffb662)
          : inNet
          ? const Color(0xff70e0b0)
          : mode == ViewMode.net
          ? wire.color.withValues(alpha: .3)
          : wire.color;
      for (var i = 1; i < points.length; i++) {
        final a = points[i - 1], b = points[i];
        for (final interval in visibleIntervals(a, b, faces, index: index)) {
          final delta = b.position - a.position;
          final middle = (interval.$1 + interval.$2) / 2;
          lines.add(
            _VisibleLine(
              a.position + delta * interval.$1,
              a.position + delta * interval.$2,
              a.depth + (b.depth - a.depth) * middle,
              width,
              color,
            ),
          );
        }
      }
    }
    lines.sort((a, b) => a.depth.compareTo(b.depth));
    _drawLabels(canvas, size, top);
    _drawOffBoard(canvas, size);
    final lead = Paint()..strokeCap = StrokeCap.round;
    for (final line in lines) {
      canvas.drawLine(
        line.a,
        line.b,
        lead
          ..color = line.color
          ..strokeWidth = line.width,
      );
    }
    // Assembly targets are annotations projected from the actual board holes;
    // draw their outlines over bodies so an occluded insertion point is visible.
    for (final id in assemblyHoles) {
      final hole = scene.holes[id];
      if (hole == null) continue;
      final at = camera
          .project(Point3(hole.x, hole.y, holeZ), scene, size)
          .position;
      canvas.drawCircle(
        at,
        6,
        Paint()
          ..color = const Color(0xff70e0b0)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    _drawHum(canvas, size);
  }

  static const receives = Color(0xffffb662), disturbs = Color(0xffff5252);

  /// Marks go over the bodies: a hidden hole must be found as well.
  void _drawHum(Canvas canvas, Size size) {
    final found = hum;
    if (found == null) return;
    final z = scene.holeZ(math.cos(camera.pitch) >= 0);
    Offset? at(String id) => switch (scene.holes[id]) {
      final p? => camera.project(Point3(p.x, p.y, z), scene, size).position,
      _ => null,
    };
    Paint line(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width;
    for (final m in found.marks) {
      if (m.joined) {
        final a = at(m.near.single), b = at(m.far.single);
        if (a != null && b != null) canvas.drawLine(a, b, line(disturbs, 3));
      }
      for (final (holes, color) in [(m.far, disturbs), (m.near, receives)]) {
        for (final hole in holes) {
          if (at(hole) case final p?) {
            canvas.drawCircle(p, 7, line(color, 2.5));
          }
        }
      }
    }
    for (final t in found.transformers) {
      final rings = [
        for (final ring in coilRings(t))
          [for (final p in ring) camera.project(p, scene, size).position],
      ];
      for (final ring in rings) {
        canvas.drawPath(Path()..addPolygon(ring, true), line(disturbs, 2));
      }
      for (var i = 0; i < rings.first.length; i += 6) {
        canvas.drawLine(rings.first[i], rings.last[i], line(disturbs, 1));
      }
      final text = TextPainter(
        text: TextSpan(
          text: ' ${t.label} ',
          style: TapeTokens.dark.description.copyWith(
            color: TapeTokens.dark.text,
            backgroundColor: TapeTokens.dark.field.withValues(alpha: .8),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final centre = camera
          .project(Point3(t.x, t.y, t.z), scene, size)
          .position;
      text.paint(canvas, centre - Offset(text.width / 2, text.height / 2));
      text.dispose();
    }
  }

  void _drawShadows(Canvas canvas, Size size) {
    for (final outline in scene.shadows) {
      final path = Path()
        ..addPolygon([
          for (final p in outline) camera.project(p, scene, size).position,
        ], true);
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0x66000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
    }
  }

  /// A box beside the board means nothing without its name.
  void _drawOffBoard(Canvas canvas, Size size) {
    for (final MapEntry(key: id, value: name) in offBoard.entries) {
      final anchor = scene.externalAnchors[id];
      if (anchor == null) continue;
      final at = camera.project(anchor, scene, size).position;
      final text = TextPainter(
        text: TextSpan(
          text: ' $name ',
          style: TapeTokens.dark.description.copyWith(
            color: TapeTokens.dark.text,
            backgroundColor: TapeTokens.dark.field.withValues(alpha: .8),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final room = math.max(0.0, size.width - text.width);
      final x = (at.dx - text.width / 2).clamp(0.0, room).toDouble();
      text.paint(canvas, Offset(x, at.dy - text.height / 2));
      text.dispose();
    }
  }

  void _drawLabels(Canvas canvas, Size size, bool top) {
    for (final label in labels) {
      final hole = scene.holes[label.hole];
      if (hole == null) continue;
      final at = camera
          .project(
            Point3(hole.x, hole.y, scene.holeZ(top) + (top ? 1.2 : -1.2)),
            scene,
            size,
          )
          .position;
      final text = TextPainter(
        text: TextSpan(
          text: label.text,
          style: const TextStyle(
            color: Color(0xffffe08a),
            fontSize: 10,
            fontWeight: FontWeight.w600,
            backgroundColor: Color(0xaa101820),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, at + const Offset(3, -12));
      text.dispose();
    }
  }

  @override
  bool shouldRepaint(_ScenePainter old) =>
      scene != old.scene ||
      camera != old.camera ||
      selected != old.selected ||
      selectedJumper != old.selectedJumper ||
      assemblyPart != old.assemblyPart ||
      !setEquals(assemblyHoles, old.assemblyHoles) ||
      mode != old.mode ||
      !setEquals(netHoles, old.netHoles) ||
      !identical(hum, old.hum) ||
      !mapEquals(offBoard, old.offBoard) ||
      labels.length != old.labels.length ||
      (labels.isNotEmpty && labels.first.part != old.labels.first.part);
}
