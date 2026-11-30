import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show TableUpdateQuery, Value;
import 'package:flutter/widgets.dart' show AppLifecycleState, WidgetsBinding;

import 'package:metrics/metrics.dart';
import 'package:model/model.dart' show DataSource;
import 'package:store/store.dart';

import '../devices/phone_motion.dart';
import '../today/today_model.dart';
import 'clock.dart';
import 'imported_nights.dart';
import 'gaps.dart'
    show DayCoverage, NotCounted, dayCoverage, kDayFromHour, kDayMissingPartial, kMinScoredSleepSeconds, kNightGapMin, notCounted;
import 'nightly.dart';
import 'tonight.dart';
import 'days.dart';
import 'motion_model.dart';
import 'places.dart';
import 'profile.dart';
import 'training.dart' show kSessionStaleAfter, sessionCost;

/// Today's tank, measured: the morning level from last night, the Load since
/// waking from the strap, Reserve through the day, and tomorrow's forecast.
/// Spec: docs/metrics/30-sleep-load-reserve.md.
class TankToday {
  const TankToday({
    required this.night,
    required this.morning,
    required this.usual,
    required this.mornings,
    this.morningNights = const [],
    required this.wake,
    required this.lastSleepHours,
    required this.restingHr,
    required this.impulseSoFar,
    required this.bouts,
    this.minorBouts = const [],
    required this.reserve,
    required this.tomorrow,
    required this.extraSleepHours,
    required this.day,
    this.naps = const [],
    this.loadRoom,
    this.illness,
    this.hrMax = 202,
    double? wakingRest,
    this.morningsByDay = const [],
    this.relearnNightsToGo,
  }) : wakingRest = wakingRest ?? restingHr;

  final StoredNight night;
  final MorningLevel morning;

  /// Mean of the last 30 morning levels (today included), or null.
  final double? usual;

  /// Last 30 morning levels, oldest first (null = no level that day).
  final List<double?> mornings;

  /// The nights those mornings belong to, same order.
  final List<StoredNight> morningNights;

  /// One morning level per calendar day, the last [kNormalDays] days up to
  /// this wake, oldest first; null for a day without one. Baselines use this,
  /// so a gap is empty days, not skipped ones (S1; design spec data-gaps §3.8).
  final List<double?> morningsByDay;

  /// After a long absence (fewer than [kRelearnNights] measured nights in the
  /// last [kNormalDays] days, with older history): measured nights still
  /// needed before Reserve comes back. Null when not re-learning.
  final int? relearnNightsToGo;
  final DateTime wake;
  final double lastSleepHours;
  final double restingHr;

  /// The resting base of heart-rate reserve for waking numbers
  /// (docs/metrics/prior-art/waking-rest.md).
  final double wakingRest;
  final double impulseSoFar;
  /// Activities shown: pieces of one outing merged, and only those above the
  /// noise floor (docs/metrics/41-activity-detection.md).
  final List<LoadBout> bouts;

  /// Detected but below the noise floor: their Load is in "Everyday movement".
  final List<LoadBout> minorBouts;

  /// The day line, ledger and bedtime projection; null while calibrating.
  final ReserveToday? reserve;
  final Forecast? tomorrow;
  final double extraSleepHours;

  /// Steps, calories, zones and fitness for today.
  final DayActivity day;

  /// Naps since waking (unix s); each puts some of the morning back.
  final List<(int, int)> naps;

  /// Load points still available today that keep tomorrow at your usual
  /// (docs/metrics/43-daytime.md); null while calibrating.
  final double? loadRoom;

  /// Last night's illness watch: resting-rate trend plus a second signal.
  final IllnessNight? illness;

  /// Max heart rate in use: 202 from your history, raised when SAND sees a
  /// higher one held while moving.
  final double hrMax;

  bool get calibrating => morning.score == null;
  double get loadSoFar => loadPoints(impulseSoFar);
}

/// Today when there is no night: Load, activities, steps and sessions, only
/// from what was measured. Never a Reserve: no morning, no level (design spec
/// data-gaps §3.2). Spec: docs/metrics/30 "A day with no night".
class DayToday {
  const DayToday({
    required this.from,
    required this.wakingFrom,
    required this.impulseSoFar,
    required this.bouts,
    this.minorBouts = const [],
    required this.day,
    this.sessions = const [],
    required this.coverage,
    this.notCounted = const [],
    this.measuredUntil,
  });

  /// Where the day starts: midnight, or a wake later than that.
  final DateTime from;

  /// Where the waking day starts: that wake, else your usual wake.
  final DateTime wakingFrom;

  /// Null when nothing was measured, or no night has ever given a resting
  /// rate: Load is then unknown, never 0.
  final double? impulseSoFar;

  /// Activities shown, as on [TankToday.bouts]. A bout with `session` set
  /// is also in [sessions].
  final List<LoadBout> bouts;
  final List<LoadBout> minorBouts;

  /// Steps come from the phone whatever the strap did. Without [measured],
  /// everything else in it is empty: no energy, `zones` empty, `whoMinutes` 0.
  final DayActivity day;

  /// Logged today, oldest first, measured or not.
  final List<DaySession> sessions;

  /// How much of the waking day so far has data (gaps.dart).
  final DayCoverage coverage;

  /// Stretches of 30 min or more of the waking day without data, for the
  /// "not counted" footnote; the last runs to now while the strap is away.
  final List<NotCounted> notCounted;

  /// The last heart rate of the waking day.
  final DateTime? measuredUntil;

  /// How sure each number is (matches docs/metrics/audit.md).
  static const method = MethodNote(
    summary: 'Load: the cost of raised heart rate over the seconds the strap recorded, from your usual wake, and '
        'any activity before it. Time without data counts as nothing, so Load is what was measured, not the whole day.',
    citation: 'Banister 1991. docs/metrics/30-sleep-load-reserve.md',
    confidence: 'Load: Estimate, at least this much when part of the day is missing. Activities: Unvalidated. '
        'Stress: Unvalidated. Steps: the phone\'s own count. No Reserve without a night',
    version: 'day-no-night-v2', // v2: today's coverage only up to the downloaded data
  );

  double? get loadSoFar => impulseSoFar == null ? null : loadPoints(impulseSoFar!);

  /// Load was worked out from some of today.
  bool get measured => impulseSoFar != null;

  /// [loadSoFar] leaves out time with no data, so it reads "at least".
  bool get loadIsFloor => coverage != DayCoverage.measured || notCounted.isNotEmpty;
}

/// A session logged today, with its cost.
class DaySession {
  const DaySession(this.session, {this.load, this.partial = false});
  final TrainingSessionRow session;

  /// Its cost in Load points (`sessionCost`); null while open and for a
  /// finished session without heart data, which reads "not measured" (S5).
  final double? load;

  /// 10 min or more of it has no heart rate, so [load] reads "at least".
  final bool partial;
}

/// What the app holds for today: a [tank], or without a night a [day].
typedef TodayNumbers = ({TankToday? tank, DayToday? day});

/// A detected activity, with what it cost and what it was
/// (docs/metrics/41-activity-detection.md, 42-activity-recognition.md).
class LoadBout {
  LoadBout(this.a, {this.features, this.recognition, this.confirmed, this.confirmedTraining, this.hrr, this.hrCeiling, this.session, this.motion})
      : start = DateTime.fromMillisecondsSinceEpoch(a.start * 1000),
        end = DateTime.fromMillisecondsSinceEpoch(a.end * 1000);
  final DetectedActivity a;
  final DateTime start;
  final DateTime end;

  /// What it looked like, and what that suggests; null without strap data.
  final ActivityFeatures? features;
  final Recognition? recognition;

  /// What you said it was, and whether it counts as training.
  final ActivityLabel? confirmed;
  final bool? confirmedTraining;

  /// Heart-rate drop in the first minute after it ended (bpm), and the
  /// highest heart rate held 15 s while moving; null when not measurable.
  final double? hrr;
  final int? hrCeiling;

  /// The session you logged over this time, if any: it names the activity.
  final TrainingSessionRow? session;

  /// What the wrist-motion model makes of the captured motion, if any.
  final ({String top, double p, List<(String, double)> all})? motion;

  /// When its end is certain, for "confirm this activity" (N15): no later
  /// minute can still extend it. Pauses of up to 6 min join active minutes,
  /// and neighbouring pieces of an outing join across 15 min
  /// (docs/metrics/41-activity-detection.md, steps 3 and 6), so 15 min (S7).
  DateTime get endCertainAt => end.add(kBoutEndCertain);

  double get impulse => a.impulse;
  double get points => loadPoints(a.impulse);
  ActivityKind get kind => a.kind;

  /// What it is shown as: your answer, else a sure or likely guess, else a
  /// neutral label while SAND asks; null when SAND has no reasonable guess.
  ActivityLabel? get activity => shownLabel(recognition, confirmed: confirmed);

  /// Shown under a neutral label ("Exercise", "Active play"), asking.
  bool get neutral => confirmed == null && recognition?.neutral != null;

  /// Shown with a question mark: likely, not sure.
  bool get guessed => confirmed == null && recognition?.certainty == Certainty.guess;

  /// Not confirmed and not sure: the card invites one tap.
  bool get needsAnswer => confirmed == null && recognition?.certainty != Certainty.sure;

  bool get isTraining => confirmedTraining ?? activity?.training ?? a.isTraining;

  String get label {
    if (session != null) return session!.title;
    final l = activity;
    // Found but not named: SAND asks (docs/metrics/41, step 7).
    if (l == null) return 'Exercise?';
    return guessed ? '${l.title}?' : l.title;
  }

  String get detail {
    final where = features?.placeName;
    final parts = [
      '${a.minutes} min',
      if (where != null) 'at $where',
      if (activity == null || neutral) 'what was it?' else if (!isTraining) 'not training',
    ];
    return parts.join(', ');
  }
}

/// Saves what an activity was. Recognition learns from it.
Future<void> labelBout(AppDatabase db, LoadBout b, ActivityLabel label, {bool? training}) =>
    db.labelActivity(ActivityLabelsCompanion.insert(
      startUtc: b.a.start,
      endUtc: b.a.end,
      label: label.name,
      training: training ?? label.training,
      features: jsonEncode(b.features?.toJson() ?? const {}),
      guessed: Value(b.recognition?.top.name),
      guessedConfidence: Value(b.recognition?.confidence),
      labelledAtUtc: DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000,
    ));

/// Context changes that may split an activity: the phone settling into a new
/// activity for at least 5 minutes, and arriving at or leaving a place.
List<int> _boundaries(List<PhoneLabel> phone, List<VisitRow> visits) => [
      for (var i = 1; i < phone.length; i++)
        if (phone[i].kind != phone[i - 1].kind && phone[i].end - phone[i].start >= 300 && phone[i].confidence >= 1)
          phone[i].start,
      for (final v in visits) ...[?v.arriveUtc, ?v.departUtc],
    ];

/// Guesses kept per (start, end, motion seconds): the tank is recomputed often.
final _motionCache = <(int, int, int), ({String top, double p, List<(String, double)> all})?>{};

Future<({String top, double p, List<(String, double)> all})?> _motionGuess(AppDatabase db, DetectedActivity a) async {
  final rows = await db.motionAnyBetween(a.start, a.end);
  if (rows.isEmpty) return null;
  final key = (a.start, a.end, rows.length);
  if (_motionCache.containsKey(key)) return _motionCache[key];
  final model = await motionModel();
  if (model == null) return null;
  final guess = motionGuess(
    model,
    motionWindows([for (final r in rows) (ts: r.tsEpoch, count: r.count, countsPerG: r.countsPerG, samples: r.samples)]),
  );
  return _motionCache[key] = guess;
}

const _motionNames = {
  'walking': ActivityLabel.walk,
  'running': ActivityLabel.run,
  'cycling': ActivityLabel.ride,
};

/// Adds the wrist-motion evidence line; when [name] and the model is sure it
/// was walking, running or cycling, that becomes the label.
Recognition _withMotion(Recognition r, ({String top, double p, List<(String, double)> all}) m, {required bool name}) {
  final line = 'wrist motion: ${m.top}, ${(m.p * 100).round()} % (public-data model)';
  final named = _motionNames[m.top];
  if (name && named != null && m.p >= 0.80) {
    final label = named;
    return Recognition(
      [(label, m.p), for (final l in ActivityLabel.values) if (l != label) (l, (1 - m.p) / (ActivityLabel.values.length - 1))],
      [line, ...r.evidence],
      learnedFrom: r.learnedFrom,
    );
  }
  return Recognition(r.probabilities, [...r.evidence, line], byRule: r.byRule, learnedFrom: r.learnedFrom, neutral: r.neutral);
}

/// Pieces of one outing merged into one entry (docs/metrics/41, "Outings"):
/// the whole span's Load, the pieces' features and evidence combined, and
/// your answer or logged session if any piece had one.
List<LoadBout> _mergeOutings(List<LoadBout> pieces, List<Second> seconds, double restingHr, double hrMax, List<(int, int)> away) {
  final groups = groupOutings([
    for (final b in pieces)
      OutingPart(b.a.start, b.a.end, b.session != null ? _labelForSport(b.session!.sport) : b.activity,
          fixed: b.confirmed != null || b.session != null, weak: (b.features?.hrFrac ?? 1) < kShownHrFraction),
  ], away: away);
  return [
    for (final g in groups)
      if (g.length == 1)
        pieces[g.single]
      else
        () {
          final parts = [for (final i in g) pieces[i]];
          final feats = [for (final b in parts) ?b.features];
          final recs = [for (final b in parts) if (b.recognition != null) (b.recognition!, b.a.minutes.toDouble())];
          final named = parts.where((b) => b.confirmed != null).firstOrNull;
          return LoadBout(
            joinActivities([for (final b in parts) b.a], seconds, restingHr: restingHr, hrMax: hrMax),
            features: feats.length == parts.length ? ActivityFeatures.merge(feats) : null,
            recognition: recs.isEmpty ? null : mergeRecognitions(recs),
            confirmed: named?.confirmed,
            confirmedTraining: named?.confirmedTraining,
            session: parts.map((b) => b.session).nonNulls.firstOrNull,
            motion: parts.map((b) => b.motion).nonNulls.fold<({String top, double p, List<(String, double)> all})?>(
                null, (a, b) => a == null || b.p > a.p ? b : a),
            hrr: parts.last.hrr,
            hrCeiling: parts.map((b) => b.hrCeiling).nonNulls.fold<int?>(null, (a, b) => a == null || b > a ? b : a),
          );
        }(),
  ];
}

/// Spans away from home (unix s): from leaving a visit at a place named Home
/// to arriving at the next one. Empty without Places or a named Home.
List<(int, int)> _awayFromHome(List<VisitRow> visits, List<PlaceRow> places) {
  final home = [
    for (final v in visits)
      if (savedPlaceAt(v.lat, v.lon, places, accuracyM: v.accuracyM)?.kind == 'home') v,
  ]..sort((a, b) => (a.arriveUtc ?? 0).compareTo(b.arriveUtc ?? 0));
  return [
    for (var i = 0; i + 1 < home.length; i++)
      if (home[i].departUtc != null && home[i + 1].arriveUtc != null) (home[i].departUtc!, home[i + 1].arriveUtc!),
  ];
}

/// Steps, calories, heart-rate zones and fitness for today.
class DayActivity {
  const DayActivity({
    required this.steps,
    required this.distanceM,
    required this.floors,
    required this.energy,
    required this.zones,
    required this.whoMinutes,
    required this.vo2max,
    required this.restingHrTrend,
    this.minutes = const [],
    this.stress = const StressDay(windows: []),
    this.heartRate,
  });

  /// Heart rate while awake: mean, daytime resting, highest held.
  final DayHeartRate? heartRate;

  /// Stress while still and awake (docs/metrics/50-stress.md).
  final StressDay stress;

  /// Since waking, one per minute: (unix seconds, mean heart rate or null,
  /// Load points so far).
  final List<(int, double?, double)> minutes;

  /// From the phone, since midnight; null without motion data.
  final int? steps;
  final double? distanceM;
  final int? floors;

  /// Since midnight; null until the body profile is complete.
  final EnergyBreakdown? energy;

  /// Seconds awake today in zones 1–5 (index 0–4).
  final List<int> zones;

  /// WHO moderate-equivalent minutes in activities today.
  final int whoMinutes;

  /// Uth estimate from HR max and the resting HR trend; null with < 5 nights.
  final double? vo2max;
  final double? restingHrTrend;
}

Second _second(StrapSampleRow r) => Second(
      ts: r.tsEpoch,
      hr: r.hr,
      rrMs: r.rrMs.isEmpty ? const [] : [for (final v in r.rrMs.split(',')) int.parse(v)],
      ax: r.accelX,
      ay: r.accelY,
      az: r.accelZ,
    );

String _phoneKind(PhoneActivityKind k) => switch (k) {
      PhoneActivityKind.vehicle => 'vehicle',
      PhoneActivityKind.cycling => 'cycling',
      PhoneActivityKind.running => 'running',
      PhoneActivityKind.walking => 'walking',
      PhoneActivityKind.stationary => 'stationary',
      PhoneActivityKind.unknown => 'unknown',
    };

// A night under [kMinScoredSleepSeconds] asleep gives no Reserve and stays out
// of the baselines (S2).
NightPhysiology _phys(StoredNight n) => n.asleep < kMinScoredSleepSeconds
    ? const NightPhysiology(lnRmssd: null, restingHr: null)
    : NightPhysiology(lnRmssd: n.lnHrv, restingHr: n.rhr, breathing: n.breathing);

/// How long after a detected bout ends its end is certain (S7).
const Duration kBoutEndCertain = Duration(minutes: 15);

/// Calendar days a baseline looks back (the normal range's 60, spec 10 §3).
const int kNormalDays = 60;

/// Measured nights in [kNormalDays] below which a returning person's Reserve
/// re-learns (owner, 2026-10-31; the normal range's 14).
const int kRelearnNights = 14;

/// Earlier nights for night [i]'s morning level: only those within
/// [kNormalDays] calendar days, so a long gap is not bridged by old nights;
/// and whether night [i] is re-learning (with nights still to go).
({List<NightPhysiology> earlier, int? toGo}) morningWindow(List<StoredNight> nights, List<NightPhysiology> phys, int i) {
  final from = nights[i].wake - kNormalDays * 86400;
  final earlier = [for (var j = 0; j < i; j++) if (nights[j].wake >= from) phys[j]];
  final older = i > 0 && nights[0].wake < from;
  final measured = earlier.where((p) => p.lnRmssd != null && p.restingHr != null).length;
  return (earlier: earlier, toGo: older && measured < kRelearnNights ? kRelearnNights - measured : null);
}

/// [imported]: nights from a WHOOP or NOOP export, which fill the baseline
/// while SAND's own nights are few (docs/features/switching-from-whoop-noop.md).
MorningLevel _morning(List<StoredNight> nights, List<NightPhysiology> phys, int i, List<ImportedNight> imported) {
  final e = morningWindow(nights, phys, i);
  final seed = seedFor(imported, wake: nights[i].wake, firstWake: nights.first.wake, days: kNormalDays);
  final m = morningLevel(phys[i], e.earlier, imported: seed);
  if (e.toGo == null) return m;
  return MorningLevel(
      score: null,
      composite: null,
      zHrv: m.zHrv,
      zRestingHr: m.zRestingHr,
      zBreathing: m.zBreathing,
      baselineNights: m.baselineNights,
      importedNights: m.importedNights,
      seed: m.seed);
}

/// [levels] by calendar day: the last [kNormalDays] days up to the last
/// night's wake, null where no night woke.
List<double?> _byDay(List<StoredNight> nights, List<double?> levels) {
  if (nights.isEmpty) return const [];
  // Calendar dates in UTC, so a DST change does not make a 23 or 25 h day.
  DateTime date(int t) {
    final d = DateTime.fromMillisecondsSinceEpoch(t * 1000);
    return DateTime.utc(d.year, d.month, d.day);
  }

  final end = date(nights.last.wake);
  final out = List<double?>.filled(kNormalDays, null);
  for (var i = 0; i < nights.length; i++) {
    final idx = kNormalDays - 1 - end.difference(date(nights[i].wake)).inDays;
    if (idx >= 0 && idx < kNormalDays && levels[i] != null) out[idx] = levels[i];
  }
  return out;
}

/// Your max heart rate and sex for Load (spec 30): imported WHOOP workouts once
/// there are enough, else the age formula for your sex (Tanaka; Gulati for
/// women) from your birth year; raised by
/// any higher rate SAND has seen held while moving. Men's coefficients until
/// the profile says otherwise.
Future<({double hrMax, Sex sex})> loadHeart(AppDatabase db, DateTime now) async {
  final whoop = await (db.select(db.workouts)..where((w) => w.source.equals(DataSource.whoopExport.name))).get();
  final ceilings = <num>[
    for (final r in await db.allDays())
      if ((jsonDecode(r.payload) as Map)['hrCeiling'] case final num c) c,
  ];
  final p = profile.value;
  final hrMax = personalHrMax(
    age: p.birthYear == null ? null : (now.year - p.birthYear!).toDouble(),
    sex: p.sex ?? Sex.male,
    historyMaxima: [for (final w in whoop) if (w.maxHr case final double m) m],
    heldCeilings: ceilings,
  );
  return (hrMax: hrMax, sex: p.sex ?? Sex.male);
}

/// Stress levels against your own history once there is enough of it
/// (docs/metrics/50-stress.md).
Future<void> _learnStress(AppDatabase db) async {
  final storedSi = <double>[];
  for (final r in await db.allDays()) {
    final p = jsonDecode(r.payload) as Map;
    for (final w in (p['stress'] as List?) ?? const []) {
      storedSi.add(((w as List)[1] as num).toDouble());
    }
  }
  stressBands = StressBands.fromHistory(storedSi) ?? StressBands.learning(storedSi.length);
}

/// The activities in [seconds], named and merged into outings.
Future<List<LoadBout>> _outings(
  AppDatabase db,
  List<Second> seconds,
  DateTime now, {
  required double restingHr,
  required double hrMax,
  required String family,
  required DateTime phoneFrom,
  required int visitsFrom,
}) async {
  // The phone's own activity classification labels what the strap detects.
  final phone = await PhoneMotion.activities(phoneFrom, now);
  final labels = <PhoneLabel>[
    for (var i = 0; i < phone.length; i++)
      PhoneLabel(
        phone[i].start.millisecondsSinceEpoch ~/ 1000,
        i + 1 < phone.length ? phone[i + 1].start.millisecondsSinceEpoch ~/ 1000 : now.millisecondsSinceEpoch ~/ 1000,
        _phoneKind(phone[i].kind),
        phone[i].confidence,
      ),
  ];
  // Places from the phone's visits, then recognition (spec 42).
  try {
    await syncVisits(db);
  } catch (_) {
    // Visits are a bonus; recognition works without them.
  }
  final nowEpoch = now.millisecondsSinceEpoch ~/ 1000;
  final visits = await db.visitsBetween(visitsFrom, nowEpoch + 1);
  final places = await db.allPlaces();
  final labelRows = await db.allActivityLabels();
  final logged = await db.allTrainingSessions();
  // GPS speed while a stretch was open (speed_samples, kept 90 days): riding
  // is cut out and named travel, also when the phone's history has gone.
  final speed = seconds.isEmpty
      ? const <int, double>{}
      : speedByMinute([
          for (final r in await db.speedBetween(seconds.first.ts, seconds.last.ts + 1)) (r.t, r.speedMps, r.accuracyM),
        ]);
  final detected = detectActivities(
    seconds, restingHr: restingHr, hrMax: hrMax, phone: labels, boundaries: _boundaries(labels, visits), speed: speed,
  );
  final pieces = <LoadBout>[];
  for (final a in detected) {
    // Steps over the activity, from the phone (riding: ~0; shopping: slow).
    final steps = await PhoneMotion.steps(
        DateTime.fromMillisecondsSinceEpoch(a.start * 1000), DateTime.fromMillisecondsSinceEpoch(a.end * 1000));
    final f = activityFeatures(
      a, seconds,
      restingHr: restingHr, hrMax: hrMax, utcOffset: now.timeZoneOffset, phone: labels,
      place: placeAt((a.start + a.end) ~/ 2, visits, places)?.place,
      steps: steps?.steps,
      speed: speed,
    );
    // Your answer for this activity: a label covering most of it.
    ActivityLabelRow? mine;
    for (final r in labelRows) {
      final overlap = (a.end < r.endUtc ? a.end : r.endUtc) - (a.start > r.startUtc ? a.start : r.startUtc);
      final shorter = (a.end - a.start) < (r.endUtc - r.startUtc) ? a.end - a.start : r.endUtc - r.startUtc;
      if (overlap > 0 && overlap >= shorter / 2) mine = r;
    }
    final history = [
      for (final r in labelRows)
        if (r != mine && ActivityLabel.byName(r.label) != null && r.features.length > 2)
          LabelledActivity(ActivityFeatures.fromJson(jsonDecode(r.features) as Map<String, Object?>), ActivityLabel.byName(r.label)!),
    ];
    final inside = [for (final s in seconds) if (s.ts >= a.start && s.ts < a.end) s];
    final ended = now.millisecondsSinceEpoch ~/ 1000 - a.end >= 200;
    // A session you logged over most of this activity names it.
    TrainingSessionRow? session;
    for (final s in logged) {
      // An open session counts as running for at most a few hours: one left
      // open by mistake must not name everything after it.
      final nowS = now.millisecondsSinceEpoch ~/ 1000;
      final cap = s.startUtc + kSessionStaleAfter.inSeconds;
      final end = s.endUtc ?? (nowS < cap ? nowS : cap);
      final overlap = (a.end < end ? a.end : end) - (a.start > s.startUtc ? a.start : s.startUtc);
      if (overlap > 0 && overlap >= (a.end - a.start) / 2) session = s;
    }
    var recognition = recognise(f, history: history);
    final motion = await _motionGuess(db, a);
    if (motion != null) {
      // A ride or a vehicle stays travel: a scooter's vibration can look like
      // pedalling to the wrist model.
      final travel = recognition.byRule && recognition.top == ActivityLabel.commute;
      recognition = _withMotion(recognition, motion, name: session == null && mine == null && !travel);
    }
    pieces.add(LoadBout(
      a,
      session: session,
      motion: motion,
      hrr: ended ? heartRateRecovery(seconds, a.end, restingHr: restingHr, hrMax: hrMax)?.drop : null,
      hrCeiling: activityHrCeiling(inside, deviceFamily: family),
      features: f,
      recognition: recognition,
      confirmed: ActivityLabel.byName(mine?.label) ?? (session == null ? null : _labelForSport(session.sport)),
      confirmedTraining: mine?.training,
    ));
  }
  return _mergeOutings(pieces, seconds, restingHr, hrMax, _awayFromHome(visits, places));
}

/// One outing is one entry; only entries above the noise floor are shown,
/// and commutes and errands only when costly (docs/metrics/41, step 7).
({List<LoadBout> bouts, List<LoadBout> minor}) _listed(List<LoadBout> merged, double restingHr, double hrMax, double dayLoad) {
  final bouts = <LoadBout>[], minor = <LoadBout>[];
  for (final b in merged) {
    final named = b.confirmed != null || b.session != null;
    (named || listedOnDay(b.a, b.features, b.activity, restingHr: restingHr, hrMax: hrMax, dayLoadPoints: dayLoad)
            ? bouts
            : minor)
        .add(b);
  }
  return (bouts: bouts, minor: minor);
}

/// Builds today's tank, or null when there is no night from the last 20 hours.
Future<TankToday?> loadTank(AppDatabase db, DateTime now) async {
  // Nights up to [now], so a past day can be rebuilt as it was (daily history).
  final rows = await db.nightsUpTo(now.millisecondsSinceEpoch ~/ 1000);
  if (rows.isEmpty) return null;
  final nights = [for (final r in rows.reversed) StoredNight(r)];
  final last = nights.last;
  final wake = DateTime.fromMillisecondsSinceEpoch(last.wake * 1000);
  if (now.difference(wake) > const Duration(hours: 20) || now.isBefore(wake)) return null;

  // Morning level for every stored night, each against its own earlier nights.
  final phys = [for (final n in nights) _phys(n)];
  final imported = await importedNights(db);
  final levels = <double?>[for (var i = 0; i < phys.length; i++) _morning(nights, phys, i, imported).score];
  final morning = _morning(nights, phys, phys.length - 1, imported);
  final byDay = _byDay(nights, levels);
  final toGo = morningWindow(nights, phys, phys.length - 1).toGo;
  final recent = levels.length > 30 ? levels.sublist(levels.length - 30) : levels;
  final recentNights = nights.length > 30 ? nights.sublist(nights.length - 30) : nights;
  final known = recent.whereType<double>().toList();
  final usual = known.isEmpty ? null : known.reduce((a, b) => a + b) / known.length;

  final restingHr = last.rhr ?? 60;
  // The resting base of heart-rate reserve for every waking number (Load,
  // activities, naps, calories, zones, stress): your mean sleeping heart rate,
  // median of the last 7 nights (docs/metrics/prior-art/waking-rest.md). The
  // trough above is only last night's number.
  final loadRest = wakingRestingHr([for (final n in nights) n.sleepHrMean ?? n.rhr]) ?? restingHr;
  // Max heart rate and Banister coefficients: your own (spec 30, Load).
  final heart = await loadHeart(db, now);
  final hrMax = heart.hrMax, sex = heart.sex;
  await _learnStress(db);
  // Calories and steps are the calendar day you woke on (spec 40), also after
  // midnight while you are still up; from the next midnight they belong to the
  // day of the next wake. (Midnight of [now] gave a day that ends at 03:00 only
  // its last 3 hours.)
  final midnight = DateTime(wake.year, wake.month, wake.day);
  final fromEpoch = midnight.millisecondsSinceEpoch ~/ 1000;
  final samples = await db.strapSamplesBetween(fromEpoch, now.millisecondsSinceEpoch ~/ 1000 + 1);
  final all = [for (final r in samples) _second(r)];
  // Which strap recorded today: WHOOP 5.0's per-second records are layout 18
  // (gen4's are 12 or 24). Motion thresholds differ between the two.
  final family = samples.any((r) => r.layoutVersion == 18) ? 'gen5' : 'gen4';
  final seconds = [for (final s in all) if (s.ts >= last.wake) s];
  final imp = impulse(seconds, restingHr: loadRest, hrMax: hrMax, sex: sex);

  final merged = await _outings(
    db, seconds, now, restingHr: loadRest, hrMax: hrMax, family: family, phoneFrom: wake, visitsFrom: fromEpoch,
  );
  final (:bouts, :minor) = _listed(merged, loadRest, hrMax, loadPoints(imp));
  final lastSleepHours = last.asleep / 3600.0;
  // Short bouts still are not naps and not stress: excluded like activities.
  final busy = [for (final b in merged) (b.a.start, b.a.end)];
  final naps = detectNaps(seconds, restingHr: loadRest, hrMax: hrMax, exclude: busy, notBefore: last.wake + 3600);
  final illness = _illness(nights);
  final day = await _dayActivity(nights, all, seconds, bouts, busy, midnight, now, loadRest, hrMax, sex, loadRest);

  final level = morning.score;
  if (level == null) {
    return TankToday(
      night: last, morning: morning, usual: usual, mornings: recent, morningNights: recentNights, wake: wake,
      lastSleepHours: lastSleepHours, restingHr: restingHr, impulseSoFar: imp, bouts: bouts, minorBouts: minor,
      reserve: null, tomorrow: null, extraSleepHours: 0, day: day, naps: naps, illness: illness, hrMax: hrMax, wakingRest: loadRest,
      morningsByDay: byDay, relearnNightsToGo: toGo,
    );
  }

  final usualLevel = usual ?? level;
  final tomorrow = forecastTomorrow(usual: usualLevel, thisMorning: level, impulse: imp);
  final extra = extraSleepTonight(usual: usualLevel, thisMorning: level, impulse: imp);

  // Bedtime: your usual time of falling asleep (median of recent nights), on
  // the evening after this wake; never earlier than an hour from now.
  final onsetMinutes = [
    for (final n in nights.length > 14 ? nights.sublist(nights.length - 14) : nights)
      _minutesAfterNoon(DateTime.fromMillisecondsSinceEpoch(n.onset * 1000)),
  ]..sort();
  final medianOnset = onsetMinutes[onsetMinutes.length ~/ 2];
  final noon = DateTime(wake.year, wake.month, wake.day, 12);
  // The bedtime is Tonight's plan (docs/metrics/21-sleep-details.md, Tonight),
  // the same one the Sleep tab shows; your usual time of falling asleep until
  // your need is learned.
  final last60 = nights.length > 60 ? nights.sublist(nights.length - 60) : nights;
  final plan = TonightPlan.from(
    recent: last60.length > 30 ? last60.sublist(last60.length - 30) : last60,
    need: sleepNeed([for (final n in last60) n.summary]),
    extraSleepHours: extra,
    naps: naps,
    now: now,
  );
  var bedtime = plan.inBedBy ?? noon.add(Duration(minutes: medianOnset));
  if (bedtime.isBefore(now.add(const Duration(hours: 1)))) bedtime = now.add(const Duration(hours: 1));

  // Cumulative load at each sample, for the day line.
  double reserveAtTime(DateTime t, double loadPts) => reserveAtWithNaps(
        morning: level,
        wake: last.wake,
        at: t.millisecondsSinceEpoch ~/ 1000,
        lastSleepHours: lastSleepHours,
        loadSoFar: loadPts,
        naps: naps,
      );
  final past = <ReservePoint>[];
  var cum = 0.0;
  var nextMark = wake;
  var si = 0;
  final clampedNow = now.isAfter(bedtime) ? bedtime : now;
  while (!nextMark.isAfter(clampedNow)) {
    final markEpoch = nextMark.millisecondsSinceEpoch ~/ 1000;
    while (si < seconds.length && seconds[si].ts <= markEpoch) {
      final hr = seconds[si].hr;
      if (hr != null && hr > 0) cum += impulsePerSecond(hr, loadRest, hrMax, sex: sex);
      si++;
    }
    past.add(ReservePoint(nextMark, reserveAtTime(nextMark, loadPoints(cum))));
    nextMark = nextMark.add(const Duration(minutes: 10));
  }
  final nowValue = reserveAtTime(clampedNow, loadPoints(imp));
  past.add(ReservePoint(clampedNow, nowValue));
  final forecastLine = <ReservePoint>[
    for (var t = clampedNow; !t.isAfter(bedtime); t = t.add(const Duration(minutes: 10)))
      ReservePoint(t, reserveAtTime(t, loadPoints(imp))),
  ];
  final bedtimeValue = reserveAtTime(bedtime, loadPoints(imp));

  // Yesterday's bedtime level, if yesterday has a level and today follows it.
  double yesterdayEnd = level;
  if (nights.length >= 2 && levels[levels.length - 2] != null) {
    final prev = nights[nights.length - 2];
    final gap = last.onset - prev.wake;
    if (gap > 6 * 3600 && gap < 30 * 3600) {
      final prevRows = await db.strapSamplesBetween(prev.wake, last.onset);
      final prevSeconds = [for (final r in prevRows) _second(r)];
      // A day with more than 3 h missing (strap flat or off) has an unknown
      // Load, so no carry-over is assumed rather than a low one (S4).
      final minutes = {for (final x in prevSeconds) x.ts ~/ 60}.length;
      if (gap ~/ 60 - minutes <= kDayMissingPartial.inMinutes) {
        // Yesterday's Load on the base yesterday used: the waking rest of the
        // nights up to yesterday's (not that one night's mean alone).
        final prevRest =
            wakingRestingHr([for (final n in nights.sublist(0, nights.length - 1)) n.sleepHrMean ?? n.rhr]) ?? loadRest;
        final prevImp = impulse(prevSeconds, restingHr: prevRest, hrMax: hrMax, sex: sex);
        yesterdayEnd = reserveAt(
          morning: levels[levels.length - 2]!,
          hoursAwake: gap / 3600,
          lastSleepHours: prev.asleep / 3600.0,
          loadSoFar: loadPoints(prevImp),
        );
      }
    }
  }

  final boutTotal = bouts.fold(0.0, (a, b) => a + b.points);
  final awakeCost = level - reserveAt(morning: level, hoursAwake: clampedNow.difference(wake).inSeconds / 3600,
      lastSleepHours: lastSleepHours, loadSoFar: 0);
  final ledger = <LedgerEntry>[
    LedgerEntry(
      label: 'Sleep',
      detail: '${_hm(last.asleep)} asleep, refilled to ${level.round()}',
      start: DateTime.fromMillisecondsSinceEpoch(last.onset * 1000),
      end: wake,
      amount: level - yesterdayEnd,
      kind: LedgerKind.added,
    ),
    LedgerEntry(
      label: 'Being awake',
      detail: 'sleep pressure building since ${_clock(wake)}',
      start: wake,
      end: clampedNow,
      amount: -awakeCost,
      kind: LedgerKind.spent,
    ),
    for (final b in bouts)
      LedgerEntry(
        label: b.label,
        detail: b.detail,
        start: b.start,
        end: b.end,
        amount: -b.points,
        kind: LedgerKind.spent,
      ),
    for (final (a, b) in naps)
      LedgerEntry(
        label: 'Nap',
        detail: '${(b - a) ~/ 60} min asleep',
        start: DateTime.fromMillisecondsSinceEpoch(a * 1000),
        end: DateTime.fromMillisecondsSinceEpoch(b * 1000),
        amount: reserveAtWithNaps(morning: level, wake: last.wake, at: clampedNow.millisecondsSinceEpoch ~/ 1000,
                lastSleepHours: lastSleepHours, loadSoFar: 0, naps: [(a, b)]) -
            reserveAtWithNaps(morning: level, wake: last.wake, at: clampedNow.millisecondsSinceEpoch ~/ 1000,
                lastSleepHours: lastSleepHours, loadSoFar: 0),
        kind: LedgerKind.added,
      ),
    if (loadPoints(imp) - boutTotal >= 0.5)
      LedgerEntry(
        label: 'Everyday movement',
        detail: minor.isEmpty
            ? 'walking about, standing, light effort'
            : 'walking about, light effort, and ${minor.length} short ${minor.length == 1 ? 'bout' : 'bouts'} under the activity bar',
        start: wake,
        end: clampedNow,
        amount: -(loadPoints(imp) - boutTotal),
        kind: LedgerKind.spent,
      ),
  ];

  final reserve = ReserveToday(
    yesterdayEnd: yesterdayEnd,
    wake: wake,
    wakeValue: level,
    nowValue: nowValue,
    bedtime: bedtime,
    bedtimeValue: bedtimeValue,
    past: past,
    forecast: forecastLine,
    ledger: ledger,
    method: const MethodNote(
      summary: 'Morning level: last night\'s HRV, resting heart rate and breathing compared with your previous '
          '30 nights. Through the day it falls with sleep pressure (two-process model) and with Load, the cost '
          'of raised heart rate (Banister impulse). Tomorrow\'s range: fitted on 753 day pairs of one person\'s '
          'earlier strap history, not on yours yet; half of those mornings landed inside it.',
      citation: 'Plews 2013; Buchheit 2014; Borbély 1982; Daan, Beersma & Borbély 1984; Banister 1991. '
          'docs/metrics/30-sleep-load-reserve.md',
      // Honest for anyone (audit-2026-11 #3): the 0.84 was on one person's WHOOP
      // inputs, not on SAND's own measurements, and the 0–100 scale is theirs.
      confidence: 'Estimate. The scale and the forecast were fitted on one person\'s strap history (826 nights); '
          'SAND\'s own measurements are not checked against a reference yet. Tomorrow: ±16 for half of that person\'s days',
      version: 'tank-v4',
    ),
    tomorrow: (expected: tomorrow.expected, low: tomorrow.low, high: tomorrow.high),
    extraSleepHours: extra,
    measured: true,
  );

  return TankToday(
    night: last, morning: morning, usual: usual, mornings: recent, morningNights: recentNights, wake: wake,
    lastSleepHours: lastSleepHours, restingHr: restingHr, impulseSoFar: imp, bouts: bouts, minorBouts: minor,
    reserve: reserve, tomorrow: tomorrow, extraSleepHours: extra, day: day, naps: naps, illness: illness, hrMax: hrMax, wakingRest: loadRest,
    loadRoom: loadRoom(usual: usualLevel, thisMorning: level, impulseSoFar: imp),
    morningsByDay: byDay, relearnNightsToGo: toGo,
  );
}

/// Today with no night to stand on: what the strap and the phone measured
/// (docs/metrics/30 "A day with no night"; design spec data-gaps §3.2). There
/// is no morning, so there is no Reserve to find here: [TankToday] holds those.
///
/// With no wake to go by, the waking day starts at your usual wake; before
/// that only a detected activity counts, as the rest is most likely sleep.
Future<DayToday> loadMeasuredDay(AppDatabase db, DateTime now) async {
  final nowEpoch = now.millisecondsSinceEpoch ~/ 1000;
  final rows = await db.nightsUpTo(nowEpoch);
  final nights = [for (final r in rows.reversed) StoredNight(r)];
  final midnight = DateTime(now.year, now.month, now.day);
  final lastWake = nights.isEmpty ? null : DateTime.fromMillisecondsSinceEpoch(nights.last.wake * 1000);
  // A wake earlier today, over 20 h ago, still starts the day where it is.
  final woke = lastWake != null && lastWake.isAfter(midnight) ? lastWake : null;
  final from = woke ?? midnight;
  final usual = usualWake(nights.length > 30 ? nights.sublist(nights.length - 30) : nights);
  final wakingFrom = woke ?? DateTime(now.year, now.month, now.day, usual?.hour ?? kDayFromHour, usual?.minute ?? 0);
  final fromEpoch = from.millisecondsSinceEpoch ~/ 1000;
  final wakingEpoch = wakingFrom.millisecondsSinceEpoch ~/ 1000;

  final rest = wakingRestingHr([for (final n in nights) n.sleepHrMean ?? n.rhr]);
  final heart = await loadHeart(db, now);
  final hrMax = heart.hrMax, sex = heart.sex;
  await _learnStress(db);
  final samples = await db.strapSamplesBetween(fromEpoch, nowEpoch + 1);
  final all = [for (final r in samples) _second(r)];
  final family = samples.any((r) => r.layoutVersion == 18) ? 'gen5' : 'gen4';
  // Without a night there is no resting rate to measure Load from.
  final merged = rest == null
      ? const <LoadBout>[]
      : await _outings(db, all, now, restingHr: rest, hrMax: hrMax, family: family, phoneFrom: from, visitsFrom: fromEpoch);
  final busy = [for (final b in merged) (b.a.start, b.a.end)];
  final waking = [
    for (final s in all)
      if (s.ts >= wakingEpoch || busy.any((b) => s.ts >= b.$1 && s.ts < b.$2)) s,
  ];
  final heard = [for (final s in waking) if ((s.hr ?? 0) > 0) s.ts];
  final measured = heard.isNotEmpty;
  // The end of the downloaded data: past it the day is still on the strap.
  final syncedTo = all.isEmpty ? null : DateTime.fromMillisecondsSinceEpoch((all.last.ts + 1) * 1000);
  final imp = !measured || rest == null ? null : impulse(waking, restingHr: rest, hrMax: hrMax, sex: sex);
  final (:bouts, :minor) = rest == null
      ? (bouts: const <LoadBout>[], minor: const <LoadBout>[])
      : _listed(merged, rest, hrMax, loadPoints(imp ?? 0));

  final DayActivity day;
  if (imp != null) {
    day = await _dayActivity(nights, all, waking, bouts, busy, midnight, now, rest!, hrMax, sex, rest);
  } else {
    final steps = await PhoneMotion.steps(midnight, now);
    day = DayActivity(
      steps: steps?.steps, distanceM: steps?.distanceM, floors: steps?.floorsUp,
      energy: null, zones: const [], whoMinutes: 0, vo2max: null, restingHrTrend: null,
    );
  }

  final sessions = <DaySession>[];
  for (final s in await db.allTrainingSessions()) {
    if (s.startUtc < fromEpoch || s.startUtc > nowEpoch) continue;
    final load = await sessionCost(db, s);
    final end = s.endUtc ?? nowEpoch;
    final heardIn = all.where((x) => x.ts >= s.startUtc && x.ts < end && (x.hr ?? 0) > 0).length;
    sessions.add(DaySession(s, load: load, partial: load != null && end - s.startUtc - heardIn >= kNightGapMin.inSeconds));
  }
  sessions.sort((a, b) => a.session.startUtc.compareTo(b.session.startUtc));

  final gaps = await db.gapsBetween(from, now);
  return DayToday(
    from: from,
    wakingFrom: wakingFrom,
    impulseSoFar: imp,
    bouts: bouts,
    minorBouts: minor,
    day: day,
    sessions: sessions,
    coverage: measured
        ? dayCoverage(midnight, byHour: await db.coverageByHour(midnight, now), wake: wakingFrom, now: now, syncedTo: syncedTo)
        : DayCoverage.notMeasured,
    notCounted: notCounted([for (final t in heard) if (t >= wakingEpoch) t], wakingFrom, now, gaps),
    measuredUntil: heard.isEmpty ? null : DateTime.fromMillisecondsSinceEpoch(heard.last * 1000),
  );
}

/// Last night's illness watch over the stored nights (docs/metrics/43).
IllnessNight? _illness(List<StoredNight> nights) {
  if (nights.length < 8) return null;
  String day(int t) {
    final d = DateTime.fromMillisecondsSinceEpoch(t * 1000);
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  final dates = [for (final n in nights) day(n.wake)];
  final temps = skinTempSeries(dates, [for (final n in nights) n.skinTemp]);
  return illnessWatch(
    dates,
    rhr: [for (final n in nights) n.rhr],
    lnHrv: [for (final n in nights) n.lnHrv],
    breathing: [for (final n in nights) n.breathing],
    skinTempRaised: [for (final t in temps) t?.elevated ?? false],
  ).last;
}

/// Minutes from local noon, so nights around midnight sort correctly.
int _minutesAfterNoon(DateTime t) {
  final m = t.hour * 60 + t.minute - 12 * 60;
  return m < 0 ? m + 24 * 60 : m;
}

String _clock(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
String _hm(int seconds) => '${seconds ~/ 3600} h ${(seconds % 3600 ~/ 60).toString().padLeft(2, '0')}';


/// Today's tank, recomputed when a night is analysed, when a strap download
/// goes quiet (at most every 30 s, or 15 min in the background) and every
/// 5 minutes. With no tank it carries the measured day instead.
Stream<TodayNumbers> watchTank(AppDatabase db) {
  late StreamController<TodayNumbers> out;
  final subs = <StreamSubscription<Object?>>[];
  Timer? tick;
  Timer? pending;
  Timer? settle;
  var busy = false;
  var again = false;
  DateTime? lastRun;

  Future<void> run() async {
    if (busy) {
      again = true;
      return;
    }
    busy = true;
    lastRun = DateTime.now();
    try {
      final now = appNow();
      final t = await loadTank(db, now);
      final d = t == null ? await loadMeasuredDay(db, now) : null;
      if (!out.isClosed) out.add((tank: t, day: d));
      // Keep today in the daily history, and finish any day that has ended.
      if (t != null) await saveToday(db, t);
      await updateDays(db);
    } catch (e, st) {
      if (!out.isClosed) out.addError(e, st);
    } finally {
      busy = false;
      if (again) {
        again = false;
        unawaited(run());
      }
    }
  }

  void soon() {
    final since = lastRun == null ? null : DateTime.now().difference(lastRun!);
    final back = WidgetsBinding.instance.lifecycleState;
    final gap = back == AppLifecycleState.paused || back == AppLifecycleState.hidden
        ? const Duration(minutes: 15)
        : const Duration(seconds: 30);
    if (since == null || since > gap) {
      unawaited(run());
    } else {
      pending ??= Timer(gap - since, () {
        pending = null;
        unawaited(run());
      });
    }
  }

  out = StreamController<TodayNumbers>(
    onListen: () {
      subs.add(db.watchRecentNights(limit: 1).listen((_) => unawaited(run())));
      // An imported WHOOP or NOOP export can seed Reserve (switching-from-whoop-noop.md).
      subs.add(db.tableUpdates(TableUpdateQuery.onTable(db.dailyCycles)).listen((_) => unawaited(run())));
      // New strap data: once the download goes quiet, not after every batch.
      subs.add(db.strapSaved.listen((_) {
        settle?.cancel();
        settle = Timer(const Duration(seconds: 5), soon);
      }));
      // Your answers and places change what activities are called: at once.
      subs.add(db.watchActivityLabels().skip(1).listen((_) => unawaited(run())));
      subs.add(db.watchPlaces().skip(1).listen((_) => unawaited(run())));
      subs.add(db.watchTrainingSessions().skip(1).listen((_) => unawaited(run())));
      tick = Timer.periodic(const Duration(minutes: 5), (_) => unawaited(run()));
    },
    onCancel: () {
      tick?.cancel();
      pending?.cancel();
      settle?.cancel();
      for (final s in subs) {
        s.cancel();
      }
      subs.clear();
    },
  );
  return out.stream;
}

Future<DayActivity> _dayActivity(
  List<StoredNight> nights,
  List<Second> sinceMidnight,
  List<Second> awake,
  List<LoadBout> bouts,
  List<(int, int)> busy,
  DateTime midnight,
  DateTime now,
  double restingHr,
  double hrMax,
  Sex sex,
  double loadRest,
) async {
  // The calendar day from [midnight], up to now.
  final dayEnd = DateTime(midnight.year, midnight.month, midnight.day + 1);
  final until = now.isBefore(dayEnd) ? now : dayEnd;
  final steps = await PhoneMotion.steps(midnight, until);
  final last = nights.last;
  bool asleep(int ts) =>
      ts >= last.onset && ts < last.wake && !last.wakeBouts.any((b) => ts >= b.$1 && ts < b.$2);

  // Calories since midnight: measured seconds, plus resting energy for any
  // time the strap has no record of (no reading, no activity claimed).
  EnergyBreakdown? energyToday;
  final body = profile.value.toBody(now);
  if (body != null) {
    final fromTs = midnight.millisecondsSinceEpoch ~/ 1000, untilTs = until.millisecondsSinceEpoch ~/ 1000;
    final measured = [for (final s in sinceMidnight) if (s.ts >= fromTs && s.ts < untilTs) s];
    final e = energy(measured, profile: body, restingHr: restingHr, hrMax: hrMax, asleep: asleep);
    final gap = (untilTs - fromTs) - e.coveredSeconds;
    final fill = gap > 0 ? bmrKcalPerDay(body) / 86400 * kAwakeRestFactor * gap : 0.0;
    energyToday = EnergyBreakdown(
      restingKcal: e.restingKcal + fill,
      activeKcal: e.activeKcal,
      coveredSeconds: e.coveredSeconds,
    );
  }

  final zones = zoneSeconds(awake, restingHr: restingHr, hrMax: hrMax);
  var who = 0;
  for (final b in bouts) {
    // WHO 2020: walking counts too; commutes and raised heart rate at rest never do.
    if (b.activity == ActivityLabel.commute ||
        b.activity == ActivityLabel.raisedAtRest ||
        b.a.kind == ActivityKind.commute ||
        b.a.kind == ActivityKind.raisedAtRest) {
      continue;
    }
    final inside = [for (final s in awake) if (s.ts >= b.a.start && s.ts < b.a.end) s];
    who += whoEquivalentMinutes(zoneSeconds(inside, restingHr: restingHr, hrMax: hrMax));
  }

  final rhrs = [
    for (final n in nights.length > 14 ? nights.sublist(nights.length - 14) : nights)
      if ((n.sleepHrMean ?? n.rhr) != null) (n.sleepHrMean ?? n.rhr)!,
  ]..sort();
  final trend = rhrs.length >= 5 ? rhrs[rhrs.length ~/ 2] : null;

  return DayActivity(
    steps: steps?.steps,
    distanceM: steps?.distanceM,
    floors: steps?.floorsUp,
    energy: energyToday,
    zones: zones,
    whoMinutes: who,
    vo2max: trend == null ? null : vo2maxUth(hrMax: hrMax, restingHr: trend, sex: sex),
    restingHrTrend: trend,
    minutes: _minutes(awake, loadRest, hrMax, sex),
    heartRate: dayHeartRate(awake, restingHr: restingHr, hrMax: hrMax),
    stress: StressDay(
      windows: stressWindows(awake, restingHr: restingHr, hrMax: hrMax, exclude: busy),
    ),
  );
}

List<(int, double?, double)> _minutes(List<Second> awake, double restingHr, double hrMax, Sex sex) {
  if (awake.isEmpty) return const [];
  final out = <(int, double?, double)>[];
  var cum = 0.0, i = 0;
  for (var m = awake.first.ts ~/ 60; m <= awake.last.ts ~/ 60; m++) {
    var sum = 0, n = 0;
    while (i < awake.length && awake[i].ts ~/ 60 == m) {
      final hr = awake[i].hr;
      if (hr != null && hr > 0) {
        sum += hr;
        n++;
        cum += impulsePerSecond(hr, restingHr, hrMax, sex: sex);
      }
      i++;
    }
    out.add((m * 60, n >= 20 ? sum / n : null, loadPoints(cum)));
  }
  return out;
}

ActivityLabel _labelForSport(String sport) => switch (sport) {
      'lift' => ActivityLabel.lift,
      'bjj' => ActivityLabel.bjj,
      'run' => ActivityLabel.run,
      'walk' => ActivityLabel.walk,
      'ride' => ActivityLabel.ride,
      'swim' => ActivityLabel.swim,
      'football' => ActivityLabel.football,
      _ => ActivityLabel.other,
    };

extension ReserveNow on TankToday {
  /// Reserve right now: the measured morning level, less the awake drain and
  /// Load so far (docs/metrics/30 §4). Null until a morning is measured.
  double? reserveNow(DateTime now) {
    final level = morning.score;
    if (level == null) return null;
    return reserveAtWithNaps(
      morning: level,
      wake: wake.millisecondsSinceEpoch ~/ 1000,
      at: now.millisecondsSinceEpoch ~/ 1000,
      lastSleepHours: lastSleepHours,
      loadSoFar: loadSoFar,
      naps: naps,
    );
  }
}
