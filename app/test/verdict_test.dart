import 'package:flutter_test/flutter_test.dart';
import 'package:metrics/metrics.dart' show IllnessNight, IllnessWatch, MorningLevel, Regularity, SleepNeed;
import 'package:training_os/data/nightly.dart';
import 'package:training_os/data/tank.dart';
import 'package:training_os/data/tonight.dart';
import 'package:training_os/data/verdict.dart';

class _Night implements StoredNight {
  _Night({this.hrv, this.asleep = 8 * 3600, this.efficiency = 0.93, int day = 0})
      : wake = DateTime(2026, 10, 1 + day, 7).millisecondsSinceEpoch ~/ 1000;
  @override
  final int wake;
  @override
  final double? hrv;
  @override
  final int asleep;
  @override
  final double efficiency;
  @override
  bool get provisional => false;
  @override
  double? get rhr => null;
  @override
  double? get breathing => null;
  @override
  double? get skinTemp => null;
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError('${i.memberName}');
}

class _Bout implements LoadBout {
  _Bout(this.label, this.points);
  @override
  final String label;
  @override
  final double points;
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError('${i.memberName}');
}

class _Tank implements TankToday {
  _Tank({this.score = 60, this.mornings = const [], this.loadRoom, this.illness, this.bouts = const []});
  final double? score;
  @override
  final List<double?> mornings;
  @override
  List<double?> get morningsByDay => const [];
  @override
  final double? loadRoom;
  @override
  final IllnessNight? illness;
  @override
  final List<LoadBout> bouts;
  @override
  StoredNight get night => _Night(asleep: 7 * 3600 + 12 * 60, efficiency: 0.93);
  @override
  MorningLevel get morning =>
      MorningLevel(score: score, composite: null, zHrv: null, zRestingHr: null, zBreathing: null, baselineNights: 4);
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError('${i.memberName}');
}

SleepPicture picture({required double lastHrv, required int asleep, double? perf}) {
  final base = <double>[50, 52, 48, 51, 49, 50, 52];
  final nights = [
    for (var i = 0; i < base.length; i++) _Night(hrv: base[i], day: i),
    _Night(hrv: lastHrv, asleep: asleep, day: base.length),
  ];
  return SleepPicture(
    last: nights.last,
    recent: nights,
    regularity: _Reg(),
    need: SleepNeed(
        baselineNeedSeconds: 8 * 3600, debtSeconds: 0, tonightNeedSeconds: 8 * 3600, lastNightPerformance: perf, fromFreeNights: 3),
  );
}

TonightPlan plan({DateTime? wake}) => TonightPlan(
      usualNeed: 8 * 3600,
      learned: true,
      repay: 0,
      training: 0,
      napCredit: 0,
      wake: wake ?? DateTime(2026, 10, 20, 7),
      efficiency: 0.9,
      fallAsleep: 600,
      debt: 0,
      tomorrow: null,
      freeNights: 3,
    );

TodayVerdictInput input(
  TankToday? tank, {
  DateTime? now,
  bool anyNight = true,
  bool open = false,
  ({String title, double cost, String? record, DateTime end})? last,
  double? next,
  int? earlier,
  TonightPlan? p,
}) =>
    TodayVerdictInput(
      tank: tank,
      picture: null,
      plan: p,
      now: now ?? DateTime(2026, 10, 20, 9),
      anyNight: anyNight,
      sessionOpen: open,
      lastSession: last,
      nextPlannedCost: next,
      tonightEarlierMin: earlier,
    );

void main() {
  group('sleep', () {
    test('a little low HRV after a short night names both causes', () {
      final pic = picture(lastHrv: 48.5, asleep: 5 * 3600, perf: 0.6);
      final c = bodyCauses(pic);
      expect([for (final x in c) x.signal], [BodySignal.sleep, BodySignal.hrv]);
      expect(causesSentence(c), 'Slept short and your HRV is down. ');
    });

    test('never says "at its normal" while a cause exists', () {
      final pic = picture(lastHrv: 48.5, asleep: 8 * 3600, perf: 1);
      expect(bodyCauses(pic), isNotEmpty);
      final s = sleepSentence(pic, plan(), evening: false, latest: true);
      expect('${s.lead} ${s.rest}', isNot(contains('at its normal')));
      expect(s.lead, 'Your HRV is down.');
      expect(s.rest, 'An early night puts it back.');
    });

    test('a full night with nothing off says the body is at its normal', () {
      final pic = picture(lastHrv: 50.5, asleep: 8 * 3600, perf: 1);
      expect(bodyCauses(pic), isEmpty);
      expect(sleepSentence(pic, plan(), evening: false, latest: true).lead, 'A full night, and your body is at its normal.');
    });

    test('evening keeps the bedtime wording', () {
      final pic = picture(lastHrv: 50.5, asleep: 8 * 3600, perf: 1);
      final s = sleepSentence(pic, plan(), evening: true, latest: true);
      expect(s.lead, 'Rested and on schedule.');
      expect(s.rest, startsWith('Wind down from '));
    });
  });

  group('today', () {
    final mornings = <double?>[60, 62, 58, 61, 60];
    test('illness leads', () {
      final t = _Tank(illness: const IllnessNight(IllnessWatch.possible, []), mornings: mornings);
      expect(todaySentence(input(t)), 'Your body is fighting something. Rest or keep it easy.');
    });
    test('no night', () {
      expect(todaySentence(input(null)), startsWith("Last night hasn't come in yet."));
      expect(todaySentence(input(null, anyNight: false)), 'Wear the strap tonight.');
    });
    test('learning', () {
      expect(todaySentence(input(_Tank(score: null))), 'Slept 7 h 12 m, 93 % of your time in bed.');
    });
    test('session open says nothing', () {
      expect(todaySentence(input(_Tank(mornings: mornings), open: true)), '');
    });
    test('evening', () {
      final s = todaySentence(input(_Tank(mornings: mornings), now: DateTime(2026, 10, 20, 22, 30), p: plan()));
      expect(s, startsWith('Time to wind down. In bed by '));
    });
    test('after a session', () {
      final end = DateTime(2026, 10, 20, 9);
      final s = todaySentence(input(_Tank(mornings: mornings),
          now: end.add(const Duration(minutes: 30)),
          last: (title: 'Run', cost: 14, record: 'Fastest 5 km yet', end: end),
          earlier: 20));
      expect(s, 'Fastest 5 km yet. The session cost 14 pts, so tonight moves 20 min earlier.');
    });
    test('past room with a session planned', () {
      final t = _Tank(mornings: mornings, loadRoom: 0, bouts: [_Bout('Run', 20), _Bout('Walk', 3)]);
      expect(todaySentence(input(t, next: 9)),
          "Run used most of today's room. Tonight's session would take you about 9 pts past it.");
    });
    test('normal morning', () {
      expect(todaySentence(input(_Tank(score: 60, mornings: [60, 62, 58, 61, 59, 60, 63, 60], loadRoom: 18.4))),
          'A usual morning: about 18 pts of room.');
      // Under 7 earlier mornings Reserve has no usual band yet: the status
      // beside the number says Learning, so the sentence does too.
      expect(todaySentence(input(_Tank(score: 60, mornings: [60, 62, 58, 61, 60], loadRoom: 1.2))),
          'Still learning your usual: about 1 pt of room.');
      expect(todaySentence(input(_Tank(score: 75, mornings: [60, 62, 58, 61, 75], loadRoom: 30))),
          'Room for a hard day: about 30 pts of room.');
      expect(todaySentence(input(_Tank(score: 45, mornings: [60, 62, 58, 61, 45], loadRoom: 5))),
          'A lighter day suits: about 5 pts of room.');
    });
  });

  group('activity', () {
    test('heavy week', () {
      expect(
          activitySentence(hardPlanned: 5, usualHard: 3, done: 0, planned: 5, soFar: 0, usualWeek: 100, backToBack: 'Thu and Fri'),
          'A heavy week planned: 5 hard days, where you usually do 3. Thu and Fri sit back to back.');
    });
    test('plan and quiet wording', () {
      expect(activitySentence(hardPlanned: 2, usualHard: 3, done: 1, planned: 4, soFar: 5, usualWeek: 1), '1 of 4 sessions done.');
      expect(activitySentence(hardPlanned: 0, usualHard: null, done: 0, planned: 0, soFar: 0, usualWeek: null), 'A quiet week so far.');
    });
  });
}

class _Reg implements Regularity {
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError('${i.memberName}');
}
