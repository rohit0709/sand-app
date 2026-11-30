import 'dart:convert';

import 'package:metrics/metrics.dart';
import 'package:store/store.dart';

import 'exercises.dart';
import 'lift_units.dart';
import 'training.dart';

/// What the Data tab shows about your sports over a period. Measures follow
/// docs/metrics/80-performance-and-plan.md §6–10.

/// A personal record: the session that beat everything before it.
class PerfRecord {
  const PerfRecord({required this.sport, required this.what, required this.value, required this.at});
  final String sport;
  final String what;
  final String value;
  final DateTime at;
}

/// One main lift: its trend over the period.
class LiftLine {
  const LiftLine({required this.id, required this.name, required this.trend, required this.current, required this.hadPr});
  final String id;
  final String name;
  final LiftTrend trend;

  /// Latest session's best estimate (kg).
  final double current;

  /// A new best estimate was set in the period.
  final bool hadPr;
}

class SportSummary {
  const SportSummary({required this.sport, required this.sessions, this.records = const [], this.headline, this.lifts = const [], this.weeks = const [], this.series = const [], this.stats = const {}});
  final String sport;
  final int sessions;
  final List<PerfRecord> records;
  final String? headline;

  /// Lifting: main lifts, most sessions first.
  final List<LiftLine> lifts;

  /// BJJ: mat hours per week (Monday, hours), oldest first.
  final List<(DateTime, double)> weeks;

  /// Running and swimming: pace per session (seconds per km or per 100 m), oldest first.
  final List<(DateTime, double)> series;

  /// Named numbers for the card ("hr", "hrChange", "drop", "dropChange", "easy", "easyChange", "best", "pace").
  final Map<String, double> stats;
}

class PerformanceData {
  const PerformanceData({
    required this.from,
    required this.to,
    required this.sessions,
    required this.lifting,
    required this.bjj,
    required this.running,
    required this.swimming,
    required this.records,
    required this.previousRecords,
    required this.fitter,
    required this.runFasterSec,
    required this.swimFasterSec,
  });
  final DateTime from;
  final DateTime to;

  /// Sessions of any sport in the period.
  final int sessions;
  final SportSummary? lifting, bjj, running, swimming;

  /// Newest first.
  final List<PerfRecord> records;
  final int previousRecords;
  final bool fitter;
  final double? runFasterSec;
  final double? swimFasterSec;

  List<LiftLine> get stuck => [
        for (final l in lifting?.lifts ?? const <LiftLine>[])
          if (l.trend.status == LiftStatus.stuck) l,
      ];
  List<LiftLine> get rising => [
        for (final l in lifting?.lifts ?? const <LiftLine>[])
          if (l.trend.status == LiftStatus.rising) l,
      ];
}

DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);
DateTime _monday(DateTime t) {
  final d = _day(t);
  return d.subtract(Duration(days: d.weekday - 1));
}

DateTime _at(int epoch) => DateTime.fromMillisecondsSinceEpoch(epoch * 1000);

Map<String, Object?> _extra(TrainingSessionRow s) {
  try {
    return (jsonDecode(s.extra) as Map).cast<String, Object?>();
  } catch (_) {
    return const {};
  }
}

final _cache = <(int, int, int), PerformanceData>{};

/// Loads the sports summaries for [from]–[to]. Cached by period and session count.
Future<PerformanceData> loadPerformance(
  AppDatabase db, {
  required DateTime from,
  required DateTime to,
  double hrMax = 202,
}) async {
  final sessions = await db.allTrainingSessions();
  final key = (from.millisecondsSinceEpoch, to.millisecondsSinceEpoch, sessions.length);
  final hit = _cache[key];
  if (hit != null) return hit;
  final data = await _compute(db, sessions, from, to, hrMax);
  _cache
    ..removeWhere((k, _) => k.$1 == key.$1 && k.$2 == key.$2)
    ..[key] = data;
  return data;
}

/// Forgets cached periods (tests that change data without adding sessions).
void clearPerformanceCache() => _cache.clear();

/// Records from a history: each entry sets a record when it beats every earlier
/// one; the first ever does not. [times] oldest first.
List<DateTime> _beats(List<(DateTime, double)> history, {required bool lowerBetter}) {
  final out = <DateTime>[];
  double? best;
  for (final (t, v) in history) {
    if (best != null && (lowerBetter ? v < best : v > best)) out.add(t);
    if (best == null || (lowerBetter ? v < best : v > best)) best = v;
  }
  return out;
}

Future<PerformanceData> _compute(AppDatabase db, List<TrainingSessionRow> all, DateTime from, DateTime to, double hrMax) async {
  final span = to.difference(from);
  final prevFrom = from.subtract(span);
  bool within(TrainingSessionRow s, DateTime a, DateTime b) {
    final t = _at(s.startUtc);
    return !t.isBefore(a) && !t.isAfter(b);
  }

  final inRange = [for (final s in all) if (within(s, from, to)) s];
  final records = <PerfRecord>[];
  var previous = 0;
  void collect(String sport, String what, List<(DateTime, double)> history, String Function(double) fmt, {required bool lowerBetter}) {
    final beats = _beats(history, lowerBetter: lowerBetter);
    for (final t in beats) {
      final v = history.firstWhere((h) => h.$1 == t).$2;
      if (!t.isBefore(from) && !t.isAfter(to)) {
        records.add(PerfRecord(sport: sport, what: what, value: fmt(v), at: t));
      } else if (!t.isBefore(prevFrom) && t.isBefore(from)) {
        previous++;
      }
    }
  }

  // ── Lifting ──
  final lib = await ExerciseLibrary.load(db);
  final sets = loggedSets(await db.allDoneSets());
  final byEx = <String, List<LoggedSet>>{};
  for (final s in sets) {
    if (s.exerciseId != null) byEx.putIfAbsent(s.exerciseId!, () => []).add(s);
  }
  final liftSessions = inRange.where((s) => s.sport == 'lift').length;
  SportSummary? lifting;
  if (liftSessions > 0) {
    final ids = mainLifts(byEx, from: from, to: to, count: 6);
    final lines = <LiftLine>[];
    for (final id in ids) {
      final tr = liftTrend(byEx[id]!, from: from, to: to, now: to);
      if (tr.perSession.isEmpty) continue;
      final name = lib.byId[id]?.name ?? id;
      final hist = _sessionBests(byEx[id]!);
      final beats = _beats(hist, lowerBetter: false).where((t) => !t.isBefore(from) && !t.isAfter(to));
      lines.add(LiftLine(id: id, name: name, trend: tr, current: tr.perSession.last.$2, hadPr: beats.isNotEmpty));
    }
    lifting = SportSummary(sport: 'lift', sessions: liftSessions, lifts: lines);
  }
  for (final e in byEx.entries) {
    collect('lift', lib.byId[e.key]?.name ?? e.key, _sessionBests(e.value), (v) => '${liftUnits.value.show(v).round()} ${liftUnits.value.label}', lowerBetter: false);
  }

  // ── BJJ ──
  final bjjAll = [for (final s in all) if (s.sport == 'bjj' && s.endUtc != null) s];
  final bjjIn = [for (final s in bjjAll) if (within(s, from, to)) s];
  SportSummary? bjj;
  var fitter = false;
  if (bjjIn.isNotEmpty) {
    final byWeek = <DateTime, double>{};
    for (final s in bjjIn) {
      final w = _monday(_at(s.startUtc));
      byWeek[w] = (byWeek[w] ?? 0) + (s.endUtc! - s.startUtc) / 3600;
    }
    final weeks = <(DateTime, double)>[];
    for (var w = _monday(from); !w.isAfter(to); w = w.add(const Duration(days: 7))) {
      weeks.add((w, byWeek[w] ?? 0));
    }
    final summaries = <RoundsSummary>[];
    for (final s in bjjIn) {
      final rounds = [
        for (final r in (_extra(s)['rounds'] as List?) ?? const [])
          if (r is Map && r['start'] is num && r['end'] is num) ((r['start'] as num).toInt(), (r['end'] as num).toInt()),
      ];
      if (rounds.isEmpty) continue;
      final rows = await db.strapSamplesBetween(s.startUtc, s.endUtc! + 70);
      summaries.add(bjjRounds([for (final r in rows) Second(ts: r.tsEpoch, hr: r.hr)], rounds));
    }
    fitter = fitterOver(summaries);
    final hrs = [for (final r in summaries) if (r.meanHr != null) r.meanHr!];
    final drops = [for (final r in summaries) if (r.dropAfter != null) r.dropAfter!];
    final stats = <String, double>{};
    if (hrs.isNotEmpty) {
      stats['hr'] = hrs.last;
      if (hrs.length >= 2) stats['hrChange'] = hrs.last - hrs.first;
    }
    if (drops.isNotEmpty) {
      stats['drop'] = drops.last;
      if (drops.length >= 2) stats['dropChange'] = drops.last - drops.first;
    }
    bjj = SportSummary(sport: 'bjj', sessions: bjjIn.length, weeks: weeks, stats: stats);
  }

  // ── Running ──
  final runAll = [for (final s in all) if (s.sport == 'run' && s.extra.contains('track')) s];
  final tracks = <(TrainingSessionRow, Track)>[];
  for (final s in runAll) {
    try {
      tracks.add((s, cleanTrack([for (final p in (_extra(s)['track'] as List?) ?? const []) TrackPoint.fromList(p as List)])));
    } catch (_) {}
  }
  final runIn = [for (final (s, t) in tracks) if (within(s, from, to)) (s, t)];
  SportSummary? running;
  double? runFaster;
  final fiveK = <(DateTime, double)>[];
  for (final (s, t) in tracks) {
    final best = bestEfforts(t)[5000.0];
    if (best != null) fiveK.add((_at(s.startUtc), best));
  }
  collect('run', 'Best 5 km', fiveK, (v) => formatDuration(v), lowerBetter: true);
  if (runIn.isNotEmpty) {
    // The reference heart rate: easy minutes of the 12 weeks before the end.
    final easy = <double>[];
    final perRun = <(DateTime, List<(double, double)>)>[];
    for (final (s, t) in tracks) {
      final at = _at(s.startUtc);
      final mins = await runMinutes(db, s, t);
      final recent = !at.isBefore(to.subtract(const Duration(days: 84))) && !at.isAfter(to);
      if (recent) easy.addAll([for (final m in mins) if (m.$1 <= hrMax * 0.8) m.$1]);
      if (within(s, from, to)) perRun.add((at, mins));
    }
    final ref = referenceHr(easy);
    final series = <(DateTime, double)>[];
    if (ref != null) {
      for (final (at, mins) in perRun) {
        final p = paceAtHr(mins, ref);
        if (p != null) series.add((at, p));
      }
    }
    final stats = <String, double>{};
    if (series.isNotEmpty) {
      stats['easy'] = series.last.$2;
      if (series.length >= 2) {
        runFaster = series.first.$2 - series.last.$2;
        stats['easyChange'] = runFaster;
      }
    }
    final best5 = [for (final r in fiveK) if (!r.$1.isBefore(from) && !r.$1.isAfter(to)) r.$2];
    if (best5.isNotEmpty) stats['best'] = best5.reduce((a, b) => a < b ? a : b);
    if (ref != null) stats['ref'] = ref;
    running = SportSummary(sport: 'run', sessions: runIn.length, series: series, stats: stats);
  }

  // ── Swimming ──
  final swimAll = [for (final s in all) if (s.sport == 'swim') s];
  final swimLaps = <TrainingSessionRow, List<(double, int)>>{};
  for (final s in swimAll) {
    final laps = [
      for (final l in (_extra(s)['laps'] as List?) ?? const [])
        if (l is List && l.length >= 2) ((l[0] as num).toDouble(), (l[1] as num).round()),
    ];
    if (laps.isNotEmpty) swimLaps[s] = laps;
  }
  final swimIn = [for (final s in swimAll) if (within(s, from, to)) s];
  SportSummary? swimming;
  double? swimFaster;
  final fifteen = <(DateTime, double)>[];
  for (final e in swimLaps.entries) {
    final b = swimBests(e.value)[1500.0];
    if (b != null) fifteen.add((_at(e.key.startUtc), b.toDouble()));
  }
  collect('swim', 'Best 1.5 km', fifteen, (v) => formatDuration(v), lowerBetter: true);
  if (swimIn.isNotEmpty) {
    final series = <(DateTime, double)>[];
    for (final s in swimIn) {
      final laps = swimLaps[s];
      if (laps == null) continue;
      final m = laps.fold(0.0, (a, l) => a + l.$1);
      final sec = laps.fold(0, (a, l) => a + l.$2);
      if (m >= 100) series.add((_at(s.startUtc), sec / m * 100));
    }
    final stats = <String, double>{};
    if (series.isNotEmpty) {
      stats['pace'] = series.last.$2;
      if (series.length >= 2) swimFaster = series.first.$2 - series.last.$2;
    }
    final best = [for (final r in fifteen) if (!r.$1.isBefore(from) && !r.$1.isAfter(to)) r.$2];
    if (best.isNotEmpty) stats['best'] = best.reduce((a, b) => a < b ? a : b);
    swimming = SportSummary(sport: 'swim', sessions: swimIn.length, series: series, stats: stats);
  }

  records.sort((a, b) => b.at.compareTo(a.at));
  return PerformanceData(
    from: from,
    to: to,
    sessions: inRange.length,
    lifting: lifting,
    bjj: bjj,
    running: running,
    swimming: swimming,
    records: records,
    previousRecords: previous,
    fitter: fitter,
    runFasterSec: runFaster,
    swimFasterSec: swimFaster,
  );
}

/// Best estimate per calendar day, oldest first (1–10 rep sets).
List<(DateTime, double)> _sessionBests(List<LoggedSet> sets) {
  final byDay = <DateTime, double>{};
  for (final s in sets) {
    if (s.reps < 1 || s.reps > 10) continue;
    final e = s.estimate;
    if (e == null) continue;
    final d = _day(s.at);
    if (byDay[d] == null || e > byDay[d]!) byDay[d] = e;
  }
  return byDay.entries.map((e) => (e.key, e.value)).toList()..sort((a, b) => a.$1.compareTo(b.$1));
}

/// A run's minutes after the first five: (mean heart rate, seconds per km).
Future<List<(double, double)>> runMinutes(AppDatabase db, TrainingSessionRow s, Track t) async {
  if (t.points.length < 2) return const [];
  final end = s.endUtc ?? (t.points.last.t ~/ 1000);
  final rows = await db.strapSamplesBetween(s.startUtc, end);
  final hr = <int, int>{for (final r in rows) if (r.hr != null && r.hr! > 0) r.tsEpoch: r.hr!};
  if (hr.isEmpty) return const [];
  final t0 = t.points.first.t;
  final firstDist = <int, double>{}, lastDist = <int, double>{};
  for (var i = 0; i < t.points.length; i++) {
    final m = (t.points[i].t - t0) ~/ 60000;
    firstDist.putIfAbsent(m, () => t.dist[i]);
    lastDist[m] = t.dist[i];
  }
  final out = <(double, double)>[];
  for (final m in firstDist.keys) {
    if (m < 5) continue;
    final d = lastDist[m]! - firstDist[m]!;
    if (d < 30) continue;
    final pace = 60 / (d / 1000);
    if (pace < 150 || pace > 900) continue;
    final from = t0 ~/ 1000 + m * 60;
    final vals = [for (var x = from; x < from + 60; x++) if (hr[x] != null) hr[x]!];
    if (vals.length < 30) continue;
    out.add((vals.reduce((a, b) => a + b) / vals.length, pace));
  }
  return out;
}
