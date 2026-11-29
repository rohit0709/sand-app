import 'dart:math' as math;

import 'package:metrics/metrics.dart';
import 'package:test/test.dart';

/// Seconds carrying one beat each, with the given RR values.
List<Second> beatsPerSecond(List<int> rr, {int start = 0, int? hr}) => [
  for (var i = 0; i < rr.length; i++) Second(ts: start + i, hr: hr ?? (60000 ~/ rr[i]), rrMs: [rr[i]]),
];

void main() {
  group('rmssd (Task Force 1996 definition)', () {
    test('matches a hand calculation', () {
      // Differences 10, −20, 15, −10, 25, −40 → mean square 508.33 → 22.546.
      final c = cleanBeats(beatsPerSecond([800, 810, 790, 805, 795, 820, 780]));
      expect(rmssdOf(c.beats), closeTo(22.546, 0.001));
    });

    test('never differences across a data gap', () {
      final s = [
        ...beatsPerSecond([800, 810, 800]),
        ...beatsPerSecond([1000, 1010, 1000], start: 60), // 57 s later
      ];
      // Within-run differences only: 10, −10, 10, −10 → RMSSD 10.
      expect(rmssdOf(cleanBeats(s).beats), closeTo(10, 1e-9));
    });
  });

  group('beat cleaning', () {
    test('drops out-of-range and spiking beats, keeps normal ones', () {
      final rr = [800, 805, 795, 800, 1400, 802, 798, 250, 801, 799, 800, 803];
      final c = cleanBeats(beatsPerSecond(rr));
      final dropped = [for (final b in c.beats) if (!b.kept) b.rrMs.round()];
      expect(dropped, [1400, 250]);
      expect(c.keptFraction, closeTo(10 / 12, 1e-9));
    });

    test('a dropped beat breaks the chain of successive differences', () {
      final c = cleanBeats(beatsPerSecond([800, 805, 795, 800, 1400, 802, 798, 801, 799, 800, 803]));
      final afterSpike = c.beats[5]; // 802 follows the dropped 1400
      expect(afterSpike.kept, isTrue);
      expect(afterSpike.continuesPrevious, isFalse);
    });

    test('200 ms arm at low HR, 20 % arm at high HR', () {
      // At ~1200 ms beats, 20 % = 240 ms > 200 ms: a 1420 ms beat (+220) is kept.
      final slow = cleanBeats(beatsPerSecond([1200, 1200, 1200, 1200, 1420, 1200, 1200, 1200]));
      expect(slow.beats[4].kept, isTrue);
      // At ~400 ms beats, 200 ms > 20 % (80): a 520 ms beat (+120) is kept by the 200 ms arm.
      final fast = cleanBeats(beatsPerSecond([400, 400, 400, 400, 520, 400, 400, 400]));
      expect(fast.beats[4].kept, isTrue);
      // ... but a 650 ms beat (+250) is dropped.
      final fast2 = cleanBeats(beatsPerSecond([400, 400, 400, 400, 650, 400, 400, 400]));
      expect(fast2.beats[4].kept, isFalse);
    });
  });

  group('nightly HRV', () {
    // A synthetic night: 4 h of beats at ~60 bpm with alternating ±15 ms
    // variation (RMSSD 30 ms by construction), one beat per second.
    List<Second> night({int seconds = 4 * 3600, int base = 1000}) => [
      for (var i = 0; i < seconds; i++)
        Second(ts: base + i, hr: 60, rrMs: [i.isEven ? 1015 : 985], ax: 0, ay: 0, az: 1),
    ];

    test('recovers the RMSSD built into the signal', () {
      final n = nightlyHrv(night(), 1000, 1000 + 4 * 3600);
      expect(n.available, isTrue);
      expect(n.rmssd, closeTo(30, 0.01));
      expect(n.lnRmssd, closeTo(math.log(30), 1e-6));
      expect(n.validWindows, 48);
      expect(n.confidence, greaterThan(0.9));
    });

    test('refuses windows with duplicated beats (coverage > 1.1)', () {
      final dup = [
        for (final s in night(seconds: 3600)) Second(ts: s.ts, hr: 60, rrMs: [...s.rrMs, ...s.rrMs]),
      ];
      final n = nightlyHrv(dup, 1000, 1000 + 3600);
      expect(n.validWindows, 0);
      expect(n.available, isFalse);
    });

    test('needs at least 30 minutes of valid windows', () {
      final n = nightlyHrv(night(seconds: 25 * 60), 1000, 1000 + 25 * 60);
      expect(n.available, isFalse);
    });
  });

  group('resting HR', () {
    test('waking base: median of the last 7 nights\' sleeping mean, nulls skipped', () {
      expect(wakingRestingHr([]), isNull);
      expect(wakingRestingHr([null, 58.0]), 58.0);
      // Oldest first: the first two of nine fall outside the 7 nights.
      expect(wakingRestingHr([90, 90, 50, 52, 54, 56, 58, null, 60, 62]), 56.0);
    });
    test('finds the lowest sustained 30 minutes, not a single dip', () {
      final s = <Second>[
        for (var i = 0; i < 3 * 3600; i++)
          Second(
            ts: i,
            // 60 bpm, a 30-min trough at 52 in the middle, and a 2-min artefact dip to 40.
            hr: (i >= 3600 && i < 5400) ? 52 : ((i >= 600 && i < 720) ? 40 : 60),
          ),
      ];
      final r = restingHr(s, 0, 3 * 3600);
      expect(r.lowest30, closeTo(52, 1e-9));
      expect(r.lowest5, closeTo(52, 1e-9)); // the 2-min dip cannot fill a 5-min window alone
      expect(r.sleepMean, lessThan(60));
    });

    test('ignores windows with too little valid data', () {
      final s = [for (var i = 0; i < 3600; i++) Second(ts: i, hr: i % 3 == 0 ? 50 : null)];
      expect(restingHr(s, 0, 3600).lowest30, isNull); // only 33 % valid
    });
  });

  group('baseline', () {
    test('7-day trend and normal range from 60 nights', () {
      final nights = <double?>[for (var i = 0; i < 30; i++) i.isEven ? 4.0 : 4.2];
      final b = baselineOf(nights);
      expect(b.rolling7, closeTo((4.2 + 4.0 + 4.2 + 4.0 + 4.2 + 4.0 + 4.2) / 7, 1e-9));
      expect(b.hasNormal, isTrue);
      expect(b.normalLow, lessThan(4.1));
      expect(b.normalHigh, greaterThan(4.1));
    });

    test('no normal range before 14 nights', () {
      expect(baselineOf([4.0, 4.1, 4.2]).hasNormal, isFalse);
    });
  });
}
