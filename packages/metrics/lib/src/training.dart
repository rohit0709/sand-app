import 'dart:math' as math;

// Training: what is due, what the targets are, and what a lift tells you.
// Specs: docs/areas/program-builder.md, session-logging.md;
// docs/metrics/70-training.md.

// ---------------------------------------------------------------------------
// Targets and progression.
// ---------------------------------------------------------------------------

enum TargetKind { sets, time, distance, rounds, done }

class Target {
  const Target({
    required this.kind,
    this.sets,
    this.reps,
    this.kg,
    this.rpe,
    this.seconds,
    this.meters,
    this.rounds,
    this.roundSeconds,
    this.restSeconds,
    this.repsHigh,
    this.secondsHigh,
    this.per,
    this.cue,
  });

  final TargetKind kind;
  final int? sets;
  final int? reps;
  final double? kg;
  final double? rpe;
  final int? seconds;
  final double? meters;
  final int? rounds;
  final int? roundSeconds;
  final int? restSeconds;

  /// Top of a range: 8–10 reps, 20–30 s, 30–40 min.
  final int? repsHigh;
  final int? secondsHigh;

  /// 'side', 'leg' or 'each' when reps or time are per side.
  final String? per;

  /// The plan's own words for the target: "RPE 7", "Fast, crisp".
  final String? cue;

  Target copyWith({int? sets, int? reps, double? kg, int? seconds, double? meters, int? rounds}) => Target(
        kind: kind,
        sets: sets ?? this.sets,
        reps: reps ?? this.reps,
        kg: kg ?? this.kg,
        rpe: rpe,
        seconds: seconds ?? this.seconds,
        meters: meters ?? this.meters,
        rounds: rounds ?? this.rounds,
        roundSeconds: roundSeconds,
        restSeconds: restSeconds,
        repsHigh: repsHigh,
        secondsHigh: secondsHigh,
        per: per,
        cue: cue,
      );

  Map<String, Object?> toJson() => {
        'kind': kind.name,
        if (sets != null) 'sets': sets,
        if (reps != null) 'reps': reps,
        if (kg != null) 'kg': kg,
        if (rpe != null) 'rpe': rpe,
        if (seconds != null) 'seconds': seconds,
        if (meters != null) 'meters': meters,
        if (rounds != null) 'rounds': rounds,
        if (roundSeconds != null) 'roundSeconds': roundSeconds,
        if (restSeconds != null) 'restSeconds': restSeconds,
        if (repsHigh != null) 'repsHigh': repsHigh,
        if (secondsHigh != null) 'secondsHigh': secondsHigh,
        if (per != null) 'per': per,
        if (cue != null) 'cue': cue,
      };

  static Target fromJson(Map<String, Object?> j) => Target(
        kind: TargetKind.values.firstWhere((k) => k.name == j['kind'], orElse: () => TargetKind.done),
        sets: (j['sets'] as num?)?.toInt(),
        reps: (j['reps'] as num?)?.toInt(),
        kg: (j['kg'] as num?)?.toDouble(),
        rpe: (j['rpe'] as num?)?.toDouble(),
        seconds: (j['seconds'] as num?)?.toInt(),
        meters: (j['meters'] as num?)?.toDouble(),
        rounds: (j['rounds'] as num?)?.toInt(),
        roundSeconds: (j['roundSeconds'] as num?)?.toInt(),
        restSeconds: (j['restSeconds'] as num?)?.toInt(),
        repsHigh: (j['repsHigh'] as num?)?.toInt(),
        secondsHigh: (j['secondsHigh'] as num?)?.toInt(),
        per: j['per'] as String?,
        cue: j['cue'] as String?,
      );

  /// "3 × 5 at 100 kg", "3 × 8–10 / side", "4 × 20–30 s", "30–40 min",
  /// "5 km", "6 × 5 min rounds", "done".
  String describe({bool withCue = true}) {
    final side = per == null ? '' : (per == 'each' ? ' each' : ' / $per');
    String range(int lo, int? hi) => hi == null || hi == lo ? '$lo' : '$lo–$hi';
    final core = switch (kind) {
      TargetKind.sets => '${sets ?? 1} × '
          '${reps != null ? range(reps!, repsHigh) : seconds != null ? '${range(seconds!, secondsHigh)} s' : '–'}$side'
          '${kg == null ? '' : ' at ${_kg(kg!)} kg'}',
      TargetKind.time => secondsHigh != null && secondsHigh != seconds
          ? '${(seconds ?? 0) ~/ 60}–${secondsHigh! ~/ 60} min'
          : _dur(seconds ?? 0),
      TargetKind.distance => (meters ?? 0) >= 1000 ? '${((meters ?? 0) / 1000).toStringAsFixed((meters ?? 0) % 1000 == 0 ? 0 : 1)} km' : '${(meters ?? 0).round()} m',
      TargetKind.rounds => '${rounds ?? 1} × ${_dur(roundSeconds ?? 0)} rounds',
      TargetKind.done => '',
    };
    final c = cue ?? (rpe == null ? null : 'RPE ${rpe!.toStringAsFixed(rpe! % 1 == 0 ? 0 : 1)}');
    if (!withCue || c == null || c.isEmpty) return core.isEmpty ? 'done' : core;
    return core.isEmpty ? c : '$core, $c';
  }
}

String _kg(double v) => v % 1 == 0 ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
String _dur(int s) => s >= 3600 ? '${s ~/ 3600} h ${(s % 3600) ~/ 60} min' : s >= 60 ? '${s ~/ 60} min${s % 60 == 0 ? '' : ' ${s % 60} s'}' : '$s s';

enum ProgressWhat { kg, reps, sets, seconds, meters }

class Progression {
  const Progression({
    required this.what,
    required this.step,
    this.everySessions = 1,
    this.onlyIfCompleted = true,
    this.deloadEvery,
    this.deloadPct = 0.6,
  });

  final ProgressWhat what;

  /// Added each time (negative for faster times).
  final double step;
  final int everySessions;
  final bool onlyIfCompleted;

  /// Every Nth session is a deload at [deloadPct] of the load; null for none.
  final int? deloadEvery;
  final double deloadPct;

  Map<String, Object?> toJson() => {
        'what': what.name,
        'step': step,
        'everySessions': everySessions,
        'onlyIfCompleted': onlyIfCompleted,
        if (deloadEvery != null) 'deloadEvery': deloadEvery,
        'deloadPct': deloadPct,
      };

  static Progression? fromJson(Map<String, Object?>? j) => j == null
      ? null
      : Progression(
          what: ProgressWhat.values.firstWhere((w) => w.name == j['what'], orElse: () => ProgressWhat.kg),
          step: (j['step'] as num).toDouble(),
          everySessions: (j['everySessions'] as num?)?.toInt() ?? 1,
          onlyIfCompleted: j['onlyIfCompleted'] as bool? ?? true,
          deloadEvery: (j['deloadEvery'] as num?)?.toInt(),
          deloadPct: (j['deloadPct'] as num?)?.toDouble() ?? 0.6,
        );

  String describe() {
    final unit = switch (what) {
      ProgressWhat.kg => 'kg',
      ProgressWhat.reps => 'rep',
      ProgressWhat.sets => 'set',
      ProgressWhat.seconds => 's',
      ProgressWhat.meters => 'm',
    };
    final s = step % 1 == 0 ? step.toStringAsFixed(0) : step.toStringAsFixed(1);
    return '${step >= 0 ? '+' : ''}$s $unit every ${everySessions == 1 ? 'session' : '$everySessions sessions'}'
        '${onlyIfCompleted ? ' when completed' : ''}${deloadEvery == null ? '' : ', deload every $deloadEvery'}';
  }
}

/// Today's target from the base [target], after [done] earlier sessions of
/// this item, of which [completed] hit every set. Progression steps count
/// only completed sessions when [Progression.onlyIfCompleted].
Target targetFor(Target target, Progression? p, {required int done, required int completed}) {
  if (p == null) return target;
  final counted = p.onlyIfCompleted ? completed : done;
  final steps = counted ~/ p.everySessions;
  final deload = p.deloadEvery != null && (done + 1) % p.deloadEvery! == 0;
  var t = switch (p.what) {
    ProgressWhat.kg => target.copyWith(kg: (target.kg ?? 0) + p.step * steps),
    ProgressWhat.reps => target.copyWith(reps: (target.reps ?? 0) + (p.step * steps).round()),
    ProgressWhat.sets => target.copyWith(sets: (target.sets ?? 0) + (p.step * steps).round()),
    ProgressWhat.seconds => target.copyWith(seconds: math.max(0, (target.seconds ?? 0) + (p.step * steps).round())),
    ProgressWhat.meters => target.copyWith(meters: math.max(0.0, (target.meters ?? 0) + p.step * steps)),
  };
  if (deload && t.kg != null) t = t.copyWith(kg: (t.kg! * p.deloadPct * 2).round() / 2);
  return t;
}

// ---------------------------------------------------------------------------
// Schedule: is a planned session due on a day?
// ---------------------------------------------------------------------------

enum ScheduleKind { weekdays, perWeek, everyNDays }

class Schedule {
  const Schedule({required this.kind, this.days = const [], this.times = 1, this.n = 1, this.at});
  final ScheduleKind kind;

  /// Weekdays 1 (Mon) – 7 (Sun), for [ScheduleKind.weekdays].
  final List<int> days;

  /// Sessions per week, for [ScheduleKind.perWeek].
  final int times;

  /// Every [n] days, for [ScheduleKind.everyNDays].
  final int n;

  /// 'HH:MM', optional.
  final String? at;

  Map<String, Object?> toJson() => {'kind': kind.name, 'days': days, 'times': times, 'n': n, if (at != null) 'at': at};

  static Schedule fromJson(Map<String, Object?> j) => Schedule(
        kind: ScheduleKind.values.firstWhere((k) => k.name == j['kind'], orElse: () => ScheduleKind.weekdays),
        days: [for (final d in (j['days'] as List?) ?? const []) (d as num).toInt()],
        times: (j['times'] as num?)?.toInt() ?? 1,
        n: (j['n'] as num?)?.toInt() ?? 1,
        at: j['at'] as String?,
      );

  String describe() {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final when = switch (kind) {
      ScheduleKind.weekdays => days.isEmpty ? 'no days set' : (days.toList()..sort()).map((d) => names[d - 1]).join(', '),
      ScheduleKind.perWeek => '$times× a week, any days',
      ScheduleKind.everyNDays => n == 1 ? 'every day' : 'every $n days',
    };
    return at == null ? when : '$when, $at';
  }
}

DateTime _d(DateTime t) => DateTime(t.year, t.month, t.day);

/// Whether a session with [s] is due on [day], given the program's [start] and
/// the days it was already [doneOn]. A per-week session is due on any day of a
/// week until it has been done [Schedule.times] times that week.
bool dueOn(Schedule s, DateTime day, {required DateTime start, List<DateTime> doneOn = const []}) {
  final d = _d(day);
  if (d.isBefore(_d(start))) return false;
  switch (s.kind) {
    case ScheduleKind.weekdays:
      return s.days.contains(d.weekday);
    case ScheduleKind.everyNDays:
      final last = doneOn.where((x) => _d(x).isBefore(d)).fold<DateTime?>(null, (a, b) => a == null || b.isAfter(a) ? b : a);
      final from = last == null ? _d(start) : _d(last);
      final gap = d.difference(from).inDays;
      return last == null ? gap % s.n == 0 : gap >= s.n;
    case ScheduleKind.perWeek:
      final monday = d.subtract(Duration(days: d.weekday - 1));
      final thisWeek = doneOn.where((x) => !_d(x).isBefore(monday) && _d(x).isBefore(d)).length;
      final today = doneOn.any((x) => _d(x) == d);
      return today || thisWeek < s.times;
  }
}

// ---------------------------------------------------------------------------
// Strength.
// ---------------------------------------------------------------------------

/// Estimated one-rep max (Epley 1985): kg × (1 + reps/30). Reliable up to
/// about 10 reps (LeSuer et al. 1997); null above 12.
double? e1rm(double kg, int reps) {
  if (reps <= 0 || kg <= 0) return null;
  if (reps == 1) return kg;
  if (reps > 12) return null;
  return kg * (1 + reps / 30);
}

class LoggedSet {
  const LoggedSet({required this.at, required this.reps, required this.kg, this.exerciseId});
  final DateTime at;
  final int reps;
  final double kg;
  final String? exerciseId;
  double? get estimate => e1rm(kg, reps);
}

class ExerciseRecords {
  const ExerciseRecords({required this.bestE1rm, required this.bestE1rmAt, required this.repMax, required this.bestVolumeSet});

  /// Best estimated one-rep max and when.
  final double? bestE1rm;
  final DateTime? bestE1rmAt;

  /// Heaviest weight for each rep count done (1–12): reps → (kg, when).
  final Map<int, (double, DateTime)> repMax;

  /// Most kg × reps in one set.
  final double bestVolumeSet;
}

ExerciseRecords recordsOf(List<LoggedSet> sets) {
  double? best;
  DateTime? bestAt;
  final rm = <int, (double, DateTime)>{};
  var vol = 0.0;
  for (final s in sets) {
    final e = s.estimate;
    if (e != null && (best == null || e > best)) {
      best = e;
      bestAt = s.at;
    }
    if (s.reps >= 1 && s.reps <= 12) {
      final cur = rm[s.reps];
      if (cur == null || s.kg > cur.$1) rm[s.reps] = (s.kg, s.at);
    }
    vol = math.max(vol, s.kg * s.reps);
  }
  return ExerciseRecords(bestE1rm: best, bestE1rmAt: bestAt, repMax: rm, bestVolumeSet: vol);
}

/// Whether [s] beats every set in [earlier] on estimated one-rep max, or on
/// weight for its rep count.
bool isPr(LoggedSet s, List<LoggedSet> earlier) {
  final r = recordsOf(earlier);
  final e = s.estimate;
  if (e != null && (r.bestE1rm == null || e > r.bestE1rm! + 1e-9)) return earlier.isNotEmpty;
  final prev = r.repMax[s.reps];
  return prev != null && s.kg > prev.$1 + 1e-9;
}

/// Tonnage: Σ kg × reps.
double volume(Iterable<LoggedSet> sets) => sets.fold(0.0, (a, s) => a + s.kg * s.reps);

/// Hard sets per muscle: each working set counts 1 for its primary muscles and
/// 0.5 for its secondary (a common convention; Schoenfeld et al. 2017 relate
/// weekly sets per muscle to growth, with 10 or more a week as a reference).
Map<String, double> setsPerMuscle(Iterable<String?> exerciseIds, Map<String, (List<String>, List<String>)> muscles) {
  final out = <String, double>{};
  for (final id in exerciseIds) {
    final m = id == null ? null : muscles[id];
    if (m == null) continue;
    for (final p in m.$1) {
      out[p] = (out[p] ?? 0) + 1;
    }
    for (final s in m.$2) {
      out[s] = (out[s] ?? 0) + 0.5;
    }
  }
  return out;
}

/// Session load (Foster et al. 2001): session RPE (0–10) × minutes, in
/// arbitrary units. The main load measure for lifting and grappling, where
/// heart rate undercounts the work.
double sessionLoad(double rpe, double minutes) => rpe * minutes;

/// Plates per side for [kg] on a [bar] (kg), from the [plates] you have
/// (largest first), or null when it cannot be made exactly.
List<double>? platesPerSide(double kg, {double bar = 20, List<double> plates = const [25, 20, 15, 10, 5, 2.5, 1.25]}) {
  var side = (kg - bar) / 2;
  if (side < -1e-9) return null;
  final out = <double>[];
  for (final p in plates) {
    while (side >= p - 1e-9) {
      out.add(p);
      side -= p;
    }
  }
  return side.abs() < 1e-6 ? out : null;
}

/// Warm-up sets before a working weight: bar, then about 40, 60 and 80 %,
/// rounded to 2.5 kg, fewer reps as the weight rises.
List<(double, int)> warmups(double workKg, {double bar = 20}) {
  if (workKg <= bar + 10) return const [];
  double r(double v) => math.max(bar, (v / 2.5).round() * 2.5);
  final out = <(double, int)>[(bar, 10)];
  for (final (pct, reps) in [(0.4, 5), (0.6, 3), (0.8, 2)]) {
    final w = r(workKg * pct);
    if (w > out.last.$1 && w < workKg) out.add((w, reps));
  }
  return out;
}
