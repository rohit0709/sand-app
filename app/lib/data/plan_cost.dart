import 'package:metrics/metrics.dart';
import 'package:store/store.dart';

import 'days.dart';
import 'training.dart';

// What planned sessions usually cost and which days are hard (docs/metrics/80
// §2–5). Descriptive: nothing here predicts.

const _weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

DateTime _day(DateTime t, [int plusDays = 0]) => DateTime(t.year, t.month, t.day + plusDays);

/// Linear-interpolated percentile ([p] in 0–1) of a non-empty list.
double _percentile(List<double> v, double p) {
  final s = [...v]..sort();
  final x = p * (s.length - 1);
  final lo = x.floor(), hi = x.ceil();
  return s[lo] + (s[hi] - s[lo]) * (x - lo);
}

/// The usual cost of a planned session: the median cost of the last 5
/// finished sessions with the same [plannedId], else of the same [sport];
/// null with fewer than 2 either way. Only sessions that started before
/// [before] count.
Future<double?> usualCost(AppDatabase db, {int? plannedId, required String sport, DateTime? before}) async {
  final cutoff = before == null ? null : before.millisecondsSinceEpoch ~/ 1000;
  final done = [
    for (final s in (await db.allTrainingSessions()).reversed)
      if (s.endUtc != null && (cutoff == null || s.startUtc < cutoff)) s,
  ];
  Future<double?> medianOf(Iterable<TrainingSessionRow> rows) async {
    final costs = <double>[];
    for (final s in rows) {
      final c = await sessionCost(db, s);
      if (c != null) costs.add(c);
      if (costs.length == 5) break;
    }
    return costs.length < 2 ? null : median(costs);
  }

  if (plannedId != null) {
    final c = await medianOf(done.where((s) => s.plannedId == plannedId));
    if (c != null) return c;
  }
  return medianOf(done.where((s) => s.sport == sport));
}

/// The Load that makes a day hard, and the usual non-training Load under it.
class HardDays {
  const HardDays({this.threshold, this.medianOther = 0});

  /// The 75th percentile of day Loads over the 28 days before; null with
  /// fewer than 14 recorded days (no day is then called hard).
  final double? threshold;

  /// Median of `load − trainingLoad` over those days.
  final double medianOther;
}

HardDays _hardDays(Map<String, StoredDay> days, DateTime day) {
  final d = _day(day);
  final recent = [for (var k = 1; k <= 28; k++) ?days[dayString(_day(d, -k))]];
  if (recent.length < 14) return const HardDays();
  return HardDays(
    threshold: _percentile([for (final s in recent) s.load], 0.75),
    medianOther: median([for (final s in recent) s.load - s.trainingLoad]),
  );
}

Future<Map<String, StoredDay>> _storedDays(AppDatabase db) async =>
    {for (final r in await db.allDays()) r.day: StoredDay(r)};

Future<HardDays> hardDays(AppDatabase db, DateTime day) async => _hardDays(await _storedDays(db), day);

bool isHardLoad(double load, HardDays h) => h.threshold != null && load >= h.threshold!;

/// Hard days per week, usually: the mean over the last 4 complete weeks that
/// have at least 5 recorded days, rounded; null with fewer than 2 such weeks.
Future<int?> usualHardDays(AppDatabase db, DateTime monday) async =>
    _usualHard(await _storedDays(db), monday);

int? _usualHard(Map<String, StoredDay> days, DateTime monday) {
  final counts = <int>[];
  for (var k = 1; k <= 4; k++) {
    final start = _day(monday, -7 * k);
    var recorded = 0, hard = 0;
    for (var i = 0; i < 7; i++) {
      final d = start.add(Duration(days: i));
      final s = days[dayString(_day(start, i))];
      if (s == null) continue;
      recorded++;
      if (isHardLoad(s.load, _hardDays(days, d))) hard++;
    }
    if (recorded >= 5) counts.add(hard);
  }
  if (counts.length < 2) return null;
  return (counts.reduce((a, b) => a + b) / counts.length).round();
}

/// A week seen from today: what is done, what is planned, how hard.
class WeekPlan {
  const WeekPlan({
    required this.monday,
    required this.todayIndex,
    required this.done,
    required this.plannedCost,
    required this.sessions,
    required this.plannedTotal,
    required this.hardPlanned,
    required this.usualHard,
    required this.doneCount,
    required this.plannedCount,
    required this.backToBack,
  });
  final DateTime monday;

  /// 0 = Monday.
  final int todayIndex;

  /// Recorded Load per day; today's is what has been recorded so far; days to
  /// come are null.
  final List<double?> done;

  /// The usual costs of the sessions still to do on each day; null when none.
  final List<double?> plannedCost;
  final List<List<DueSession>> sessions;

  /// "About N planned"; null when no planned session has a usual cost.
  final double? plannedTotal;

  /// Hard days so far plus planned hard days; 0 while no threshold exists.
  final int hardPlanned;
  final int? usualHard;
  final int doneCount, plannedCount;

  /// "Wednesday and Thursday" when two consecutive days still to come are
  /// both planned hard.
  final String? backToBack;
}

/// [todayLoad] null: today is not measured, so `done` has no bar for it.
Future<WeekPlan> weekPlan(AppDatabase db, DateTime now, {double? todayLoad = 0}) async {
  final today = _day(now);
  final monday = _day(today, -(today.weekday - 1));
  final ti = today.weekday - 1;
  final days = await _storedDays(db);
  final h = _hardDays(days, today);

  final costs = <String, double?>{};
  final done = <double?>[], planned = <double?>[];
  final sessions = <List<DueSession>>[];
  var doneCount = 0, plannedCount = 0;
  for (var i = 0; i < 7; i++) {
    final date = _day(monday, i);
    final due = await dueSessions(db, date);
    sessions.add(due);
    plannedCount += due.length;
    doneCount += due.where((d) => d.doneToday != null).length;
    done.add(i < ti ? days[dayString(date)]?.load ?? 0 : (i == ti ? todayLoad : null));
    double? cost;
    if (i >= ti) {
      for (final d in due) {
        if (d.doneToday != null) continue;
        final key = '${d.session.id}';
        final c = costs[key] ??= await usualCost(db, plannedId: d.session.id, sport: d.session.sport, before: date);
        if (c != null) cost = (cost ?? 0) + c;
      }
    }
    planned.add(cost);
  }

  double? total;
  var hard = 0;
  String? back;
  bool? prevHard;
  for (var i = 0; i < 7; i++) {
    final expected = (i < ti ? done[i]! : (i == ti ? todayLoad ?? 0 : h.medianOther)) + (planned[i] ?? 0);
    if (planned.any((c) => c != null)) total = (total ?? 0) + expected;
    final isHard = i < ti
        ? isHardLoad(done[i]!, h)
        : (i == ti ? isHardLoad(expected, h) : planned[i] != null && isHardLoad(expected, h));
    if (isHard) hard++;
    if (i > ti && isHard && prevHard == true) back ??= '${_weekdays[i - 1]} and ${_weekdays[i]}';
    prevHard = i > ti ? isHard : null;
  }

  return WeekPlan(
    monday: monday,
    todayIndex: ti,
    done: done,
    plannedCost: planned,
    sessions: sessions,
    plannedTotal: total,
    hardPlanned: hard,
    usualHard: _usualHard(days, monday),
    doneCount: doneCount,
    plannedCount: plannedCount,
    backToBack: back,
  );
}
