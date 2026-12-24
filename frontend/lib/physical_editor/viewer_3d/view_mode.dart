import 'visibility.dart';

/// How component bodies are drawn. The scene and the circuit never change.
enum ViewMode { normal, xray, copper, wiring, focus, net, exploded, pinout }

/// Opacity of a face: board faces have no part and stay solid, except when
/// looking through the board at its copper.
double faceOpacity(ViewMode mode, String? part, String? selected) {
  if (part == null) return mode == ViewMode.copper ? .3 : 1;
  return switch (mode) {
    ViewMode.normal || ViewMode.pinout || ViewMode.exploded => 1,
    ViewMode.xray => .35,
    ViewMode.net => .2,
    ViewMode.wiring || ViewMode.copper => 0,
    ViewMode.focus => selected == null || part == selected ? 1 : .15,
  };
}

/// Faces to draw (opacity above zero) and faces that hide what is behind
/// them (opaque only): see-through bodies must not hide holes and wires.
({List<ProjectedFace3> drawn, List<ProjectedFace3> occluders}) splitFaces(
  List<ProjectedFace3> faces,
  ViewMode mode,
  String? selected,
) {
  final drawn = <ProjectedFace3>[], occluders = <ProjectedFace3>[];
  for (final face in faces) {
    final opacity = faceOpacity(mode, face.part, selected);
    if (opacity > 0) drawn.add(face);
    // Glass hides nothing.
    if (opacity == 1 && face.color.a == 1) occluders.add(face);
  }
  return (drawn: drawn, occluders: occluders);
}
