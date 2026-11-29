import 'second.dart';
import 'training.dart';

/// Performance measures for the sport pages. Spec: docs/metrics/80-performance-and-plan.md §6–9.

// ───────────────────────── Lifting (spec §6) ─────────────────────────

enum LiftStatus { rising, stuck, down, steady }

class LiftTrend {
  const LiftTrend({
    required this.change,
    required this.status,
    required this.stuckWeeks,
    required this.perSession,
    required this.bestAtReps,
  });

  /// Best estimate of the last 3 sessions minus the best of the first 3 in the range (kg).
  final double? change;
  final LiftStatus status;

  /// Whole weeks since the last best, from 4 upwards; 0 unless [status] is stuck.
  final int stuckWeeks;

  /// Best e1RM per session (a calendar day), in the range.
  final List<(DateTime, double)> perSession;

  /// Heaviest set at exactly 1, 3, 5 and 8 reps in the range.
  final Map<int, (double kg, DateTime at)> bestAtReps;
}

DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

/// Best e1RM per calendar day (a session), oldest first. Only 1–10 rep sets count.
List<(DateTime, double)> _sessions(Iterable<LoggedSet> sets) {
  final byDay = <DateTime, double>{};
  for (final s in sets) {
    if (s.reps < 1 || s.reps > 10) continue;
    final e = s.estimate;
    if (e == null) continue;
    final d = _day(s.at);
    final cur = byDay[d];
    if (cur == null || e > cur) byDay[d] = e;
  }
  return byDay.entries.map((e) => (e.key, e.value)).toList()
    ..sort((a, b) => a.$1.compareTo(b.$1));
}

double _best(Iterable<(DateTime, double)> s) =>
    s.map((e) => e.$2).reduce((a, b) => a > b ? a : b);

/// Trend and stall for one lift (spec §6). Estimates are Epley (`e1rm`). A
/// session is one calendar day, since [LoggedSet] has no session id. The status
/// looks at the whole history up to [now]; [from]–[to] bound `change`,
/// `perSession` and `bestAtReps`. The 1 % and 2.5 % are SAND's thresholds.
LiftTrend liftTrend(
  List<LoggedSet> sets, {
  required DateTime from,
  required DateTime to,
  required DateTime now,
}) {
  final inRange = sets
      .where((s) => !s.at.isBefore(from) && !s.at.isAfter(to))
      .toList();
  final per = _sessions(inRange);

  double? change;
  if (per.length >= 2) {
    final k = per.length >= 6 ? 3 : per.length ~/ 2;
    change = _best(per.sublist(per.length - k)) - _best(per.sublist(0, k));
  }

  final bestAtReps = <int, (double, DateTime)>{};
  for (final s in inRange) {
    if (s.kg <= 0 || (s.reps != 1 && s.reps != 3 && s.reps != 5 && s.reps != 8))
      continue;
    final cur = bestAtReps[s.reps];
    if (cur == null || s.kg > cur.$1) bestAtReps[s.reps] = (s.kg, s.at);
  }

  final all = _sessions(sets.where((s) => !s.at.isAfter(now)));
  var status = LiftStatus.steady;
  var stuckWeeks = 0;
  if (all.isNotEmpty) {
    final windowStart = now.subtract(const Duration(days: 28));
    final inWindow = all.where((e) => e.$1.isAfter(windowStart)).toList();
    final before = all.where((e) => !e.$1.isAfter(windowStart)).toList();
    final prevBest = before.isEmpty ? null : _best(before);

    final last3 = all.length >= 3 ? all.sublist(all.length - 3) : null;
    final beforeLast3 = last3 == null
        ? <(DateTime, double)>[]
        : all.sublist(0, all.length - 3);

    if (prevBest != null &&
        inWindow.isNotEmpty &&
        _best(inWindow) >= prevBest * 1.01) {
      status = LiftStatus.rising;
    } else if (last3 != null &&
        beforeLast3.isNotEmpty &&
        _best(last3) <= _best(beforeLast3) * 0.975) {
      status = LiftStatus.down;
    } else if (prevBest != null && inWindow.length >= 3) {
      status = LiftStatus.stuck;
      final top = _best(all);
      final at = all.lastWhere((e) => e.$2 >= top - 1e-9).$1;
      final weeks = now.difference(at).inDays ~/ 7;
      stuckWeeks = weeks < 4 ? 4 : weeks;
    }
  }

  return LiftTrend(
    change: change,
    status: status,
    stuckWeeks: stuckWeeks,
    perSession: per,
    bestAtReps: bestAtReps,
  );
}

/// The [count] lifts with the most sessions in the range; ties go to the higher
/// latest estimate (spec §6).
List<String> mainLifts(
  Map<String, List<LoggedSet>> byExercise, {
  required DateTime from,
  required DateTime to,
  int count = 6,
}) {
  final rows = <(String, int, double)>[];
  byExercise.forEach((id, sets) {
    final per = _sessions(
      sets.where((s) => !s.at.isBefore(from) && !s.at.isAfter(to)),
    );
    if (per.isEmpty) return;
    rows.add((id, per.length, per.last.$2));
  });
  rows.sort((a, b) {
    final c = b.$2.compareTo(a.$2);
    return c != 0 ? c : b.$3.compareTo(a.$3);
  });
  return rows.take(count).map((r) => r.$1).toList();
}

// ───────────────────────── BJJ (spec §7) ─────────────────────────

class RoundsSummary {
  const RoundsSummary({
    required this.meanHr,
    required this.dropAfter,
    required this.rounds,
  });

  /// Mean over the session's rounds of 3 minutes or longer of each round's mean heart rate.
  final double? meanHr;

  /// Median fall in heart rate over the minute after a round (bpm).
  final double? dropAfter;

  /// Rounds of 3 minutes or longer that went into [meanHr].
  final int rounds;
}

double? _meanHr(Map<int, int> hr, int from, int to) {
  var sum = 0, n = 0;
  for (var t = from; t <= to; t++) {
    final v = hr[t];
    if (v != null) {
      sum += v;
      n++;
    }
  }
  return n == 0 ? null : sum / n;
}

/// Heart rate in rounds and the drop in the minute after (spec §7). The drop is
/// heart rate at the round's end (mean of its last 10 s) minus 60 s later (mean
/// of seconds 55–65 after the end), heart-rate recovery at 60 s as in Cole et
/// al. 1999 (N Engl J Med 341:1351), applied between rounds. Only rounds
/// followed by 65 s with no other round count.
RoundsSummary bjjRounds(
  List<Second> seconds,
  List<(int start, int end)> rounds,
) {
  final hr = <int, int>{
    for (final s in seconds)
      if (s.hr != null) s.ts: s.hr!,
  };
  final means = <double>[];
  for (final r in rounds) {
    if (r.$2 - r.$1 < 180) continue;
    final m = _meanHr(hr, r.$1, r.$2);
    if (m != null) means.add(m);
  }
  final drops = <double>[];
  for (final r in rounds) {
    final clear = !rounds.any(
      (o) => !identical(o, r) && o.$1 > r.$1 && o.$1 < r.$2 + 65,
    );
    if (!clear) continue;
    final atEnd = _meanHr(hr, r.$2 - 9, r.$2);
    final later = _meanHr(hr, r.$2 + 55, r.$2 + 65);
    if (atEnd != null && later != null) drops.add(atEnd - later);
  }
  return RoundsSummary(
    meanHr: means.isEmpty ? null : mean(means),
    dropAfter: drops.isEmpty ? null : median(drops),
    rounds: means.length,
  );
}

double _mad(List<double> v) {
  final m = median(v);
  return median([for (final x in v) (x - m).abs()]);
}

/// "Fitter" may be said only when heart rate in rounds fell AND the drop rose,
/// both by more than the session-to-session spread (median absolute deviation)
/// over the range (spec §7). [sessions] are oldest first. Change is the median
/// of the last 4 sessions minus the median of the first 4 (fewer when there are
/// fewer than 8); needs 4 sessions with each measure.
bool fitterOver(List<RoundsSummary> sessions) {
  bool improved(List<double> v, {required bool wantFall}) {
    if (v.length < 4) return false;
    final k = v.length >= 8 ? 4 : v.length ~/ 2;
    final change = median(v.sublist(v.length - k)) - median(v.sublist(0, k));
    final spread = _mad(v);
    return wantFall ? -change > spread : change > spread;
  }

  final hrs = [
    for (final s in sessions)
      if (s.meanHr != null) s.meanHr!,
  ];
  final drops = [
    for (final s in sessions)
      if (s.dropAfter != null) s.dropAfter!,
  ];
  return improved(hrs, wantFall: true) && improved(drops, wantFall: false);
}

// ───────────────────────── Running (spec §8) ─────────────────────────

double _percentile(List<double> sorted, double p) {
  final pos = (sorted.length - 1) * p;
  final lo = pos.floor();
  final hi = pos.ceil();
  return sorted[lo] + (sorted[hi] - sorted[lo]) * (pos - lo);
}

/// Pace (s/km) at the reference heart rate: a least-squares line of pace on
/// heart rate, evaluated at [ref]. A form of Friel's efficiency factor (speed
/// per heartbeat) held at one heart rate so runs compare (spec §8). The caller
/// drops the first 5 minutes. Null under 10 minutes, or when [ref] is outside
/// the 10th–90th percentile of the minutes' heart rates.
double? paceAtHr(List<(double hr, double secPerKm)> minutes, double ref) {
  if (minutes.length < 10) return null;
  final hrs = [for (final m in minutes) m.$1]..sort();
  if (ref < _percentile(hrs, 0.1) || ref > _percentile(hrs, 0.9)) return null;
  final mx = mean([for (final m in minutes) m.$1]);
  final my = mean([for (final m in minutes) m.$2]);
  var sxx = 0.0, sxy = 0.0;
  for (final m in minutes) {
    sxx += (m.$1 - mx) * (m.$1 - mx);
    sxy += (m.$1 - mx) * (m.$2 - my);
  }
  if (sxx == 0) return null;
  final slope = sxy / sxx;
  return my + slope * (ref - mx);
}

/// The reference heart rate: the median heart rate of all easy-run minutes
/// over the last 12 weeks, rounded to 5 bpm (spec §8). Null when empty.
double? referenceHr(List<double> allEasyMinuteHrs) {
  if (allEasyMinuteHrs.isEmpty) return null;
  return (median(allEasyMinuteHrs) / 5).round() * 5.0;
}

// ───────────────────────── Swimming (spec §9) ─────────────────────────

/// Seconds spent swimming the distance range [a, b] metres, assuming even pace within a lap.
double _secondsBetween(
  List<(double meters, int seconds)> laps,
  double a,
  double b,
) {
  var start = 0.0, t = 0.0;
  for (final l in laps) {
    final end = start + l.$1;
    final lo = a > start ? a : start;
    final hi = b < end ? b : end;
    if (hi > lo) t += l.$2 * (hi - lo) / l.$1;
    start = end;
  }
  return t;
}

/// Pace per 100 m over the first and last third of the distance (spec §9). Null
/// under 600 m.
({double first, double last})? swimFade(
  List<(double meters, int seconds)> laps,
) {
  final total = laps.fold(0.0, (a, l) => a + l.$1);
  if (total < 600) return null;
  final third = total / 3;
  return (
    first: _secondsBetween(laps, 0, third) / third * 100,
    last: _secondsBetween(laps, total - third, total) / third * 100,
  );
}

/// The fastest contiguous laps covering each distance, in seconds (spec §9).
/// Two pointers over cumulative distance, as in running's `bestEfforts`; a
/// distance longer than the swim is left out.
Map<double, int> swimBests(
  List<(double meters, int seconds)> laps, {
  List<double> distances = const [100, 400, 1000, 1500],
}) {
  final dist = <double>[0];
  final time = <double>[0];
  for (final l in laps) {
    dist.add(dist.last + l.$1);
    time.add(time.last + l.$2);
  }
  final out = <double, int>{};
  for (final target in distances) {
    if (dist.last < target) continue;
    var best = double.infinity;
    var j = 0;
    for (var i = 0; i < dist.length; i++) {
      while (j < dist.length && dist[j] - dist[i] < target) {
        j++;
      }
      if (j >= dist.length) break;
      final t = (time[j] - time[i]) * target / (dist[j] - dist[i]);
      if (t < best) best = t;
    }
    if (best.isFinite) out[target] = best.round();
  }
  return out;
}
