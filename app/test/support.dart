import 'dart:math' as math;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:model/model.dart';
import 'package:store/store.dart';
import 'package:training_os/app.dart';
import 'package:training_os/data/clock.dart';
import 'package:training_os/data/nightly.dart';

/// A synthetic day of strap data from local [noon]: active day with a
/// 40-minute workout at 18:00, still reading 22:00–23:00, sleep 23:00–07:00
/// with breathing-modulated beats. [variant] shifts sleep heart rate and
/// beat variability so nights differ.
List<StrapSample> syntheticDay(int noon, {int variant = 0}) {
  int at(int h) => ((h - 12) % 24) * 3600;
  final amp = 35 + 7 * (variant % 4);
  final sleepHr = 49 + variant % 3;
  return [
    for (var t = 0; t < 86400; t++)
      () {
        final asleep = t >= at(23) && t < at(7);
        final reading = t >= at(22) && t < at(23);
        final workout = t >= at(18) && t < at(18) + 40 * 60;
        final still = asleep || reading;
        return StrapSample(
          deviceId: 'test',
          tsEpoch: noon + t,
          hr: asleep
              ? sleepHr + (t ~/ 97) % 4
              : (reading ? 70 : (workout ? ((t % 270) < 120 ? 150 : 100) : (85 + 12 * math.sin(t / 300)).round())),
          rrMs: asleep ? [(1000 + amp * math.sin(2 * math.pi * 0.25 * t)).round()] : const [],
          accelX: still ? 0.1 : math.sin(t / 7),
          accelY: still ? 0.0 : math.cos(t / 5),
          accelZ: still ? 0.99 : math.sin(t / 11),
          layoutVersion: 24,
        );
      }(),
  ];
}

/// An in-memory database with [nights] synthetic days ending this morning,
/// analysed; the app clock pinned to 5 h after the last wake (12:00).
Future<AppDatabase> seededDb(WidgetTester tester, int nights) async {
  final db = AppDatabase(NativeDatabase.memory());
  final today = DateTime.now();
  final lastNoon = DateTime(today.year, today.month, today.day - 1, 12).millisecondsSinceEpoch ~/ 1000;
  await tester.runAsync(() async {
    for (var k = nights - 1; k >= 0; k--) {
      final noon = DateTime.fromMillisecondsSinceEpoch(lastNoon * 1000).subtract(Duration(days: k));
      await db.saveStrapBatch(syntheticDay(noon.millisecondsSinceEpoch ~/ 1000, variant: k), const []);
    }
    await updateNights(db);
  });
  appNow = () => DateTime(today.year, today.month, today.day, 12);
  addTearDown(() => appNow = DateTime.now);
  return db;
}

/// Pumps the app at [size] and waits for database reads (real time) to land.
Future<void> pumpApp(WidgetTester tester, AppDatabase db, Size size, ThemeMode mode) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  appearance.value = mode;
  // Reduce Motion on: continuous animations (the sand clock) stop, so the
  // tree can settle; also exercises that path.
  tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await tester.pumpWidget(TrainingOsApp(db: db, intro: false));
  await settleWithDb(tester);
}

Future<void> settleWithDb(WidgetTester tester) async {
  for (var i = 0; i < 30; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

/// Fails with Flutter's diagnostics when a layout error (e.g. overflow) happened.
void expectClean(WidgetTester tester, [String? where]) {
  final e = tester.takeException();
  if (e != null) { debugPrint(e is FlutterError ? e.toStringDeep() : '$e'); fail('${where ?? ''}: $e'); }
}

Future<void> unmount(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 10));
  await tester.runAsync(db.close);
}
