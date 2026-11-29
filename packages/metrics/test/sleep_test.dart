import 'dart:math' as math;

import 'package:metrics/metrics.dart';
import 'package:test/test.dart';

const noon = 0; // analysis day starts at "noon" = t 0
int at(int h, [int m = 0]) => ((h - 12) % 24) * 3600 + m * 60; // clock time → seconds since noon

/// A synthetic day: active daytime, reading in bed 22:00–23:00 (still, HR 70),
/// asleep 23:00–07:00 (still, HR ~51), a still afternoon rest 15:00–16:30.
List<Second> day({bool withHr = true, int lowHrFrom = 23}) {
  final out = <Second>[];
  for (var t = 0; t < 86400; t++) {
    final asleep = t >= at(23) && t < at(7);
    final reading = t >= at(22) && t < at(23);
    final rest = t >= at(15) && t < at(16, 30);
    final still = asleep || reading || rest;
    final ax = still ? 0.10 : math.sin(t / 7);
    final ay = still ? 0.00 : math.cos(t / 5);
    final az = still ? 0.99 : math.sin(t / 11);
    int hr;
    if (asleep && t >= at(lowHrFrom)) {
      hr = 50 + (t ~/ 97) % 4; // 50–53, gentle variation
    } else if (asleep) {
      hr = (80 + 12 * math.sin(t / 90)).round(); // restless, raised
    } else if (reading) {
      hr = 70;
    } else if (rest) {
      hr = 66;
    } else {
      hr = (85 + 12 * math.sin(t / 300)).round();
    }
    out.add(Second(ts: noon + t, hr: withHr ? hr : null, ax: ax, ay: ay, az: az));
  }
  return out;
}

void main() {
  test('finds the night and trims still-but-awake reading time with heart rate', () {
    final n = detectSleep(day(), noon)!;
    expect(n.usedHeartRate, isTrue);
    expect(n.methodsAgree, isTrue);
    // Motion alone sees 22:00 (reading is still); heart rate moves it to ~23:00.
    expect(n.motionOnset, closeTo(at(22), 10 * 60));
    expect(n.onset, inInclusiveRange(at(23) - 5 * 60, at(23) + 20 * 60));
    expect(n.wake, inInclusiveRange(at(7) - 15 * 60, at(7) + 5 * 60));
    expect(n.efficiency, greaterThan(0.9));
    expect(n.confidence, greaterThan(0.8));
  });

  test('falls back to motion alone without heart rate, with lower confidence', () {
    final n = detectSleep(day(withHr: false), noon)!;
    expect(n.usedHeartRate, isFalse);
    expect(n.onset, closeTo(at(22), 10 * 60));
    expect(n.confidence, lessThan(0.7));
  });

  test('a short low-heart-rate stretch does not cut a long still night', () {
    // Still 22:00–07:00 but heart rate low only 04:00–07:00: the heart-rate
    // window covers a third of the motion window, so it does not trim it.
    final n = detectSleep(day(lowHrFrom: 4), noon)!;
    expect(n.hrOnset, isNotNull);
    expect(n.hrOnset! - n.motionOnset!, greaterThan(3 * 3600));
    expect(n.usedHeartRate, isFalse);
    expect(n.onset, n.motionOnset);
    expect(n.wake, n.motionWake);
  });

  test('the afternoon rest is not chosen over the night', () {
    final n = detectSleep(day(), noon)!;
    expect(n.onset, greaterThan(at(20)));
  });

  test('z-angle of a flat wrist facing up is +90°', () {
    expect(zAngle(const Second(ts: 0, ax: 0, ay: 0, az: 1)), closeTo(90, 1e-9));
    expect(zAngle(const Second(ts: 0, ax: 1, ay: 0, az: 0)), closeTo(0, 1e-9));
  });

  test('the strap\'s periodic 40-second gaps do not count as waking', () {
    // WHOOP 4.0: ~40 s with no motion or heart rate every ~1192 s.
    final gappy = [
      for (final x in day())
        if ((x.ts % 1192) < 40) Second(ts: x.ts) else x,
    ];
    final clean = detectSleep(day(), noon)!;
    final n = detectSleep(gappy, noon)!;
    expect(n.wakeBouts.where((b) => b.$2 - b.$1 >= 30), isEmpty);
    expect(n.asleepSeconds, closeTo(clean.asleepSeconds, 10 * 60));
  });

  test('a long gap in the data still breaks sleep', () {
    final gappy = [
      for (final x in day())
        if (x.ts >= at(3) && x.ts < at(3, 10)) Second(ts: x.ts) else x,
    ];
    final n = detectSleep(gappy, noon)!;
    expect(n.wakeBouts.any((b) => b.$1 <= at(3, 1) && b.$2 >= at(3, 9)), isTrue);
  });

  test('back to sleep 20 min after waking is still the night', () {
    // Woke at 08:40 by the detector; up 15 min; asleep again 08:55–09:37.
    const wake = 1_000_000;
    final n0 = SleepNight(onset: wake - 7 * 3600, wake: wake, asleepSeconds: 6 * 3600, usedHeartRate: true, methodsAgree: true, dataCoverage: 1);
    Second still(int t) => Second(ts: t, hr: 52, ax: 0.0, ay: 0.0, az: 1.0);
    Second up(int t) => Second(ts: t, hr: 85, ax: 0.0, ay: (t % 2) * 0.5, az: 1.0);
    final after = [
      for (var t = wake; t < wake + 15 * 60; t++) up(t),
      for (var t = wake + 15 * 60; t < wake + 57 * 60; t++) still(t),
      for (var t = wake + 57 * 60; t < wake + 120 * 60; t++) up(t),
    ];
    final n = extendForResleep(n0, after, restingHr: 50);
    expect((n.wake - wake) / 60, closeTo(57, 1));
    expect((n.asleepSeconds - n0.asleepSeconds) / 60, closeTo(42, 1));
    expect(n.wakeBouts.last.$1, wake);
    expect((n.wakeBouts.last.$2 - wake) / 60, closeTo(15, 1));
    // Up for good: unchanged.
    expect(extendForResleep(n0, [for (var t = wake; t < wake + 7200; t++) up(t)], restingHr: 50).wake, wake);
  });
}
