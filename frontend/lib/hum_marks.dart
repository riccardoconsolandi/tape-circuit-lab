import 'package:flutter/foundation.dart';

/// A place that carries hum: the holes that receive it and those it comes from.
@immutable
class HumMark {
  final String label;
  final Set<String> near, far;
  const HumMark(this.label, this.near, [this.far = const {}]);

  /// Two single holes are the ends of one wire, or of one stretch.
  bool get joined => near.length == 1 && far.length == 1;
}

/// A transformer in millimetres from the first hole of the board.
typedef HumBody = ({
  String label,
  double x,
  double y,
  double z,
  double radius,
  String axis,
});

/// What the hum window asks a board view to show. It is not stored.
@immutable
class HumMarks {
  final String board;
  final List<HumMark> marks;
  final List<HumBody> transformers;
  const HumMarks(this.board, this.marks, [this.transformers = const []]);

  Set<String> get holes => {
    for (final m in marks) ...{...m.near, ...m.far},
  };
}
