import 'package:flutter_test/flutter_test.dart';
import 'package:training_os/data/findings.dart';

void main() {
  group('helpers', () {
    test('median, rolling mean, slope', () {
      expect(median([3, 1, 2]), 2);
      expect(median([4, 1, 2, 3]), 2.5);
      expect(median(<num?>[null]), isNull);
      expect(rollingMean([1, 2, 3, 4, 5], n: 3, min: 2), [null, 1.5, 2, 3, 4]);
      expect(slope([0, 2, 4, 6]), closeTo(2, 1e-9));
      expect(hm(80 * 60), '1 h 20 m');
      expect(hm(45 * 60), '45 min');
      expect(hm(7 * 3600), '7 h');
    });

    test('rank: attention first, at most three', () {
      const a = Finding('a', FindingTone.good), b = Finding('b', FindingTone.attention), c = Finding('c', FindingTone.change);
      expect(rankFindings([a, null, b, c, a]).map((f) => f.text), ['b', 'c', 'a']);
    });
  });

  group('last night', () {
    // Usual onset 11 h after noon (23:00), wake 19 h (07:00).
    final usual = [for (var i = 0; i < 6; i++) (660 + (i % 2) * 10, 1140)];

    test('onset 48 min late fires; 20 min does not', () {
      final f = onsetShift([...usual, (713, 1140)]);
      expect(f, isNotNull);
      expect(f!.text, 'Asleep 48 min later than usual, at 23:53.');
      expect(onsetShift([...usual, (685, 1140)]), isNull);
    });

    test('onset needs three earlier nights', () {
      expect(onsetShift([(660, 1140), (660, 1140), (760, 1140)]), isNull);
    });

    test('awake: more broken only past 10 min and half again', () {
      final f = awakeAgainstUsual([600, 660, 540, 600, 1800], 4);
      expect(f!.tone, FindingTone.change);
      expect(f.text, 'Four wake-ups, 30 min awake: more broken than usual (10 min).');
      expect(awakeAgainstUsual([600, 660, 540, 600, 900], 2), isNull);
    });

    test('deep timing', () {
      expect(deepTiming(deepFirstThird: 40 * 60, deepTotal: 60 * 60)!.tone, FindingTone.good);
      expect(deepTiming(deepFirstThird: 10 * 60, deepTotal: 60 * 60)!.tone, FindingTone.change);
      expect(deepTiming(deepFirstThird: 25 * 60, deepTotal: 60 * 60), isNull);
      expect(deepTiming(deepFirstThird: 10 * 60, deepTotal: 15 * 60), isNull);
    });

    test('nights meeting need, 15 min grace', () {
      const need = 8 * 3600.0;
      final f = nightsMeetingNeed([8 * 3600, 7.8 * 3600, 6 * 3600, 6 * 3600, 6 * 3600], need)!;
      expect(f.text, '2 of the last 5 nights met your need.');
      expect(f.tone, FindingTone.change);
    });
  });

  group('sleep need and consistency', () {
    test('need why names every part', () {
      expect(needWhy(usualSeconds: 7 * 3600, repay: 11 * 60).text,
          'Your usual 7 h, plus 11 min to repay this week: 7 h 11 m in all.');
      expect(needWhy(usualSeconds: 7 * 3600, repay: 11 * 60, training: 30 * 60, napCredit: 20 * 60).text,
          'Your usual 7 h, plus 11 min to repay this week and 30 min for today\'s Load, less 20 min you napped: 7 h 21 m in all.');
      expect(needWhy(usualSeconds: 7 * 3600).tone, FindingTone.good);
    });

    test('debt from 30 min', () {
      expect(debtBehind(debtSeconds: 20 * 60, asleepSeconds: [1, 2, 3], usualSeconds: 1), isNull);
      expect(debtBehind(debtSeconds: 80 * 60, asleepSeconds: [1, 2, 3], usualSeconds: 1)!.text,
          "You're 1 h 20 m behind over the last 3 nights.");
    });

    test('loose end needs a clear difference', () {
      expect(looseEnd(const [], onsetSdMin: 38, wakeSdMin: 12)!.text, startsWith('Bedtime is the loose end'));
      expect(looseEnd(const [], onsetSdMin: 20, wakeSdMin: 15), isNull);
    });

    test('bedtime drift over 14 nights', () {
      final drifting = [for (var i = 0; i < 14; i++) (660 + i * 2, 1140)];
      expect(bedtimeDrift(drifting)!.text, 'Your bedtime has moved 26 min later over 14 nights.');
      expect(bedtimeDrift([for (var i = 0; i < 14; i++) (660 + (i % 3), 1140)]), isNull);
    });
  });

  group('levels', () {
    final steady = [for (var i = 0; i < 20; i++) 40.0 + (i % 3)];

    test('lowest in weeks', () {
      expect(extremeIn([...steady, 30], what: 'refill')!.text, 'Lowest refill in 3 weeks.');
      expect(extremeIn([...steady, 41], what: 'refill'), isNull);
      expect(extremeIn([40, 30], what: 'refill'), isNull);
    });

    test('streak outside the normal', () {
      final f = streakOutside([...steady, 35, 34, 33], (39, 42), noun: 'mornings', low: 'low', high: 'high');
      expect(f!.text, 'Three low mornings in a row.');
      expect(f.tone, FindingTone.attention);
      expect(streakOutside([...steady, 35, 41, 33], (39, 42), noun: 'mornings', low: 'low', high: 'high'), isNull);
    });

    test('7-night average left the normal', () {
      final f = averageAgainstNormal([...steady, 30, 30, 30, 30, 30, 30, 30], (39, 42), what: 'HRV');
      expect(f!.tone, FindingTone.attention);
      expect(f.text, contains('left your normal'));
    });

    test('one low night, average still inside', () {
      final f = averageAgainstNormal([...steady, 34], (39, 42), what: 'HRV');
      expect(f!.text, 'One low night, but your 7-night average is still inside your normal.');
      // A little low is ordinary night-to-night change: no finding.
      expect(averageAgainstNormal([...steady, 37], (39, 42), what: 'HRV'), isNull);
    });

    test('swingier week', () {
      final calm = [for (var i = 0; i < 21; i++) 4.0 + (i.isEven ? 0.02 : -0.02)];
      expect(swingier([...calm, 3.5, 4.5, 3.4, 4.6, 3.5, 4.5, 3.6]), isNotNull);
      expect(swingier(calm), isNull);
    });

    test('resting heart rate up 3 bpm for 3 nights', () {
      final base = [for (var i = 0; i < 10; i++) 50.0];
      expect(risenFor([...base, 53, 54, 53], by: 3, text: 'up'), isNotNull);
      expect(risenFor([...base, 53, 52, 53], by: 3, text: 'up'), isNull);
    });

    test('HRV low first half', () {
      expect(firstHalfLow(firstHalf: 30, secondHalf: 40), isNotNull);
      expect(firstHalfLow(firstHalf: 38, secondHalf: 40), isNull);
    });

    test('small dips', () {
      expect(smallDips([12, 8, 9, 15, 7, 14, 20])!.text, 'Under the healthy 10 % dip on 3 of the last 7 nights.');
      expect(smallDips([12, 8, 15, 14, 20]), isNull);
    });
  });

  group('stress', () {
    test('tense stretch merges short gaps', () {
      const h = 3600;
      final day = DateTime(2026, 10, 19, 14).millisecondsSinceEpoch ~/ 1000;
      final f = tenseStretch([(day, day + 1800), (day + 1800 + 600, day + 2 * h)], from: day - 6 * h, to: day + 6 * h);
      expect(f!.text, 'The tense stretch was 14:00 to 16:00.');
      expect(tenseStretch([(day, day + 600)], from: day, to: day + h), isNull);
    });

    test('rank against earlier days', () {
      final e = [for (var i = 0; i < 14; i++) 60.0 + i];
      expect(stressRank(20, e)!.text, 'Calmer than 14 of your last 14 days.');
      expect(stressRank(66, e), isNull);
    });
  });
}
