import 'dart:math' as math;

import 'package:metrics/metrics.dart';
import 'package:test/test.dart';

const _rest = 55.0, _max = 202.0;

/// Gravity on the wrist for forearm angle [deg] (z-angle).
Second _s(int t, int? hr, double angleDeg) {
  final a = angleDeg * math.pi / 180;
  return Second(ts: t, hr: hr, ax: math.cos(a), ay: 0, az: math.sin(a));
}

/// [minutes] of seconds starting at [t0] with heart rate from [hrAt] and a
/// wrist moving by [move] degrees each second (alternating).
List<Second> _span(int t0, int minutes, int Function(int sec) hrAt, {double move = 0, double base = 20}) => [
      for (var i = 0; i < minutes * 60; i++) _s(t0 + i, hrAt(i), base + (i.isEven ? move : 0)),
    ];

List<DetectedActivity> _detect(List<Second> s, [List<PhoneLabel> phone = const []]) =>
    detectActivities(s, restingHr: _rest, hrMax: _max, phone: phone);

void main() {
  const t0 = 1000 * 60 * 60; // any whole minute

  test('lifting: bursts with rests between sets stay one intermittent activity', () {
    // 45 min: 2 min of work at ~150 then 2.5 min of rest at ~95, repeated.
    final s = _span(t0, 45, (i) => (i % 270) < 120 ? 150 : 95, move: 12);
    final a = _detect(s, [PhoneLabel(t0, t0 + 45 * 60, 'stationary', 2)]);
    expect(a, hasLength(1));
    expect(a.single.kind, ActivityKind.intermittent);
    expect(a.single.minutes, inInclusiveRange(40, 46));
    expect(a.single.isTraining, isTrue);
  });

  test('a run labelled by the phone', () {
    final s = _span(t0, 30, (_) => 160, move: 15);
    final a = _detect(s, [PhoneLabel(t0, t0 + 30 * 60, 'running', 2)]);
    expect(a.single.kind, ActivityKind.run);
    expect(a.single.labelledByPhone, isTrue);
  });

  test('a commute with raised heart rate is not training', () {
    final s = _span(t0, 40, (_) => 105, move: 3);
    final a = _detect(s, [PhoneLabel(t0, t0 + 40 * 60, 'vehicle', 2)]);
    expect(a.single.kind, ActivityKind.commute);
    expect(a.single.isTraining, isFalse);
  });

  test('a five-minute stair climb is not an activity', () {
    final s = [
      ..._span(t0, 20, (_) => 65),
      ..._span(t0 + 20 * 60, 5, (_) => 140, move: 10),
      ..._span(t0 + 25 * 60, 20, (_) => 65),
    ];
    expect(_detect(s), isEmpty);
  });

  test('raised heart rate while sitting still is not training', () {
    final s = _span(t0, 30, (_) => 108);
    final a = _detect(s, [PhoneLabel(t0, t0 + 30 * 60, 'stationary', 2)]);
    expect(a.single.kind, ActivityKind.raisedAtRest);
    expect(a.single.isTraining, isFalse);
  });

  test('an easy walk counts even below the heart-rate threshold', () {
    final s = _span(t0, 25, (_) => 90, move: 6);
    final a = _detect(s, [PhoneLabel(t0, t0 + 25 * 60, 'walking', 2)]);
    expect(a.single.kind, ActivityKind.walk);
  });

  test('a steady session with the phone away is continuous', () {
    final s = _span(t0, 35, (i) => 140 + (i ~/ 60) % 3, move: 8);
    final a = _detect(s);
    expect(a.single.kind, ActivityKind.continuous);
    expect(a.single.labelledByPhone, isFalse);
  });

  test('low-confidence phone labels are ignored', () {
    final s = _span(t0, 30, (_) => 160, move: 15);
    final a = _detect(s, [PhoneLabel(t0, t0 + 30 * 60, 'vehicle', 0)]);
    expect(a.single.kind, isNot(ActivityKind.commute));
  });

  test('a walk that turns into a ride splits at the change (2026-10-20)', () {
    // 17 min walking (wrist swinging, phone walking), then 13 min riding at a
    // higher heart rate with a steady wrist and the phone moving.
    final s = [..._span(t0, 17, (_) => 105, move: 12), ..._span(t0 + 17 * 60, 13, (_) => 125, move: 2)];
    final phone = [PhoneLabel(t0, t0 + 17 * 60, 'walking', 2), PhoneLabel(t0 + 17 * 60, t0 + 30 * 60, 'unknown', 2)];
    final a = _detect(s, phone);
    expect(a, hasLength(2));
    expect(a.first.end, t0 + 17 * 60);
    // A gym session's still rests, with the phone on a bench, do not split it.
    final gym = [..._span(t0, 17, (_) => 120, move: 12), ..._span(t0 + 17 * 60, 13, (_) => 115, move: 2)];
    expect(_detect(gym, [PhoneLabel(t0, t0 + 30 * 60, 'stationary', 2)]), hasLength(1));
  });

  test('impulse inside an activity matches the Load formula', () {
    final s = _span(t0, 20, (_) => 150, move: 10);
    final a = _detect(s);
    expect(a.single.impulse, closeTo(impulse(s, restingHr: _rest, hrMax: _max), 1e-6));
  });

  group('riding by GPS speed (audit 2026-11)', () {
    Map<int, double> fast(int fromMin, int minutes, double kmh) => {
          for (var k = 0; k < minutes; k++) t0 ~/ 60 + fromMin + k: kmh,
        };

    test('a scooter ride at 130 bpm before a session is cut out and named a commute', () {
      // 20 min riding at 135 bpm with a shaking wrist, then 40 min of BJJ.
      final s = [
        ..._span(t0, 20, (_) => 135, move: 3),
        ..._span(t0 + 20 * 60, 40, (i) => (i % 240) < 120 ? 160 : 110, move: 14),
      ];
      final a = detectActivities(s, restingHr: _rest, hrMax: _max, speed: fast(0, 20, 38));
      expect(a, hasLength(2));
      expect(a.first.kind, ActivityKind.commute);
      expect(a.first.minutes, 20);
      expect(a.last.isTraining, isTrue);
      expect(a.last.start, t0 + 20 * 60);
    });

    test('a short ride still separates what comes before and after it', () {
      final s = [
        ..._span(t0, 30, (_) => 130, move: 10),
        ..._span(t0 + 30 * 60, 8, (_) => 130, move: 3),
        ..._span(t0 + 38 * 60, 30, (_) => 130, move: 10),
      ];
      final a = detectActivities(s, restingHr: _rest, hrMax: _max, speed: fast(30, 8, 40));
      expect([for (final x in a) x.minutes], [30, 8, 30]);
      expect(a[1].kind, ActivityKind.commute);
    });

    test('a red light does not end a ride; a still gym does not start one', () {
      final speed = {...fast(0, 10, 30), ...fast(10, 2, 0), ...fast(12, 10, 30), ...fast(40, 30, 0.5)};
      expect(rideSpans(speed), [(t0 ~/ 60, t0 ~/ 60 + 21)]);
    });

    test('a run at 17 km/h with GPS jumps is a run, not a ride', () {
      // 30 min running at 165 bpm, arm swinging; GPS at 17 km/h throughout,
      // the phone's history gone.
      final s = _span(t0, 30, (_) => 165, move: 20);
      final a = detectActivities(s, restingHr: _rest, hrMax: _max, speed: fast(0, 30, 17));
      expect(a, hasLength(1));
      expect(a.single.kind, isNot(ActivityKind.commute));
      expect(a.single.isTraining, isTrue);
    });

    test('two fast minutes are not a ride; city traffic with half the minutes fast is', () {
      expect(rideSpans({...fast(0, 2, 30)}), isEmpty);
      final city = {for (var k = 0; k < 13; k++) t0 ~/ 60 + k: k.isEven ? 25.0 : 9.0};
      expect(rideSpans(city), [(t0 ~/ 60, t0 ~/ 60 + 12)]);
    });

    test('speed per minute: the median of good fixes, in km/h', () {
      final m = speedByMinute([(t0, 10.0, 5), (t0 + 1, 12.0, 5), (t0 + 2, 11.0, 5), (t0 + 3, 50.0, 200), (t0 + 4, null, 5)]);
      expect(m, {t0 ~/ 60: closeTo(39.6, 1e-9)});
    });
  });
}
