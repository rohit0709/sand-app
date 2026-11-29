import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:model/model.dart';
import 'package:store/store.dart';
import 'package:training_os/data/clock.dart';
import 'package:training_os/data/database.dart';
import 'package:training_os/design/signal.dart';
import 'package:training_os/screens/performance/bjj_page.dart';

import 'support.dart';

void main() {
  test('time with no phase marks: rounds are sparring, the rest drilling', () {
    final m = matSplit(0, 3600, {
      'rounds': [
        {'start': 600, 'end': 900},
        {'start': 1200, 'end': 1500},
      ],
    });
    expect(m['Sparring'], 600);
    expect(m['Drilling'], 3000);
    final p = matSplit(0, 3600, {
      'phases': [
        {'name': 'Warm-up', 'at': 0},
        {'name': 'Drilling', 'at': 600},
        {'name': 'Open mat', 'at': 2400},
      ],
    });
    expect(p['Drilling'], 2400);
    expect(p['Open mat'], 1200);
  });

  testWidgets('BJJ page shows mat time, the gas tank, tags and hardest sessions', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    final now = DateTime(2026, 10, 19, 14);
    appNow = () => now;
    addTearDown(() => appNow = DateTime.now);
    await tester.runAsync(() async {
      for (var k = 0; k < 5; k++) {
        final start = DateTime(2026, 10, 17 - k * 7, 18).millisecondsSinceEpoch ~/ 1000;
        final rounds = [for (var r = 0; r < 3; r++) {'n': r + 1, 'start': start + 600 + r * 600, 'end': start + 600 + r * 600 + 300}];
        await db.startTrainingSession(TrainingSessionsCompanion.insert(
          sport: 'bjj',
          title: 'Evening class',
          startUtc: start,
          endUtc: Value(start + 3600),
          extra: Value(jsonEncode({
            'rounds': rounds,
            'techniques': [
              {'name': 'Knee cut', 'tag': 'Passing'},
              {'name': 'Closed guard', 'tag': 'Guard'},
              if (k < 3) {'name': 'Armbar', 'tag': 'Guard'},
            ],
          })),
        ));
        await db.saveStrapBatch([
          for (var t = 0; t < 3700; t++)
            StrapSample(
              deviceId: 'test',
              tsEpoch: start + t,
              hr: rounds.any((r) => t + start >= (r['start'] as int) && t + start <= (r['end'] as int)) ? 150 - k : 95,
              rrMs: const [],
              accelX: 0,
              accelY: 0,
              accelZ: 1,
              layoutVersion: 24,
            ),
        ], const []);
      }
    });
    tester.view.physicalSize = const Size(390, 2600) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(AppScope(db: db, child: MaterialApp(theme: signalTheme(SignalColors.dark), home: const BjjPage())));
    await settleWithDb(tester);
    expectClean(tester);
    expect(find.textContaining('5.0', findRichText: true), findsWidgets, reason: 'five one-hour classes');
    expect(find.text('Mat time per week'), findsOneWidget);
    expect(find.text('Heart rate in rounds'), findsOneWidget);
    expect(find.text('Drop in the minute after'), findsOneWidget);
    expect(find.text('Guard'), findsOneWidget);
    expect(find.text('Passing'), findsOneWidget);
    expect(find.text('Your hardest sessions'), findsOneWidget);
    expect(find.textContaining('3 rounds · peak'), findsWidgets);
    await db.close();
  });

  testWidgets('BJJ page without sessions explains each part in one line', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    appNow = () => DateTime(2026, 10, 19, 14);
    addTearDown(() => appNow = DateTime.now);
    tester.view.physicalSize = const Size(390, 2600) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(AppScope(db: db, child: MaterialApp(theme: signalTheme(SignalColors.dark), home: const BjjPage())));
    await settleWithDb(tester);
    expectClean(tester);
    expect(find.text('Log rounds in your BJJ sessions to see this.'), findsOneWidget);
    await db.close();
  });
}
