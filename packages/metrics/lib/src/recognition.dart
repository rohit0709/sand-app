import 'dart:math' as math;

import 'activity.dart';
import 'second.dart';

// Recognising what an activity was. Spec: docs/metrics/42-activity-recognition.md.
//
// 1. Features: duration, time, heart-rate level and bursts, wrist movement and
//    orientation, the phone's activity, whether the phone was left behind,
//    and the place.
// 2. Firm rules first (the phone sure of a vehicle, a ride, a run, a walk).
// 3. Otherwise written priors, blended with a nearest-neighbour vote over the
//    activities you confirmed, which takes over as your labels accumulate.
// 4. A probability per label, the evidence behind it, and how sure it is.
//    A sport (lifting, BJJ, football, swimming) is named only with strong
//    evidence; otherwise a neutral label is shown and SAND asks.
// 5. Pieces of one outing merge into one entry, and an entry is shown as an
//    activity only above the noise floor (docs/metrics/41-activity-detection.md).

enum ActivityLabel {
  walk('Walk', training: false),
  run('Run', training: true),
  ride('Ride', training: true),
  lift('Lifting', training: true),
  bjj('BJJ', training: true),
  football('Football', training: true),
  swim('Swim', training: true),
  play('Active play', training: false),
  other('Exercise', training: true),
  chores('Errands and chores', training: false),
  commute('Commute', training: false),
  raisedAtRest('Raised heart rate', training: false);

  const ActivityLabel(this.title, {required this.training});
  final String title;

  /// Whether it counts as training. Walks, play and chores only add to Load,
  /// unless a program planned them (decided 2026-10-18).
  final bool training;

  static ActivityLabel? byName(String? n) {
    for (final l in values) {
      if (l.name == n) return l;
    }
    return null;
  }
}

/// Kinds a saved place can have.
const kPlaceKinds = ['home', 'office', 'gym', 'academy', 'pool', 'pitch', 'other'];

/// Wrist movement above which a minute counts as busy (deg/s of forearm angle
/// change). A first value; to be tuned on confirmed activities.
const double kBusyMovement = 6.0;

/// Wrist movement from which a minute looks like walking (deg/s): walking
/// minutes on 2026-10-20 swung 9–19, the scooter ride after them 1–3.
const double kFootMovement = 4.0;

/// Errands need walking evidence in most of their minutes: slow steps spread
/// over the outing, not a walk averaged with a ride.
const double kErrandsFootShare = 0.6;

/// Errands carry the phone: below this share of minutes with the phone
/// stationary. On errands it moves with you (18 and 19 Oct: 0 % stationary);
/// at the gym it lies on a bench between sets while you walk to the rack, so
/// the steps look like shopping (sessions on 20–22 Oct: 39–51 % stationary;
/// the 21 Oct Legs session was half called errands, then joined to the ride
/// home as a Commute).
const double kErrandsStillPhone = 0.3;

class ActivityFeatures {
  const ActivityFeatures({
    required this.minutes,
    required this.hour,
    required this.weekday,
    required this.hrFrac,
    required this.peakFrac,
    required this.bursts,
    required this.movement,
    required this.stillShare,
    required this.busyShare,
    required this.gx,
    required this.gy,
    required this.gz,
    required this.spread,
    required this.phone,
    required this.phoneLeftBehind,
    this.phoneAny = const {},
    this.stepsPerMin,
    this.footShare,
    this.speedKmh,
    this.rideShare,
    this.placeKey,
    this.placeKind,
    this.placeName,
  });

  final double minutes;

  /// Local hour (0–23) and weekday (1 Monday … 7 Sunday) at the start.
  final int hour;
  final int weekday;

  /// Mean and peak heart rate as a fraction of heart-rate reserve.
  final double hrFrac;
  final double peakFrac;

  /// Rises of 15 % of reserve from a local low (sets, rounds, sprints).
  final int bursts;

  /// Median wrist movement per minute (deg/s); shares of still and busy minutes.
  final double movement;
  final double stillShare;
  final double busyShare;

  /// Mean direction of gravity on the strap (unit vector), and how much it
  /// wandered: 0 = held in one orientation, towards 1 = constantly turning.
  final double gx, gy, gz;
  final double spread;

  /// Share of minutes under each phone activity ('vehicle', 'cycling',
  /// 'running', 'walking', 'stationary'); the rest had no phone reading.
  final Map<String, double> phone;

  /// Share of minutes the phone sat still while the wrist was moving: the
  /// phone was on a bench or in a bag.
  final double phoneLeftBehind;

  /// Phone activity shares counting every confidence, low included: a scooter
  /// often reads as a low-confidence vehicle.
  final Map<String, double> phoneAny;

  /// Steps per minute from the phone's pedometer over the activity; null
  /// without phone data. Riding and driving: about 0. Shopping: 10–70.
  /// Walking for its own sake: 90 or more.
  final double? stepsPerMin;

  /// Share of minutes with walking evidence of their own: the phone said
  /// walking or running (any confidence), or the wrist moved like a walk
  /// ([kFootMovement] or more). A ride has a steady wrist and no steps even
  /// when the walk to it lifts the average (2026-10-20). Null on features
  /// stored before 2026-10-21.
  final double? footShare;

  /// 75th percentile of the minutes' GPS speed (km/h) over the minutes that
  /// have one; null when the phone recorded no speed.
  final double? speedKmh;

  /// Share of the activity's minutes at riding speed ([kRideSpeedKmh] or
  /// more); null when the phone recorded no speed.
  final double? rideShare;

  double any(String k) => phoneAny[k] ?? 0;

  /// Share of minutes the phone was moving (anything but stationary or no reading).
  double get phoneMoving => any('vehicle') + any('cycling') + any('running') + any('walking') + any('unknown');

  /// Where it happened: a saved place's id, or a ~100 m grid cell for places
  /// not yet named; its kind and name when saved.
  final String? placeKey;
  final String? placeKind;
  final String? placeName;

  double p(String k) => phone[k] ?? 0;

  /// Features of one entry made of [parts] (one outing): durations add,
  /// bursts add, the peak is the highest, and everything else is the
  /// minute-weighted mean. Time and weekday are the first part's; the place
  /// is the longest part's.
  static ActivityFeatures merge(List<ActivityFeatures> parts) {
    if (parts.length == 1) return parts.single;
    final total = parts.fold(0.0, (a, f) => a + f.minutes);
    double w(double Function(ActivityFeatures) v) =>
        total <= 0 ? 0 : parts.fold(0.0, (a, f) => a + v(f) * f.minutes) / total;
    Map<String, double> shares(Map<String, double> Function(ActivityFeatures) m) {
      final out = <String, double>{};
      for (final f in parts) {
        for (final e in m(f).entries) {
          out[e.key] = (out[e.key] ?? 0) + e.value * f.minutes / math.max(1e-9, total);
        }
      }
      return out;
    }

    final stepped = [for (final f in parts) if (f.stepsPerMin != null) f];
    final sped = [for (final f in parts) if (f.rideShare != null) f];
    final stepMinutes = stepped.fold(0.0, (a, f) => a + f.minutes);
    final longest = parts.reduce((a, b) => b.minutes > a.minutes ? b : a);
    return ActivityFeatures(
      minutes: total,
      hour: parts.first.hour,
      weekday: parts.first.weekday,
      hrFrac: w((f) => f.hrFrac),
      peakFrac: parts.map((f) => f.peakFrac).reduce(math.max),
      bursts: parts.fold(0, (a, f) => a + f.bursts),
      movement: w((f) => f.movement),
      stillShare: w((f) => f.stillShare),
      busyShare: w((f) => f.busyShare),
      gx: w((f) => f.gx),
      gy: w((f) => f.gy),
      gz: w((f) => f.gz),
      spread: w((f) => f.spread),
      phone: shares((f) => f.phone),
      phoneLeftBehind: w((f) => f.phoneLeftBehind),
      phoneAny: shares((f) => f.phoneAny),
      stepsPerMin: stepped.isEmpty || stepMinutes <= 0
          ? null
          : stepped.fold(0.0, (a, f) => a + f.stepsPerMin! * f.minutes) / stepMinutes,
      footShare: parts.every((f) => f.footShare != null) ? w((f) => f.footShare!) : null,
      speedKmh: sped.isEmpty ? null : sped.map((f) => f.speedKmh ?? 0).reduce(math.max),
      rideShare: sped.isEmpty ? null : w((f) => f.rideShare ?? 0),
      placeKey: longest.placeKey,
      placeKind: longest.placeKind,
      placeName: longest.placeName,
    );
  }

  Map<String, Object?> toJson() => {
        'minutes': minutes, 'hour': hour, 'weekday': weekday, 'hrFrac': hrFrac, 'peakFrac': peakFrac,
        'bursts': bursts, 'movement': movement, 'stillShare': stillShare, 'busyShare': busyShare,
        'gx': gx, 'gy': gy, 'gz': gz, 'spread': spread, 'phone': phone, 'phoneLeftBehind': phoneLeftBehind,
        'phoneAny': phoneAny, 'stepsPerMin': stepsPerMin, 'footShare': footShare,
        'speedKmh': speedKmh, 'rideShare': rideShare,
        'placeKey': placeKey, 'placeKind': placeKind, 'placeName': placeName,
      };

  static ActivityFeatures fromJson(Map<String, Object?> j) {
    double d(String k) => (j[k] as num?)?.toDouble() ?? 0;
    return ActivityFeatures(
      minutes: d('minutes'), hour: (j['hour'] as num?)?.toInt() ?? 0, weekday: (j['weekday'] as num?)?.toInt() ?? 1,
      hrFrac: d('hrFrac'), peakFrac: d('peakFrac'), bursts: (j['bursts'] as num?)?.toInt() ?? 0,
      movement: d('movement'), stillShare: d('stillShare'), busyShare: d('busyShare'),
      gx: d('gx'), gy: d('gy'), gz: d('gz'), spread: d('spread'),
      phone: {for (final e in ((j['phone'] as Map?) ?? const {}).entries) e.key as String: (e.value as num).toDouble()},
      phoneLeftBehind: d('phoneLeftBehind'),
      phoneAny: {for (final e in ((j['phoneAny'] as Map?) ?? const {}).entries) e.key as String: (e.value as num).toDouble()},
      stepsPerMin: (j['stepsPerMin'] as num?)?.toDouble(),
      footShare: (j['footShare'] as num?)?.toDouble(),
      speedKmh: (j['speedKmh'] as num?)?.toDouble(),
      rideShare: (j['rideShare'] as num?)?.toDouble(),
      placeKey: j['placeKey'] as String?, placeKind: j['placeKind'] as String?, placeName: j['placeName'] as String?,
    );
  }
}

/// Where you were at a moment: from the phone's visits and saved places.
class PlaceAt {
  const PlaceAt(this.key, {this.kind, this.name});
  final String key;
  final String? kind;
  final String? name;
}

/// Features of [a] from the 1 Hz [seconds] that cover it, the phone's
/// activity labels, and the place at its middle. [utcOffset] gives local time.
ActivityFeatures activityFeatures(
  DetectedActivity a,
  List<Second> seconds, {
  required double restingHr,
  required double hrMax,
  required Duration utcOffset,
  List<PhoneLabel> phone = const [],
  PlaceAt? place,
  int? steps,
  Map<int, double> speed = const {},
}) {
  final inside = [for (final s in seconds) if (s.ts >= a.start && s.ts < a.end) s];
  final reserve = math.max(1.0, hrMax - restingHr);

  // Per minute: mean heart rate, movement, gravity direction.
  final byMin = <int, List<Second>>{};
  for (final s in inside) {
    byMin.putIfAbsent(s.ts ~/ 60, () => []).add(s);
  }
  final keys = byMin.keys.toList()..sort();
  final minuteHr = <double>[];
  final moves = <double>[];
  var sx = 0.0, sy = 0.0, sz = 0.0, nG = 0;
  for (final k in keys) {
    final ss = byMin[k]!;
    final hrs = [for (final s in ss) if (s.hr != null && s.hr! > 0) s.hr!];
    if (hrs.length >= 30) minuteHr.add(hrs.reduce((x, y) => x + y) / hrs.length);
    double? prev;
    var sum = 0.0, n = 0;
    for (final s in ss) {
      final x = s.ax, y = s.ay, z = s.az;
      if (x == null || y == null || z == null) {
        prev = null;
        continue;
      }
      final m = math.sqrt(x * x + y * y + z * z);
      if (m < 1e-6) continue;
      sx += x / m;
      sy += y / m;
      sz += z / m;
      nG++;
      final ang = math.atan2(z, math.sqrt(x * x + y * y)) * 180 / math.pi;
      if (prev != null) {
        sum += (ang - prev).abs();
        n++;
      }
      prev = ang;
    }
    if (n > 0) moves.add(sum / n);
  }
  final sorted = [...moves]..sort();
  final movement = sorted.isEmpty ? 0.0 : sorted[sorted.length ~/ 2];
  final still = moves.where((v) => v < kStillMovement).length;
  final busy = moves.where((v) => v > kBusyMovement).length;
  final gLen = nG == 0 ? 0.0 : math.sqrt(sx * sx + sy * sy + sz * sz) / nG;

  // Phone shares, and minutes when the phone sat still while the wrist moved.
  String? phoneAt(int ts) {
    for (final p in phone) {
      if (ts >= p.start && ts < p.end && p.confidence >= 1) return p.kind;
    }
    return null;
  }

  String? anyAt(int ts) {
    for (final p in phone) {
      if (ts >= p.start && ts < p.end) return p.kind;
    }
    return null;
  }

  final shares = <String, double>{};
  final anyShares = <String, double>{};
  var leftBehind = 0, onFoot = 0;
  final total = math.max(1, (a.end - a.start) ~/ 60);
  for (var i = 0; i < keys.length; i++) {
    final k = phoneAt(keys[i] * 60 + 30);
    if (k != null) shares[k] = (shares[k] ?? 0) + 1;
    final ka = anyAt(keys[i] * 60 + 30);
    if (ka != null) anyShares[ka] = (anyShares[ka] ?? 0) + 1;
    if (k == 'stationary' && i < moves.length && moves[i] > 3) leftBehind++;
    if (ka == 'walking' || ka == 'running' || (i < moves.length && moves[i] >= kFootMovement)) onFoot++;
  }
  shares.updateAll((_, v) => v / total);
  anyShares.updateAll((_, v) => v / total);

  // Speed: the minutes with a GPS reading.
  final speeds = [for (var k = a.start ~/ 60; k < a.end ~/ 60; k++) ?speed[k]]..sort();
  final riding = speeds.where((v) => v >= kRideSpeedKmh).length;

  final local = DateTime.fromMillisecondsSinceEpoch(a.start * 1000, isUtc: true).add(utcOffset);
  return ActivityFeatures(
    minutes: (a.end - a.start) / 60,
    hour: local.hour,
    weekday: local.weekday,
    hrFrac: ((a.meanHr - restingHr) / reserve).clamp(0.0, 1.5),
    peakFrac: ((a.peakHr - restingHr) / reserve).clamp(0.0, 1.5),
    bursts: countBursts(minuteHr, restingHr, hrMax),
    movement: movement,
    stillShare: moves.isEmpty ? 0 : still / moves.length,
    busyShare: moves.isEmpty ? 0 : busy / moves.length,
    gx: nG == 0 ? 0 : sx / nG,
    gy: nG == 0 ? 0 : sy / nG,
    gz: nG == 0 ? 0 : sz / nG,
    spread: nG == 0 ? 0 : (1 - gLen).clamp(0.0, 1.0),
    phone: shares,
    phoneLeftBehind: moves.isEmpty ? 0 : leftBehind / moves.length,
    phoneAny: anyShares,
    stepsPerMin: steps == null ? null : steps / math.max(1.0, (a.end - a.start) / 60),
    footShare: keys.isEmpty ? 0 : onFoot / keys.length,
    speedKmh: speeds.isEmpty ? null : speeds[math.min(speeds.length - 1, (speeds.length * 3) ~/ 4)],
    rideShare: speeds.isEmpty ? null : riding / total,
    placeKey: place?.key,
    placeKind: place?.kind,
    placeName: place?.name,
  );
}

/// Rises of 15 % of heart-rate reserve from a local low, over per-minute
/// heart rates (the same rule the detector uses for "intermittent").
int countBursts(List<double> minuteHr, double restingHr, double hrMax) {
  if (minuteHr.length < 3) return 0;
  final step = 0.15 * (hrMax - restingHr);
  var low = minuteHr.first, rises = 0;
  var climbing = false;
  for (final v in minuteHr.skip(1)) {
    if (v < low) {
      low = v;
      climbing = false;
    } else if (!climbing && v - low >= step) {
      rises++;
      climbing = true;
    } else if (climbing && v < low + step / 3) {
      low = v;
      climbing = false;
    }
  }
  return rises;
}

/// How sure the recognition is, and so how it is shown.
enum Certainty {
  /// Labelled silently.
  sure,

  /// Shown as a guess ("Football?") with alternatives one tap away.
  guess,

  /// Shown as "What was this?".
  ask,
}

class Recognition {
  const Recognition(this.probabilities, this.evidence, {this.byRule = false, this.learnedFrom = 0, this.neutral});

  /// Every label's probability, highest first.
  final List<(ActivityLabel, double)> probabilities;

  /// Short reasons for the top label, strongest first.
  final List<String> evidence;

  /// Decided by a firm rule (the phone was sure).
  final bool byRule;

  /// How many of your confirmed activities the vote drew on.
  final int learnedFrom;

  /// Set when the scores point to a sport but nothing confirms it (no place,
  /// plan or answers of yours): the neutral label shown instead, while SAND
  /// asks. [top] stays the scored label, for the choices and the record.
  final ActivityLabel? neutral;

  ActivityLabel get top => probabilities.first.$1;
  double get confidence => probabilities.first.$2;

  /// What it is shown as: the neutral label when one was chosen, else [top].
  ActivityLabel get shown => neutral ?? top;

  Certainty get certainty {
    if (neutral != null) return Certainty.ask;
    final second = probabilities.length > 1 ? probabilities[1].$2 : 0.0;
    if (confidence >= 0.8 && confidence - second >= 0.3) return Certainty.sure;
    if (confidence >= 0.4) return Certainty.guess;
    return Certainty.ask;
  }
}

/// A confirmed activity: its features and what you said it was.
class LabelledActivity {
  const LabelledActivity(this.features, this.label);
  final ActivityFeatures features;
  final ActivityLabel label;
}

/// Minimum confirmed activities before the vote is used at all.
const int kMinExamples = 3;

/// Labels what an activity was, from its features and your confirmed history.
Recognition recognise(ActivityFeatures f, {List<LabelledActivity> history = const []}) {
  // Firm rules: the phone was sure (same thresholds as detection v1).
  final rule = _rule(f);
  if (rule != null) return Recognition([(rule.$1, 0.95), for (final l in ActivityLabel.values) if (l != rule.$1) (l, 0.05 / 11)], [rule.$2], byRule: true);

  final (scores, reasons) = _priors(f);
  final prior = _softmax(scores);

  var probs = prior;
  var used = 0;
  if (history.length >= kMinExamples) {
    final vote = _vote(f, history);
    used = history.length;
    // The more you have confirmed, the more your own history decides.
    final w = math.min(0.85, history.length / 20);
    probs = {for (final l in ActivityLabel.values) l: (1 - w) * (prior[l] ?? 0) + w * (vote[l] ?? 0)};
  }
  final ranked = probs.entries.map((e) => (e.key, e.value)).toList()..sort((a, b) => b.$2.compareTo(a.$2));
  final top = ranked.first.$1;
  final why = [...?reasons[top]];
  final same = used > 0 ? history.where((h) => h.label == top).length : 0;
  if (same > 0) why.add('like $same ${same == 1 ? 'activity' : 'activities'} you confirmed as ${top.title.toLowerCase()}');

  // A sport needs strong evidence: its place, your answers, or near certainty.
  // Heart rate and wrist movement alone cannot tell BJJ from football from
  // play (13 min of football at home was called BJJ, 2026-10-18).
  ActivityLabel? neutral;
  final sure = ranked.first.$2 >= 0.8 && ranked.first.$2 - ranked[1].$2 >= 0.3;
  if (kSportPlaces.containsKey(top) && f.placeKind != kSportPlaces[top] && same < kMinSportAnswers && !sure) {
    neutral = f.placeKind == 'home' ? ActivityLabel.play : ActivityLabel.other;
    why.insert(0, 'could be ${top.title.toLowerCase()} (${(ranked.first.$2 * 100).round()} %), '
        'but nothing confirms a sport: no matching place or answers yet');
  }
  return Recognition(ranked, why, learnedFrom: used, neutral: neutral);
}

/// Sports, and the kind of place that confirms each.
const kSportPlaces = {
  ActivityLabel.lift: 'gym',
  ActivityLabel.bjj: 'academy',
  ActivityLabel.football: 'pitch',
  ActivityLabel.swim: 'pool',
};

/// Confirmed activities of a sport that let SAND name it without its place.
const int kMinSportAnswers = 2;

/// What an activity is shown as: your answer, else a sure or likely guess,
/// else the neutral label; null when SAND has no reasonable guess.
ActivityLabel? shownLabel(Recognition? r, {ActivityLabel? confirmed}) {
  if (confirmed != null) return confirmed;
  if (r == null) return null;
  if (r.neutral != null) return r.neutral;
  return r.certainty == Certainty.ask ? null : r.top;
}

/// Places where training happens: travel and errands rules never apply there.
const _trainingPlaces = {'gym', 'academy', 'pool', 'pitch'};

(ActivityLabel, String)? _rule(ActivityFeatures f) {
  final atTraining = _trainingPlaces.contains(f.placeKind);
  final spm = f.stepsPerMin;
  // Speed is physics: half the minutes at riding speed is travel, whatever the
  // heart rate, the wrist or the phone's guess (a scooter reads as cycling or
  // unknown, and riding it in traffic raises the heart rate; 2026-11-03).
  // A run stays a run: an arm swinging like a walk, or the phone on foot.
  final onFoot = f.movement >= kRideMaxMovement || f.any('walking') + f.any('running') >= 0.5;
  if ((f.rideShare ?? 0) >= 0.5 && !onFoot) {
    return (ActivityLabel.commute, 'moving at ${f.speedKmh!.round()} km/h: riding, not exercise');
  }
  if (f.p('vehicle') >= 0.5) return (ActivityLabel.commute, 'the phone was in a vehicle');
  // Scooters and bikes often read as a low-confidence vehicle, or as a moving
  // phone with almost no steps.
  if (!atTraining && f.any('vehicle') >= 0.3) return (ActivityLabel.commute, 'the phone was mostly in a vehicle');
  if (!atTraining && spm != null && spm < 5 && f.phoneMoving >= 0.5 && f.bursts < 3) {
    return (ActivityLabel.commute, 'the phone was moving with almost no steps: riding');
  }
  if (f.p('cycling') >= 0.5) return (ActivityLabel.ride, 'the phone said cycling');
  if (f.p('running') >= 0.3) return (ActivityLabel.run, 'the phone said running');
  // The phone's own "walking" for most of it wins: a walk with stops averages
  // few steps a minute too (your 17:21 walk, 2026-10-18: 52).
  if (f.p('walking') >= 0.5 && f.bursts < 3) return (ActivityLabel.walk, 'the phone said walking');
  // Slow, stop-start steps with a light heart rate: errands, not a walk. The
  // steps must be spread over its minutes: a walk then a ride averages 21 a
  // minute too (2026-10-20).
  if (!atTraining && f.bursts < 3 && f.hrFrac < 0.45 && spm != null && spm >= 8 && spm < 70 &&
      (f.footShare ?? 1) >= kErrandsFootShare && f.p('stationary') < kErrandsStillPhone) {
    return (ActivityLabel.chores, 'slow, stop-start walking (${spm.round()} steps a minute): errands');
  }
  if (f.stillShare >= 0.7 && f.p('stationary') >= 0.5) return (ActivityLabel.raisedAtRest, 'wrist and phone both still');
  return null;
}

/// Written priors: hypotheses until your confirmed activities replace them.
(Map<ActivityLabel, double>, Map<ActivityLabel, List<String>>) _priors(ActivityFeatures f) {
  final s = {for (final l in ActivityLabel.values) l: 0.0};
  final why = <ActivityLabel, List<String>>{};
  void add(ActivityLabel l, double v, [String? reason]) {
    s[l] = s[l]! + v;
    if (reason != null && v >= 0.8) (why[l] ??= []).add(reason);
  }

  final at = f.placeName ?? f.placeKind;
  final kind = f.placeKind;
  final bursty = f.bursts >= 3;
  add(ActivityLabel.lift, kind == 'gym' ? 3 : 0, 'at $at');
  add(ActivityLabel.bjj, kind == 'academy' ? 3 : 0, 'at $at');
  add(ActivityLabel.football, kind == 'pitch' ? 3 : 0, 'at $at');
  add(ActivityLabel.swim, kind == 'pool' ? 4 : 0, 'at $at');
  add(ActivityLabel.play, kind == 'home' ? 1.5 : 0, 'at home');
  add(ActivityLabel.chores, kind == 'home' ? 1.2 : 0, 'at home');

  if (bursty) {
    final r = '${f.bursts} bursts of effort';
    add(ActivityLabel.lift, 1.2, r);
    add(ActivityLabel.bjj, 1.2, r);
    add(ActivityLabel.football, 1.0, r);
    add(ActivityLabel.play, 0.4);
  } else {
    add(ActivityLabel.swim, 0.6);
    add(ActivityLabel.other, 0.4);
  }
  // Lifting: the wrist rests between sets. Grappling and play: always moving.
  if (f.stillShare >= 0.3 && f.busyShare < 0.3) add(ActivityLabel.lift, 1.0, 'wrist still between efforts');
  if (f.busyShare >= 0.3) {
    add(ActivityLabel.bjj, 0.9, 'wrist busy throughout');
    add(ActivityLabel.football, 0.8, 'wrist busy throughout');
    add(ActivityLabel.play, 0.5);
    add(ActivityLabel.lift, -0.8);
  }
  if (f.spread >= 0.4) add(ActivityLabel.bjj, 0.8, 'arm orientation changing constantly');
  if (f.phoneLeftBehind >= 0.5) {
    add(ActivityLabel.football, 0.4);
    add(ActivityLabel.bjj, 0.4);
    add(ActivityLabel.swim, 0.4);
  }
  if (f.minutes < 30) add(ActivityLabel.play, 0.4);
  if (f.minutes >= 45) {
    add(ActivityLabel.lift, 0.3);
    add(ActivityLabel.bjj, 0.3);
  }
  if (f.hrFrac < 0.45 && f.p('walking') >= 0.1) add(ActivityLabel.chores, 0.7, 'light effort, moving around');
  add(ActivityLabel.walk, 3 * f.p('walking'));
  add(ActivityLabel.run, 4 * f.p('running'));
  add(ActivityLabel.ride, 4 * f.p('cycling'));
  add(ActivityLabel.commute, 4 * f.p('vehicle'));
  add(ActivityLabel.raisedAtRest, f.stillShare >= 0.7 ? 1.5 : -2);
  add(ActivityLabel.other, 0.3);
  return (s, why);
}

Map<ActivityLabel, double> _softmax(Map<ActivityLabel, double> s) {
  final m = s.values.reduce(math.max);
  final e = {for (final x in s.entries) x.key: math.exp(x.value - m)};
  final sum = e.values.reduce((a, b) => a + b);
  return {for (final x in e.entries) x.key: x.value / sum};
}

List<double> _vector(ActivityFeatures f) => [
      math.log(math.max(1, f.minutes)),
      math.sin(2 * math.pi * f.hour / 24),
      math.cos(2 * math.pi * f.hour / 24),
      f.hrFrac,
      f.peakFrac,
      f.bursts / math.max(1, f.minutes) * 10,
      math.log(1 + f.movement),
      f.stillShare,
      f.busyShare,
      f.gx,
      f.gy,
      f.gz,
      f.spread,
      f.p('vehicle'),
      f.p('cycling'),
      f.p('running'),
      f.p('walking'),
      f.p('stationary'),
      f.phoneLeftBehind,
      math.log(1 + (f.stepsPerMin ?? 0)),
      f.any('vehicle'),
    ];

/// Nearest neighbours among your confirmed activities: features standardised
/// on your history, plus a penalty for a different place.
Map<ActivityLabel, double> _vote(ActivityFeatures f, List<LabelledActivity> history) {
  final xs = [for (final h in history) _vector(h.features)];
  final dim = xs.first.length;
  final mean = List<double>.filled(dim, 0), sd = List<double>.filled(dim, 0);
  for (final x in xs) {
    for (var i = 0; i < dim; i++) {
      mean[i] += x[i] / xs.length;
    }
  }
  for (final x in xs) {
    for (var i = 0; i < dim; i++) {
      sd[i] += (x[i] - mean[i]) * (x[i] - mean[i]) / xs.length;
    }
  }
  for (var i = 0; i < dim; i++) {
    sd[i] = math.max(0.1, math.sqrt(sd[i]));
  }
  final q = _vector(f);
  final dists = <(double, ActivityLabel)>[];
  for (var j = 0; j < history.length; j++) {
    var d = 0.0;
    for (var i = 0; i < dim; i++) {
      final z = (q[i] - xs[j][i]) / sd[i];
      d += z * z;
    }
    final a = f.placeKey, b = history[j].features.placeKey;
    d = math.sqrt(d / dim) + (a == null || b == null ? 0.5 : (a == b ? 0 : 1.5));
    dists.add((d, history[j].label));
  }
  dists.sort((a, b) => a.$1.compareTo(b.$1));
  final k = math.min(5, dists.length);
  final vote = <ActivityLabel, double>{};
  var total = 0.0;
  for (final (d, l) in dists.take(k)) {
    final w = 1 / (d + 0.1);
    vote[l] = (vote[l] ?? 0) + w;
    total += w;
  }
  return {for (final e in vote.entries) e.key: e.value / total};
}
