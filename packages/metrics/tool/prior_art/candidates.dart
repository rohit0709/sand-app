// Candidate methods that are not (yet) in lib/: each is written from the
// method description in docs/metrics/prior-art/<metric>.md, never from
// another project's code.
import 'dart:math' as math;

import 'package:metrics/metrics.dart';

/// Forearm angle change between consecutive seconds (degrees), as spec 41
/// measures wrist movement.
List<double?> movementPerSecond(List<Second> s) {
  double? z(Second x) {
    if (x.ax == null || x.ay == null || x.az == null) return null;
    return math.atan2(x.az!, math.sqrt(x.ax! * x.ax! + x.ay! * x.ay!)) * 180 / math.pi;
  }

  return [
    for (var i = 0; i < s.length; i++)
      i == 0 || s[i].ts - s[i - 1].ts > 2 || z(s[i]) == null || z(s[i - 1]) == null ? null : (z(s[i])! - z(s[i - 1])!).abs(),
  ];
}

/// Lowest mean of non-overlapping [bin]-second bins holding ≥ 5 readings
/// (the "lowest sustained" night rate NOOP describes, 5-min bins).
double? lowestBinMean(List<Second> s, int bin) {
  final sums = <int, (double, int)>{};
  for (final x in s) {
    if (x.hr == null || x.hr! < 25) continue;
    final k = x.ts ~/ bin;
    final (a, n) = sums[k] ?? (0.0, 0);
    sums[k] = (a + x.hr!, n + 1);
  }
  double? best;
  for (final (a, n) in sums.values) {
    if (n < 5) continue;
    final m = a / n;
    if (best == null || m < best) best = m;
  }
  return best;
}

/// Lowest [window]-second mean of awake heart rate, over windows with 80 %
/// coverage. [stillOnly] keeps only seconds inside still minutes (median
/// movement under 1 °/s, spec 41's "still"), so dozing in a chair still
/// counts but walking about never does.
double? awakeLowest(List<Second> awake, int window, {bool stillOnly = false}) {
  final mv = movementPerSecond(awake);
  final still = <int, bool>{};
  if (stillOnly) {
    final byMin = <int, List<double>>{};
    for (var i = 0; i < awake.length; i++) {
      if (mv[i] != null) byMin.putIfAbsent(awake[i].ts ~/ 60, () => []).add(mv[i]!);
    }
    byMin.forEach((m, v) => still[m] = median(v) < 1.0);
  }
  final hr = <int, int>{
    for (final s in awake)
      if (s.hr != null && s.hr! >= 25 && (!stillOnly || (still[s.ts ~/ 60] ?? false))) s.ts: s.hr!,
  };
  if (hr.length < window * 0.8) return null;
  final from = awake.first.ts, to = awake.last.ts + 1;
  var sum = 0, count = 0;
  double? best;
  for (var t = from; t < to; t++) {
    final add = hr[t];
    if (add != null) {
      sum += add;
      count++;
    }
    final r = hr[t - window];
    if (r != null) {
      sum -= r;
      count--;
    }
    if (t - from + 1 >= window && count >= window * 0.8) {
      final m = sum / count;
      if (best == null || m < best) best = m;
    }
  }
  return best;
}

/// L2 change of the gravity vector (g) from the previous second, the motion
/// intensity NOOP's and OpenStrap's detectors describe.
List<double> gravityChange(List<Second> s) => [
      for (var i = 0; i < s.length; i++)
        i == 0 || s[i].ax == null || s[i - 1].ax == null || s[i].ts - s[i - 1].ts > 2
            ? 0.0
            : math.sqrt(math.pow(s[i].ax! - s[i - 1].ax!, 2) + math.pow(s[i].ay! - s[i - 1].ay!, 2) + math.pow(s[i].az! - s[i - 1].az!, 2)),
    ];

/// NOOP's workout detector, from its description: a second is active when
/// heart rate is above the day's 10th percentile + 15 bpm and the 10-s trailing
/// mean of gravity change is above 0.20 g; active seconds closer than 150 s
/// form runs; runs up to 300 s apart are bridged when heart rate in the gap
/// stays above the floor; a run needs ≥ 5 min and ≥ 50 % of its heart rate at
/// ≥ 60 % of reserve. Returns [start, end) spans.
List<(int, int)> noopDetect(List<Second> s, {required double hrMax, double? restingHr}) {
  final hrs = [for (final x in s) if (x.hr != null && x.hr! > 0) x.hr!]..sort();
  if (hrs.isEmpty) return const [];
  final rest = restingHr ?? hrs[math.max(0, (0.10 * hrs.length).ceil() - 1)].toDouble();
  final floor = rest + 15;
  final g = gravityChange(s);
  final active = <int>[];
  for (var i = 0; i < s.length; i++) {
    var sum = 0.0, n = 0;
    for (var j = math.max(0, i - 9); j <= i; j++) {
      sum += g[j];
      n++;
    }
    if (sum / n > 0.20 && s[i].hr != null && s[i].hr! > floor) active.add(s[i].ts);
  }
  if (active.isEmpty) return const [];
  var runs = <(int, int)>[];
  var a = active.first, p = active.first;
  for (final t in active.skip(1)) {
    if (t - p > 150) {
      runs.add((a, p));
      a = t;
    }
    p = t;
  }
  runs.add((a, p));
  // Bridge across lulls with heart rate still up.
  final bridged = <(int, int)>[runs.first];
  for (final r in runs.skip(1)) {
    final last = bridged.last;
    final gap = [for (final x in s) if (x.ts > last.$2 && x.ts < r.$1 && x.hr != null) x.hr!.toDouble()];
    if (r.$1 - last.$2 <= 300 && (gap.isEmpty || median(gap) > floor)) {
      bridged[bridged.length - 1] = (last.$1, r.$2);
    } else {
      bridged.add(r);
    }
  }
  runs = bridged;
  final hrr = hrMax - rest;
  return [
    for (final (a, b) in runs)
      if (b - a >= 300 - 10)
        if (() {
          final core = [for (final x in s) if (x.ts >= a && x.ts <= b && x.hr != null) x.hr!];
          return core.isNotEmpty && core.where((h) => (h - rest) / hrr >= 0.60).length / core.length >= 0.5;
        }())
          (a, b + 1),
  ];
}

/// OpenStrap's suggestion detector, from its description: heart rate at or
/// above rest + max(40 bpm, 45 % of reserve), held ≥ 12 min with dips of up to
/// 90 s tolerated; windows within 5 min merge; with [motion], the window's mean
/// gravity change must reach 0.15 g.
List<(int, int)> openstrapDetect(List<Second> s, {required double restingHr, required double hrMax, bool motion = false}) {
  final gate = restingHr + math.max(40, 0.45 * (hrMax - restingHr));
  final g = gravityChange(s);
  final wins = <(int, int)>[];
  int? start, lastHigh;
  for (final x in s) {
    final high = x.hr != null && x.hr! >= gate;
    if (high) {
      start ??= x.ts;
      lastHigh = x.ts;
    } else if (start != null && x.ts - lastHigh! > 90) {
      wins.add((start, lastHigh + 1));
      start = null;
    }
  }
  if (start != null) wins.add((start, lastHigh! + 1));
  final merged = <(int, int)>[];
  for (final w in wins) {
    if (merged.isNotEmpty && w.$1 - merged.last.$2 <= 300) {
      merged[merged.length - 1] = (merged.last.$1, w.$2);
    } else {
      merged.add(w);
    }
  }
  return [
    for (final w in merged)
      if (w.$2 - w.$1 >= 12 * 60)
        if (!motion ||
            () {
              final v = [for (var i = 0; i < s.length; i++) if (s[i].ts >= w.$1 && s[i].ts < w.$2) g[i]];
              return v.isNotEmpty && v.reduce((a, b) => a + b) / v.length >= 0.15;
            }())
          w,
  ];
}

/// Banister's per-minute weighting x · k · e^(b·x) (TRIMP per minute).
double banisterPerMinute(double x, Sex sex) {
  final (k, b) = banisterCoefficients(sex);
  return x * k * math.exp(b * x);
}

/// Per-minute mean heart rate of [s] (minutes with ≥ 30 readings).
List<double> minuteMeans(List<Second> s) {
  final by = <int, List<int>>{};
  for (final x in s) {
    if (x.hr != null && x.hr! > 0) by.putIfAbsent(x.ts ~/ 60, () => []).add(x.hr!);
  }
  return [for (final v in by.values) if (v.length >= 30) v.reduce((a, b) => a + b) / v.length];
}

/// OpenStrap's day load, from its description: a personal quiet level Q (the
/// median waking minute's reserve fraction); every minute adds
/// f(x) − f(Q) with f the Banister weighting; minutes at ≥ 40 % of reserve
/// count in full, all other minutes are summed among themselves and floored at
/// zero as one block. TRIMP units (Banister minutes).
double openstrapNetTrimp(List<Second> awake, {required double rest, required double hrMax, required double quiet, required Sex sex}) {
  var exercise = 0.0, living = 0.0;
  final fq = banisterPerMinute(quiet, sex);
  for (final hr in minuteMeans(awake)) {
    final x = ((hr - rest) / (hrMax - rest)).clamp(0.0, 1.0);
    final e = banisterPerMinute(x, sex) - fq;
    if (x >= 0.40) {
      exercise += e;
    } else {
      living += e;
    }
  }
  return exercise + math.max(0, living);
}

/// The median waking minute's fraction of reserve (OpenStrap's quiet level).
double quietLevel(List<Second> awake, {required double rest, required double hrMax}) =>
    median([for (final hr in minuteMeans(awake)) ((hr - rest) / (hrMax - rest)).clamp(0.0, 1.0)]);

/// Edwards' zone TRIMP as NOOP describes it: every second weighs 1–5 at
/// 50/60/70/80/90 % of reserve (0 below 50 %), in minutes.
double edwardsTrimp(List<Second> s, {required double rest, required double hrMax}) {
  var t = 0.0;
  for (final x in s) {
    if (x.hr == null || x.hr! <= 0) continue;
    final p = (x.hr! - rest) / (hrMax - rest);
    final z = p >= 0.9 ? 5 : p >= 0.8 ? 4 : p >= 0.7 ? 3 : p >= 0.6 ? 2 : p >= 0.5 ? 1 : 0;
    t += z / 60;
  }
  return t;
}

/// NOOP's log compression onto WHOOP's 0–21 scale: 21 · ln(T + 1) / ln(7201).
double noopEffort21(double trimp) => 21 * math.log(trimp + 1) / math.log(7201);

/// SAND's per-workout fit of WHOOP strain on Banister impulse (spec 30,
/// 706 workouts): 4.23 · ln(1 + impulse / 8.4). For reading impulses on
/// WHOOP's scale only.
double whoopScale(double impulse) => 4.23 * math.log(1 + impulse / 8.4);

/// Revised Harris–Benedict BMR (Roza & Shizgal 1984), kcal/day: NOOP's floor.
double harrisBenedictRevised(BodyProfile p) => p.sex == Sex.male
    ? 88.362 + 13.397 * p.weightKg + 4.799 * p.heightCm - 5.677 * p.age
    : 447.593 + 9.247 * p.weightKg + 3.098 * p.heightCm - 4.330 * p.age;

/// Day energy (kcal) with a resting rate per second for awake and asleep
/// seconds, plus Keytel's rate above that resting rate for awake seconds at
/// or above [flex] bpm. Shared shape of SAND's, OpenStrap's and NOOP's day
/// energy; they differ in BMR, resting factors and the flex point.
({double rest, double active}) dayEnergy(List<Second> s, BodyProfile p,
    {required double bmrPerDay, required double awakeFactor, required double sleepFactor, required double flex, required bool Function(int) asleep}) {
  final perSec = bmrPerDay / 86400;
  var rest = 0.0, active = 0.0;
  for (final x in s) {
    final sl = asleep(x.ts);
    final r = perSec * (sl ? sleepFactor : awakeFactor);
    rest += r;
    if (!sl && x.hr != null && x.hr! >= flex) {
      final a = keytelKcalPerMin(x.hr!.toDouble(), p) / 60;
      if (a > r) active += a - r;
    }
  }
  return (rest: rest, active: active);
}

/// ACSM / Swain & Leutholtz 1997: % of heart-rate reserve ≈ % of VO₂ reserve.
/// Net energy above rest for awake seconds at ≥ [fromHrr] of reserve:
/// x · (VO₂max − 3.5) ml/kg/min · weight, at 5 kcal per litre of O₂.
double vo2ReserveActive(List<Second> s, BodyProfile p,
    {required double rest, required double hrMax, required double vo2max, required bool Function(int) asleep, double fromHrr = 0.30}) {
  var kcal = 0.0;
  for (final x in s) {
    if (asleep(x.ts) || x.hr == null || x.hr! <= 0) continue;
    final f = ((x.hr! - rest) / (hrMax - rest)).clamp(0.0, 1.0);
    if (f < fromHrr) continue;
    kcal += f * (vo2max - 3.5) * p.weightKg / 1000 * 5 / 60;
  }
  return kcal;
}

/// NOOP's night HRV, from its description: beats 300–2000 ms; a beat more
/// than 20 % from the median of its 5-beat neighbourhood is dropped (Malik
/// 1989); RMSSD per 5-min tumbling window (≥ 20 clean beats); the night is
/// the mean of the windows. Differences are taken only between beats that
/// were neighbours before cleaning.
double? malikWindowMeanRmssd(List<Second> night) {
  final beats = <(int, double)>[for (final s in night) for (final r in s.rrMs) (s.ts, r.toDouble())];
  final keep = List<bool>.filled(beats.length, false);
  for (var i = 0; i < beats.length; i++) {
    final v = beats[i].$2;
    if (v < 300 || v > 2000) continue;
    final nb = [for (var j = math.max(0, i - 2); j <= math.min(beats.length - 1, i + 2); j++) beats[j].$2];
    keep[i] = nb.length < 5 || (v - median(nb)).abs() <= 0.20 * median(nb);
  }
  final byWin = <int, List<double>>{};
  for (var i = 1; i < beats.length; i++) {
    if (!keep[i] || !keep[i - 1] || beats[i].$1 - beats[i - 1].$1 > 3) continue;
    byWin.putIfAbsent(beats[i].$1 ~/ 300, () => []).add(beats[i].$2 - beats[i - 1].$2);
  }
  final r = [
    for (final d in byWin.values)
      if (d.length >= 20) math.sqrt(d.fold(0.0, (a, x) => a + x * x) / d.length),
  ];
  return r.isEmpty ? null : mean(r);
}

/// One RMSSD over every kept successive difference of the night (the
/// whole-night form OpenStrap's time-domain function computes on cleaned beats).
double? wholeNightRmssd(List<Second> night) {
  final b = cleanBeats(night).beats;
  final d = <double>[
    for (var i = 1; i < b.length; i++)
      if (b[i].kept && b[i - 1].kept && b[i].continuesPrevious) b[i].rrMs - b[i - 1].rrMs,
  ];
  return d.length < 20 ? null : math.sqrt(d.fold(0.0, (a, x) => a + x * x) / d.length);
}

/// NOOP's sleep spine, from its description: a second is still when the
/// gravity vector moved < 0.01 g; a minute is "sleep" when ≥ 70 % of the
/// seconds in the 15 min around it are still; runs break on > 20-min gaps,
/// pieces under 15 min join their neighbours; a run ≥ 60 min counts if its
/// mean heart rate is ≤ 1.05 × the day's median. Returns the longest run.
(int, int)? noopSleep(List<Second> day) {
  final g = gravityChange(day);
  final stillMin = <int, (int, int)>{};
  for (var i = 0; i < day.length; i++) {
    if (i == 0 || day[i].ax == null) continue;
    final m = day[i].ts ~/ 60;
    final (a, n) = stillMin[m] ?? (0, 0);
    stillMin[m] = (a + (g[i] < 0.01 ? 1 : 0), n + 1);
  }
  final mins = stillMin.keys.toList()..sort();
  final sleep = <int, bool>{};
  for (final m in mins) {
    var a = 0, n = 0;
    for (var k = m - 7; k <= m + 7; k++) {
      final v = stillMin[k];
      if (v != null) {
        a += v.$1;
        n += v.$2;
      }
    }
    sleep[m] = n > 0 && a / n >= 0.70;
  }
  // Runs of sleep minutes; short non-sleep breaks (< 15 min) are absorbed.
  final runs = <(int, int)>[];
  int? start, last;
  for (final m in mins) {
    if (sleep[m]!) {
      if (start != null && m - last! > 15) {
        runs.add((start, last));
        start = m;
      }
      start ??= m;
      last = m;
    }
  }
  if (start != null) runs.add((start, last!));
  final hrs = [for (final s in day) if (s.hr != null && s.hr! > 0) s.hr!.toDouble()];
  final dayMedian = hrs.isEmpty ? null : median(hrs);
  (int, int)? best;
  for (final (a, b) in runs) {
    if (b - a + 1 < 60) continue;
    final inRun = [for (final s in day) if (s.ts ~/ 60 >= a && s.ts ~/ 60 <= b && s.hr != null && s.hr! > 0) s.hr!.toDouble()];
    if (dayMedian != null && inRun.length >= 30 && mean(inRun) > 1.05 * dayMedian) continue;
    if (best == null || b - a > best.$2 - best.$1) best = (a, b);
  }
  return best == null ? null : (best.$1 * 60, (best.$2 + 1) * 60);
}
