import 'package:flutter_test/flutter_test.dart';
import 'package:metrics/metrics.dart' show ActivityKind, DetectedActivity;
import 'package:store/store.dart';
import 'package:training_os/data/add_suggestion.dart';
import 'package:training_os/data/tank.dart' show LoadBout;
import 'package:training_os/data/today_data.dart' show AppTab;
import 'package:training_os/data/training.dart';

int _utc(DateTime t) => t.millisecondsSinceEpoch ~/ 1000;

final _now = DateTime(2026, 10, 19, 17, 30);

TrainingSessionRow _session(DateTime start, {DateTime? end}) => TrainingSessionRow(
      id: 1,
      sport: 'lift',
      title: 'Upper A',
      startUtc: _utc(start),
      endUtc: end == null ? null : _utc(end),
      notes: '',
      extra: '{}',
    );

DueSession _due({String? at, bool done = false, bool later = false}) => DueSession(
      program: const ProgramRow(id: 1, name: 'P', goal: '', startDay: '2026-10-01', active: true, fixed: false, createdAtUtc: 0, notes: ''),
      session: PlannedSessionRow(
        id: 7,
        programId: 1,
        name: 'Upper A',
        sport: 'lift',
        schedule: at == null ? '{"kind":"weekdays","days":[1]}' : '{"kind":"weekdays","days":[1],"at":"$at"}',
        position: 0,
      ),
      doneToday: done ? _session(_now) : null,
      later: later,
    );

LoadBout _bout(DateTime start, Duration length) {
  final s = _utc(start);
  return LoadBout(DetectedActivity(
    start: s, end: s + length.inSeconds, kind: ActivityKind.continuous, impulse: 30,
    meanHr: 140, peakHr: 165, activeMinutes: length.inMinutes, movement: 9, labelledByPhone: false,
  ));
}

StrapGap _gap(DateTime a, DateTime b, {GapCause cause = GapCause.flat, bool confirmed = true}) =>
    StrapGap(start: a, end: b, cause: cause, confirmed: confirmed);

WeightRow _weigh(DateTime at, double kg, {bool carried = false}) => WeightRow(id: 1, atUtc: _utc(at), kg: kg, carried: carried);

void main() {
  test('rule 1: an open session leads, with how long it has run', () {
    final s = addSuggestion(
      now: _now,
      open: _session(_now.subtract(const Duration(minutes: 24))),
      due: [_due(at: '18:00')],
    )!;
    expect(s.rule, AddRule.openSession);
    expect(s.title, 'Back to Upper A · 24 min');
    expect(s.action, 'Open');
  });

  test('rule 2: an activity that ended and is not confirmed, once its end is certain', () {
    final done = _bout(_now.subtract(const Duration(hours: 2)), const Duration(minutes: 45));
    final s = addSuggestion(now: _now, bouts: [done], due: [_due(at: '18:00')])!;
    expect(s.rule, AddRule.confirmActivity);
    expect(s.title, 'Confirm a 45 min activity · ${ptsWord(done.points.round())}');
    final fresh = _bout(_now.subtract(const Duration(minutes: 50)), const Duration(minutes: 45));
    expect(addSuggestion(now: _now, bouts: [fresh])?.rule, isNull);
  });

  test('rule 3: a planned session from 2 h before its time, until it is done', () {
    expect(addSuggestion(now: _now, due: [_due(at: '18:00')])!.title, 'Upper A · 18:00');
    expect(addSuggestion(now: _now, due: [_due(at: '19:45')])?.rule, isNull);
    expect(addSuggestion(now: _now, due: [_due(at: '18:00', done: true)]), isNull);
    expect(addSuggestion(now: _now, due: [_due(at: '07:00')])!.rule, AddRule.plannedDue, reason: 'still not done');
    expect(addSuggestion(now: _now, due: [_due()])!.title, 'Upper A', reason: 'untimed, before wind-down');
    expect(addSuggestion(now: DateTime(2026, 10, 19, 22), due: [_due()], windDown: DateTime(2026, 10, 19, 21, 30), noteToday: true), isNull);
    expect(addSuggestion(now: _now, due: [_due(at: '18:00')], detailOf: (_) => '6 exercises')!.detail, '6 exercises');
  });

  test('rule 5: a flat or off-wrist gap over 30 min with no session in it', () {
    final at = DateTime(2026, 10, 19, 10, 20);
    final end = DateTime(2026, 10, 19, 13, 5);
    final s = addSuggestion(now: _now, gaps: [_gap(at, end)])!;
    expect(s.rule, AddRule.flatGap);
    expect(s.title, 'While your strap was flat');
    expect(s.detail, '10:20–13:05. Add what you did.');
    expect(addSuggestion(now: _now, gaps: [_gap(at, end, confirmed: false)])!.title, 'While your strap wasn\'t recording');
    expect(addSuggestion(now: _now, gaps: [_gap(at, end, cause: GapCause.offWrist)])!.title, 'While your strap was off your wrist');
    expect(addSuggestion(now: _now, gaps: [_gap(at, at.add(const Duration(minutes: 25)))]), isNull);
    expect(addSuggestion(now: _now, gaps: [_gap(at, end)], sessions: [_session(DateTime(2026, 10, 19, 11), end: DateTime(2026, 10, 19, 12))]), isNull);
  });

  test('rule 4: within 3 h of waking, a weigh-in in the last 14 days and none today', () {
    final wake = DateTime(2026, 10, 19, 7);
    final tue = DateTime(2026, 10, 13, 7, 30);
    final s = addSuggestion(now: DateTime(2026, 10, 19, 8, 30), wake: wake, weights: [_weigh(tue, 76.4)])!;
    expect(s.rule, AddRule.morningWeight);
    expect(s.title, 'Morning weight');
    expect(s.detail, 'Last 76.4 kg on Tue');
    expect(s.action, 'Log');
    final today = _weigh(DateTime(2026, 10, 19, 7, 40), 76.2);
    expect(addSuggestion(now: DateTime(2026, 10, 19, 8, 30), wake: wake, weights: [_weigh(DateTime(2026, 10, 13, 7, 30), 76.4), today]), isNull, reason: 'weighed today');
    expect(addSuggestion(now: DateTime(2026, 10, 19, 10, 30), wake: wake, weights: [_weigh(tue, 76.4)]), isNull, reason: 'past 3 h');
    expect(addSuggestion(now: DateTime(2026, 10, 19, 8, 30), wake: wake, weights: [_weigh(DateTime(2026, 10, 1, 8), 76.4)]), isNull, reason: 'older than 14 days');
    expect(addSuggestion(now: DateTime(2026, 10, 19, 8, 30), wake: wake, weights: [_weigh(tue, 76.4, carried: true)]), isNull, reason: 'a carried row is not a weigh-in');
    expect(addSuggestion(now: DateTime(2026, 10, 19, 8, 30), weights: [_weigh(tue, 76.4)]), isNull, reason: 'no night, no wake');
    expect(weightLine(_weigh(tue, 76.4)), '76.4 kg · Tue');
    expect(weightLine(_weigh(tue, 76.4, carried: true)), '76.4 kg');
  });

  test('rule 6: from wind-down − 90 min with no note today; Sleep leads with last night before 12:00', () {
    final wind = DateTime(2026, 10, 19, 21, 36);
    expect(addSuggestion(now: DateTime(2026, 10, 19, 20, 5), windDown: wind), isNull, reason: 'before wind-down − 90 min');
    final s = addSuggestion(now: DateTime(2026, 10, 19, 20, 10), windDown: wind)!;
    expect(s.rule, AddRule.dayNote);
    expect(s.title, 'A note on today');
    expect(s.noteFor, NoteFor.day);
    expect(addSuggestion(now: DateTime(2026, 10, 19, 20, 10), windDown: wind, noteToday: true), isNull);
    final night = addSuggestion(now: DateTime(2026, 10, 19, 9), from: AppTab.sleep)!;
    expect(night.title, 'A note on last night');
    expect(night.noteFor, NoteFor.night);
    expect(addSuggestion(now: DateTime(2026, 10, 19, 9), from: AppTab.sleep, noteLastNight: true), isNull);
    expect(addSuggestion(now: DateTime(2026, 10, 19, 9)), isNull, reason: 'only Sleep asks about last night');
    expect(noteLine({'Late coffee', 'Alcohol'}, ''), 'Alcohol, late coffee');
    expect(noteLine({}, ' tired '), 'tired');
    expect(noteLine({}, ''), isNull);
  });

  test('none: nothing applies', () {
    expect(addSuggestion(now: _now), isNull);
  });

  test('the earlier rule wins, and Activity keeps to rules 1, 2, 3 and 5', () {
    final gap = _gap(DateTime(2026, 10, 19, 10), DateTime(2026, 10, 19, 12));
    expect(addSuggestion(now: _now, gaps: [gap], due: [_due(at: '18:00')])!.rule, AddRule.plannedDue);
    expect(addRuleOrder(AppTab.activity), [AddRule.openSession, AddRule.confirmActivity, AddRule.plannedDue, AddRule.flatGap]);
    expect(addRuleOrder(AppTab.sleep).first, AddRule.dayNote);
    expect(addRuleOrder(AppTab.nutrition).first, AddRule.morningWeight);
    expect(addRuleOrder(AppTab.today), addRuleOrder(AppTab.data));
    expect(addRuleOrder(AppTab.today).first, AddRule.openSession);
  });
}
