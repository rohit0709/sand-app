import 'package:metrics/metrics.dart';
import 'package:test/test.dart';

void main() {
  test('e1RM: Epley, 1 rep is the weight, unreliable above 12', () {
    expect(e1rm(100, 1), 100);
    expect(e1rm(100, 5), closeTo(116.67, 0.01));
    expect(e1rm(100, 15), isNull);
  });

  test('records and PRs', () {
    final d = DateTime(2026, 10, 1);
    final sets = [
      LoggedSet(at: d, reps: 5, kg: 100),
      LoggedSet(at: d.add(const Duration(days: 3)), reps: 3, kg: 110),
    ];
    final r = recordsOf(sets);
    expect(r.repMax[5]!.$1, 100);
    expect(r.bestE1rm, closeTo(121, 0.01));
    expect(isPr(LoggedSet(at: d, reps: 5, kg: 102.5), sets), isTrue); // rep PR at 5
    expect(isPr(LoggedSet(at: d, reps: 5, kg: 95), sets), isFalse);
    expect(isPr(LoggedSet(at: d, reps: 5, kg: 100), const []), isFalse); // first ever is not a PR
  });

  test('progression: +2.5 kg every 2 completed sessions, deload every 4th', () {
    const base = Target(kind: TargetKind.sets, sets: 3, reps: 5, kg: 100);
    const p = Progression(what: ProgressWhat.kg, step: 2.5, everySessions: 2, deloadEvery: 4);
    expect(targetFor(base, p, done: 0, completed: 0).kg, 100);
    expect(targetFor(base, p, done: 2, completed: 2).kg, 102.5);
    expect(targetFor(base, p, done: 2, completed: 1).kg, 100); // missed one: no step
    expect(targetFor(base, p, done: 3, completed: 3).kg, closeTo(61.5, 0.01)); // 4th session: 60 % of 102.5
  });

  test('schedules: weekdays, every N days, per week', () {
    final start = DateTime(2026, 10, 5); // Monday
    const mwf = Schedule(kind: ScheduleKind.weekdays, days: [1, 3, 5]);
    expect(dueOn(mwf, DateTime(2026, 10, 7), start: start), isTrue);
    expect(dueOn(mwf, DateTime(2026, 10, 8), start: start), isFalse);
    expect(dueOn(mwf, DateTime(2026, 10, 4), start: start), isFalse); // before start

    const every3 = Schedule(kind: ScheduleKind.everyNDays, n: 3);
    expect(dueOn(every3, DateTime(2026, 10, 8), start: start), isTrue);
    expect(dueOn(every3, DateTime(2026, 10, 9), start: start, doneOn: [DateTime(2026, 10, 8)]), isFalse);
    expect(dueOn(every3, DateTime(2026, 10, 11), start: start, doneOn: [DateTime(2026, 10, 8)]), isTrue);

    const twice = Schedule(kind: ScheduleKind.perWeek, times: 2);
    final done = [DateTime(2026, 10, 6), DateTime(2026, 10, 8)];
    expect(dueOn(twice, DateTime(2026, 10, 7), start: start, doneOn: [DateTime(2026, 10, 6)]), isTrue);
    expect(dueOn(twice, DateTime(2026, 10, 9), start: start, doneOn: done), isFalse);
    expect(dueOn(twice, DateTime(2026, 10, 12), start: start, doneOn: done), isTrue); // new week
  });

  test('plates, warm-ups, sets per muscle, session load', () {
    expect(platesPerSide(100), [25, 15]);
    expect(platesPerSide(101), isNull);
    final w = warmups(100);
    expect(w.first, (20.0, 10));
    expect(w.last.$1, 80);
    final m = setsPerMuscle(['bench', 'bench', 'row'], {
      'bench': (['chest'], ['triceps']),
      'row': (['middle back'], ['biceps']),
    });
    expect(m['chest'], 2);
    expect(m['triceps'], 1);
    expect(sessionLoad(7, 60), 420);
  });

  test('targets describe ranges, per side, holds and cues as the plan writes them', () {
    expect(const Target(kind: TargetKind.sets, sets: 4, reps: 5, rpe: 7, cue: 'RPE 7').describe(), '4 × 5, RPE 7');
    expect(const Target(kind: TargetKind.sets, sets: 3, reps: 8, repsHigh: 10, per: 'side').describe(), '3 × 8–10 / side');
    expect(const Target(kind: TargetKind.sets, sets: 4, seconds: 20, secondsHigh: 30, cue: 'Chest to wall').describe(), '4 × 20–30 s, Chest to wall');
    expect(const Target(kind: TargetKind.time, seconds: 1800, secondsHigh: 2400).describe(), '30–40 min');
    expect(const Target(kind: TargetKind.distance, meters: 5000).describe(), '5 km');
    final j = const Target(kind: TargetKind.sets, sets: 3, reps: 8, repsHigh: 10, per: 'leg', cue: 'RPE 7-8').toJson();
    expect(Target.fromJson(j).describe(), '3 × 8–10 / leg, RPE 7-8');
  });
}
