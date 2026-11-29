import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';
import 'package:training_os/data/tonight.dart';
import 'package:training_os/screens/today_screen.dart';

int _utc(DateTime t) => t.millisecondsSinceEpoch ~/ 1000;

TrainingSessionRow _session(DateTime start, {DateTime? end}) => TrainingSessionRow(
      id: 1,
      sport: 'lift',
      title: 'Deadlift day',
      startUtc: _utc(start),
      endUtc: end == null ? null : _utc(end),
      notes: '',
      extra: '{}',
    );

/// A plan whose wind-down falls at 21:40 on 19 October 2026: wake 07:18:20 next
/// day, 8 h need, 90 % efficiency, 15 min to fall asleep.
TonightPlan _plan() => TonightPlan(
      usualNeed: 8 * 3600,
      learned: true,
      repay: 0,
      training: 0,
      napCredit: 0,
      wake: DateTime(2026, 10, 20, 7, 18, 20),
      efficiency: 0.9,
      fallAsleep: 15 * 60,
      debt: 0,
      tomorrow: null,
      freeNights: 3,
    );

void main() {
  final plan = _plan();
  final wind = plan.windDown!;

  test('the plan used here winds down where the cases below expect', () {
    expect(wind, DateTime(2026, 10, 19, 21, 40));
  });

  test('an open session started today is live', () {
    final now = DateTime(2026, 10, 19, 18, 30);
    expect(todayMode(now, open: _session(DateTime(2026, 10, 19, 18, 0)), plan: plan), TodayMode.live);
  });

  test('30 minutes after a session, before the evening, is after', () {
    final now = DateTime(2026, 10, 19, 19, 45);
    final ended = _session(DateTime(2026, 10, 19, 18, 40), end: DateTime(2026, 10, 19, 19, 15));
    expect(todayMode(now, lastEnded: ended, plan: plan), TodayMode.after);
  });

  test('a session ended more than 2 h ago is just the day', () {
    final now = DateTime(2026, 10, 19, 16, 0);
    final ended = _session(DateTime(2026, 10, 19, 11, 0), end: DateTime(2026, 10, 19, 12, 0));
    expect(todayMode(now, lastEnded: ended, plan: plan), TodayMode.day);
  });

  test('from an hour before wind-down it is the evening, even after a session', () {
    final start = wind.subtract(const Duration(minutes: 60));
    final ended = _session(start.subtract(const Duration(hours: 1)), end: start.subtract(const Duration(minutes: 20)));
    expect(todayMode(start, plan: plan), TodayMode.evening);
    expect(todayMode(start, lastEnded: ended, plan: plan), TodayMode.evening);
    expect(todayMode(start.subtract(const Duration(minutes: 1)), plan: plan), TodayMode.day);
  });

  test('without a plan the evening starts at 21:00', () {
    expect(todayMode(DateTime(2026, 10, 19, 20, 59)), TodayMode.day);
    expect(todayMode(DateTime(2026, 10, 19, 21, 0)), TodayMode.evening);
  });

  test('waking before the usual wake time is the morning, not last night', () {
    // The plan still points at last night: its wake (07:18) is later today.
    final now = DateTime(2026, 10, 20, 6, 40);
    expect(todayMode(now, plan: plan), TodayMode.day);
    expect(todayMode(DateTime(2026, 10, 20, 1, 0), plan: plan), TodayMode.evening);
  });

  test('14:00 with nothing going on is the day', () {
    expect(todayMode(DateTime(2026, 10, 19, 14, 0), plan: plan), TodayMode.day);
  });
}
