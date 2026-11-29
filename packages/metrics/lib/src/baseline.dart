import 'second.dart';

// Personal baseline and normal range. Spec: docs/metrics/10-beats-hrv-rhr.md §3.
// Trend: 7-day rolling mean (Plews et al. 2013), needs ≥ 3 values in the week.
// Normal: mean ± 0.5 SD over the last 60 nights, needs ≥ 14 (smallest
// worthwhile change convention, Plews 2012; Buchheit 2014).

class Baseline {
  const Baseline({required this.rolling7, required this.normalLow, required this.normalHigh, required this.n});

  final double? rolling7;
  final double? normalLow;
  final double? normalHigh;

  /// Nights the normal range is built from.
  final int n;

  bool get hasNormal => normalLow != null;
}

/// [nightly]: one value per night, oldest first, null for missing nights.
/// Typically ln RMSSD or resting HR.
Baseline baselineOf(List<double?> nightly, {int shortWindow = 7, int longWindow = 60, double swcSd = 0.5}) {
  final recent = nightly.length > shortWindow ? nightly.sublist(nightly.length - shortWindow) : nightly;
  final r = recent.whereType<double>().toList();
  final long = (nightly.length > longWindow ? nightly.sublist(nightly.length - longWindow) : nightly)
      .whereType<double>()
      .toList();
  final hasNormal = long.length >= 14;
  final m = hasNormal ? mean(long) : null;
  final sd = hasNormal ? sampleSd(long) : null;
  return Baseline(
    rolling7: r.length >= 3 ? mean(r) : null,
    normalLow: hasNormal ? m! - swcSd * sd! : null,
    normalHigh: hasNormal ? m! + swcSd * sd! : null,
    n: long.length,
  );
}
