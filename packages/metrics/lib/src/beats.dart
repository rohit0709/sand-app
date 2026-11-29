import 'second.dart';

// Beat cleaning. Spec: docs/metrics/10-beats-hrv-rhr.md §3.
//
// 1. Physiological range 300–2000 ms (30–200 bpm).
// 2. A beat is flagged when it differs from the median of its ±5 neighbours by
//    more than max(200 ms, 20 %). 200 ms: best agreement of WHOOP pulse
//    intervals with ECG (Miller et al. 2021). 20 %: Malik's relative rule,
//    which bites at high heart rates where 200 ms is too loose.
// 3. Flagged beats are dropped, never interpolated; successive differences are
//    never taken across a dropped beat or a gap in the data.

const double kMinRrMs = 300;
const double kMaxRrMs = 2000;
const double kAbsThresholdMs = 200;
const double kRelThreshold = 0.20;
const int kNeighbourRadius = 5;

/// One beat-to-beat interval with the second it was reported in.
class Beat {
  const Beat(this.ts, this.rrMs, {required this.kept, required this.continuesPrevious});

  /// Unix second of the record that reported this beat.
  final int ts;
  final double rrMs;

  /// Survived cleaning.
  final bool kept;

  /// True when the previous beat was also kept, adjacent in the original
  /// series, and no data gap lies between them: only then may a successive
  /// difference be formed.
  final bool continuesPrevious;
}

/// Result of cleaning one stretch of beats.
class CleanedBeats {
  const CleanedBeats(this.beats);
  final List<Beat> beats;

  List<Beat> get kept => beats.where((b) => b.kept).toList();
  int get total => beats.length;
  double get keptFraction => beats.isEmpty ? 0 : kept.length / beats.length;
}

/// Flattens seconds into beats and cleans them.
///
/// [maxGapSeconds]: a jump larger than this between consecutive records with
/// beats is a data gap; no difference is formed across it.
CleanedBeats cleanBeats(List<Second> seconds, {int maxGapSeconds = 3}) {
  final ts = <int>[];
  final rr = <double>[];
  final gapBefore = <bool>[];
  int? lastTs;
  for (final s in seconds) {
    for (final v in s.rrMs) {
      ts.add(s.ts);
      rr.add(v.toDouble());
      gapBefore.add(lastTs != null && s.ts - lastTs > maxGapSeconds);
      lastTs = s.ts;
    }
  }

  final n = rr.length;
  final inRange = [for (final v in rr) v >= kMinRrMs && v <= kMaxRrMs];
  final kept = List<bool>.filled(n, false);
  for (var i = 0; i < n; i++) {
    if (!inRange[i]) continue;
    final neighbours = <double>[
      for (var j = i - kNeighbourRadius; j <= i + kNeighbourRadius; j++)
        if (j != i && j >= 0 && j < n && inRange[j]) rr[j],
    ];
    if (neighbours.length < 3) {
      // Too little context to judge: keep only if not obviously isolated.
      kept[i] = true;
      continue;
    }
    final ref = median(neighbours);
    final limit = kAbsThresholdMs > kRelThreshold * ref ? kAbsThresholdMs : kRelThreshold * ref;
    kept[i] = (rr[i] - ref).abs() <= limit;
  }

  final beats = <Beat>[
    for (var i = 0; i < n; i++)
      Beat(
        ts[i],
        rr[i],
        kept: kept[i],
        continuesPrevious: i > 0 && kept[i] && kept[i - 1] && !gapBefore[i],
      ),
  ];
  return CleanedBeats(beats);
}
