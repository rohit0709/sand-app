import 'dart:math' as math;

import 'package:metrics/metrics.dart';
import 'package:test/test.dart';

int at(int h, [int m = 0]) => ((h - 12) % 24) * 3600 + m * 60;

/// Day with: active daytime (HR ~85), a still nap 14:00–14:45 at HR 50,
/// reading in bed 22:00–23:00, sleep 23:00–07:00 with breathing-modulated
/// beats (15 breaths/min) and a 10-min awakening at 03:00.
List<Second> day() {
  final out = <Second>[];
  for (var t = 0; t < 86400; t++) {
    final asleep = t >= at(23) && t < at(7) && !(t >= at(3) && t < at(3, 10));
    final awakeAt3 = t >= at(3) && t < at(3, 10);
    final reading = t >= at(22) && t < at(23);
    final nap = t >= at(14) && t < at(14, 45);
    final still = asleep || reading || nap;
    final ax = still ? 0.10 : math.sin(t / 7);
    final ay = still ? 0.00 : math.cos(t / 5);
    final az = still ? 0.99 : math.sin(t / 11);
    int hr;
    List<int> rr = const [];
    if (asleep) {
      hr = 50 + (t ~/ 97) % 4;
      // One beat per second, modulated by breathing at 0.25 Hz (15 br/min).
      rr = [(1000 + 45 * math.sin(2 * math.pi * 0.25 * t)).round()];
    } else if (awakeAt3) {
      hr = 75;
    } else if (reading) {
      hr = 70;
    } else if (nap) {
      hr = 50;
    } else {
      hr = (85 + 12 * math.sin(t / 300)).round();
    }
    out.add(Second(ts: t, hr: hr, rrMs: rr, ax: ax, ay: ay, az: az));
  }
  return out;
}

void main() {
  group('Sleep Regularity Index (Phillips 2017)', () {
    // One day of minutes, noon to noon, asleep from [from] to [to] minutes in.
    List<bool> day(int from, int to) => [for (var m = 0; m < 1440; m++) m >= from && m < to];
    test('identical days score 100, exactly reversed days −100', () {
      expect(sleepRegularityIndex([...day(660, 1140), ...day(660, 1140), ...day(660, 1140)], 1440), 100);
      expect(sleepRegularityIndex([...day(0, 720), ...day(720, 1440)], 1440), -100);
    });
    test('8 h asleep, 2 h later every other day: 4 h of 24 differ, so 200 · 20/24 − 100 = 66.7', () {
      final v = [for (var d = 0; d < 7; d++) ...(d.isEven ? day(660, 1140) : day(780, 1260))];
      expect(sleepRegularityIndex(v, 1440), closeTo(200 * 20 / 24 - 100, 1e-9));
    });
    test('needs two days', () {
      expect(sleepRegularityIndex(day(660, 1140), 1440), isNull);
    });
  });

  final seconds = day();
  final night = detectSleep(seconds, 0)!;
  final d = sleepDetails(night, seconds);

  test('counts the 10-minute awakening, ignores none of it', () {
    expect(d.awakenings, 1);
    expect(d.longestAwakeningSeconds, inInclusiveRange(9 * 60, 11 * 60));
  });

  test('estimates time lying still before sleep from heart rate', () {
    expect(d.stillBeforeSleepSeconds, inInclusiveRange(45 * 60, 75 * 60));
  });

  test('finds the afternoon nap and nothing else', () {
    expect(night.naps, hasLength(1));
    expect(night.naps.single.$1, closeTo(at(14), 5 * 60));
    expect(night.naps.single.$2 - night.naps.single.$1, inInclusiveRange(35 * 60, 50 * 60));
  });

  test('heart-rate dip: night well below day', () {
    expect(d.hrDipPct, greaterThan(30));
    expect(d.hrDipBand, 'dipper');
  });

  test('recovers the 15 breaths/min built into the beat intervals', () {
    expect(d.breathingRate, closeTo(15, 1.0));
    expect(d.breathingConfidence, greaterThan(0.5));
  });

  group('multi-night', () {
    NightSummary n(int i, {int asleepH = 7, bool free = false, int shiftMin = 0}) => NightSummary(
      dayStart: i * 86400,
      onset: i * 86400 + at(23) + shiftMin * 60,
      wake: i * 86400 + at(7) + shiftMin * 60,
      asleepSeconds: asleepH * 3600,
      free: free,
    );

    test('identical nights are perfectly regular', () {
      final r = regularity([for (var i = 0; i < 7; i++) n(i)]);
      expect(r.sri, closeTo(100, 1e-6));
      expect(r.onsetSdMin, closeTo(0, 1e-9));
    });

    test('shifting bedtimes lowers regularity', () {
      final r = regularity([for (var i = 0; i < 7; i++) n(i, shiftMin: i.isEven ? 0 : 120)]);
      expect(r.sri, lessThan(80));
      expect(r.onsetSdMin, greaterThan(50));
    });

    test('need from free nights, debt from the last week', () {
      final nights = [
        for (var i = 0; i < 28; i++)
          (i % 7 == 5 || i % 7 == 6) ? n(i, asleepH: 8, free: true) : n(i, asleepH: 7),
      ];
      final s = sleepNeed(nights);
      expect(s.fromFreeNights, 8);
      expect(s.baselineNeedSeconds, 8 * 3600);
      // Last 7 nights: 5 weeknights 1 h short, 2 free nights on target → 5 h debt.
      expect(s.debtSeconds, 5 * 3600);
      expect(s.tonightNeedSeconds, closeTo(8 * 3600 + 5 * 3600 / 7, 1));
    });

    test('no need estimate before $kMinFreeNights free nights', () {
      expect(sleepNeed([for (var i = 0; i < kMinFreeNights - 1; i++) n(i, free: true)]).baselineNeedSeconds, isNull);
      expect(sleepNeed([for (var i = 0; i < kMinFreeNights; i++) n(i, free: true)]).baselineNeedSeconds, 7 * 3600);
    });

    // The owner's nights before 31 Oct 2026: three free nights, the last a
    // 10.35 h recovery night after the strap ran flat. The old rule took their
    // p75 (10.35 h) as the need and added a seventh of 8 h of debt against it,
    // which Today showed as "14 h 12 m of sleep, in bed by 17:17".
    NightSummary h(int i, double hours) => NightSummary(
          dayStart: i * 86400, onset: i * 86400, wake: i * 86400 + (hours * 3600).round(),
          asleepSeconds: (hours * 3600).round(), free: true);

    test('three free nights of 5.78, 6.94 and 10.35 h do not set a need', () {
      final s = sleepNeed([h(0, 5.78), h(1, 6.94), h(2, 10.35)]);
      expect(s.baselineNeedSeconds, isNull);
      expect(s.tonightNeedSeconds, isNull);
      expect(s.fromFreeNights, 3);
    });

    test('a learned need stays inside 6–10 h and repays at most 1 h a night', () {
      final long = sleepNeed([for (var i = 0; i < 8; i++) h(i, 11.5)]);
      expect(long.baselineNeedSeconds, kMaxNeedSeconds);
      final short = sleepNeed([for (var i = 0; i < 8; i++) h(i, 4)]);
      expect(short.baselineNeedSeconds, kMinNeedSeconds);
      // Seven free nights of 8 h, then a week of 3 h nights: 35 h short.
      final debt = sleepNeed([
        for (var i = 0; i < 8; i++) h(i, 8),
        for (var i = 8; i < 15; i++) NightSummary(dayStart: i * 86400, onset: i * 86400, wake: i * 86400 + 3 * 3600, asleepSeconds: 3 * 3600),
      ]);
      expect(debt.debtSeconds, 35 * 3600);
      expect(debt.tonightNeedSeconds, 8 * 3600 + kMaxRepaySeconds);
    });
  });
}
