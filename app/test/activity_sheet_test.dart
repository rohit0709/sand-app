import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metrics/metrics.dart';
import 'package:store/store.dart';
import 'package:training_os/data/database.dart';
import 'package:training_os/data/tank.dart';
import 'package:training_os/design/signal.dart';
import 'package:training_os/screens/activity_sheet.dart';

import 'support.dart';

const _t0 = 1760000000;

LoadBout _bout({ActivityLabel? confirmed}) {
  const a = DetectedActivity(
    start: _t0, end: _t0 + 20 * 60, kind: ActivityKind.intermittent, impulse: 30,
    meanHr: 128, peakHr: 160, activeMinutes: 18, movement: 9, labelledByPhone: false,
  );
  const f = ActivityFeatures(
    minutes: 20, hour: 19, weekday: 6, hrFrac: 0.5, peakFrac: 0.7, bursts: 4, movement: 9,
    stillShare: 0.1, busyShare: 0.6, gx: 0.2, gy: 0.1, gz: 0.4, spread: 0.5, phone: {'stationary': 0.9},
    phoneLeftBehind: 0.6, placeKey: 'g:1,1',
  );
  return LoadBout(a, features: f, recognition: recognise(f), confirmed: confirmed);
}

Future<void> _open(WidgetTester tester, AppDatabase db, LoadBout b) async {
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(AppScope(
    db: db,
    child: MaterialApp(
      theme: signalTheme(SignalColors.dark),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(child: TextButton(onPressed: () => showActivitySheet(context, b), child: const Text('open'))),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await settleWithDb(tester);
}

void main() {
  testWidgets('an unknown activity asks, and one tap saves the answer with its features', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    final b = _bout();
    await _open(tester, db, b);
    expect(find.text('What was this?'), findsOneWidget);
    expect(find.text('Most likely'), findsOneWidget);
    expectClean(tester, 'sheet');

    await tester.tap(find.text('Something else'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Football').last);
    await tester.tap(find.text('Football').last);
    await settleWithDb(tester);
    expect(find.text('What was this?'), findsNothing, reason: 'the sheet closes after one tap');

    final rows = await tester.runAsync(db.allActivityLabels);
    expect(rows, hasLength(1));
    expect(rows!.single.label, 'football');
    expect(rows.single.training, isTrue);
    expect(ActivityFeatures.fromJson(jsonDecode(rows.single.features) as Map<String, Object?>).bursts, 4);
    expect(rows.single.guessed, isNotNull);
    await unmount(tester, db);
  });

  testWidgets('a confirmed activity shows its label and the training switch', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    final b = _bout(confirmed: ActivityLabel.play);
    expect(b.label, 'Active play');
    expect(b.isTraining, isFalse, reason: 'play adds to Load only');
    await _open(tester, db, b);
    expect(find.text('Counts as training'), findsOneWidget);
    expect(find.text('Adds to Load only'), findsOneWidget);
    expectClean(tester, 'confirmed sheet');
    await unmount(tester, db);
  });
}
