import 'dart:math' as math;

/// Round values spanning [low]..[high] in about [target] steps.
List<double> niceTicks(double low, double high, int target) {
  if (!(high > low) || target < 1) return [low];
  final rough = (high - low) / target;
  final magnitude = math
      .pow(10, (math.log(rough) / math.ln10).floor())
      .toDouble();
  final step =
      magnitude *
      [1, 2, 2.5, 5, 10].firstWhere((s) => s * magnitude >= rough * .999);
  return _multiples(low, high, step.toDouble());
}

/// Degrees read in the steps of a circle.
List<double> degreeTicks(double low, double high, int target) {
  for (final step in const [1, 2, 5, 10, 15, 30, 45, 90, 180]) {
    if ((high - low) / step <= target) {
      return _multiples(low, high, step.toDouble());
    }
  }
  return niceTicks(low, high, target);
}

List<double> _multiples(double low, double high, double step) => [
  for (var i = (low / step - 1e-6).ceil(); i * step <= high + step * 1e-6; i++)
    i * step,
];

/// The powers of ten inside a sweep, as decimal logarithms.
List<double> decadeTicks(double logLow, double logHigh) => [
  for (var d = (logLow - 1e-6).ceil(); d <= logHigh + 1e-6; d++) d.toDouble(),
];

/// Evenly spaced round lines that enclose [low]..[high] in at most [steps]
/// intervals.
List<double> enclosingTicks(
  double low,
  double high,
  int steps, {
  bool degrees = false,
}) {
  final magnitude = math
      .pow(10, (math.log((high - low) / steps) / math.ln10).floor())
      .toDouble();
  final candidates = degrees && high - low >= steps
      ? const [1.0, 2.0, 5.0, 10.0, 15.0, 30.0, 45.0, 90.0, 180.0, 360.0]
      : [
          for (final m in const [1.0, 2.0, 2.5, 5.0, 10.0, 20.0, 50.0, 100.0])
            m * magnitude,
        ];
  var from = low, to = high, step = high - low;
  for (final candidate in candidates) {
    final a = (low / candidate + 1e-6).floor();
    final b = (high / candidate - 1e-6).ceil();
    if (b - a <= steps) {
      from = a * candidate;
      to = b * candidate;
      step = candidate;
      break;
    }
  }
  return [
    for (var i = 0; from + i * step <= to + step * 1e-6; i++) from + i * step,
  ];
}

/// Keep a flat or almost flat series visible without magnifying numerical noise.
(double, double) readableAxisRange(
  double low,
  double high, {
  double zeroSpan = 1,
}) {
  final mid = low / 2 + high / 2;
  final level = math.max(low.abs(), high.abs());
  if (high - low > level * 1e-6) return (low, high);
  final half = level == 0 ? zeroSpan / 2 : level * .05;
  return (mid - half, mid + half);
}
