import 'package:flutter_test/flutter_test.dart';
import 'package:metrics/metrics.dart'
    show ActivityKind, DetectedActivity, NightPhysiology, kMergeGapMinutes, kOutingGapMinutes, kWalkJoinsOutingMinutes;
import 'package:training_os/data/gaps.dart';
import 'package:training_os/data/nightly.dart';
import 'package:training_os/data/tank.dart' show LoadBout, kBoutEndCertain, kRelearnNights, morningWindow;
import 'package:training_os/devices/notify/engine.dart';

class _Night implements StoredNight {
  _Night(DateTime onsetAt, DateTime wakeAt, {double? hours})
      : onset = onsetAt.millisecondsSinceEpoch ~/ 1000,
        wake = wakeAt.millisecondsSinceEpoch ~/ 1000,
        asleep = ((hours ?? wakeAt.difference(onsetAt).inMinutes / 60) * 3600).round();
  @override
  final int onset, wake, asleep;
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError('${i.memberName}');
}

Map<DateTime, int> hours(DateTime from, DateTime to, [int minutes = 60]) => {
      for (var h = from; h.isBefore(to); h = h.add(const Duration(hours: 1))) h: minutes,
    };

LoadBout _bout(DateTime start, Duration length) {
  final s = start.millisecondsSinceEpoch ~/ 1000;
  return LoadBout(DetectedActivity(
    start: s, end: s + length.inSeconds, kind: ActivityKind.continuous, impulse: 30,
    meanHr: 140, peakHr: 165, activeMinutes: length.inMinutes, movement: 9, labelledByPhone: false,
  ));
}

void main() {
  group('dayCoverage', () {
    final day = DateTime(2026, 10, 28);
    test('a whole waking day of data is measured', () {
      expect(dayCoverage(day, byHour: hours(DateTime(2026, 10, 28, 7), DateTime(2026, 10, 28, 23))), DayCoverage.measured);
    });
    test('more than 3 h missing is partial, under 2 h of data not measured', () {
      expect(dayCoverage(day, byHour: hours(DateTime(2026, 10, 28, 7), DateTime(2026, 10, 28, 19))), DayCoverage.partial);
      expect(dayCoverage(day, byHour: hours(DateTime(2026, 10, 28, 7), DateTime(2026, 10, 28, 8))), DayCoverage.notMeasured);
      expect(dayCoverage(day, byHour: const {}), DayCoverage.notMeasured);
    });
    test('early today, an hour of data is a measured day so far', () {
      expect(
          dayCoverage(day,
              byHour: hours(DateTime(2026, 10, 28, 7), DateTime(2026, 10, 28, 8)), now: DateTime(2026, 10, 28, 8)),
          DayCoverage.measured);
    });
    // The 18 Oct log: the phone heard nothing from 05:16 to 09:45 while the
    // strap recorded every second. Not downloaded is not missing.
    test('time still on the strap is not missing', () {
      final byHour = hours(DateTime(2026, 10, 28, 7), DateTime(2026, 10, 28, 8));
      final now = DateTime(2026, 10, 28, 12);
      expect(dayCoverage(day, byHour: byHour, now: now), DayCoverage.notMeasured);
      expect(dayCoverage(day, byHour: byHour, now: now, syncedTo: DateTime(2026, 10, 28, 8)), DayCoverage.measured);
      // A gap before the end of the download still counts.
      final holed = hours(DateTime(2026, 10, 28, 7), DateTime(2026, 10, 28, 8))..addAll(hours(DateTime(2026, 10, 28, 12), DateTime(2026, 10, 28, 13)));
      expect(dayCoverage(day, byHour: holed, now: DateTime(2026, 10, 28, 16), syncedTo: DateTime(2026, 10, 28, 13)), DayCoverage.partial);
    });
    test('a day with nothing downloaded yet is not measured', () {
      expect(dayCoverage(day, byHour: const {}, now: DateTime(2026, 10, 28, 12), syncedTo: DateTime(2026, 10, 27, 23)), DayCoverage.notMeasured);
      // Before the day starts there is nothing to judge.
      expect(dayCoverage(day, byHour: const {}, now: DateTime(2026, 10, 28, 6), syncedTo: DateTime(2026, 10, 27, 23)), DayCoverage.measured);
    });
  });

  group('nightCoverage', () {
    final onset = DateTime(2026, 10, 30, 23), wake = DateTime(2026, 10, 31, 7);
    test('under 2 h asleep is not measured', () {
      expect(nightCoverage(_Night(onset, wake, hours: 1.5)), DayCoverage.notMeasured);
    });
    test('a flat battery at the end cuts the night short', () {
      final n = _Night(onset, DateTime(2026, 10, 31, 5, 10));
      final g = [StrapGap(start: DateTime(2026, 10, 31, 5, 10), end: DateTime(2026, 10, 31, 9), cause: GapCause.flat)];
      expect(nightCoverage(n, gaps: g), DayCoverage.partial);
      expect(nightCut(n, g)!.until, DateTime(2026, 10, 31, 5, 10));
    });
    test('taking the strap off after waking does not', () {
      final g = [StrapGap(start: wake.add(const Duration(minutes: 5)), end: wake.add(const Duration(hours: 1)), cause: GapCause.offWrist)];
      expect(nightCoverage(_Night(onset, wake), gaps: g), DayCoverage.measured);
    });
    test('missing minutes inside the window make it partial', () {
      final cov = hours(DateTime(2026, 10, 30, 23), DateTime(2026, 10, 31, 7))..[DateTime(2026, 10, 31, 3)] = 40;
      expect(nightCoverage(_Night(onset, wake), byHour: cov), DayCoverage.partial);
    });
  });

  group('gapState', () {
    final now = DateTime(2026, 10, 28, 12);
    test('probably flat once the time left and its margin have run out', () {
      final c = StrapContact(at: DateTime(2026, 10, 26, 8, 24), pct: 3, charging: false);
      expect(gapState(now: now, contact: c, hoursLeft: 1), isA<ProbablyFlat>());
      // 1 h left + 30 min margin: at 09:30 not yet flat, and not 6 h unseen.
      expect(gapState(now: DateTime(2026, 10, 26, 9, 30), contact: c, hoursLeft: 1), isA<NoGap>());
    });
    test('the margin stays 30 min however long the time left was', () {
      final c = StrapContact(at: DateTime(2026, 10, 26, 8), pct: 80, charging: false);
      expect(probablyFlatAt(c, 40), DateTime(2026, 10, 28, 0, 30));
      expect(gapState(now: DateTime(2026, 10, 28, 0, 29), contact: c, hoursLeft: 40), isA<NotSeen>());
      expect(gapState(now: DateTime(2026, 10, 28, 0, 31), contact: c, hoursLeft: 40), isA<ProbablyFlat>());
    });
    test('no flat time while charging or before a drain is known', () {
      final c = StrapContact(at: DateTime(2026, 10, 26, 8), pct: 3);
      expect(probablyFlatAt(c, null), isNull);
      expect(probablyFlatAt(StrapContact(at: c.at, pct: 3, charging: true), 1), isNull);
    });
    test('not seen after 6 h when the battery should still last', () {
      final c = StrapContact(at: DateTime(2026, 10, 28, 5), pct: 80, charging: false);
      final s = gapState(now: now, contact: c, hoursLeft: 60);
      expect(s, isA<NotSeen>());
      expect((s as NotSeen).since, DateTime(2026, 10, 28, 5));
      expect(gapState(now: now, contact: c), isA<NotSeen>());
    });
    test('back after five days flat: five mornings missing', () {
      final back = DateTime(2026, 10, 31, 9);
      final g = [StrapGap(start: DateTime(2026, 10, 26, 8, 24), end: back, cause: GapCause.flat)];
      final last = _Night(DateTime(2026, 10, 24, 23), DateTime(2026, 10, 25, 7));
      final s = gapState(now: back.add(const Duration(minutes: 5)), contact: StrapContact(at: back, pct: 40), gaps: g, lastNight: last);
      expect(s, isA<DaysMissing>());
      expect((s as DaysMissing).days, 5);
      expect(s.cause, GapCause.flat);
      // The next morning, with a night in, the gap is no longer news.
      final next = _Night(DateTime(2026, 10, 31, 23), DateTime(2026, 11, 1, 7));
      expect(gapState(now: DateTime(2026, 11, 1, 8), contact: StrapContact(at: DateTime(2026, 11, 1, 8)), gaps: g, lastNight: next),
          isA<NoGap>());
    });
    test('off the wrist over one night', () {
      final g = [StrapGap(start: DateTime(2026, 10, 27, 22), end: DateTime(2026, 10, 28, 9), cause: GapCause.offWrist)];
      final last = _Night(DateTime(2026, 10, 26, 23), DateTime(2026, 10, 27, 7));
      expect(gapState(now: now, contact: StrapContact(at: now), gaps: g, lastNight: last), isA<OffWristLastNight>());
    });
    test('night cut short by a flat battery', () {
      final last = _Night(DateTime(2026, 10, 27, 23), DateTime(2026, 10, 28, 5, 10));
      final g = [StrapGap(start: DateTime(2026, 10, 28, 5, 10), end: DateTime(2026, 10, 28, 6, 50), cause: GapCause.flat)];
      final s = gapState(now: now, contact: StrapContact(at: now), gaps: g, lastNight: last);
      expect(s, isA<NightCutShort>());
      expect((s as NightCutShort).measuredUntil, DateTime(2026, 10, 28, 5, 10));
    });
    test('a night cut short says whether the strap confirmed flat', () {
      final last = _Night(DateTime(2026, 10, 27, 23), DateTime(2026, 10, 28, 5, 10));
      GapState cut({required bool confirmed}) => gapState(
          now: now,
          contact: StrapContact(at: now),
          gaps: [StrapGap(start: DateTime(2026, 10, 28, 5, 10), end: DateTime(2026, 10, 28, 6, 50), cause: GapCause.flat, confirmed: confirmed)],
          lastNight: last);
      expect((cut(confirmed: true) as NightCutShort).confirmed, isTrue);
      expect((cut(confirmed: false) as NightCutShort).confirmed, isFalse);
    });
    test('a flat from 05:10 past the usual wake still leaves the night, cut short', () {
      final last = _Night(DateTime(2026, 10, 27, 23), DateTime(2026, 10, 28, 5, 10));
      final g = [StrapGap(start: DateTime(2026, 10, 28, 5, 10), end: DateTime(2026, 10, 28, 11), cause: GapCause.flat)];
      expect(gapState(now: now, contact: StrapContact(at: now), gaps: g, lastNight: last), isA<NightCutShort>());
    });
    test('nothing known, no gap', () {
      expect(gapState(now: now), isA<NoGap>());
    });
  });

  group('Today and the notification engine agree', () {
    final seen = DateTime(2026, 10, 30, 8, 24);
    NotifyInputs away(DateTime now, StrapContact c, double drain, {List<BoutNews> bouts = const []}) => NotifyInputs(
          now: now,
          enabled: (_) => true,
          paired: true,
          contact: c,
          drainPerHour: drain,
          usualWake: DateTime(2026, 10, 31, 7),
          bouts: bouts,
        );
    DateTime? n3(NotifyPlan p) => p.schedule.firstWhere((s) => s.$1.id == 'N3').$2;

    for (final (pct, drain) in [(3.0, 2.0), (9.0, 2.0), (6.0, 1.5), (2.0, 4.0), (16.0, 2.5)]) {
      test('N3 fires when Today turns to probably flat ($pct % at $drain % an hour)', () {
        final c = StrapContact(at: seen, pct: pct, charging: false);
        final hoursLeft = pct / drain;
        final flat = probablyFlatAt(c, hoursLeft)!;
        // The engine rounds up to a whole minute; these contacts land on one.
        expect(n3(decide(away(seen, c, drain), NotifyMemory())), flat);
        final before = flat.subtract(const Duration(minutes: 1)), after = flat.add(const Duration(minutes: 1));
        expect(gapState(now: before, contact: c, hoursLeft: hoursLeft), isNot(isA<ProbablyFlat>()));
        expect(gapState(now: after, contact: c, hoursLeft: hoursLeft), isA<ProbablyFlat>());
      });
    }

    test('neither says flat while the strap was charging', () {
      final c = StrapContact(at: seen, pct: 3, charging: true);
      final p = decide(away(seen.add(const Duration(hours: 3)), c, 2), NotifyMemory());
      expect(p.schedule.map((s) => s.$1.id), isNot(contains('N3')));
      expect(gapState(now: seen.add(const Duration(hours: 3)), contact: c, hoursLeft: 1.5), isA<NoGap>());
    });

    test('N15 waits for the end of a bout to be certain (S7)', () {
      final c = StrapContact(at: seen, pct: 90, charging: false);
      final bout = _bout(seen, const Duration(minutes: 40));
      final news = [BoutNews(id: 'a', start: bout.start, end: bout.end, endCertainAt: bout.endCertainAt, label: 'run')];
      bool asked(DateTime now) => decide(away(now, c, 2, bouts: news), NotifyMemory()).schedule.any((s) => s.$1.id.startsWith('N15'));
      expect(asked(bout.endCertainAt.subtract(const Duration(minutes: 1))), isFalse);
      expect(asked(bout.endCertainAt), isTrue);
    });
  });

  group('off the wrist leaves no records (P7)', () {
    final onset = DateTime(2026, 10, 30, 23), wake = DateTime(2026, 10, 31, 7);
    test('an off-wrist stretch inside a night cuts it short, from the wrist events alone', () {
      final g = [StrapGap(start: DateTime(2026, 10, 31, 3), end: DateTime(2026, 10, 31, 3, 19), cause: GapCause.offWrist)];
      expect(nightCoverage(_Night(onset, wake), gaps: g), DayCoverage.partial);
      expect(nightCut(_Night(onset, wake), g)!.cause, GapCause.offWrist);
    });
    test('hours without worn minutes have no key, and count as missing', () {
      // Worn minutes only: 3 h off the wrist leaves 19:00–22:00 out of the map.
      final cov = hours(DateTime(2026, 10, 28, 7), DateTime(2026, 10, 28, 19))
        ..addAll(hours(DateTime(2026, 10, 28, 22), DateTime(2026, 10, 28, 23)));
      expect(coveredMinutes(cov, DateTime(2026, 10, 28, 7), DateTime(2026, 10, 28, 23)), 13 * 60);
      expect(dayCoverage(DateTime(2026, 10, 28), byHour: cov), DayCoverage.measured);
      cov.remove(DateTime(2026, 10, 28, 18));
      expect(dayCoverage(DateTime(2026, 10, 28), byHour: cov), DayCoverage.partial);
    });
    test('a partly worn hour counts only its worn minutes', () {
      final cov = hours(onset, wake)..[DateTime(2026, 10, 31, 3)] = 41;
      expect(nightCoverage(_Night(onset, wake), byHour: cov), DayCoverage.partial);
      cov[DateTime(2026, 10, 31, 3)] = 50;
      expect(nightCoverage(_Night(onset, wake), byHour: cov), DayCoverage.measured);
    });
  });

  group('LoadBout.endCertainAt (S7)', () {
    test('is 15 min after the end', () {
      final b = _bout(DateTime(2026, 10, 30, 7), const Duration(minutes: 40));
      expect(b.endCertainAt, DateTime(2026, 10, 30, 7, 55));
    });
    test('outlasts every window that can still extend a bout', () {
      for (final minutes in [kMergeGapMinutes, kOutingGapMinutes, kWalkJoinsOutingMinutes]) {
        expect(kBoutEndCertain.inMinutes, greaterThanOrEqualTo(minutes));
      }
    });
  });

  group('baselines over calendar days (S1)', () {
    _Night on(int day) => _Night(DateTime(2026, 8, day, 23), DateTime(2026, 8, day + 1, 7));
    test('missing days are empty, not skipped', () {
      final nights = [on(1), on(2), on(6)];
      expect(nightsByDay(nights, (n) => 1.0, days: 6), [1.0, 1.0, null, null, null, 1.0]);
    });
    const p = NightPhysiology(lnRmssd: 4, restingHr: 55);
    test('a long absence re-learns until 14 measured nights in 60 days', () {
      // 10 nights in early August, nothing until 1 Oct, then 5 nights.
      final nights = [for (var d = 1; d <= 10; d++) on(d), for (var d = 0; d < 5; d++) _Night(DateTime(2026, 10, d + 1, 23), DateTime(2026, 10, d + 2, 7))];
      final phys = [for (final _ in nights) p];
      final w = morningWindow(nights, phys, nights.length - 1);
      expect(w.toGo, isNotNull);
      expect(w.earlier.length, lessThan(kRelearnNights));
      // A new person's first nights are learning, not re-learning.
      expect(morningWindow(nights, phys, 9).toGo, isNull);
    });
  });

  group('notCounted', () {
    final from = DateTime(2026, 10, 31, 7), to = DateTime(2026, 10, 31, 12);
    int at(int h, [int m = 0]) => DateTime(2026, 10, 31, h, m).millisecondsSinceEpoch ~/ 1000;

    test('no data: the whole span', () {
      final n = notCounted(const [], from, to, const []);
      expect(n.single.start, from);
      expect(n.single.end, to);
      expect(n.single.cause, isNull);
    });
    test('a short dropout stays invisible; 30 min shows, with its cause', () {
      final g = [StrapGap(start: DateTime(2026, 10, 31, 9, 10), end: DateTime(2026, 10, 31, 10, 40), cause: GapCause.offWrist)];
      final n = notCounted([at(7), at(7, 29), at(9, 10), at(10, 40), at(11), at(11, 25), at(11, 50)], from, to, g);
      expect(n, hasLength(2));
      expect(n[0].end, DateTime(2026, 10, 31, 9, 10));
      expect(n[0].cause, isNull);
      expect(n[1].start, DateTime(2026, 10, 31, 9, 10));
      expect(n[1].cause, GapCause.offWrist);
    });
    test('silence up to now counts', () {
      final n = notCounted([at(7), at(10)], from, to, const []);
      expect(n.last.start, DateTime(2026, 10, 31, 10));
      expect(n.last.end, to);
    });
  });
}
