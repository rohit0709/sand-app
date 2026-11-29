part of 'activity_tab.dart';

/// One shown week: Load per day with what is planned, the program's sessions,
/// what each sport did, and your usual week (the mean of the four before).
class _WeekData {
  _WeekData({
    required this.monday,
    required this.plan,
    required this.sessions,
    required this.usual,
    required this.programLine,
    required this.done,
    required this.plannedBySport,
    required this.plannedMeters,
    required this.meters,
    required this.records,
    required this.costs,
    required this.next,
    required this.missed,
    required this.nextCost,
    required this.plannedTotal,
  });
  final DateTime monday;
  final WeekPlan plan;

  /// The planned sessions of each day, none before their program began.
  final List<List<DueSession>> sessions;
  final double? usual;

  /// "week 3 of 8", or null without a program (its name is on The plan).
  final String? programLine;

  /// Sessions logged in the week.
  final List<TrainingSessionRow> done;
  final Map<String, int> plannedBySport;
  final Map<String, double> plannedMeters;

  /// Distance of each logged run or swim, by session id.
  final Map<int, double> meters;

  /// A sport's latest record this week, as a line.
  final Map<String, String> records;

  /// The usual cost of each planned session, by planned id.
  final Map<int, double> costs;
  final DueSession? next, missed;
  final double? nextCost;
  final double? plannedTotal;

  static Future<_WeekData> load(AppDatabase db, DateTime now, int back, double? todayLoad) async {
    final today = DateTime(now.year, now.month, now.day);
    final monday = DateTime(today.year, today.month, today.day - (today.weekday - 1) - 7 * back);
    final past = back > 0;
    final sunday = DateTime(monday.year, monday.month, monday.day + 6);
    final days = {for (final r in await db.allDays()) r.day: StoredDay(r)};
    final plan = await weekPlan(db, past ? sunday : now, todayLoad: past ? days[dayString(sunday)]?.load ?? 0 : todayLoad);

    // Usual: weeks with at least five recorded days among the four before.
    final weeks = <double>[];
    for (var k = 1; k <= 4; k++) {
      var sum = 0.0, n = 0;
      for (var i = 0; i < 7; i++) {
        final d = days[dayString(DateTime(monday.year, monday.month, monday.day - 7 * k + i))];
        if (d != null) {
          sum += d.load;
          n++;
        }
      }
      if (n >= 5) weeks.add(sum * 7 / n);
    }

    final startSec = monday.millisecondsSinceEpoch ~/ 1000;
    final endSec = DateTime(monday.year, monday.month, monday.day + 7).millisecondsSinceEpoch ~/ 1000;
    final done = [
      for (final s in await db.allTrainingSessions())
        if (s.startUtc >= startSec && s.startUtc < endSec) s,
    ];

    final sessions = [
      for (var i = 0; i < 7; i++)
        [
          for (final d in plan.sessions[i])
            if (!DateTime(monday.year, monday.month, monday.day + i).isBefore(parseDay(d.program.startDay))) d,
        ],
    ];
    final plannedBySport = <String, int>{};
    final plannedMeters = <String, double>{};
    final costs = <int, double>{};
    ProgramRow? program;
    for (var i = 0; i < 7; i++) {
      final date = DateTime(monday.year, monday.month, monday.day + i);
      for (final d in sessions[i]) {
        program ??= d.program;
        final sport = d.session.sport;
        plannedBySport[sport] = (plannedBySport[sport] ?? 0) + 1;
        if (sport == 'run' || sport == 'swim') {
          for (final item in await db.itemsOf(d.session.id)) {
            final m = targetOf(item).meters;
            if (m != null) plannedMeters[sport] = (plannedMeters[sport] ?? 0) + m * (targetOf(item).sets ?? 1);
          }
        }
        if (d.doneToday == null && !costs.containsKey(d.session.id)) {
          final c = await usualCost(db, plannedId: d.session.id, sport: sport, before: date);
          if (c != null) costs[d.session.id] = c;
        }
      }
    }

    final meters = <int, double>{};
    for (final s in done) {
      if (s.sport != 'run' && s.sport != 'swim') continue;
      final m = _sessionMeters(s);
      if (m != null) meters[s.id] = m;
    }

    final records = <String, String>{};
    final lifts = [for (final s in done) if (s.sport == 'lift' && s.endUtc != null) s]..sort((a, b) => b.startUtc.compareTo(a.startUtc));
    for (final s in lifts) {
      final top = (await sessionSummary(db, s.id)).let((x) => (x.topPr, x));
      final pr = top.$1;
      if (pr != null) {
        records['lift'] = 'PR: ${top.$2.titleOf(pr)} ${_kg(pr.kg)} kg × ${pr.reps}';
        break;
      }
    }

    DueSession? next, missed;
    double? nextCost;
    if (!past) {
      final split = nextAndMissed(sessions[plan.todayIndex], now);
      next = split.next;
      missed = split.missed;
      if (next != null) nextCost = await usualCost(db, plannedId: next.session.id, sport: next.session.sport);
    }

    final p = program;
    final line = p == null
        ? null
        : 'week ${programWeek(p, monday).clamp(1, p.weeks ?? 999)}${p.weeks == null ? '' : ' of ${p.weeks}'}';
    return _WeekData(
      monday: monday,
      plan: plan,
      sessions: sessions,
      usual: weeks.length >= 2 ? weeks.reduce((a, b) => a + b) / weeks.length : null,
      programLine: line,
      done: done,
      plannedBySport: plannedBySport,
      plannedMeters: plannedMeters,
      meters: meters,
      records: records,
      costs: costs,
      next: next,
      missed: missed,
      nextCost: nextCost,
      plannedTotal: past ? null : plan.plannedTotal,
    );
  }
}

extension _Let<T> on T {
  R let<R>(R Function(T) f) => f(this);
}

String _kg(double kg) => kg == kg.roundToDouble() ? '${kg.round()}' : kg.toStringAsFixed(1);

/// Metres covered in a run (GPS track) or a swim (its laps), or null.
double? _sessionMeters(TrainingSessionRow s) {
  try {
    final x = jsonDecode(s.extra) as Map;
    if (s.sport == 'swim') {
      final laps = _laps(x);
      return laps.isEmpty ? null : laps.fold<double>(0, (a, l) => a + l.$1);
    }
    final pts = [for (final p in (x['track'] as List?) ?? const []) TrackPoint.fromList(p as List)];
    if (pts.length < 2) return null;
    final t = cleanTrack(pts);
    return t.dist.isEmpty ? null : t.dist.last;
  } catch (_) {
    return null;
  }
}

/// Swim laps as (metres, seconds).
List<(double, double)> _laps(Map extra) => [
  for (final l in (extra['laps'] as List?) ?? const [])
    if (l is List && l.length >= 2) ((l[0] as num).toDouble(), (l[1] as num).toDouble()),
];
