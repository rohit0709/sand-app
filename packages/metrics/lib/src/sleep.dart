import 'dart:math' as math;

import 'second.dart';

// Sleep window and time asleep. Spec: docs/metrics/20-sleep.md.
//
// Motion window: HDCZA (van Hees et al. 2018, Sci Rep 8:12975), exactly as
// published. Heart-rate window: Perez-Pozuelo et al. 2022 (Sci Rep 12:7956),
// full-day parameters Q = 0.325, L = 20 min, G = 90 min, with the heart-rate
// volatility refinement. Main sleep = their overlap. Inside it, sleep =
// sustained inactivity (van Hees et al. 2015): no z-angle change > 5° for
// > 5 min.

const int kEpoch = 5; // seconds
// HDCZA.
const int kRollEpochs = 60; // 5 min
const double kPercentile = 0.10;
const double kMultiplier = 15;
// GGIR (the authors' reference implementation, R/HASPT.R) clamps the HDCZA
// threshold to 0.13–0.50°, so near-zero sensor noise cannot drive it to 0.
const double kThresholdMin = 0.13;
const double kThresholdMax = 0.50;
const int kMinBlockEpochs = 360; // > 30 min
const int kMergeGapEpochs = 720; // < 60 min
// Sustained inactivity.
const double kInactivityDeg = 5;
const int kInactivityEpochs = 60; // > 5 min
// Heart-rate window (minutes).
const double kHrQuantile = 0.325;
const int kHrMinRun = 20;
const int kHrMergeGap = 90;
const int kVolWindow = 10;
const double kVolThreshold = 6; // bpm SD
const int kSearchBefore = 240;
const int kSearchAfter = 60;
// The heart-rate window must overlap this share of the motion window to trim
// it (the 60 % already used for "methods agree").
const double kHrTrimMinShare = 0.6;

/// One detected main sleep.
class SleepNight {
  const SleepNight({
    required this.onset,
    required this.wake,
    required this.asleepSeconds,
    required this.usedHeartRate,
    required this.methodsAgree,
    required this.dataCoverage,
    this.motionOnset,
    this.motionWake,
    this.hrOnset,
    this.hrWake,
    this.wakeBouts = const [],
    this.naps = const [],
  });

  /// Periods inside the window that were not sustained inactivity, as
  /// [start, end) unix seconds.
  final List<(int, int)> wakeBouts;

  /// Daytime sleep outside the main window, [start, end) unix seconds.
  final List<(int, int)> naps;

  /// Unix seconds.
  final int onset;
  final int wake;
  final int asleepSeconds;

  /// The heart-rate window contributed (else motion only).
  final bool usedHeartRate;

  /// Motion and heart-rate windows overlapped by ≥ 60 % of the shorter one.
  final bool methodsAgree;

  /// Fraction of 5-s epochs in the window that had motion data.
  final double dataCoverage;

  final int? motionOnset, motionWake, hrOnset, hrWake;

  int get windowSeconds => wake - onset;
  int get wasoSeconds => windowSeconds - asleepSeconds;
  double get efficiency => windowSeconds == 0 ? 0 : asleepSeconds / windowSeconds;

  double get confidence {
    final method = usedHeartRate ? (methodsAgree ? 0.9 : 0.5) : 0.6;
    return (method * dataCoverage).clamp(0, 1).toDouble();
  }
}

/// z-angle in degrees: arm elevation relative to gravity (van Hees 2015).
/// Missing motion data bridged inside a sleep run: up to 2 minutes.
const int kBridgeEpochs = 120 ~/ kEpoch;

double? zAngle(Second s) {
  if (s.ax == null || s.ay == null || s.az == null) return null;
  return math.atan2(s.az!, math.sqrt(s.ax! * s.ax! + s.ay! * s.ay!)) * 180 / math.pi;
}

/// Detects the main sleep in the analysis day [dayStart, dayStart + 24 h),
/// normally noon to noon local time. Null when no sleep window is found.
SleepNight? detectSleep(List<Second> seconds, int dayStart, {int dayLength = 86400}) {
  final nEpochs = dayLength ~/ kEpoch;

  // ---- Motion (HDCZA) -----------------------------------------------------
  final sums = List<double>.filled(nEpochs, 0);
  final counts = List<int>.filled(nEpochs, 0);
  final hrBySecond = <int, int>{};
  for (final s in seconds) {
    final rel = s.ts - dayStart;
    if (rel < 0 || rel >= dayLength) continue;
    final z = zAngle(s);
    if (z != null) {
      sums[rel ~/ kEpoch] += z;
      counts[rel ~/ kEpoch]++;
    }
    if (s.hr != null && s.hr! >= 25 && s.hr! <= 230) hrBySecond[rel] = s.hr!;
  }
  final z = [for (var e = 0; e < nEpochs; e++) counts[e] >= 3 ? sums[e] / counts[e] : null];
  final diff = <double?>[
    for (var e = 0; e < nEpochs; e++)
      (e > 0 && z[e] != null && z[e - 1] != null) ? (z[e]! - z[e - 1]!).abs() : null,
  ];
  final roll = List<double?>.filled(nEpochs, null);
  for (var e = 0; e < nEpochs; e++) {
    final w = <double>[
      for (var j = e - kRollEpochs ~/ 2; j < e + kRollEpochs ~/ 2; j++)
        if (j >= 0 && j < nEpochs && diff[j] != null) diff[j]!,
    ];
    if (w.length >= kRollEpochs ~/ 2) roll[e] = median(w);
  }
  final valid = roll.whereType<double>().toList()..sort();
  if (valid.length < 1000) return null; // under ~1.4 h of motion data
  final threshold = (valid[(kPercentile * (valid.length - 1)).round()] * kMultiplier)
      .clamp(kThresholdMin, kThresholdMax)
      .toDouble();
  final still = [for (final r in roll) r != null && r < threshold];
  final motion = _longestBlock(still, kMinBlockEpochs, kMergeGapEpochs);
  if (motion == null) return null;
  final mOn = dayStart + motion.$1 * kEpoch;
  final mOff = dayStart + motion.$2 * kEpoch;

  // ---- Heart rate (Perez-Pozuelo) -------------------------------------------
  final hrWin = _heartRateWindow(hrBySecond, dayLength ~/ 60, mOn - dayStart, mOff - dayStart);
  var onset = mOn, wake = mOff;
  var usedHr = false, agree = false;
  int? hOn, hOff;
  if (hrWin != null) {
    hOn = dayStart + hrWin.$1 * 60;
    hOff = dayStart + hrWin.$2 * 60;
    final ov = math.min(mOff, hOff) - math.max(mOn, hOn);
    final shorter = math.min(mOff - mOn, hOff - hOn);
    // The heart-rate window trims the motion window only when it covers most
    // of it. A short heart-rate window inside a long still night (a patchy
    // record, a few low-HR hours) would otherwise cut hours of sleep: on 31
    // PSG nights (sleep-accel) the unguarded fusion put onset 2 h late on
    // average; guarded, its error is close to motion alone
    // (docs/metrics/prior-art/sleep-wake.md).
    if (ov > 0 && ov >= kHrTrimMinShare * (mOff - mOn)) {
      usedHr = true;
      agree = ov >= 0.6 * shorter;
      onset = math.max(mOn, hOn);
      wake = math.min(mOff, hOff);
    }
  }

  // ---- Sleep inside the window (sustained inactivity) ------------------------
  final e0 = (onset - dayStart) ~/ kEpoch, e1 = (wake - dayStart) ~/ kEpoch;
  var asleepEpochs = 0, withData = 0, runStart = e0;
  final sleepRuns = <(int, int)>[];
  // Short runs of missing data (the WHOOP 4.0 leaves ~40 s without motion or
  // heart rate every ~20 min) are bridged: the angle after the gap is
  // compared with the last angle before it. Longer gaps still break a run.
  double? lastZ;
  var missing = 0;
  for (var e = e0; e <= e1; e++) {
    final here = e < e1 ? z[e] : null;
    if (e < e1 && here == null) {
      missing++;
      if (missing <= kBridgeEpochs) continue;
    }
    // A gap too long to bridge ends the run where the gap began.
    final cut = (e < e1 && here == null) ? e - missing + 1 : e;
    final breaks = e == e1 ||
        here == null ||
        (lastZ != null && e > e0 && (here - lastZ).abs() > kInactivityDeg);
    if (here != null) {
      missing = 0;
      lastZ = here;
    }
    if (e < e1 && here != null) withData++;
    if (breaks) {
      final len = cut - runStart;
      if (len > kInactivityEpochs) {
        asleepEpochs += len;
        sleepRuns.add((runStart, cut));
      }
      runStart = (e < e1 && z[e] != null) ? e : e + 1;
    }
  }
  // Wake bouts = the gaps between sleep runs inside the window.
  final bouts = <(int, int)>[];
  var cursor = e0;
  for (final r in sleepRuns) {
    if (r.$1 > cursor) bouts.add((dayStart + cursor * kEpoch, dayStart + r.$1 * kEpoch));
    cursor = r.$2;
  }
  if (e1 > cursor) bouts.add((dayStart + cursor * kEpoch, dayStart + e1 * kEpoch));

  // Naps: daytime minutes that both methods call sleep (heart rate below the
  // personal quantile AND motion still), 20–180 min, outside the main window.
  // Perez-Pozuelo et al. 2022 label naps as heart-rate sleep blocks outside the
  // main window; requiring stillness as well removes quiet sitting.
  final naps = <(int, int)>[];
  final hrLabels = _hrSleepMinutes(hrBySecond, dayLength ~/ 60);
  if (hrLabels != null) {
    final minutes = dayLength ~/ 60;
    bool napMinute(int m) {
      final t = dayStart + m * 60;
      if (t >= onset - 3600 && t < wake + 3600) return false; // keep clear of the night
      final eFrom = m * 12, eTo = eFrom + 12;
      final stillEpochs = [for (var e = eFrom; e < eTo && e < still.length; e++) if (still[e]) 1].length;
      return hrLabels[m] && stillEpochs >= 6;
    }
    var m = 0;
    while (m < minutes) {
      if (!napMinute(m)) {
        m++;
        continue;
      }
      var j = m;
      while (j < minutes && napMinute(j)) {
        j++;
      }
      if (j - m >= 20 && j - m <= 180) naps.add((dayStart + m * 60, dayStart + j * 60));
      m = j;
    }
  }

  return SleepNight(
    onset: onset,
    wake: wake,
    asleepSeconds: asleepEpochs * kEpoch,
    usedHeartRate: usedHr,
    methodsAgree: agree,
    dataCoverage: e1 > e0 ? withData / (e1 - e0) : 0,
    motionOnset: mOn,
    motionWake: mOff,
    hrOnset: hOn,
    hrWake: hOff,
    wakeBouts: bouts,
    naps: naps,
  );
}

/// Per-minute heart-rate sleep labels (below the personal quantile, 5-min
/// majority smoothed), or null with under 4 h of heart rate.
List<bool>? _hrSleepMinutes(Map<int, int> hr, int minutes) {
  final minuteHr = List<double?>.filled(minutes, null);
  for (var m = 0; m < minutes; m++) {
    final v = [for (var s = m * 60; s < m * 60 + 60; s++) if (hr[s] != null) hr[s]!.toDouble()];
    if (v.length >= 30) minuteHr[m] = mean(v);
  }
  final known = minuteHr.whereType<double>().toList()..sort();
  if (known.length < 240) return null;
  final q = known[(kHrQuantile * (known.length - 1)).round()];
  final raw = [for (final v in minuteHr) v != null && v < q];
  return [
    for (var m = 0; m < minutes; m++)
      [for (var j = m - 2; j <= m + 2; j++) if (j >= 0 && j < minutes && raw[j]) 1].length >= 3,
  ];
}

/// Longest run of `true` after dropping runs ≤ [minLen] and merging gaps
/// < [maxGap]. Returns [start, end) indices.
(int, int)? _longestBlock(List<bool> flags, int minLen, int maxGap) {
  final runs = <(int, int)>[];
  var i = 0;
  while (i < flags.length) {
    if (!flags[i]) {
      i++;
      continue;
    }
    var j = i;
    while (j < flags.length && flags[j]) {
      j++;
    }
    if (j - i > minLen) runs.add((i, j));
    i = j;
  }
  if (runs.isEmpty) return null;
  final merged = <(int, int)>[runs.first];
  for (final r in runs.skip(1)) {
    final last = merged.last;
    if (r.$1 - last.$2 < maxGap) {
      merged[merged.length - 1] = (last.$1, r.$2);
    } else {
      merged.add(r);
    }
  }
  merged.sort((a, b) => (b.$2 - b.$1).compareTo(a.$2 - a.$1));
  return merged.first;
}

/// Heart-rate sleep window in minutes [start, end), choosing the block that
/// overlaps the motion window [mStart, mEnd) (seconds) the most.
(int, int)? _heartRateWindow(Map<int, int> hr, int minutes, int mStart, int mEnd) {
  final minuteHr = List<double?>.filled(minutes, null);
  for (var m = 0; m < minutes; m++) {
    final v = [for (var s = m * 60; s < m * 60 + 60; s++) if (hr[s] != null) hr[s]!.toDouble()];
    if (v.length >= 30) minuteHr[m] = mean(v);
  }
  final known = minuteHr.whereType<double>().toList()..sort();
  if (known.length < 240) return null; // under 4 h of heart rate
  final q = known[(kHrQuantile * (known.length - 1)).round()];
  final raw = [for (final v in minuteHr) v != null && v < q];
  // 5-min rolling median of binary labels = majority vote over 5 minutes.
  final smooth = [
    for (var m = 0; m < minutes; m++)
      [for (var j = m - 2; j <= m + 2; j++) if (j >= 0 && j < minutes && raw[j]) 1].length >= 3,
  ];

  // All merged blocks; choose the one overlapping the motion window most.
  final runs = <(int, int)>[];
  var i = 0;
  while (i < minutes) {
    if (!smooth[i]) {
      i++;
      continue;
    }
    var j = i;
    while (j < minutes && smooth[j]) {
      j++;
    }
    if (j - i >= kHrMinRun) runs.add((i, j));
    i = j;
  }
  if (runs.isEmpty) return null;
  final merged = <(int, int)>[runs.first];
  for (final r in runs.skip(1)) {
    if (r.$1 - merged.last.$2 < kHrMergeGap) {
      merged[merged.length - 1] = (merged.last.$1, r.$2);
    } else {
      merged.add(r);
    }
  }
  int overlap((int, int) b) => math.max(0, math.min(b.$2 * 60, mEnd) - math.max(b.$1 * 60, mStart));
  merged.sort((a, b) => overlap(b).compareTo(overlap(a)));
  var (start, end) = merged.first;

  // Volatility refinement: rolling 10-min SD of minute HR ≥ 6 bpm.
  bool volatile(int m) {
    final w = [for (var j = m - kVolWindow + 1; j <= m; j++) if (j >= 0 && minuteHr[j] != null) minuteHr[j]!];
    return w.length >= kVolWindow ~/ 2 && sampleSd(w) >= kVolThreshold;
  }

  for (var m = math.min(start + kSearchAfter, minutes - 1); m >= math.max(start - kSearchBefore, 0); m--) {
    if (volatile(m)) {
      start = m + 1;
      break;
    }
  }
  for (var m = math.max(end - kSearchAfter, 0); m < math.min(end + kSearchBefore, minutes); m++) {
    if (volatile(m)) {
      end = m;
      break;
    }
  }
  return end > start ? (start, end) : merged.first;
}

/// Back to sleep soon after waking (docs/metrics/20-sleep.md, "Back to
/// sleep"): when sleep resumes within [kResleepGapSeconds] of the detected
/// wake and lasts [kResleepMinSeconds] or more (wrist still, heart rate within
/// 10 % of heart-rate reserve above the night's resting rate), it is still the
/// night: the wake moves to its end and the gap becomes a wake bout. Repeats,
/// so a doze-wake-doze morning is followed to its real end.
const int kResleepGapSeconds = 45 * 60;
const int kResleepMinSeconds = 10 * 60;

SleepNight extendForResleep(SleepNight n, List<Second> seconds, {required double restingHr, double hrMax = 202}) {
  final ceiling = restingHr + 0.10 * (hrMax - restingHr);
  final byMin = <int, List<Second>>{};
  for (final s in seconds) {
    if (s.ts >= n.wake && s.ts < n.wake + 4 * 3600) byMin.putIfAbsent(s.ts ~/ 60, () => []).add(s);
  }
  bool asleepMinute(int m) {
    final ss = byMin[m];
    if (ss == null || ss.length < 30) return false;
    final hrs = [for (final s in ss) if (s.hr != null && s.hr! > 0) s.hr!];
    if (hrs.length < 20 || hrs.reduce((a, b) => a + b) / hrs.length > ceiling) return false;
    double? prev;
    var moved = 0.0;
    for (final s in ss) {
      final a = zAngle(s);
      if (a == null) continue;
      if (prev != null) moved = math.max(moved, (a - prev).abs());
      prev = a;
    }
    return moved < 5;
  }

  var wake = n.wake;
  var asleep = n.asleepSeconds;
  final bouts = [...n.wakeBouts];
  while (true) {
    final from = wake ~/ 60;
    int? start;
    var m = from;
    // The first run of asleep minutes beginning within the gap.
    for (; m < from + kResleepGapSeconds ~/ 60; m++) {
      if (asleepMinute(m)) {
        start = m;
        break;
      }
    }
    if (start == null) break;
    var end = start;
    var miss = 0;
    for (var k = start; k < from + 4 * 60; k++) {
      if (asleepMinute(k)) {
        end = k + 1;
        miss = 0;
      } else if (++miss > 2) {
        break;
      }
    }
    if ((end - start) * 60 < kResleepMinSeconds) break;
    bouts.add((wake, start * 60));
    asleep += (end - start) * 60;
    wake = end * 60;
  }
  if (wake == n.wake) return n;
  return SleepNight(
    onset: n.onset,
    wake: wake,
    asleepSeconds: asleep,
    usedHeartRate: n.usedHeartRate,
    methodsAgree: n.methodsAgree,
    dataCoverage: n.dataCoverage,
    motionOnset: n.motionOnset,
    motionWake: n.motionWake,
    hrOnset: n.hrOnset,
    hrWake: n.hrWake,
    wakeBouts: bouts,
    naps: [for (final p in n.naps) if (p.$2 <= n.onset || p.$1 >= wake + 3600) p],
  );
}
