import 'dart:math' as math;

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:model/model.dart';
import 'package:store/store.dart';
import 'package:training_os/data/clock.dart';
import 'package:training_os/data/gaps.dart';
import 'package:training_os/data/tank.dart';
import 'package:training_os/data/today_data.dart';

import 'support.dart';

int _s(DateTime t) => t.millisecondsSinceEpoch ~/ 1000;

/// Strap seconds from [from] for [minutes]: moving at [hr].
List<StrapSample> _worn(DateTime from, int minutes, int hr, {bool still = false}) => [
      for (var i = 0; i < minutes * 60; i++)
        StrapSample(
          deviceId: 'test',
          tsEpoch: _s(from) + i,
          hr: hr,
          rrMs: const [],
          accelX: still ? 0.1 : math.sin(i / 7),
          accelY: still ? 0.0 : math.cos(i / 5),
          accelZ: still ? 0.99 : math.sin(i / 11),
          layoutVersion: 24,
        ),
    ];

/// Three nights ending this morning, and the clock at noon the day after, so
/// the last wake is 29 h ago: no tank.
Future<(AppDatabase, DateTime)> _dayAfter(WidgetTester tester) async {
  final db = await seededDb(tester, 3);
  final t = appNow();
  final day = DateTime(t.year, t.month, t.day + 1);
  appNow = () => DateTime(day.year, day.month, day.day, 12);
  return (db, day);
}

void main() {
  testWidgets('strap flat all day: a day with no numbers, none of them zero', (tester) async {
    final (db, day) = await _dayAfter(tester);
    final now = appNow();
    await tester.runAsync(() async {
      expect(await loadTank(db, now), isNull);
      final d = await loadMeasuredDay(db, now);
      expect(d.loadSoFar, isNull);
      expect(d.measured, isFalse);
      expect(d.coverage, DayCoverage.notMeasured);
      expect(d.bouts, isEmpty);
      expect(d.measuredUntil, isNull);
      expect(d.day.energy, isNull);
      expect(d.day.zones, isEmpty);
      expect(d.notCounted.single.start, d.wakingFrom);
      expect(d.notCounted.single.end, now);
      expect(d.wakingFrom.isAfter(day), isTrue);
    });
    await tester.runAsync(db.close);
  });

  testWidgets('the morning measured, then flat: Load from that, and a floor', (tester) async {
    final (db, day) = await _dayAfter(tester);
    final now = appNow();
    await tester.runAsync(() async {
      await db.saveStrapBatch(_worn(day.add(const Duration(hours: 8)), 60, 150), const []);
      expect(await loadTank(db, now), isNull);
      final d = await loadMeasuredDay(db, now);
      expect(d.loadSoFar, greaterThan(0));
      expect(d.bouts, hasLength(1));
      // Flat after 09:00 looks the same as not downloaded until the strap is
      // back, so the morning counts as far as it reached; Load is a floor.
      expect(d.coverage, DayCoverage.measured);
      expect(d.loadIsFloor, isTrue);
      expect(d.measuredUntil!.isBefore(day.add(const Duration(hours: 9))), isTrue);
      expect(d.notCounted.last.end, now);
      expect(d.notCounted.last.cause, isNull);
      expect(d.day.heartRate, isNotNull);
    });
    await tester.runAsync(db.close);
  });

  testWidgets('before your usual wake only an activity counts', (tester) async {
    final (db, day) = await _dayAfter(tester);
    final now = appNow();
    await tester.runAsync(() async {
      // Asleep with a raised rate, not an activity: not Load.
      await db.saveStrapBatch(_worn(day.add(const Duration(hours: 3)), 8, 120, still: true), const []);
      final quiet = await loadMeasuredDay(db, now);
      expect(quiet.loadSoFar, isNull);
      // A run at 05:30, before the usual 07:00.
      await db.saveStrapBatch(_worn(day.add(const Duration(hours: 5, minutes: 30)), 40, 150), const []);
      final early = await loadMeasuredDay(db, now);
      expect(early.loadSoFar, greaterThan(0));
      expect(early.bouts.single.start.hour, 5);
      expect(early.day.stress.windows, isEmpty);
    });
    await tester.runAsync(db.close);
  });

  testWidgets('Load with no night is the Load a night would give', (tester) async {
    final db = await seededDb(tester, 3);
    final now = appNow();
    await tester.runAsync(() async {
      final t = (await loadTank(db, now))!;
      final d = await loadMeasuredDay(db, now);
      expect(d.wakingFrom, t.wake);
      expect(d.loadSoFar, closeTo(t.loadSoFar, 1e-9));
      expect(d.bouts.length, t.bouts.length);
    });
    await tester.runAsync(db.close);
  });

  testWidgets('the same morning with no night stored costs the same', (tester) async {
    final db = await seededDb(tester, 3);
    final t = appNow();
    final tomorrow = DateTime(t.year, t.month, t.day + 1);
    final noon = tomorrow.subtract(const Duration(hours: 12));
    await tester.runAsync(() async {
      final tank = (await loadTank(db, t))!;
      await db.saveStrapBatch(
          [for (final s in syntheticDay(_s(noon))) if (s.tsEpoch >= _s(tomorrow) && s.tsEpoch < _s(tomorrow) + 12 * 3600) s], const []);
      final later = tomorrow.add(const Duration(hours: 12));
      appNow = () => later;
      expect(await loadTank(db, later), isNull);
      final d = await loadMeasuredDay(db, later);
      expect(d.wakingFrom, DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 7));
      expect(d.loadSoFar, closeTo(tank.loadSoFar, tank.loadSoFar * 0.02));
      expect(d.coverage, DayCoverage.measured);
      expect(d.loadIsFloor, isFalse);
    });
    await tester.runAsync(db.close);
  });

  testWidgets('logged sessions stay, costed only from what was measured', (tester) async {
    final (db, day) = await _dayAfter(tester);
    final now = appNow();
    DateTime at(int h, [int m = 0]) => day.add(Duration(hours: h, minutes: m));
    Future<void> session(String title, DateTime from, [DateTime? to]) => db.startTrainingSession(
        TrainingSessionsCompanion.insert(sport: 'lift', title: title, startUtc: _s(from), endUtc: Value(to == null ? null : _s(to))));
    await tester.runAsync(() async {
      await session('Blind', at(8), at(9));
      await session('Half', at(9, 30), at(10, 30));
      await session('Open', at(11, 30));
      await session('Yesterday', day.subtract(const Duration(hours: 2)), day.subtract(const Duration(hours: 1)));
      await db.saveStrapBatch(_worn(at(9, 30), 30, 140), const []);
      final d = await loadMeasuredDay(db, now);
      expect([for (final s in d.sessions) s.session.title], ['Blind', 'Half', 'Open']);
      final [blind, half, open] = d.sessions;
      expect(blind.load, isNull);
      expect(half.load, greaterThan(0));
      expect(half.partial, isTrue);
      expect(open.load, isNull);
    });
    await tester.runAsync(db.close);
  });

  testWidgets('never a night: heart rate alone gives no Load, sessions stay', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    final t = DateTime.now();
    final day = DateTime(t.year, t.month, t.day);
    appNow = () => day.add(const Duration(hours: 12));
    addTearDown(() => appNow = DateTime.now);
    await tester.runAsync(() async {
      await db.saveStrapBatch(_worn(day.add(const Duration(hours: 9)), 30, 150), const []);
      await db.startTrainingSession(TrainingSessionsCompanion.insert(
          sport: 'lift', title: 'Push', startUtc: _s(day.add(const Duration(hours: 8)))));
      final d = await loadMeasuredDay(db, appNow());
      expect(d.loadSoFar, isNull);
      expect(d.bouts, isEmpty);
      expect(d.sessions, hasLength(1));
      // Judged only as far as the download reaches (09:30): 2 h 30 min, under
      // 3 h of it missing. After that the day is still on the strap.
      expect(d.coverage, DayCoverage.measured);
      expect(d.loadIsFloor, isTrue);
    });
    await tester.runAsync(db.close);
  });

  testWidgets('TodayData gives the day when there is no tank, and no Reserve', (tester) async {
    final (db, day) = await _dayAfter(tester);
    await tester.runAsync(() async {
      await db.saveStrapBatch(_worn(day.add(const Duration(hours: 8)), 60, 150), const []);
      final data = TodayData(db);
      for (var i = 0; i < 200 && !data.loaded; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(data.loaded, isTrue);
      expect(data.tank, isNull);
      expect(data.tank?.reserveNow(appNow()), isNull);
      expect(data.day!.loadSoFar, greaterThan(0));
      data.dispose();
    });
    await tester.runAsync(db.close);
  });

  testWidgets('with a tank there is no day', (tester) async {
    final db = await seededDb(tester, 3);
    await tester.runAsync(() async {
      final data = TodayData(db);
      for (var i = 0; i < 200 && !data.loaded; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(data.tank, isNotNull);
      expect(data.day, isNull);
      data.dispose();
    });
    await tester.runAsync(db.close);
  });
}
