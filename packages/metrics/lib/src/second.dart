import 'dart:math' as math;

/// One second of strap data, as the metrics read it.
class Second {
  const Second({
    required this.ts,
    this.hr,
    this.rrMs = const [],
    this.ax,
    this.ay,
    this.az,
    this.skinTempC,
  });

  /// Unix seconds.
  final int ts;

  /// Beats per minute; null when not worn / no signal.
  final int? hr;

  /// Beat-to-beat intervals completed in this second (ms), in order.
  final List<int> rrMs;

  /// Gravity vector (g).
  final double? ax, ay, az;

  /// Skin temperature (°C), on straps that measure it.
  final double? skinTempC;
}

/// Median of a non-empty list.
double median(List<double> v) {
  final s = [...v]..sort();
  final n = s.length;
  return n.isOdd ? s[n ~/ 2] : (s[n ~/ 2 - 1] + s[n ~/ 2]) / 2;
}

double mean(List<double> v) => v.reduce((a, b) => a + b) / v.length;

/// Sample standard deviation (n − 1).
double sampleSd(List<double> v) {
  if (v.length < 2) return 0;
  final m = mean(v);
  final ss = v.fold(0.0, (a, x) => a + (x - m) * (x - m));
  return math.sqrt(ss / (v.length - 1));
}
