import 'second.dart';

// Resting heart rate. Spec: docs/metrics/10-beats-hrv-rhr.md §3.
// Primary: lowest 30-min rolling mean during the main sleep (sustained trough;
// Garmin uses the same window). Windows need ≥ 80 % valid seconds.

const double kMinWindowCoverage = 0.8;

class RestingHr {
  const RestingHr({required this.lowest30, required this.lowest5, required this.sleepMean, required this.validSeconds});

  /// Primary resting HR (bpm).
  final double? lowest30;
  final double? lowest5;

  /// Mean HR over the whole sleep (what ECG validation references use).
  final double? sleepMean;
  final int validSeconds;
}

/// Resting HR over [sleepStart, sleepEnd).
RestingHr restingHr(List<Second> seconds, int sleepStart, int sleepEnd) {
  final hr = <int, int>{
    for (final s in seconds)
      if (s.ts >= sleepStart && s.ts < sleepEnd && s.hr != null && s.hr! >= 25 && s.hr! <= 230) s.ts: s.hr!,
  };
  if (hr.isEmpty) {
    return const RestingHr(lowest30: null, lowest5: null, sleepMean: null, validSeconds: 0);
  }
  return RestingHr(
    lowest30: _lowestRollingMean(hr, sleepStart, sleepEnd, 1800),
    lowest5: _lowestRollingMean(hr, sleepStart, sleepEnd, 300),
    sleepMean: mean(hr.values.map((v) => v.toDouble()).toList()),
    validSeconds: hr.length,
  );
}

/// Lowest mean over any [window]-second span (sliding by wall-clock seconds),
/// counting only spans with enough valid seconds.
double? _lowestRollingMean(Map<int, int> hr, int from, int to, int window) {
  if (to - from < window) return null;
  var sum = 0, count = 0;
  double? best;
  for (var t = from; t < to; t++) {
    final add = hr[t];
    if (add != null) {
      sum += add;
      count++;
    }
    final drop = t - window;
    if (drop >= from) {
      final r = hr[drop];
      if (r != null) {
        sum -= r;
        count--;
      }
    }
    if (t - from + 1 >= window && count >= window * kMinWindowCoverage) {
      final m = sum / count;
      if (best == null || m < best) best = m;
    }
  }
  return best;
}

/// Nights the waking base looks back over.
const int kWakingRestNights = 7;

/// The resting base of heart-rate reserve for every waking number (Load,
/// activities, naps, calories, zones, stress, VO₂max): the median of the last
/// [kWakingRestNights] nights' mean sleeping heart rate ([nightMeans], oldest
/// first; nulls skipped). Lying awake in bed reads the same within a few bpm,
/// and it is what Karvonen and Uth mean by resting; the sleep trough reads
/// 5–8 bpm lower and made ordinary waking count as effort.
/// docs/metrics/prior-art/waking-rest.md. Null with no night at all.
double? wakingRestingHr(List<double?> nightMeans) {
  final v = [for (final x in nightMeans.reversed) ?x].take(kWakingRestNights).toList();
  return v.isEmpty ? null : median(v);
}
