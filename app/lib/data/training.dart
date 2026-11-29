import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:metrics/metrics.dart';
import 'package:store/store.dart';

import 'clock.dart';
import 'tank.dart' show loadHeart;

/// Sports a session can be.
const kSports = {
  'lift': 'Lifting',
  'bjj': 'BJJ',
  'run': 'Run',
  'walk': 'Walk',
  'ride': 'Ride',
  'swim': 'Swim',
  'football': 'Football',
  'mobility': 'Mobility',
  'other': 'Other',
};

DateTime _date(DateTime t) => DateTime(t.year, t.month, t.day);
DateTime parseDay(String s) => DateTime.parse(s);
String dayString(DateTime t) =>
    '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

Schedule scheduleOf(PlannedSessionRow s) => Schedule.fromJson((jsonDecode(s.schedule) as Map).cast<String, Object?>());
Target targetOf(PlannedItemRow i) => Target.fromJson((jsonDecode(i.target) as Map).cast<String, Object?>());
/// Week-by-week targets (null entries: not that week), or null.
List<Target?>? byWeekOf(PlannedItemRow i) {
  if (i.byWeek == null) return null;
  final list = jsonDecode(i.byWeek!) as List;
  return [for (final t in list) t == null ? null : Target.fromJson((t as Map).cast<String, Object?>())];
}

/// Week of the program (1-based) that [day] falls in.
int programWeek(ProgramRow p, DateTime day) => _date(day).difference(parseDay(p.startDay)).inDays ~/ 7 + 1;

Progression? progressionOf(PlannedItemRow i) =>
    i.progression == null ? null : Progression.fromJson((jsonDecode(i.progression!) as Map).cast<String, Object?>());

/// A planned session due on a day, with its program.
class DueSession {
  const DueSession({
    required this.program,
    required this.session,
    required this.doneToday,
    this.later = false,
    this.movedFrom,
  });
  final ProgramRow program;
  final PlannedSessionRow session;

  /// Already logged that day.
  final TrainingSessionRow? doneToday;

  /// Put off to later that day: its planned time no longer applies.
  final bool later;

  /// Moved here from another day (its 'YYYY-MM-DD').
  final String? movedFrom;
}

/// What can be done to a planned session on a day (docs/tasks/R12).
enum PlanAction { skip, later, move }

/// Planned sessions due on [day] across active programs (within their length).
Future<List<DueSession>> dueSessions(AppDatabase db, DateTime day) async {
  final d = _date(day);
  final key = dayString(d);
  final logged = await db.allTrainingSessions();
  // Changes made from Today or the plan: skipped, later, or moved in or out.
  final changes = await db.planChangesBetween(key, key);
  final here = {for (final c in changes) if (c.day == key) c.plannedId: c};
  final movedIn = [for (final c in changes) if (c.action == 'move' && c.toDay == key && c.day != key) c];
  final out = <DueSession>[];
  for (final p in await db.allPrograms()) {
    if (!p.active) continue;
    final start = parseDay(p.startDay);
    if (p.weeks != null && d.difference(start).inDays >= p.weeks! * 7) continue;
    for (final s in await db.sessionsOf(p.id)) {
      final mine = [for (final l in logged) if (l.plannedId == s.id) l];
      final today = mine.where((l) => _date(DateTime.fromMillisecondsSinceEpoch(l.startUtc * 1000)) == d).firstOrNull;
      final arrived = movedIn.where((c) => c.plannedId == s.id).firstOrNull;
      if (arrived != null) {
        out.add(DueSession(program: p, session: s, doneToday: today, movedFrom: arrived.day));
        continue;
      }
      final doneOn = [for (final l in mine) _date(DateTime.fromMillisecondsSinceEpoch(l.startUtc * 1000))];
      if (!dueOn(scheduleOf(s), d, start: start, doneOn: doneOn)) continue;
      final change = here[s.id];
      if (change != null && (change.action == 'skip' || change.action == 'move')) continue;
      out.add(DueSession(program: p, session: s, doneToday: today, later: change?.action == 'later'));
    }
  }
  return out;
}

/// Bumped on every plan change, so Today and Activity reload what is due.
final planVersion = ValueNotifier<int>(0);

/// Records [a] for [d] on [day]: later that day, skipped, or moved to [to].
Future<void> changePlan(AppDatabase db, DueSession d, DateTime day, PlanAction a, {DateTime? to}) async {
  await db.upsertPlanChange(PlanChangesCompanion.insert(
      plannedId: d.session.id,
      day: dayString(day),
      action: a.name,
      toDay: Value(a == PlanAction.move && to != null ? dayString(to) : null),
      createdAtUtc: appNow().millisecondsSinceEpoch ~/ 1000,
    ));
  planVersion.value++;
}

/// Undoes any change for [d] on [day].
Future<void> undoPlanChange(AppDatabase db, DueSession d, DateTime day) async {
  await db.deletePlanChange(d.session.id, dayString(day));
  planVersion.value++;
}

/// How often an item was done, and how often every planned set was hit, for
/// its progression.
Future<({int done, int completed})> itemHistory(AppDatabase db, PlannedItemRow item) async {
  final sessions = [for (final s in await db.allTrainingSessions()) if (s.plannedId == item.sessionId && s.endUtc != null) s];
  final target = targetOf(item);
  var done = 0, completed = 0;
  for (final s in sessions) {
    final sets = [for (final x in await db.setsOf(s.id)) if (x.itemId == item.id && !x.warmup) x];
    if (sets.isEmpty) continue;
    done++;
    final hit = sets.where((x) => x.done && (target.reps == null || (x.reps ?? 0) >= target.reps!)).length;
    if (hit >= (target.sets ?? 1)) completed++;
  }
  return (done: done, completed: completed);
}

/// Today's target for an item: its week's target in a week-by-week plan
/// (null when the item is not in that week), else the base target after its
/// progression.
Future<Target?> targetToday(AppDatabase db, PlannedItemRow item, ProgramRow program, DateTime day) async {
  final weeks = byWeekOf(item);
  if (weeks != null) {
    final w = programWeek(program, day);
    return w >= 1 && w <= weeks.length ? weeks[w - 1] : null;
  }
  final h = await itemHistory(db, item);
  return targetFor(targetOf(item), progressionOf(item), done: h.done, completed: h.completed);
}

/// The last completed working sets of an exercise, from its most recent session.
Future<List<SetLogRow>> lastTime(AppDatabase db, String exerciseId, {int? excludeSession}) async {
  final all = await db.setsForExercise(exerciseId);
  final mine = [for (final s in all) if (s.sessionId != excludeSession) s];
  if (mine.isEmpty) return const [];
  final last = mine.last.sessionId;
  return [for (final s in mine) if (s.sessionId == last) s];
}

/// A session still open this long after it started, with nothing logged, was
/// abandoned (a Start tapped to look around). One with logged sets is closed
/// at its last logged set.
const kSessionStaleAfter = Duration(hours: 4);

/// Tidies sessions left open (backlog: an open BJJ session named every later
/// activity "BJJ", 2026-10-19). With [all], every open session is tidied, as
/// when a new one starts; otherwise only those older than [kSessionStaleAfter].
Future<void> closeStaleSessions(AppDatabase db, DateTime now, {bool all = false}) async {
  final nowS = now.millisecondsSinceEpoch ~/ 1000;
  for (final s in await db.watchTrainingSessions().first) {
    if (s.endUtc != null) continue;
    if (!all && nowS - s.startUtc < kSessionStaleAfter.inSeconds) continue;
    final done = [for (final r in await db.setsOf(s.id)) if (r.done) r];
    // A GPS session keeps its track: it ended with its last point.
    final tracked = s.extra.contains('track');
    if (done.isEmpty && !tracked) {
      await db.deleteTrainingSession(s.id);
      continue;
    }
    final last = [for (final r in done) r.loggedAtUtc ?? s.startUtc].fold<int>(s.startUtc, (a, b) => b > a ? b : a);
    await db.updateTrainingSession(TrainingSessionsCompanion(id: Value(s.id), endUtc: Value(last > s.startUtc ? last : s.startUtc + 60)));
  }
}

/// Starts a session, prefilled: each planned item's sets at today's target
/// (after its progression), with last time's numbers where there is no target.
Future<int> startSession(AppDatabase db,
    {PlannedSessionRow? planned, String? sport, String? title, DateTime? start, DateTime? end}) async {
  final at = start ?? appNow();
  // Only one session is live at a time: tidy any left open.
  if (end == null) await closeStaleSessions(db, at, all: true);
  final id = await db.startTrainingSession(TrainingSessionsCompanion.insert(
    plannedId: Value(planned?.id),
    sport: planned?.sport ?? sport ?? 'lift',
    title: planned?.name ?? title ?? kSports[sport ?? 'lift'] ?? 'Session',
    startUtc: at.millisecondsSinceEpoch ~/ 1000,
    endUtc: Value(end == null ? null : end.millisecondsSinceEpoch ~/ 1000),
  ));
  if (planned == null) return id;
  final program = await db.programById(planned.programId);
  final items = await db.itemsOf(planned.id);
  for (final (pos, item) in items.indexed) {
    final t = program == null ? targetOf(item) : await targetToday(db, item, program, at);
    if (t == null) continue; // not in this week of the plan
    final last = item.exerciseId == null ? const <SetLogRow>[] : await lastTime(db, item.exerciseId!);
    final n = switch (t.kind) {
      TargetKind.sets => t.sets ?? 1,
      TargetKind.rounds => t.rounds ?? 1,
      _ => 1,
    };
    for (var k = 0; k < n; k++) {
      final prev = k < last.length ? last[k] : (last.isEmpty ? null : last.last);
      await db.addSet(SetLogsCompanion.insert(
        sessionId: id,
        itemId: Value(item.id),
        exerciseId: Value(item.exerciseId),
        title: item.title,
        position: pos,
        setIndex: k,
        reps: Value(t.reps ?? (t.seconds == null ? prev?.reps : null)),
        kg: Value(t.kg ?? (t.seconds == null ? prev?.kg : null)),
        seconds: Value(t.kind == TargetKind.rounds ? t.roundSeconds : t.seconds),
        meters: Value(t.meters),
      ));
    }
  }
  return id;
}

/// Ends a session with its RPE and notes.
Future<void> finishSession(AppDatabase db, int id, {required double rpe, String notes = '', DateTime? end}) =>
    db.updateTrainingSession(TrainingSessionsCompanion(
      id: Value(id),
      endUtc: Value((end ?? appNow()).millisecondsSinceEpoch ~/ 1000),
      rpe: Value(rpe),
      notes: Value(notes),
    ));

/// Logged sets as metrics sets.
List<LoggedSet> loggedSets(Iterable<SetLogRow> rows) => [
      for (final r in rows)
        if (r.done && !r.warmup && r.reps != null && r.kg != null)
          LoggedSet(
            at: DateTime.fromMillisecondsSinceEpoch((r.loggedAtUtc ?? 0) * 1000),
            reps: r.reps!,
            kg: r.kg!,
            exerciseId: r.exerciseId,
          ),
    ];

/// What a finished session cost, in Load points, against your own resting
/// heart rate: the waking base, median of the last 7 nights' mean sleeping
/// rate (docs/metrics/prior-art/waking-rest.md), 60 without nights (spec 80 §1). Null for an open session or under 60 s of heart rate.
Future<double?> sessionCost(AppDatabase db, TrainingSessionRow s) async {
  if (s.endUtc == null) return null;
  final samples = await db.strapSamplesBetween(s.startUtc, s.endUtc!);
  if (samples.where((r) => r.hr != null && r.hr! > 0).length < 60) return null;
  final nights = await db.watchRecentNights(limit: kWakingRestNights).first;
  final rhrs = <double?>[
    for (final n in nights)
      if ((jsonDecode(n.payload) as Map) case final p when (p['sleepHrMean'] ?? p['rhr']) is num)
        ((p['sleepHrMean'] ?? p['rhr']) as num).toDouble(),
  ];
  final resting = wakingRestingHr(rhrs) ?? 60.0;
  final heart = await loadHeart(db, appNow());
  return loadPoints(impulse([for (final r in samples) Second(ts: r.tsEpoch, hr: r.hr)],
      restingHr: resting, hrMax: heart.hrMax, sex: heart.sex));
}

/// A finished session in one piece: its sets, records, heart rate and cost.
class SessionSummary {
  const SessionSummary({
    required this.session,
    required this.sets,
    required this.done,
    required this.earlier,
    required this.prs,
    this.meanHr,
    this.load,
  });
  final TrainingSessionRow? session;

  /// Every set row, done or not.
  final List<SetLogRow> sets;

  /// The done working sets.
  final List<LoggedSet> done;

  /// Per exercise, what was logged before this session.
  final Map<String, List<LoggedSet>> earlier;
  final List<LoggedSet> prs;
  final double? meanHr;

  /// The session's cost in Load points (null: open, or too little heart rate).
  final double? load;

  /// The record with the highest estimated one-rep max.
  LoggedSet? get topPr {
    final withEstimate = prs.where((p) => p.estimate != null).toList();
    if (withEstimate.isEmpty) return prs.isEmpty ? null : prs.first;
    return withEstimate.reduce((a, b) => b.estimate! > a.estimate! ? b : a);
  }

  /// The title of the exercise [s] belongs to.
  String titleOf(LoggedSet s) => sets.firstWhere((r) => r.exerciseId == s.exerciseId).title;
}

Future<SessionSummary> sessionSummary(AppDatabase db, int id) async {
  final s = await db.trainingSessionById(id);
  final sets = await db.setsOf(id);
  final earlier = <String, List<LoggedSet>>{};
  for (final e in {for (final r in sets) if (r.exerciseId != null) r.exerciseId!}) {
    earlier[e] = loggedSets([
      for (final r in await db.setsForExercise(e))
        if (r.sessionId != id && (r.loggedAtUtc ?? 0) < (s?.startUtc ?? 0)) r,
    ]);
  }
  double? meanHr, load;
  if (s?.endUtc != null) {
    final samples = await db.strapSamplesBetween(s!.startUtc, s.endUtc!);
    final hrs = [for (final r in samples) if (r.hr != null && r.hr! > 0) r.hr!];
    load = await sessionCost(db, s);
    if (load != null && hrs.isNotEmpty) meanHr = hrs.reduce((a, b) => a + b) / hrs.length;
  }
  final done = loggedSets(sets);
  return SessionSummary(
    session: s,
    sets: sets,
    done: done,
    earlier: earlier,
    prs: [for (final x in done) if (x.exerciseId != null && isPr(x, earlier[x.exerciseId!] ?? const [])) x],
    meanHr: meanHr,
    load: load,
  );
}
