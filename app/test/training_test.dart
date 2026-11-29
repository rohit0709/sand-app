import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metrics/metrics.dart';
import 'package:store/store.dart';
import 'package:training_os/data/clock.dart';
import 'package:training_os/data/database.dart';
import 'package:training_os/data/exercises.dart';
import 'package:training_os/data/training.dart';
import 'package:training_os/design/sand_lift.dart';
import 'package:training_os/design/signal.dart';
import 'package:training_os/screens/training/bjj_screen.dart';
import 'package:training_os/screens/training/library_screen.dart';
import 'package:training_os/screens/training/programs_screen.dart';
import 'package:training_os/design/sand_lift_equipment.dart';
import 'package:training_os/screens/training/session_screen.dart';

import 'support.dart';

Future<(int, int)> _program(AppDatabase db) async {
  final today = appNow();
  final pid = await db.addProgram(name: 'Strength', startDay: dayString(today.subtract(const Duration(days: 14))));
  final sid = await db.addPlannedSession(PlannedSessionsCompanion.insert(
    programId: pid,
    name: 'Lower',
    sport: 'lift',
    schedule: jsonEncode(Schedule(kind: ScheduleKind.weekdays, days: [today.weekday]).toJson()),
  ));
  await db.addPlannedItem(PlannedItemsCompanion.insert(
    sessionId: sid,
    position: 0,
    exerciseId: const Value('Barbell_Squat'),
    title: 'Barbell Squat',
    target: jsonEncode(const Target(kind: TargetKind.sets, sets: 3, reps: 5, kg: 100, restSeconds: 90).toJson()),
    progression: Value(jsonEncode(const Progression(what: ProgressWhat.kg, step: 2.5).toJson())),
  ));
  return (pid, sid);
}

Future<void> _pump(WidgetTester tester, AppDatabase db, Widget home) async {
  tester.view.physicalSize = const Size(390, 1800) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  // Reduce Motion on: the session line and glow animate forever otherwise.
  tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await tester.pumpWidget(AppScope(
    db: db,
    child: MaterialApp(theme: signalTheme(SignalColors.dark), home: home),
  ));
  await settleWithDb(tester);
}

void main() {
  testWidgets('a planned session is due, starts prefilled, progresses after completion', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    final (_, sid) = await tester.runAsync(() => _program(db)) ?? (0, 0);
    final due = await tester.runAsync(() => dueSessions(db, appNow()));
    expect(due!.single.session.name, 'Lower');

    final planned = await tester.runAsync(() => db.plannedById(sid));
    final id = await tester.runAsync(() => startSession(db, planned: planned));
    var sets = await tester.runAsync(() => db.setsOf(id!));
    expect(sets, hasLength(3));
    expect(sets!.every((s) => s.kg == 100 && s.reps == 5), isTrue);

    // Complete every set, finish: next time the target is 102.5.
    await tester.runAsync(() async {
      for (final s in sets!) {
        await db.updateSet(SetLogsCompanion(id: Value(s.id), done: const Value(true), loggedAtUtc: Value(s.id)));
      }
      await finishSession(db, id!, rpe: 8);
    });
    final next = await tester.runAsync(() => startSession(db, planned: planned));
    sets = await tester.runAsync(() => db.setsOf(next!));
    expect(sets!.first.kg, 102.5);
    await tester.runAsync(db.close);
  });

  testWidgets('the session screen logs a set with one tap and starts the rest timer', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    final (_, sid) = await tester.runAsync(() => _program(db)) ?? (0, 0);
    final planned = await tester.runAsync(() => db.plannedById(sid));
    final id = await tester.runAsync(() => startSession(db, planned: planned));
    await _pump(tester, db, SessionScreen(sessionId: id!));
    expect(find.text('Barbell Squat'), findsWidgets);
    expect(find.text('100'), findsWidgets);
    expectClean(tester, 'session screen');
    await tester.tap(find.descendant(of: find.byType(RepRow), matching: find.text('5')));
    // The rest timer ticks every second, so step frames rather than settle.
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('rest'), findsOneWidget);
    final sets = await tester.runAsync(() => db.setsOf(id));
    final done = sets!.where((s) => s.done).toList();
    expect(done, hasLength(1));
    expect(done.single.reps, 5);
    expect(done.single.kg, 100);
    await unmount(tester, db);
  });

  testWidgets('tapping a plate on the rack changes the set in hand and the later sets', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    final (_, sid) = await tester.runAsync(() => _program(db)) ?? (0, 0);
    final planned = await tester.runAsync(() => db.plannedById(sid));
    final id = await tester.runAsync(() => startSession(db, planned: planned));
    await _pump(tester, db, SessionScreen(sessionId: id!));
    await tester.tap(find.bySemanticsLabel('Add 25 kg each side'));
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    final sets = await tester.runAsync(() => db.setsOf(id));
    expect(sets!.map((s) => s.kg), [150, 150, 150]);
    await unmount(tester, db);
  });

  testWidgets('the bar keeps the plates as loaded, and takes off only the outer one', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    final (_, sid) = await tester.runAsync(() => _program(db)) ?? (0, 0);
    final planned = await tester.runAsync(() => db.plannedById(sid));
    final id = await tester.runAsync(() => startSession(db, planned: planned));
    await _pump(tester, db, SessionScreen(sessionId: id!));
    Future<void> step() async {
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    // 100 kg prefilled: 25 + 15 a side. A 10 then a 5 go on as two plates, not one 15.
    expect(find.text('25 + 15 each side'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Add 10 kg each side'));
    await step();
    // The rack scrolls; bring the 5 into view the way a finger would.
    await tester.scrollUntilVisible(find.bySemanticsLabel('Add 5 kg each side'), 80,
        scrollable: find.descendant(of: find.byType(PlateRack), matching: find.byType(Scrollable)).first);
    await tester.tap(find.bySemanticsLabel('Add 5 kg each side'));
    await step();
    expect(find.text('25 + 15 + 10 + 5 each side'), findsOneWidget);

    // Taking off removes the 5 only; the 10 stays.
    final bar = tester.getRect(find.byType(BarLoad));
    final s = bar.width / 361;
    await tester.tapAt(bar.topLeft + Offset(150 * s, 100 * s));
    await step();
    expect(find.text('25 + 15 + 10 each side'), findsOneWidget);
    final sets = await tester.runAsync(() => db.setsOf(id));
    expect(sets!.map((x) => x.kg), [120, 120, 120]);
    await unmount(tester, db);
  });

  testWidgets('an exercise with no done set shows Skipped on the summary', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    final (_, sid) = await tester.runAsync(() => _program(db)) ?? (0, 0);
    final planned = await tester.runAsync(() => db.plannedById(sid));
    final id = await tester.runAsync(() => startSession(db, planned: planned));
    await tester.runAsync(() => finishSession(db, id!, rpe: 6));
    await _pump(tester, db, SessionSummaryScreen(sessionId: id!));
    expect(find.text('Skipped'), findsOneWidget);
    await unmount(tester, db);
  });

  testWidgets('programs, library and BJJ screens render', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    await tester.runAsync(() => _program(db));
    await _pump(tester, db, const ProgramsScreen());
    expect(find.text('Strength'), findsOneWidget);
    expect(find.text('The week ahead'), findsOneWidget);
    expectClean(tester, 'programs');

    await _pump(tester, db, const LibraryScreen());
    final lib = await tester.runAsync(() => ExerciseLibrary.load(db));
    expect(lib!.all.length, greaterThan(800));
    await tester.enterText(find.byType(TextField), 'barbell squat');
    await settleWithDb(tester);
    expect(find.text('Barbell Squat'), findsWidgets);
    expectClean(tester, 'library');

    final id = await tester.runAsync(() => startSession(db, sport: 'bjj'));
    await _pump(tester, db, BjjScreen(sessionId: id!));
    expect(find.text('Start round 1'), findsOneWidget);
    expectClean(tester, 'bjj');
    await unmount(tester, db);
  });
}
