import 'dart:math' as math;

import 'package:metrics/metrics.dart';
import 'package:test/test.dart';

const _rest = 55.0, _max = 202.0;
const _t0 = 1000 * 60 * 60;

/// Seconds where gravity on the wrist points along ([pitch], [roll]) degrees.
Second _s(int t, int? hr, double pitch, [double roll = 0]) {
  final p = pitch * math.pi / 180, r = roll * math.pi / 180;
  return Second(ts: t, hr: hr, ax: math.cos(p) * math.cos(r), ay: math.cos(p) * math.sin(r), az: math.sin(p));
}

/// Lifting: 2 min of work at ~150, 2.5 min of still rest at ~95.
List<Second> _lifting(int minutes) => [
      for (var i = 0; i < minutes * 60; i++)
        (i % 270) < 120 ? _s(_t0 + i, 150, 20 + (i.isEven ? 10 : 0)) : _s(_t0 + i, 95, 20),
    ];

/// Grappling or play: bursts, and the wrist turning all the time.
List<Second> _scramble(int minutes) => [
      for (var i = 0; i < minutes * 60; i++)
        _s(_t0 + i, (i % 300) < 180 ? 165 : 110, (i * 37 % 160) - 80.0, (i * 53 % 360).toDouble()),
    ];

ActivityFeatures _features(List<Second> s, {List<PhoneLabel> phone = const [], PlaceAt? place}) {
  final a = detectActivities(s, restingHr: _rest, hrMax: _max, phone: phone).single;
  return activityFeatures(a, s, restingHr: _rest, hrMax: _max, utcOffset: Duration.zero, phone: phone, place: place);
}

void main() {
  test('features: lifting has bursts and a still wrist between sets', () {
    final f = _features(_lifting(45));
    expect(f.bursts, greaterThanOrEqualTo(3));
    expect(f.stillShare, greaterThan(0.3));
    expect(f.spread, lessThan(0.2));
  });

  test('features: grappling turns the wrist constantly', () {
    final f = _features(_scramble(40));
    expect(f.busyShare, greaterThan(0.5));
    expect(f.spread, greaterThan(0.4));
  });

  test('features round-trip through JSON', () {
    final f = _features(_lifting(30), place: const PlaceAt('p1', kind: 'gym', name: 'Gym'));
    final g = ActivityFeatures.fromJson(f.toJson());
    expect(g.toJson(), f.toJson());
  });

  test('the phone in a vehicle is a commute, by rule', () {
    final s = [for (var i = 0; i < 30 * 60; i++) _s(_t0 + i, 120, 10)];
    final r = recognise(_features(s, phone: [PhoneLabel(_t0, _t0 + 1800, 'vehicle', 2)]));
    expect(r.top, ActivityLabel.commute);
    expect(r.byRule, isTrue);
    expect(r.certainty, Certainty.sure);
    expect(r.top.training, isFalse);
  });

  test('lifting at the gym is recognised from place and pattern', () {
    final r = recognise(_features(_lifting(50), place: const PlaceAt('g', kind: 'gym', name: 'Cult')));
    expect(r.top, ActivityLabel.lift);
    expect(r.certainty, isNot(Certainty.ask));
    expect(r.evidence.join(' '), contains('Cult'));
  });

  test('without a place, bursts alone are not enough to be sure', () {
    final r = recognise(_features(_scramble(25)));
    expect(r.certainty, isNot(Certainty.sure));
  });

  test('play at home is not training', () {
    expect(ActivityLabel.play.training, isFalse);
    expect(ActivityLabel.walk.training, isFalse);
    expect(ActivityLabel.lift.training, isTrue);
  });

  test('confirmed activities teach it: football at home after two answers', () {
    const home = PlaceAt('h', kind: 'home', name: 'Home');
    final f = _features(_scramble(20), place: home);
    final before = recognise(f);
    expect(before.top, isNot(ActivityLabel.football));

    final history = [
      LabelledActivity(f, ActivityLabel.football),
      LabelledActivity(f, ActivityLabel.football),
      LabelledActivity(_features(_lifting(50), place: const PlaceAt('g', kind: 'gym')), ActivityLabel.lift),
      LabelledActivity(_features(_lifting(40), place: const PlaceAt('g', kind: 'gym')), ActivityLabel.lift),
    ];
    final after = recognise(f, history: history);
    expect(after.top, ActivityLabel.football);
    expect(after.learnedFrom, 4);
    expect(after.evidence.last, contains('confirmed as football'));
  });

  test('a stretch splits where the context changed', () {
    // 20 min walking to the gym, then 40 min lifting, one unbroken stretch.
    final walk = [for (var i = 0; i < 20 * 60; i++) _s(_t0 + i, 120, 20 + (i.isEven ? 8 : 0))];
    final lift = [for (final s in _lifting(40)) _s(s.ts + 20 * 60, s.hr, 20)];
    final all = [...walk, ...lift];
    final one = detectActivities(all, restingHr: _rest, hrMax: _max);
    expect(one, hasLength(1));
    final two = detectActivities(all, restingHr: _rest, hrMax: _max, boundaries: [_t0 + 20 * 60]);
    expect(two, hasLength(2));
    expect(two.first.minutes, 20);
    // A cut that would leave a piece under 10 minutes is ignored.
    final short = detectActivities(all, restingHr: _rest, hrMax: _max, boundaries: [_t0 + 5 * 60]);
    expect(short, hasLength(1));
  });

  test('a scooter ride: low-confidence vehicle, or a moving phone with no steps, is travel', () {
    final s = [for (var i = 0; i < 25 * 60; i++) _s(_t0 + i, 115, 15 + (i % 3).toDouble())];
    final lowVehicle = _features(s, phone: [PhoneLabel(_t0, _t0 + 1500, 'vehicle', 0)]);
    expect(recognise(lowVehicle).top, ActivityLabel.commute);
    final f = activityFeatures(
      detectActivities(s, restingHr: _rest, hrMax: _max).single, s,
      restingHr: _rest, hrMax: _max, utcOffset: Duration.zero,
      phone: [PhoneLabel(_t0, _t0 + 1500, 'unknown', 0)], steps: 40,
    );
    expect(recognise(f).top, ActivityLabel.commute);
    expect(recognise(f).top.training, isFalse);
  });

  test('shopping: slow stop-start steps and a light heart rate are errands, not a workout', () {
    // The wrist moves about 7°/s handling things (2026-10-18).
    final s = [for (var i = 0; i < 40 * 60; i++) _s(_t0 + i, 105, 20 + (i.isEven ? 7.0 : 0))];
    final f = activityFeatures(
      detectActivities(s, restingHr: _rest, hrMax: _max).single, s,
      restingHr: _rest, hrMax: _max, utcOffset: Duration.zero,
      // As in the real trip (2026-10-18, 18:10–18:31): mostly "unknown", some walking.
      phone: [PhoneLabel(_t0, _t0 + 400, 'walking', 1), PhoneLabel(_t0 + 400, _t0 + 2400, 'unknown', 0)], steps: 40 * 19,
    );
    final r = recognise(f);
    expect(r.top, ActivityLabel.chores);
    expect(r.top.training, isFalse);
    // The same steps from a short walk then a ride, the wrist steady while
    // riding: no walking evidence in most minutes, so not errands (2026-10-20).
    final ride = [
      for (var i = 0; i < 40 * 60; i++) _s(_t0 + i, 105, 20 + (i < 600 && i.isEven ? 12.0 : (i % 3).toDouble())),
    ];
    final g = activityFeatures(
      detectActivities(ride, restingHr: _rest, hrMax: _max).single, ride,
      restingHr: _rest, hrMax: _max, utcOffset: Duration.zero,
      phone: [PhoneLabel(_t0, _t0 + 600, 'walking', 2), PhoneLabel(_t0 + 600, _t0 + 2400, 'unknown', 0)], steps: 40 * 19,
    );
    expect(g.footShare, lessThan(kErrandsFootShare));
    expect(recognise(g).top, isNot(ActivityLabel.chores));
  });

  test('the real day (2026-10-18): your walk, then scooter and shopping, is two entries, not four', () {
    // As the app split it: 17:21-17:59 your walk (confirmed), then three
    // pieces back to back with the phone mostly "unknown" and slow steps.
    const night = 49.0;
    final spans = [(0, 38, 104, 52.0), (38, 11, 104, 29.5), (49, 21, 98, 19.0), (70, 15, 103, 14.7)];
    final secs = [
      for (final (from, mins, hr, _) in spans)
        // Handling things in the shop: the wrist moves about 7°/s, as measured that day.
        for (var i = 0; i < mins * 60; i++) _s(_t0 + from * 60 + i, hr, 20 + (i.isEven ? 7.0 : 0)),
    ];
    final pieces = <(DetectedActivity, ActivityFeatures)>[];
    for (final (from, mins, _, spm) in spans) {
      final start = _t0 + from * 60, end = start + mins * 60;
      final (imp, mean, peak) = measureSpan(start, end, secs, restingHr: night, hrMax: _max);
      final a = DetectedActivity(start: start, end: end, kind: ActivityKind.continuous, impulse: imp, meanHr: mean,
          peakHr: peak, activeMinutes: mins, movement: 6, labelledByPhone: false);
      pieces.add((a, activityFeatures(a, secs, restingHr: night, hrMax: _max, utcOffset: Duration.zero,
          phone: [PhoneLabel(start, end, 'unknown', 0)], steps: (spm * mins).round())));
    }
    final recs = [for (final (_, f) in pieces) recognise(f)];
    final groups = groupOutings([
      OutingPart(pieces[0].$1.start, pieces[0].$1.end, ActivityLabel.walk, fixed: true),
      for (var i = 1; i < pieces.length; i++) OutingPart(pieces[i].$1.start, pieces[i].$1.end, shownLabel(recs[i])),
    ]);
    expect(groups, [
      [0],
      [1, 2, 3],
    ]);
    final parts = [for (final i in groups[1]) pieces[i]];
    final outing = joinActivities([for (final p in parts) p.$1], secs, restingHr: night, hrMax: _max);
    final f = ActivityFeatures.merge([for (final p in parts) p.$2]);
    final r = mergeRecognitions([for (final i in groups[1]) (recs[i], pieces[i].$1.minutes.toDouble())]);
    expect(outing.minutes, 47);
    expect(outing.impulse, closeTo(parts.fold(0.0, (a, p) => a + p.$1.impulse), 1e-6), reason: 'no gaps: the parts add up');
    expect(r.top, ActivityLabel.chores);
    expect(r.top.training, isFalse);
    expect(clearsNoiseFloor(outing, f, restingHr: night, hrMax: _max, outing: true), isTrue, reason: '47 min on your feet');
  });

  test('a brisk walk stays a walk', () {
    final s = [for (var i = 0; i < 30 * 60; i++) _s(_t0 + i, 110, 20 + (i.isEven ? 8 : 0))];
    final f = activityFeatures(
      detectActivities(s, restingHr: _rest, hrMax: _max).single, s,
      restingHr: _rest, hrMax: _max, utcOffset: Duration.zero,
      phone: [PhoneLabel(_t0, _t0 + 1800, 'walking', 2)], steps: 30 * 110,
    );
    expect(recognise(f).top, ActivityLabel.walk);
  });

  test('a walk with stops (your 17:21 walk) stays a walk: the phone saying walking wins', () {
    final s = [for (var i = 0; i < 38 * 60; i++) _s(_t0 + i, 104, 20 + (i % 4) * 2.0)];
    final f = activityFeatures(
      detectActivities(s, restingHr: _rest, hrMax: _max).single, s,
      restingHr: _rest, hrMax: _max, utcOffset: Duration.zero,
      phone: [PhoneLabel(_t0, _t0 + 21 * 60, 'walking', 1), PhoneLabel(_t0 + 21 * 60, _t0 + 38 * 60, 'unknown', 0)],
      steps: 38 * 52,
    );
    expect(recognise(f).top, ActivityLabel.walk);
  });

  test('half the minutes at riding speed is a commute, even when the phone says cycling (audit 2026-11)', () {
    final s = [for (var i = 0; i < 25 * 60; i++) _s(_t0 + i, 130, 10)];
    final a = detectActivities(s, restingHr: _rest, hrMax: _max).single;
    final f = activityFeatures(a, s,
        restingHr: _rest, hrMax: _max, utcOffset: Duration.zero,
        phone: [PhoneLabel(_t0, _t0 + 25 * 60, 'cycling', 2)],
        speed: {for (var k = 0; k < 25; k++) _t0 ~/ 60 + k: k < 15 ? 38.0 : 4.0});
    expect(f.rideShare, closeTo(0.6, 1e-9));
    expect(f.speedKmh, 38);
    final r = recognise(f);
    expect(r.top, ActivityLabel.commute);
    expect(r.byRule, isTrue);
    expect(ActivityFeatures.fromJson(f.toJson()).toJson(), f.toJson());
  });

  test('slow steps with the phone on a bench are not errands (21 Oct Legs, audit 2026-11)', () {
    ActivityFeatures f(double stationary) => ActivityFeatures(
          minutes: 45, hour: 17, weekday: 2, hrFrac: 0.38, peakFrac: 0.6, bursts: 1, movement: 7,
          stillShare: 0, busyShare: 0.5, gx: 0, gy: 0, gz: 1, spread: 0.2,
          phone: {'stationary': stationary, 'unknown': 0.9 - stationary, 'walking': 0.1},
          phoneLeftBehind: stationary, stepsPerMin: 14, footShare: 0.9,
        );
    expect(recognise(f(0)).top, ActivityLabel.chores);
    expect(recognise(f(0.5)).top, isNot(ActivityLabel.chores));
  });

  test('a run at riding speed with the arm swinging stays a run (audit 2026-11)', () {
    final s = [for (var i = 0; i < 25 * 60; i++) _s(_t0 + i, 165, i.isEven ? 10 : 35)];
    final a = detectActivities(s, restingHr: _rest, hrMax: _max).single;
    final f = activityFeatures(a, s,
        restingHr: _rest, hrMax: _max, utcOffset: Duration.zero, speed: {for (var k = 0; k < 25; k++) _t0 ~/ 60 + k: 17.0});
    expect(f.rideShare, 1);
    expect(recognise(f).top, isNot(ActivityLabel.commute));
  });
}
