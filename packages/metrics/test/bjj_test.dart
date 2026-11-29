import 'package:metrics/metrics.dart';
import 'package:test/test.dart';

BjjClassSummary cls({
  double? meanHr,
  double? drop,
  int planned = 6,
  int rolled = 6,
  int roundSec = 300,
  int restSec = 60,
}) => BjjClassSummary(
  planned: planned,
  rolled: rolled,
  roundSec: roundSec,
  restSec: restSec,
  hr: RoundsSummary(meanHr: meanHr, dropAfter: drop, rounds: rolled),
);

void main() {
  group('goalTarget', () {
    test('drop: the median of the last 4 classes', () {
      final past = [
        cls(drop: 10), // older than the last 4: ignored
        cls(drop: 24),
        cls(drop: 30),
        cls(drop: 26),
        cls(drop: 28),
      ];
      expect(goalTarget(BjjGoal.drop, cls(), past), 27);
    });

    test('no target with only 3 classes', () {
      final past = [
        cls(drop: 24, meanHr: 150),
        cls(drop: 30, meanHr: 152),
        cls(drop: 26, meanHr: 148),
      ];
      for (final g in [BjjGoal.drop, BjjGoal.hr]) {
        expect(goalTarget(g, cls(), past), isNull);
      }
      expect(goalTarget(BjjGoal.rounds, cls(planned: 0), past), isNull);
    });

    test('classes without a value do not count towards the 4', () {
      final past = [cls(drop: 24), cls(), cls(drop: 30), cls(drop: 26)];
      expect(goalTarget(BjjGoal.drop, cls(), past), isNull);
    });

    test('hr ignores a class on a different plan', () {
      final today = cls(roundSec: 300, restSec: 60);
      final past = [
        cls(meanHr: 150),
        cls(meanHr: 154, roundSec: 320, restSec: 75), // within ±30 s, ±15 s
        cls(meanHr: 120, restSec: 90), // rest 30 s longer: not comparable
        cls(meanHr: 170, roundSec: 360), // round 1 min longer: not comparable
        cls(meanHr: 148),
        cls(meanHr: 156),
      ];
      expect(goalTarget(BjjGoal.hr, today, past), 152);
      // Without the last class only 3 are comparable: no target.
      expect(goalTarget(BjjGoal.hr, today, past.sublist(0, 5)), isNull);
    });

    test('rounds: the plan is the target; open counts use past classes', () {
      expect(goalTarget(BjjGoal.rounds, cls(planned: 6), []), 6);
      final past = [
        cls(rolled: 5),
        cls(rolled: 0),
        cls(rolled: 7),
        cls(rolled: 6),
        cls(rolled: 8),
      ];
      expect(goalTarget(BjjGoal.rounds, cls(planned: 0), past), 6.5);
    });
  });

  group('goalValue and goalMet', () {
    test('values come from the class summary', () {
      final c = cls(drop: 27.4, meanHr: 151, rolled: 5);
      expect(goalValue(BjjGoal.drop, c), 27.4);
      expect(goalValue(BjjGoal.hr, c), 151);
      expect(goalValue(BjjGoal.rounds, c), 5);
    });

    test('drop and rounds want more, hr wants less; ties beat it', () {
      expect(goalMet(BjjGoal.drop, 28, 27), isTrue);
      expect(goalMet(BjjGoal.drop, 26, 27), isFalse);
      expect(goalMet(BjjGoal.hr, 150, 152), isTrue);
      expect(goalMet(BjjGoal.hr, 154, 152), isFalse);
      expect(goalMet(BjjGoal.rounds, 6, 6), isTrue);
      expect(goalMet(BjjGoal.rounds, 5, 6), isFalse);
    });

    test('compared as the whole numbers shown', () {
      expect(goalMet(BjjGoal.drop, 26.6, 27.2), isTrue);
      expect(goalMet(BjjGoal.hr, 152.4, 151.6), isTrue);
    });

    test('no value or no target, no verdict', () {
      expect(goalMet(BjjGoal.drop, null, 27), isNull);
      expect(goalMet(BjjGoal.drop, 27, null), isNull);
    });
  });

  group('classEffortDefault', () {
    test('all rounds logged, weighted with the time before rounds at 3', () {
      final rounds = [
        for (var i = 0; i < 6; i++) (seconds: 300, effort: i < 3 ? 7 : 9),
      ];
      // (900·7 + 900·9 + 1800·3) / 3600 = 6.0
      expect(classEffortDefault(rounds: rounds, beforeRoundsSec: 1800), 6);
      expect(classEffortDefault(rounds: rounds, beforeRoundsSec: 0), 8);
    });

    test('rounds without an effort take the median of the logged ones', () {
      final rounds = [
        (seconds: 300, effort: 9),
        (seconds: 300, effort: 9),
        (seconds: 300, effort: null),
        (seconds: 300, effort: 4),
      ];
      // median of 9, 9, 4 is 9: (300·(9+9+9+4)) / 1200 = 7.75
      expect(classEffortDefault(rounds: rounds, beforeRoundsSec: 0), 8);
    });

    test('no efforts logged: rounds count as 7', () {
      final rounds = [for (var i = 0; i < 6; i++) (seconds: 300, effort: null)];
      // (1800·7 + 1800·3) / 3600 = 5
      expect(classEffortDefault(rounds: rounds, beforeRoundsSec: 1800), 5);
      expect(classEffortDefault(rounds: const [], beforeRoundsSec: 0), 7);
      expect(classEffortDefault(rounds: const [], beforeRoundsSec: 1200), 3);
    });
  });

  group('bjjClassSummary', () {
    test('sat-out rounds are excluded everywhere', () {
      // Three 5-min rounds with 2-min rests; the middle one sat out.
      final rounds = [
        (start: 1000, end: 1300, satOut: false),
        (start: 1420, end: 1720, satOut: true),
        (start: 1840, end: 2140, satOut: false),
      ];
      final seconds = [
        for (var t = 900; t < 2300; t++)
          Second(
            ts: t,
            hr: (t >= 1000 && t <= 1300) || (t >= 1840 && t <= 2140)
                ? 160
                : t >= 1420 && t <= 1720
                ? 100 // sitting out: this must not enter heart rate in rounds
                : 130,
          ),
      ];
      final s = bjjClassSummary(
        seconds: seconds,
        rounds: rounds,
        planned: 3,
        roundSec: 300,
        restSec: 120,
      );
      expect(s.rolled, 2);
      expect(goalValue(BjjGoal.rounds, s), 2);
      expect(
        goalMet(
          BjjGoal.rounds,
          goalValue(BjjGoal.rounds, s),
          goalTarget(BjjGoal.rounds, s, []),
        ),
        isFalse,
      );
      expect(s.hr.rounds, 2);
      expect(s.hr.meanHr, 160);
      // Both rolled rounds have a drop: the sat-out round does not block the first.
      expect(s.hr.dropAfter, 30);
    });
  });
}
