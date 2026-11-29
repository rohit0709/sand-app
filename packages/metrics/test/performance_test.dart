import 'package:metrics/metrics.dart';
import 'package:test/test.dart';

LoggedSet set(DateTime at, double kg, int reps) =>
    LoggedSet(at: at, reps: reps, kg: kg);

void main() {
  final now = DateTime(2026, 10, 20);
  final from = DateTime(2026, 7, 1);

  group('liftTrend', () {
    test('rising: a new best 1.5 % up in the last 4 weeks', () {
      final sets = [
        set(DateTime(2026, 8, 1), 100, 1),
        set(DateTime(2026, 8, 15), 100, 1),
        set(DateTime(2026, 9, 1), 100, 1),
        set(DateTime(2026, 10, 10), 101.5, 1),
      ];
      final t = liftTrend(sets, from: from, to: now, now: now);
      expect(t.status, LiftStatus.rising);
      expect(t.change, closeTo(1.5, 1e-9));
    });

    test('stuck: 3 sessions in 4 weeks without a 1 % gain, weeks counted', () {
      final sets = [
        set(DateTime(2026, 7, 20), 100, 1),
        set(DateTime(2026, 9, 25), 100.5, 1),
        set(DateTime(2026, 10, 2), 100, 1),
        set(DateTime(2026, 10, 12), 100, 1),
      ];
      final t = liftTrend(sets, from: from, to: now, now: now);
      expect(t.status, LiftStatus.stuck);
      expect(t.stuckWeeks, 4);
      final old = liftTrend(
        [
          set(DateTime(2026, 7, 20), 100, 1),
          set(DateTime(2026, 9, 25), 95, 1),
          set(DateTime(2026, 10, 2), 99, 1),
          set(DateTime(2026, 10, 12), 100, 1),
        ],
        from: from,
        to: DateTime(2026, 12, 1),
        now: DateTime(2026, 11, 20),
      );
      expect(old.status, LiftStatus.steady);
    });

    test('stuck weeks grow with the time since the best', () {
      final sets = [
        set(DateTime(2026, 7, 1), 100, 1),
        set(DateTime(2026, 8, 20), 100, 1),
        set(DateTime(2026, 10, 1), 99.5, 1),
        set(DateTime(2026, 10, 8), 99.5, 1),
        set(DateTime(2026, 10, 15), 99.5, 1),
      ];
      final t = liftTrend(sets, from: from, to: now, now: now);
      expect(t.status, LiftStatus.stuck);
      expect(t.stuckWeeks, 8);
    });

    test('down: last 3 sessions 3 % under the previous best', () {
      final sets = [
        set(DateTime(2026, 8, 1), 100, 1),
        set(DateTime(2026, 9, 1), 100, 1),
        set(DateTime(2026, 10, 1), 97, 1),
        set(DateTime(2026, 10, 8), 97, 1),
        set(DateTime(2026, 10, 15), 97, 1),
      ];
      expect(
        liftTrend(sets, from: from, to: now, now: now).status,
        LiftStatus.down,
      );
    });

    test('bestAtReps picks the heaviest exact-rep set', () {
      final sets = [
        set(DateTime(2026, 9, 1), 80, 5),
        set(DateTime(2026, 9, 8), 85, 5),
        set(DateTime(2026, 9, 8), 90, 4),
        set(DateTime(2026, 9, 8), 60, 8),
      ];
      final t = liftTrend(sets, from: from, to: now, now: now);
      expect(t.bestAtReps[5]!.$1, 85);
      expect(t.bestAtReps[8]!.$1, 60);
      expect(t.bestAtReps.containsKey(4), isFalse);
    });

    test('perSession takes the best set of each day, ignoring high reps', () {
      final d = DateTime(2026, 9, 1);
      final t = liftTrend(
        [
          set(d, 100, 1),
          set(d.add(const Duration(hours: 1)), 80, 5),
          set(d, 20, 20),
        ],
        from: from,
        to: now,
        now: now,
      );
      expect(t.perSession.length, 1);
      expect(t.perSession.single.$2, closeTo(100, 1e-9));
    });
  });

  test('mainLifts: most sessions, ties to higher latest estimate', () {
    final by = {
      'a': [for (var i = 1; i <= 3; i++) set(DateTime(2026, 9, i), 50, 5)],
      'b': [for (var i = 1; i <= 3; i++) set(DateTime(2026, 9, i), 100, 5)],
      'c': [set(DateTime(2026, 9, 1), 200, 1)],
    };
    expect(mainLifts(by, from: from, to: now), ['b', 'a', 'c']);
    expect(mainLifts(by, from: from, to: now, count: 1), ['b']);
  });

  group('bjjRounds', () {
    // Three 5 min rounds, 90 s rests. HR 160 in rounds, falls 30 in the first minute of rest.
    List<Second> mat(int restAfterThird) {
      final out = <Second>[];
      var t = 1000;
      for (var r = 0; r < 3; r++) {
        for (var i = 0; i < 300; i++) {
          out.add(Second(ts: t++, hr: 160));
        }
        final rest = r == 2 ? restAfterThird : 90;
        for (var i = 0; i < rest; i++) {
          out.add(
            Second(ts: t++, hr: i < 60 ? 160 - (30 * (i + 1) ~/ 60) : 130),
          );
        }
      }
      return out;
    }

    final rounds = [(1000, 1299), (1390, 1689), (1780, 2079)];

    test('mean and the drop after rounds', () {
      final s = bjjRounds(mat(90), rounds);
      expect(s.rounds, 3);
      expect(s.meanHr, closeTo(160, 1e-9));
      expect(s.dropAfter, closeTo(30, 4));
    });

    test('a round followed by 40 s of rest is excluded', () {
      final close = [(1000, 1299), (1340, 1639)];
      final secs = [
        for (var t = 1000; t < 1640; t++)
          Second(ts: t, hr: t < 1300 || t >= 1340 ? 160 : 130),
      ];
      final s = bjjRounds(secs, close);
      // First round has another within 65 s, the second has no data after it.
      expect(s.dropAfter, isNull);
    });

    test('rounds under 180 s are skipped for meanHr', () {
      final secs = [
        for (var t = 0; t < 400; t++) Second(ts: t, hr: t < 100 ? 100 : 150),
      ];
      final s = bjjRounds(secs, [(0, 99), (100, 399)]);
      expect(s.rounds, 1);
      expect(s.meanHr, closeTo(150, 1e-9));
    });

    test('fitterOver needs both measures to move past the spread', () {
      RoundsSummary r(double hr, double drop) =>
          RoundsSummary(meanHr: hr, dropAfter: drop, rounds: 3);
      final better = [
        for (var i = 0; i < 8; i++) r(165 - i * 2.0, 20 + i * 2.0),
      ];
      expect(fitterOver(better), isTrue);
      final onlyHr = [for (var i = 0; i < 8; i++) r(165 - i * 2.0, 25)];
      expect(fitterOver(onlyHr), isFalse);
      expect(fitterOver(better.take(3).toList()), isFalse);
    });
  });

  group('running', () {
    final minutes = [
      for (var hr = 130.0; hr < 160; hr += 2) (hr, 600 - 2 * hr),
    ];

    test('pace at hr on a perfect line', () {
      expect(paceAtHr(minutes, 145), closeTo(310, 1e-9));
    });

    test('null outside the range, or with too few minutes', () {
      expect(paceAtHr(minutes, 120), isNull);
      expect(paceAtHr(minutes, 175), isNull);
      expect(paceAtHr(minutes.take(9).toList(), 140), isNull);
    });

    test('referenceHr is the median rounded to 5', () {
      expect(referenceHr([142, 144, 146, 151, 150]), 145);
      expect(referenceHr([]), isNull);
    });
  });

  group('swimming', () {
    // 16 × 100 m; the last 6 laps are 5 s faster.
    final laps = [for (var i = 0; i < 16; i++) (100.0, i < 10 ? 90 : 85)];

    test('fade is first minus last', () {
      final f = swimFade(laps)!;
      expect(f.first - f.last, closeTo(5, 1e-9));
      expect(f.first, closeTo(90, 1e-9));
    });

    test('a 400 m swim has no fade', () {
      expect(swimFade([for (var i = 0; i < 4; i++) (100.0, 90)]), isNull);
    });

    test('bests', () {
      final b = swimBests(laps);
      expect(b[100], 85);
      expect(b[400], 340);
      expect(b[1000], 870);
      expect(b[1500], 1320);
      expect(swimBests([(100.0, 90)]).containsKey(400), isFalse);
    });
  });
}
