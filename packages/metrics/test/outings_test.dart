import 'package:metrics/metrics.dart';
import 'package:test/test.dart';

const _rest = 49.0, _max = 202.0;
const _t0 = 1000 * 60 * 60;

Second _s(int t, int? hr) => Second(ts: t, hr: hr, ax: 0.6, ay: 0.4, az: 0.2 + (t % 4) * 0.05);

List<Second> _flat(int from, int minutes, int hr) => [for (var i = 0; i < minutes * 60; i++) _s(from + i, hr)];

DetectedActivity _span(int start, int minutes, List<Second> secs, {ActivityKind kind = ActivityKind.continuous}) {
  final end = start + minutes * 60;
  final (imp, mean, peak) = measureSpan(start, end, secs, restingHr: _rest, hrMax: _max);
  return DetectedActivity(
    start: start, end: end, kind: kind, impulse: imp, meanHr: mean, peakHr: peak,
    activeMinutes: minutes, movement: 6, labelledByPhone: false,
  );
}

ActivityFeatures _f(DetectedActivity a, List<Second> secs, {List<PhoneLabel> phone = const [], double? spm, PlaceAt? place}) =>
    activityFeatures(a, secs,
        restingHr: _rest, hrMax: _max, utcOffset: Duration.zero, phone: phone, place: place,
        steps: spm == null ? null : (spm * a.minutes).round());

OutingPart _part(int startMin, int minutes, ActivityLabel? l, {bool fixed = false}) =>
    OutingPart(_t0 + startMin * 60, _t0 + (startMin + minutes) * 60, l, fixed: fixed);

void main() {
  group('a session does not end on its recovery (audit 2026-11)', () {
    test('weak pieces after a session are their own entry, and not listed by the 30-minute rule', () {
      final parts = [
        OutingPart(_t0, _t0 + 20 * 60, ActivityLabel.other, weak: true), // arriving, warming up
        OutingPart(_t0 + 22 * 60, _t0 + 140 * 60, ActivityLabel.other), // the session
        OutingPart(_t0 + 150 * 60, _t0 + 180 * 60, ActivityLabel.other, weak: true), // heart rate settling
        OutingPart(_t0 + 185 * 60, _t0 + 230 * 60, ActivityLabel.other, weak: true),
      ];
      final g = groupOutings(parts);
      expect(g, [
        [0, 1],
        [2, 3],
      ]);
      expect(recoveryAfter(g, parts), [false, true]);
      final secs = _flat(_t0 + 150 * 60, 80, 99); // 99 bpm: over 30 % of reserve, under 40 %
      final tail = _span(_t0 + 150 * 60, 80, secs);
      expect(clearsNoiseFloor(tail, null, restingHr: _rest, hrMax: _max), isTrue);
      expect(clearsNoiseFloor(tail, null, restingHr: _rest, hrMax: _max, recovery: true), isFalse);
    });

    test('a slower stretch inside a session stays in it', () {
      final parts = [
        OutingPart(_t0, _t0 + 30 * 60, ActivityLabel.other),
        OutingPart(_t0 + 32 * 60, _t0 + 50 * 60, ActivityLabel.other, weak: true),
        OutingPart(_t0 + 52 * 60, _t0 + 90 * 60, ActivityLabel.other),
      ];
      expect(groupOutings(parts), [
        [0, 1, 2],
      ]);
    });
  });

  group('merging one outing', () {
    test('errands and travel pieces join across gaps up to 15 minutes', () {
      final g = groupOutings([
        _part(0, 11, ActivityLabel.commute),
        _part(11, 21, ActivityLabel.chores),
        _part(40, 15, ActivityLabel.commute), // 8 min gap
      ]);
      expect(g, [
        [0, 1, 2],
      ]);
    });

    test('a gap over 15 minutes starts a new entry, unless still away from home', () {
      final parts = [_part(0, 20, ActivityLabel.chores), _part(50, 20, ActivityLabel.chores)];
      expect(groupOutings(parts), hasLength(2));
      expect(groupOutings(parts, away: [(_t0 - 600, _t0 + 90 * 60)]), hasLength(1));
      // Away, but over an hour apart: separate.
      final far = [_part(0, 20, ActivityLabel.chores), _part(90, 20, ActivityLabel.chores)];
      expect(groupOutings(far, away: [(_t0 - 600, _t0 + 200 * 60)]), hasLength(2));
    });

    test('the same label joins; different kinds of activity do not', () {
      expect(groupOutings([_part(0, 30, ActivityLabel.lift), _part(40, 20, ActivityLabel.lift)]), hasLength(1));
      expect(groupOutings([_part(0, 30, ActivityLabel.lift), _part(35, 20, ActivityLabel.chores)]), hasLength(2));
      expect(groupOutings([_part(0, 30, null), _part(35, 20, null)]), hasLength(2), reason: 'no label, no evidence they belong');
    });

    test('an outing with a ride in it is a commute; without one it is errands', () {
      Recognition r(ActivityLabel l) => Recognition([(l, 0.95), for (final o in ActivityLabel.values) if (o != l) (o, 0.05 / 11)], const []);
      // 2026-10-20: 17 min on foot (read as errands), then 13 min riding.
      final travel = mergeRecognitions([(r(ActivityLabel.chores), 17), (r(ActivityLabel.commute), 13)]);
      expect(travel.top, ActivityLabel.commute);
      expect(travel.evidence, contains('a ride in it: travel'));
      expect(mergeRecognitions([(r(ActivityLabel.chores), 17), (r(ActivityLabel.chores), 13)]).top, ActivityLabel.chores);
    });

    test('a short walk is part of the outing; a long walk stands alone', () {
      expect(groupOutings([_part(0, 10, ActivityLabel.walk), _part(10, 25, ActivityLabel.chores)]), hasLength(1));
      expect(groupOutings([_part(0, 38, ActivityLabel.walk), _part(38, 25, ActivityLabel.chores)]), hasLength(2));
    });

    test('your answer is kept apart from anything shown as something else', () {
      final g = groupOutings([
        _part(0, 12, ActivityLabel.walk, fixed: true),
        _part(12, 20, ActivityLabel.chores),
      ]);
      expect(g, hasLength(2));
    });

    test('the merged entry keeps start, end, the whole Load and the evidence', () {
      final secs = [..._flat(_t0, 20, 110), ..._flat(_t0 + 20 * 60, 5, 100), ..._flat(_t0 + 25 * 60, 15, 105)]; // gap above the Load floor (95)
      final a = _span(_t0, 20, secs), b = _span(_t0 + 25 * 60, 15, secs);
      final j = joinActivities([a, b], secs, restingHr: _rest, hrMax: _max);
      expect(j.start, a.start);
      expect(j.end, b.end);
      final whole = measureSpan(_t0, _t0 + 40 * 60, secs, restingHr: _rest, hrMax: _max).$1;
      expect(j.impulse, closeTo(whole, 1e-9), reason: 'gaps included');
      expect(j.impulse, greaterThan(a.impulse + b.impulse));
      final r = mergeRecognitions([
        (recognise(_f(a, secs, spm: 25)), 20),
        (recognise(_f(b, secs, spm: 15)), 15),
      ]);
      expect(r.top, ActivityLabel.chores);
      expect(r.evidence.first, contains('one outing of 2 parts'));
      expect(r.evidence.join(' '), contains('steps a minute'));
      final f = ActivityFeatures.merge([_f(a, secs, spm: 25), _f(b, secs, spm: 15)]);
      expect(f.minutes, 35);
      expect(f.stepsPerMin, closeTo((25 * 20 + 15 * 15) / 35, 0.2));
    });
  });

  group('noise floor', () {
    test('13 minutes of play is below the floor, even with heart rate up', () {
      final secs = _flat(_t0, 13, 120);
      final a = _span(_t0, 13, secs);
      expect(clearsNoiseFloor(a, _f(a, secs, spm: 35), restingHr: _rest, hrMax: _max), isFalse);
    });

    test('15 minutes or more at moderate heart rate is an activity', () {
      final secs = _flat(_t0, 20, 125); // 50 % of reserve above 49
      final a = _span(_t0, 20, secs);
      expect(clearsNoiseFloor(a, _f(a, secs), restingHr: _rest, hrMax: _max), isTrue);
    });

    test('housework at a light heart rate is not (2026-10-19: cooking, 110 bpm, 29 min)', () {
      final secs = _flat(_t0, 29, 109); // 39 % of reserve above 49: light, under half an hour
      final a = _span(_t0, 29, secs);
      expect(clearsNoiseFloor(a, _f(a, secs), restingHr: _rest, hrMax: _max), isFalse);
      expect(clearsNoiseFloor(a, _f(a, secs, spm: 30), restingHr: _rest, hrMax: _max), isFalse,
          reason: 'moving about the kitchen is incidental, not walking');
    });

    test('a light heart rate needs the phone to say you were moving', () {
      final secs = _flat(_t0, 30, 90); // 27 % of reserve: below detection level
      final a = _span(_t0, 30, secs);
      expect(clearsNoiseFloor(a, _f(a, secs), restingHr: _rest, hrMax: _max), isFalse);
      expect(clearsNoiseFloor(a, _f(a, secs, spm: 12), restingHr: _rest, hrMax: _max), isFalse);
      expect(clearsNoiseFloor(a, _f(a, secs, spm: 25), restingHr: _rest, hrMax: _max), isFalse);
      expect(clearsNoiseFloor(a, _f(a, secs, spm: 25), restingHr: _rest, hrMax: _max, outing: true), isTrue,
          reason: 'errands on foot');
      expect(clearsNoiseFloor(a, _f(a, secs, spm: 70), restingHr: _rest, hrMax: _max), isTrue);
      final unsure = [PhoneLabel(_t0, _t0 + 1800, 'walking', 0)];
      expect(clearsNoiseFloor(a, _f(a, secs, phone: unsure), restingHr: _rest, hrMax: _max), isFalse,
          reason: 'a low-confidence walking reading is not enough');
      final walking = [PhoneLabel(_t0, _t0 + 1800, 'walking', 2)];
      expect(clearsNoiseFloor(a, _f(a, secs, phone: walking), restingHr: _rest, hrMax: _max), isTrue);
    });

    test('half an hour or more at detection level is listed (2026-10-20: 88 min of gym at 114 bpm)', () {
      final secs = _flat(_t0, 88, 114); // 42 % of reserve above 49; 26 % above a daytime 74
      final a = _span(_t0, 88, secs);
      expect(clearsNoiseFloor(a, null, restingHr: _rest, hrMax: _max), isTrue);
      final light = _flat(_t0, 40, 100); // 33 %: detection level, not moderate
      expect(clearsNoiseFloor(_span(_t0, 40, light), null, restingHr: _rest, hrMax: _max), isTrue);
      expect(clearsNoiseFloor(_span(_t0, 25, light), null, restingHr: _rest, hrMax: _max), isFalse,
          reason: 'under half an hour, light effort stays in Everyday movement');
    });
  });

  group('show less', () {
    test('a commute or errands are listed only when costly; exercise is listed as before', () {
      final secs = _flat(_t0, 32, 112); // 41 % of reserve: moderate
      final a = _span(_t0, 32, secs);
      final pts = loadPoints(a.impulse);
      // The day's Load is large: the bar is 1.5 points, above this commute.
      expect(pts, lessThan(kOutingListedPoints));
      expect(listedOnDay(a, null, ActivityLabel.commute, restingHr: _rest, hrMax: _max, dayLoadPoints: 10), isFalse);
      expect(listedOnDay(a, null, ActivityLabel.chores, restingHr: _rest, hrMax: _max, dayLoadPoints: 10), isFalse);
      expect(listedOnDay(a, null, ActivityLabel.other, restingHr: _rest, hrMax: _max, dayLoadPoints: 10), isTrue);
      // A quiet day: the commute is over a quarter of it, so it is listed.
      expect(listedOnDay(a, null, ActivityLabel.commute, restingHr: _rest, hrMax: _max, dayLoadPoints: pts * 3), isTrue);
    });
  });

  group('sport labels need strong evidence', () {
    // Bursts and a busy, turning wrist: scored as BJJ from the pattern alone.
    final secs = [
      for (var i = 0; i < 25 * 60; i++)
        Second(
          ts: _t0 + i,
          hr: (i % 300) < 180 ? 165 : 110,
          ax: ((i * 37) % 100) / 100 - 0.5,
          ay: ((i * 53) % 100) / 100 - 0.5,
          az: ((i * 71) % 100) / 100 - 0.5,
        ),
    ];
    final a = detectActivities(secs, restingHr: 55, hrMax: _max).single;
    ActivityFeatures f([PlaceAt? place]) =>
        activityFeatures(a, secs, restingHr: 55, hrMax: _max, utcOffset: Duration.zero, place: place);

    test('without a place, plan or answers it shows "Exercise" and asks', () {
      final r = recognise(f());
      expect(kSportPlaces.containsKey(r.top), isTrue, reason: 'the scores still point to a sport');
      expect(r.neutral, ActivityLabel.other);
      expect(shownLabel(r)!.title, 'Exercise');
      expect(r.certainty, Certainty.ask);
      expect(r.evidence.first, contains('nothing confirms a sport'));
    });

    test('at home it is "Active play", not training', () {
      final r = recognise(f(const PlaceAt('h', kind: 'home', name: 'Home')));
      expect(shownLabel(r), ActivityLabel.play);
      expect(shownLabel(r)!.title, 'Active play');
      expect(shownLabel(r)!.training, isFalse);
    });

    test('at the academy it is BJJ', () {
      final r = recognise(f(const PlaceAt('a', kind: 'academy', name: 'Roll')));
      expect(r.neutral, isNull);
      expect(shownLabel(r), ActivityLabel.bjj);
    });

    test('after two of your answers it names the sport', () {
      final h = [
        LabelledActivity(f(), ActivityLabel.bjj),
        LabelledActivity(f(), ActivityLabel.bjj),
        LabelledActivity(f(const PlaceAt('h', kind: 'home')), ActivityLabel.play),
      ];
      final r = recognise(f(), history: h);
      expect(r.top, ActivityLabel.bjj);
      expect(r.neutral, isNull);
    });

    test('your answer always wins', () {
      expect(shownLabel(recognise(f()), confirmed: ActivityLabel.football), ActivityLabel.football);
    });
  });
}
