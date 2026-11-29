import 'dart:math' as math;

import 'package:metrics/metrics.dart';
import 'package:test/test.dart';

Second _s(int t, int? hr, {double angle = 20}) {
  final a = angle * math.pi / 180;
  return Second(ts: t, hr: hr, ax: math.cos(a), ay: 0, az: math.sin(a));
}

void main() {
  const t0 = 1700000000 ~/ 60 * 60;

  test('a still, low-heart-rate hour after lunch is a nap; sitting with a raised heart rate is not', () {
    final day = [
      for (var i = 0; i < 3600; i++) _s(t0 + i, 80, angle: 20 + (i % 7) * 3.0), // up and about
      for (var i = 0; i < 2400; i++) _s(t0 + 3600 + i, 52), // 40 min nap
      for (var i = 0; i < 1800; i++) _s(t0 + 6000 + i, 85, angle: 20 + (i % 7) * 3.0),
    ];
    final naps = detectNaps(day, restingHr: 50, hrMax: 200);
    expect(naps, hasLength(1));
    expect((naps.single.$2 - naps.single.$1) / 60, closeTo(40, 3));
    final sitting = [for (var i = 0; i < 3600; i++) _s(t0 + i, 90)];
    expect(detectNaps(sitting, restingHr: 50, hrMax: 200), isEmpty);
  });

  test('a nap a few beats above the overnight rate, with a posture shift, is one nap; still sitting is not', () {
    // Resting 45, max 202: the nap runs at 62 bpm, above 10 % of reserve (61).
    final day = [
      for (var i = 0; i < 1800; i++) _s(t0 + i, 95, angle: 20 + (i % 7) * 3.0),
      for (var i = 0; i < 1800; i++) _s(t0 + 1800 + i, 62),
      // Rolls over: real shifts in a nap jump up to ~90° once and settle
      // (mean up to 6.6°/s over the minute).
      for (var i = 0; i < 180; i++) _s(t0 + 3600 + i, 70, angle: i % 60 < 5 ? 20 + i % 60 * 9.0 : 60),
      for (var i = 0; i < 2400; i++) _s(t0 + 3780 + i, 61, angle: 60),
      for (var i = 0; i < 1800; i++) _s(t0 + 6180 + i, 95, angle: 20 + (i % 7) * 3.0),
    ];
    final naps = detectNaps(day, restingHr: 45, hrMax: 202);
    expect(naps, hasLength(1));
    expect((naps.single.$2 - naps.single.$1) / 60, closeTo(73, 3));
    // Sitting still at the same heart rate, the wrist jittering 2° a second.
    final sitting = [for (var i = 0; i < 3600; i++) _s(t0 + i, 62, angle: 20 + (i % 2) * 2.0)];
    expect(detectNaps(sitting, restingHr: 45, hrMax: 202), isEmpty);
  });

  test('still minutes scattered among arm swings are not a nap; a minute moving like someone awake ends one', () {
    // 2026-10-20 21:43: 10 still minutes of 20, the rest with 50–80° swings.
    final evening = [
      for (var m = 0; m < 40; m++)
        for (var i = 0; i < 60; i++)
          _s(t0 + m * 60 + i, 75, angle: m.isEven ? 30 : 30 + (i % 10 == 0 ? 60.0 : 0)),
    ];
    expect(detectNaps(evening, restingHr: 52, hrMax: 202), isEmpty);
    // 30 still minutes, a minute of busy arm movement, 30 still minutes: two naps.
    final split = [
      for (var i = 0; i < 1800; i++) _s(t0 + i, 60),
      for (var i = 0; i < 60; i++) _s(t0 + 1800 + i, 60, angle: 20 + (i % 2) * 15.0),
      for (var i = 0; i < 1800; i++) _s(t0 + 1860 + i, 60),
    ];
    expect(detectNaps(split, restingHr: 50, hrMax: 200), hasLength(2));
  });

  test('a nap puts some of the morning back, never more than the morning', () {
    const wake = t0, at = t0 + 8 * 3600;
    final without = reserveAtWithNaps(morning: 70, wake: wake, at: at, lastSleepHours: 7, loadSoFar: 0);
    final withNap = reserveAtWithNaps(
        morning: 70, wake: wake, at: at, lastSleepHours: 7, loadSoFar: 0, naps: [(t0 + 6 * 3600, t0 + 6 * 3600 + 1800)]);
    expect(withNap, greaterThan(without));
    expect(withNap, lessThanOrEqualTo(70));
    // Without naps it equals the existing model.
    expect(without, closeTo(reserveAt(morning: 70, hoursAwake: 8, lastSleepHours: 7, loadSoFar: 0), 1e-9));
  });

  test('Load room: what keeps tomorrow at your usual', () {
    final room = loadRoom(usual: 60, thisMorning: 60, impulseSoFar: 0);
    final impulseAtRoom = room / kLoadPointsPerImpulse;
    final f = forecastTomorrow(usual: 60, thisMorning: 60, impulse: impulseAtRoom).expected;
    expect(f, closeTo(60, 1e-6));
    expect(loadRoom(usual: 60, thisMorning: 60, impulseSoFar: impulseAtRoom + 100), 0);
  });

  test('day heart rate: daytime resting rate and the highest held 15 seconds', () {
    final day = [
      for (var i = 0; i < 7200; i++) _s(t0 + i, i < 3600 ? 62 : 75),
      for (var i = 0; i < 20; i++) _s(t0 + 7200 + i, 180),
      _s(t0 + 7220, 210), // a one-second spike does not count
    ];
    final d = dayHeartRate(day, restingHr: 50, hrMax: 200)!;
    expect(d.lowest30, closeTo(62, 0.5));
    expect(d.highest, 180);
  });

  test('heart-rate recovery: the drop in the first minute after stopping', () {
    final end = t0 + 600;
    final s = [
      for (var t = t0; t < end; t++) _s(t, 170),
      for (var k = 0; k <= 200; k++) _s(end + k, (170 - 140 * (1 - math.exp(-k / 50))).round()),
    ];
    final r = heartRateRecovery(s, end)!;
    expect(r.drop, closeTo(140 * (1 - math.exp(-60 / 50)), 6));
  });

  test('heart-rate recovery, Cole 1999 worked case: peak 150, 140 a minute later is a 10-bpm drop (abnormal, ≤ 12)', () {
    final end = t0 + 600;
    final s = [for (var t = t0; t < end; t++) _s(t, 150), for (var k = 0; k <= 90; k++) _s(end + k, k < 50 ? 150 - k ~/ 5 : 140)];
    final r = heartRateRecovery(s, end)!;
    expect(r.peak, 150);
    expect(r.drop, 10);
    expect(r.drop <= kHrrAbnormalBpm, isTrue);
  });

  test('heart-rate recovery is withheld after light bouts, and when heart rate did not fall', () {
    final end = t0 + 600;
    final light = [for (var t = t0; t < end; t++) _s(t, 100), for (var k = 0; k <= 90; k++) _s(end + k, 90)];
    expect(heartRateRecovery(light, end, restingHr: 55, hrMax: 190), isNull); // peak 33 % of reserve
    expect(heartRateRecovery(light, end), isNotNull); // without the gate it is a number
    final kept = [for (var t = t0; t < end; t++) _s(t, 150), for (var k = 0; k <= 90; k++) _s(end + k, 152)];
    expect(heartRateRecovery(kept, end), isNull);
  });

  test('illness watch needs a sustained resting rise plus a second signal', () {
    final dates = [for (var d = 0; d < 40; d++) DateTime.utc(2026, 9, 1).add(Duration(days: d)).toIso8601String().substring(0, 10)];
    final rnd = math.Random(3);
    final rhr = <double?>[for (var d = 0; d < 34; d++) 52 + rnd.nextDouble() * 2, for (var d = 0; d < 6; d++) 60.0];
    final hrv = <double?>[for (var d = 0; d < 34; d++) 4.2 + rnd.nextDouble() * 0.1, for (var d = 0; d < 6; d++) 3.6];
    final br = <double?>[for (var d = 0; d < 40; d++) 15 + rnd.nextDouble() * 0.3];
    final w = illnessWatch(dates, rhr: rhr, lnHrv: hrv, breathing: br);
    expect(w.sublist(0, 30).every((n) => n.state == IllnessWatch.clear), isTrue);
    expect(w.last.state, IllnessWatch.possible);
    // Resting heart rate alone is only a watch.
    final w2 = illnessWatch(dates, rhr: rhr, lnHrv: [for (var d = 0; d < 40; d++) 4.2 + rnd.nextDouble() * 0.1], breathing: br);
    expect(w2.last.state, IllnessWatch.watch);
  });

  group('resting-rate CUSUM', () {
    test('a sustained rise of 3 SD is flagged within 2 nights; the baseline stays clear', () {
      // Baseline 50 ± 1 (MAD 1 → scale 1.48 bpm), ending on a 49 (sum 0); then 55.
      final r = <double?>[for (var d = 0; d < 28; d++) d.isEven ? 51.0 : 49.0, for (var d = 0; d < 5; d++) 55.0];
      final f = restingRateRising(r);
      expect(f.sublist(0, 28).any((x) => x), isFalse);
      // z = 5 / 1.4826 = 3.37 per night; S = 2.87, then 5.75 > 4.
      expect(f[28], isFalse);
      expect(f[29], isTrue);
    });
    test('a night back at baseline ends the episode', () {
      final r = <double?>[for (var d = 0; d < 28; d++) d.isEven ? 51.0 : 49.0, 55, 55, 50, 55];
      final f = restingRateRising(r);
      expect(f[29], isTrue);
      expect(f[30], isFalse);
      expect(f[31], isFalse);
    });
    test('under 7 nights of baseline it never flags; missing nights keep the sum', () {
      expect(restingRateRising([50, 50, 50, 70, 70, 70]).any((x) => x), isFalse);
      final r = <double?>[for (var d = 0; d < 28; d++) d.isEven ? 51.0 : 49.0, 55, 55, null];
      expect(restingRateRising(r)[30], isTrue);
    });
  });

  group('held heart-rate ceiling', () {
    // |‖a‖ − 1| = m: a vector of length 1 + m.
    Second at(int t, int hr, double m) => Second(ts: t, hr: hr, ax: 1 + m, ay: 0, az: 0);
    test('the highest rate held 15 s while moving counts, at the hold\'s lowest second', () {
      final s = [for (var t = 0; t < 120; t++) at(t0 + t, t >= 30 && t < 50 ? 181 + (t % 3) : 150, 0.08)];
      expect(activityHrCeiling(s), 181);
    });
    test('a spike shorter than the hold does not count', () {
      final s = [for (var t = 0; t < 120; t++) at(t0 + t, t >= 30 && t < 40 ? 210 : 150, 0.08)];
      expect(activityHrCeiling(s), 150);
    });
    test('held while still is not a ceiling', () {
      final s = [for (var t = 0; t < 120; t++) at(t0 + t, 180, 0.02)];
      expect(activityHrCeiling(s), isNull);
    });
    test('a gap over 2 s breaks the hold', () {
      final s = [for (var t = 0; t < 30; t++) if (t != 10) at(t0 + t * 3, 180, 0.08)];
      expect(activityHrCeiling(s), isNull);
    });
  });
}
