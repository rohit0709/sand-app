import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:model/model.dart';
import 'package:store/store.dart';
import 'package:training_os/data/clock.dart';
import 'package:training_os/data/database.dart';
import 'package:training_os/design/signal.dart';
import 'package:training_os/screens/performance/running_page.dart';

import 'support.dart';

/// A 25-minute run on a straight line; speed varies by minute and heart rate
/// follows it, so a faster [base] means a faster pace at the same heart rate.
Future<void> _run(AppDatabase db, DateTime start, double base) async {
  final s = start.millisecondsSinceEpoch ~/ 1000;
  final track = <List<num>>[];
  final samples = <StrapSample>[];
  var lat = 51.0;
  for (var t = 0; t <= 1500; t++) {
    final v = base + 0.2 * math.sin(t ~/ 60 * 0.7);
    lat += v / 111320;
    track.add([(s + t) * 1000, lat, 0.0, 0.0, 10.0]);
    samples.add(StrapSample(deviceId: 'test', tsEpoch: s + t, hr: (150 + 100 * (v - base)).round(), layoutVersion: 24));
  }
  await db.saveStrapBatch(samples, const []);
  await db.startTrainingSession(TrainingSessionsCompanion.insert(
    sport: 'run',
    title: 'Run',
    startUtc: s,
    endUtc: Value(s + 1500),
    extra: Value(jsonEncode({'track': track})),
  ));
}

void main() {
  testWidgets('three runs give pace at heart rate, best efforts and zones', (tester) async {
    tester.view.physicalSize = const Size(390, 2400) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final now = DateTime(2026, 10, 19, 14);
    appNow = () => now;
    addTearDown(() => appNow = DateTime.now);
    final db = AppDatabase(NativeDatabase.memory());
    await tester.runAsync(() async {
      await _run(db, DateTime(2026, 9, 28, 7), 2.7);
      await _run(db, DateTime(2026, 10, 8, 7), 2.85);
      await _run(db, DateTime(2026, 10, 17, 7), 3.0);
    });
    final data = await tester.runAsync(() => loadRunning(db, now: now));
    expect(data!.series.length, 3, reason: "one dot per qualifying run");
    expect(data.efforts.keys, contains(1000.0));
    await tester.pumpWidget(AppScope(
      db: db,
      child: MaterialApp(theme: signalTheme(SignalColors.light), home: const RunningPage()),
    ));
    await settleWithDb(tester);
    expectClean(tester, 'running');

    expect(find.text('Pace at 140 bpm, each run'), findsOneWidget);
    expect(find.text('Faster is higher'), findsOneWidget);
    expect(find.textContaining('s/km faster'), findsOneWidget);
    expect(find.text('Best efforts'), findsOneWidget);
    expect(find.text('1 km'), findsWidgets);
    expect(find.text('Longest'), findsOneWidget);
    expect(find.textContaining('PR, '), findsWidgets);
    expect(find.text('Runs'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(db.close);
  });

  testWidgets('with no runs the hero says how to get data and the sections are hidden', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    await tester.pumpWidget(AppScope(
      db: db,
      child: MaterialApp(theme: signalTheme(SignalColors.light), home: const RunningPage()),
    ));
    await settleWithDb(tester);
    expectClean(tester, 'empty');
    expect(find.textContaining('strap on'), findsOneWidget);
    expect(find.text('Best efforts'), findsNothing);
    expect(find.text('Runs'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(db.close);
  });
}
