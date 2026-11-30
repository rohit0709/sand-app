import 'dart:math' as math;

import 'package:metrics/metrics.dart';
import 'package:test/test.dart';

// Expected values come from the Python calibration code
// (docs/metrics/calibration/), run on the same generated nights: the two
// implementations must agree.
const _hrv = [57.283, 50.27, 65.786, 77.758, 92.991, 71.946, 60.967, 57.53, 84.41, 105.34, 74.94, 51.427, 55.088,
  104.428, 73.642, 45.398, 68.551, 52.336, 59.81, 61.96, 58.567, 80.386, 68.905, 60.409, 77.549, 86.139, 46.42,
  65.648, 54.779, 67.034, 50.711, 70.363, 69.34, 64.872, 53.867, 63.399, 53.285, 48.0];
const _rhr = [58.674, 54.672, 61.511, 60.15, 52.007, 58.816, 54.695, 58.099, 58.131, 52.035, 57.3, 57.233, 60.886,
  54.456, 60.214, 54.703, 57.006, 55.479, 62.346, 59.705, 65.295, 59.926, 60.535, 60.522, 56.18, 57.79, 62.051,
  56.81, 58.566, 57.936, 59.828, 56.905, 57.543, 58.727, 58.309, 55.405, 60.687, 63.0];
const _rr = [12.399, 12.359, 13.483, 12.82, 12.514, 12.432, 13.211, 12.473, 12.364, 13.307, 12.402, 12.839, 12.997,
  12.777, 12.973, 13.669, 12.742, 12.37, 12.082, 12.898, 12.824, 13.133, 12.768, 12.761, 12.639, 12.74, 13.08,
  12.81, 13.05, 13.951, 13.24, 12.212, 13.867, 13.174, 12.529, 13.454, 13.009, 14.2];

NightPhysiology _night(int i) =>
    NightPhysiology(lnRmssd: math.log(_hrv[i]), restingHr: _rhr[i], breathing: _rr[i]);

void main() {
  group('morning level', () {
    final nights = [for (var i = 0; i < _hrv.length; i++) _night(i)];
    final earlier = nights.sublist(0, nights.length - 1);
    final m = morningLevel(nights.last, earlier);

    test('matches the calibration code on a rough night', () {
      expect(m.zHrv, closeTo(-1.4056, 0.01));
      expect(m.zRestingHr, closeTo(1.7296, 0.01));
      expect(m.composite, closeTo(-1.6496, 0.01));
      expect(m.score, closeTo(16.24, 0.2));
      expect(m.baselineNights, 30);
    });

    test('calibrating until 7 earlier nights exist', () {
      final early = morningLevel(nights[6], nights.sublist(0, 6));
      expect(early.score, isNull);
      expect(early.calibrating, isTrue);
      expect(morningLevel(nights[7], nights.sublist(0, 7)).score, isNotNull);
    });

    test('a usual night scores near the middle; raised breathing only lowers it', () {
      final usualLn = earlier.skip(earlier.length - 30).map((n) => n.lnRmssd!).reduce((a, b) => a + b) / 30;
      final usualRhr = earlier.skip(earlier.length - 30).map((n) => n.restingHr!).reduce((a, b) => a + b) / 30;
      final typical = morningLevel(NightPhysiology(lnRmssd: usualLn, restingHr: usualRhr, breathing: 10), earlier);
      expect(typical.score, closeTo(50, 3));
      final raised = morningLevel(NightPhysiology(lnRmssd: usualLn, restingHr: usualRhr, breathing: 16), earlier);
      expect(raised.score!, lessThan(typical.score!));
    });

    test('the curve is monotone and bounded', () {
      var last = -1.0;
      for (var z = -7.0; z <= 3; z += 0.05) {
        final s = morningScore(z);
        expect(s, greaterThanOrEqualTo(last));
        expect(s, inInclusiveRange(1, 99));
        last = s;
      }
    });
  });

  group('load', () {
    test('an hour at 150 bpm (rest 55, max 202) matches the calibration code', () {
      final hour = [for (var t = 0; t < 3600; t++) Second(ts: t, hr: 150)];
      final imp = impulse(hour, restingHr: 55, hrMax: 202);
      expect(imp, closeTo(85.83, 0.01));
      expect(loadPoints(imp), closeTo(4.09, 0.01));
    });

    test('no reading claims no load; resting heart rate costs nothing', () {
      expect(impulse([for (var t = 0; t < 600; t++) Second(ts: t)], restingHr: 55, hrMax: 202), 0);
      expect(impulse([for (var t = 0; t < 600; t++) Second(ts: t, hr: 50)], restingHr: 55, hrMax: 202), 0);
    });

    test('harder minutes cost disproportionately more', () {
      double perMin(int hr) => impulse([for (var t = 0; t < 60; t++) Second(ts: t, hr: hr)], restingHr: 55, hrMax: 202);
      expect(perMin(180) / perMin(120), greaterThan(2 * (180 - 55) / (120 - 55)));
    });

    test('seconds below 30 % of reserve add nothing; at the floor they count in full', () {
      // rest 55, max 202: the floor is 55 + 0.3 · 147 = 99.1 bpm.
      expect(impulsePerSecond(99, 55, 202), 0);
      expect(impulsePerSecond(100, 55, 202), closeTo(0.306 * 0.64 * math.exp(1.92 * 0.306) / 60, 1e-4));
    });

    test('women\'s coefficients, as Banister published them', () {
      final hour = [for (var t = 0; t < 3600; t++) Second(ts: t, hr: 150)];
      expect(impulse(hour, restingHr: 55, hrMax: 202, sex: Sex.female), closeTo(98.12, 0.01));
    });

    test('max heart rate: own history, else Tanaka; raised by a held ceiling', () {
      expect(personalHrMax(age: 25), closeTo(190.5, 1e-9));
      expect(personalHrMax(), closeTo(187, 1e-9)); // no birth year: age 30
      expect(personalHrMax(age: 25, sex: Sex.female), closeTo(184, 1e-9)); // Gulati 2010
      expect(personalHrMax(age: 25, heldCeilings: [150, 196]), 196);
      final history = [for (var i = 0; i < 19; i++) 170, 206, 203, 202];
      expect(personalHrMax(age: 25, historyMaxima: history), 202); // third-highest
      expect(personalHrMax(age: 25, historyMaxima: history.sublist(0, 19)), closeTo(190.5, 1e-9)); // too few
    });
  });

  group('forecast', () {
    test('matches the calibration code', () {
      expect(forecastTomorrow(usual: 55, thisMorning: 40, impulse: 300, sleepVsUsualHours: -0.5).expected,
          closeTo(43.40, 0.01));
      // Sleep gains are capped at +1 h, so +2 h counts as +1 h.
      expect(forecastTomorrow(usual: 60, thisMorning: 70, impulse: 50, sleepVsUsualHours: 2).expected,
          closeTo(71.96, 0.01));
    });

    test('range is the 50 % band, clamped to 0–100', () {
      final f = forecastTomorrow(usual: 55, thisMorning: 55, impulse: 0);
      expect(f.high - f.low, closeTo(2 * kForecastHalfWidth50, 0.01));
      final hard = forecastTomorrow(usual: 30, thisMorning: 10, impulse: 2000, sleepVsUsualHours: -4);
      expect(hard.expected, 0);
      expect(hard.low, 0);
    });

    test('extra sleep tonight: none on easy days, at most an hour', () {
      expect(extraSleepTonight(usual: 55, thisMorning: 55, impulse: 0), 0);
      final hard = extraSleepTonight(usual: 55, thisMorning: 55, impulse: 500);
      expect(hard, greaterThan(0));
      expect(hard, lessThanOrEqualTo(1));
    });
  });

  group('through the day', () {
    test('steady state: 16 h awake, 8 h asleep, back where it started', () {
      final wake = sleepPressureAtWake(8);
      expect(wake, closeTo(0.0929, 0.001));
      expect(sleepPressure(16, wake), closeTo(kSleepPressureAtBedtime, 0.001));
    });

    test('a usual day without training leaves about 41 % by bedtime', () {
      expect(awakeShare(16, sleepPressureAtWake(8)), closeTo(0.415, 0.002));
      expect(reserveAt(morning: 68, hoursAwake: 0, lastSleepHours: 8, loadSoFar: 0), closeTo(68, 1e-9));
      expect(reserveAt(morning: 68, hoursAwake: 16, lastSleepHours: 8, loadSoFar: 0), closeTo(28.2, 0.2));
    });

    test('load comes off on top, and a deficit can go below zero', () {
      expect(reserveAt(morning: 30, hoursAwake: 16, lastSleepHours: 6, loadSoFar: 20), lessThan(0));
    });

    test('it only ever drains while awake', () {
      var last = double.infinity;
      for (var h = 0.0; h <= 20; h += 0.5) {
        final r = reserveAt(morning: 60, hoursAwake: h, lastSleepHours: 7, loadSoFar: 0);
        expect(r, lessThanOrEqualTo(last));
        last = r;
      }
    });
  });

  group('seeded from an imported history', () {
    final nights = [for (var i = 0; i < _hrv.length; i++) _night(i)];
    NightPhysiology shifted(NightPhysiology n, double dLn, double dHr, double dBr) =>
        NightPhysiology(lnRmssd: n.lnRmssd! + dLn, restingHr: n.restingHr! + dHr, breathing: n.breathing! + dBr);

    test('scores the first own night from imported ones', () {
      final m = morningLevel(nights[30], const [], imported: nights.sublist(0, 30));
      expect(m.score, isNotNull);
      expect(m.importedNights, 30);
      // Unshifted, it is the same as having those nights as SAND's own.
      expect(m.score, closeTo(morningLevel(nights[30], nights.sublist(0, 30)).score!, 1e-9));
    });

    test('a constant offset between apps cancels once 3 own nights exist', () {
      // The other app reads HRV 10 % higher, resting HR 2 bpm lower and
      // breathing 1 /min higher than SAND on the same nights.
      final other = [for (final n in nights.sublist(0, 34)) shifted(n, math.log(1.1), -2, 1)];
      final own = nights.sublist(34, 37);
      final seeded = morningLevel(nights[37], own, imported: other);
      final truth = morningLevel(nights[37], nights.sublist(0, 37));
      expect(seeded.importedNights, 27);
      expect(seeded.baselineNights, 30);
      expect(seeded.score, closeTo(truth.score!, 6));
      // Without the shift the offset would read as a change.
      final unshifted = morningLevel(nights[37], const [], imported: [...other.sublist(7), ...own]);
      expect((unshifted.score! - truth.score!).abs(), greaterThan((seeded.score! - truth.score!).abs()));
    });

    test('own nights push imported ones out of the window', () {
      final m = morningLevel(nights[37], nights.sublist(7, 37), imported: nights.sublist(0, 7));
      expect(m.importedNights, 0);
      expect(m.score, closeTo(morningLevel(nights[37], nights.sublist(7, 37)).score!, 1e-9));
    });

    test('carries the imported nights it kept, shifted to SAND\'s level', () {
      final m = morningLevel(nights[12], nights.sublist(10, 12), imported: nights.sublist(0, 10));
      expect(m.seed, hasLength(10));
      expect(m.seed.first.restingHr, seedNights(nights.sublist(0, 10), nights.sublist(10, 12)).first.restingHr);
      expect(morningLevel(nights[37], nights.sublist(7, 37), imported: nights.sublist(0, 7)).seed, isEmpty);
    });

    test('no import changes nothing', () {
      expect(seedNights(const [], nights), isEmpty);
      final a = morningLevel(nights.last, nights.sublist(0, 37));
      final b = morningLevel(nights.last, nights.sublist(0, 37), imported: const []);
      expect(b.score, a.score);
      expect(b.importedNights, 0);
    });
  });
}
