import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metrics/metrics.dart' show Schedule, ScheduleKind;
import 'package:model/model.dart';
import 'package:store/store.dart';
import 'package:training_os/data/plan_cost.dart';
import 'package:training_os/data/training.dart';

int _utc(DateTime t) => t.millisecondsSinceEpoch ~/ 1000;

Future<void> _night(AppDatabase db, DateTime day, double rhr) => db.saveNight(SleepNightsCompanion.insert(
      dayStart: Value(_utc(DateTime(day.year, day.month, day.day, 12))),
      onset: 0,
      wake: 1,
      asleepSeconds: 1,
      payload: jsonEncode({'rhr': rhr}),
      algorithmVersion: 't',
      computedAtUtc: 0,
    ));

Future<void> _day(AppDatabase db, DateTime day, double load, {double training = 0}) => db.saveDay(DailySummariesCompanion.insert(
      day: dayString(day),
      wakeUtc: _utc(day),
      payload: jsonEncode({'load': load, 'trainingLoad': training}),
      algorithmVersion: 't',
      isFinal: true,
      computedAtUtc: 0,
    ));

/// A finished session of [minutes] at a steady 140 bpm, starting at [start].
Future<TrainingSessionRow> _session(AppDatabase db, DateTime start, {int? plannedId, String sport = 'lift', int minutes = 30}) async {
  final s = _utc(start);
  await db.saveStrapBatch([
    for (var t = 0; t < minutes * 60; t++)
      StrapSample(deviceId: 't', tsEpoch: s + t, hr: 140, rrMs: const [], accelX: 0, accelY: 0, accelZ: 1, layoutVersion: 24),
  ], const []);
  final id = await db.startTrainingSession(TrainingSessionsCompanion.insert(
    plannedId: Value(plannedId),
    sport: sport,
    title: 't',
    startUtc: s,
    endUtc: Value(s + minutes * 60),
  ));
  return (await db.trainingSessionById(id))!;
}

void main() {
  test('sessionCost follows the nights\' resting heart rate', () async {
    final a = AppDatabase(NativeDatabase.memory()), b = AppDatabase(NativeDatabase.memory());
    final start = DateTime(2026, 10, 10, 18);
    for (final (db, rhr) in [(a, 45.0), (b, 70.0)]) {
      for (var k = 0; k < 3; k++) {
        await _night(db, DateTime(2026, 10, 9 - k), rhr);
      }
    }
    final ca = await sessionCost(a, await _session(a, start));
    final cb = await sessionCost(b, await _session(b, start));
    expect(ca, isNotNull);
    expect(cb, isNotNull);
    expect(ca, isNot(closeTo(cb!, 0.01)));
    expect(ca!, greaterThan(cb));
  });

  test('sessionCost is null for under a minute of heart rate', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final s = await _session(db, DateTime(2026, 10, 10, 18), minutes: 0);
    expect(await sessionCost(db, s), isNull);
  });

  test('usualCost: same plan first, then the sport, null under two', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final base = DateTime(2026, 10, 1, 18);
    expect(await usualCost(db, plannedId: 7, sport: 'lift'), isNull);
    await _session(db, base, plannedId: 7, minutes: 20);
    expect(await usualCost(db, plannedId: 7, sport: 'lift'), isNull);
    await _session(db, base.add(const Duration(days: 1)), plannedId: 7, minutes: 40);
    await _session(db, base.add(const Duration(days: 2)), plannedId: 7, minutes: 60);
    final c1 = await sessionCost(db, (await db.allTrainingSessions())[1]);
    expect(await usualCost(db, plannedId: 7, sport: 'lift'), closeTo(c1!, 1e-9));
    // A plan with one session falls back to the sport's three.
    await _session(db, base.add(const Duration(days: 3)), plannedId: 8, minutes: 10);
    expect(await usualCost(db, plannedId: 8, sport: 'lift'), isNotNull);
    expect(await usualCost(db, plannedId: 8, sport: 'run'), isNull);
    // Only sessions before the cutoff count.
    expect(await usualCost(db, plannedId: 7, sport: 'lift', before: base.add(const Duration(days: 1))), isNull);
  });

  test('hardDays needs 14 recorded days', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final day = DateTime(2026, 10, 20);
    for (var k = 1; k <= 13; k++) {
      await _day(db, DateTime(2026, 10, 20 - k), k.toDouble(), training: 1);
    }
    var h = await hardDays(db, day);
    expect(h.threshold, isNull);
    expect(isHardLoad(100, h), isFalse);
    await _day(db, DateTime(2026, 10, 6), 14, training: 1);
    h = await hardDays(db, day);
    expect(h.threshold, closeTo(10.75, 1e-9));
    expect(h.medianOther, closeTo(6.5, 1e-9));
    expect(isHardLoad(11, h), isTrue);
    expect(isHardLoad(10, h), isFalse);
  });

  test('weekPlan marks back-to-back planned hard days', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final monday = DateTime(2026, 10, 19);
    // 28 earlier days of ordinary Load 4 (non-training 4), a few harder.
    for (var k = 1; k <= 28; k++) {
      await _day(db, DateTime(2026, 10, 19 - k), k % 7 == 0 ? 12 : 4);
    }
    final pid = await db.addProgram(name: 'P', startDay: dayString(DateTime(2026, 9, 1)));
    final sid = await db.addPlannedSession(PlannedSessionsCompanion.insert(
      programId: pid,
      name: 'Hard',
      sport: 'lift',
      schedule: jsonEncode(const Schedule(kind: ScheduleKind.weekdays, days: [3, 4]).toJson()),
    ));
    for (var k = 0; k < 3; k++) {
      await _session(db, DateTime(2026, 9, 10 + k, 18), plannedId: sid, minutes: 60);
    }
    final w = await weekPlan(db, monday.add(const Duration(hours: 9)));
    expect(w.todayIndex, 0);
    expect(w.done[0], 0);
    expect(w.done[1], isNull);
    expect(w.plannedCost[2], isNotNull);
    expect(w.plannedCost[3], isNotNull);
    expect(w.plannedCost[1], isNull);
    expect(w.backToBack, 'Wednesday and Thursday');
    expect(w.hardPlanned, 2);
    expect(w.plannedCount, 2);
    expect(w.doneCount, 0);
    expect(w.plannedTotal, isNotNull);
  });

  test('a today not measured is no bar, not a zero', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final now = DateTime(2026, 10, 28, 12);
    final w = await weekPlan(db, now, todayLoad: null);
    expect(w.done[w.todayIndex], isNull);
    expect((await weekPlan(db, now)).done[w.todayIndex], 0);
  });
}
