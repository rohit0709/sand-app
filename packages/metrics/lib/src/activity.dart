import 'dart:math' as math;

import 'reserve.dart' show impulsePerSecond;
import 'second.dart';

// Automatic activity detection. Spec: docs/metrics/41-activity-detection.md.
//
// 1. Minutes: mean heart rate and wrist movement (change of forearm angle,
//    the same signal the sleep detector uses).
// 2. A minute is active if heart rate is at least 30 % of reserve (ACSM
//    "light" and up), or if the phone says you were walking, running or
//    cycling.
// 3. Active minutes merge across pauses of up to 6 minutes (rest between
//    sets or rounds); stretches of 10 minutes or more are activities. A
//    stretch is split where the context changed ([boundaries]: a place
//    arrival or departure, the phone's activity changing), when both sides
//    are 10 minutes or more (docs/metrics/42-activity-recognition.md).
//    Riding (GPS speed at or above [kRideSpeedKmh]) is cut out of every
//    stretch as a piece of its own, whatever its length (2026-11-03).
// 4. Each activity is labelled by speed first (riding is travel), then by the
//    phone's own classification where it is confident (vehicle, cycling,
//    running, walking), otherwise by the strap's heart-rate pattern.

enum ActivityKind {
  /// Phone in a vehicle: raised heart rate on a commute. Counted in Reserve,
  /// never as training.
  commute,
  walk,
  run,
  ride,

  /// Phone still or away, heart rate rising and falling in bursts with
  /// recoveries between: lifting, grappling, field sports.
  intermittent,

  /// Phone still or away, heart rate held up steadily: e.g. swimming, rowing,
  /// a class.
  continuous,

  /// Heart rate raised with almost no wrist movement and no phone movement:
  /// heat, stress, illness. Not training.
  raisedAtRest,
}

/// Phone activity over a span (seconds since epoch, end exclusive).
class PhoneLabel {
  const PhoneLabel(this.start, this.end, this.kind, this.confidence);
  final int start;
  final int end;

  /// One of: 'vehicle', 'cycling', 'running', 'walking', 'stationary', 'unknown'.
  final String kind;

  /// 0 low, 1 medium, 2 high.
  final int confidence;
}

class DetectedActivity {
  const DetectedActivity({
    required this.start,
    required this.end,
    required this.kind,
    required this.impulse,
    required this.meanHr,
    required this.peakHr,
    required this.activeMinutes,
    required this.movement,
    required this.labelledByPhone,
  });

  /// Seconds since epoch; [end] exclusive.
  final int start;
  final int end;
  final ActivityKind kind;

  /// Banister impulse inside the activity.
  final double impulse;
  final double meanHr;
  final int peakHr;
  final int activeMinutes;

  /// Median wrist movement, degrees of forearm angle change per second.
  final double movement;

  /// True when the phone's classification decided the label.
  final bool labelledByPhone;

  int get minutes => ((end - start) / 60).round();
  bool get isTraining =>
      kind != ActivityKind.commute && kind != ActivityKind.raisedAtRest && kind != ActivityKind.walk;
}

/// Speed from which a minute is riding, not exercise, in km/h (the median of
/// the minute's GPS samples). Above running pace for almost everyone, below
/// every scooter, motorbike, car and bus in traffic (feature doc
/// activity-detection-fixes, "Travel rule"). The owner's scooter rides on
/// 21 Oct–2 Nov ran at 24–48 km/h (75th percentile), with the heart rate at
/// 105–139 bpm and the wrist shaking: every one was called exercise before.
const double kRideSpeedKmh = 15;

/// A ride bridges slower minutes up to this long: a red light, a junction.
const int kRideGapMinutes = 3;

/// A ride needs at least this many minutes at riding speed, and riding speed
/// in at least half its minutes: a GPS jump or two on a run is not a ride.
/// Not "in a row": in city traffic fast minutes alternate with red lights
/// (2 Nov 16:13, 7 fast minutes of 13, never 3 running).
const int kRideMinMinutes = 3;

/// A ride is a steady wrist: median movement under this (deg/s). The owner's
/// 27 rides: medians 2.6–4.3 by day and ride, 90th percentiles 3.8–5.6;
/// walking minutes 7–24. A run at 16–18 km/h swings the arm more than a
/// walk, so it is never cut out as a ride, even once the phone's motion
/// history has gone.
const double kRideMaxMovement = 6.0;

const double kActiveFraction = 0.30;
const int kMergeGapMinutes = 6;
const int kMinActivityMinutes = 10;

/// Wrist movement below which a minute counts as still (deg/s); the sleep
/// detector's stillness threshold is 5° over 5 minutes, far lower.
const double kStillMovement = 1.0;

double _zAngle(Second s) {
  final x = s.ax, y = s.ay, z = s.az;
  if (x == null || y == null || z == null) return double.nan;
  return math.atan2(z, math.sqrt(x * x + y * y)) * 180 / math.pi;
}

class _Minute {
  _Minute(this.t);
  final int t; // minute index (epoch ~/ 60)
  final List<int> hr = [];
  final List<double> angle = [];
  double get meanHr => hr.isEmpty ? 0 : hr.reduce((a, b) => a + b) / hr.length;
  double get movement {
    var sum = 0.0, n = 0;
    for (var i = 1; i < angle.length; i++) {
      final d = (angle[i] - angle[i - 1]).abs();
      if (d.isFinite) {
        sum += d;
        n++;
      }
    }
    return n == 0 ? double.nan : sum / n;
  }
}

/// Detects activities in [seconds] (1 Hz, oldest first).
List<DetectedActivity> detectActivities(
  List<Second> seconds, {
  required double restingHr,
  required double hrMax,
  List<PhoneLabel> phone = const [],
  List<int> boundaries = const [],
  Map<int, double> speed = const {},
}) {
  if (seconds.isEmpty) return const [];
  final minutes = <int, _Minute>{};
  for (final s in seconds) {
    final m = minutes.putIfAbsent(s.ts ~/ 60, () => _Minute(s.ts ~/ 60));
    if (s.hr != null && s.hr! > 0) m.hr.add(s.hr!);
    m.angle.add(_zAngle(s));
  }
  String? phoneAt(int ts) {
    for (final p in phone) {
      if (ts >= p.start && ts < p.end && p.confidence >= 1) return p.kind;
    }
    return null;
  }

  String? phoneAnyAt(int ts) {
    for (final p in phone) {
      if (ts >= p.start && ts < p.end) return p.kind;
    }
    return null;
  }

  final threshold = restingHr + kActiveFraction * (hrMax - restingHr);
  final keys = minutes.keys.toList()..sort();
  final active = <int>[];
  for (final k in keys) {
    final m = minutes[k]!;
    final moving = const {'walking', 'running', 'cycling'}.contains(phoneAt(k * 60 + 30));
    if ((m.hr.length >= 30 && m.meanHr >= threshold) || moving) active.add(k);
  }

  final runs = <(int, int)>[];
  for (final k in active) {
    if (runs.isNotEmpty && k - runs.last.$2 <= kMergeGapMinutes) {
      runs[runs.length - 1] = (runs.last.$1, k);
    } else {
      runs.add((k, k));
    }
  }

  // Split where a walk turns into a ride, or a ride into a walk, before
  // anything else: averaged together they look like slow errands (2026-10-20).
  final gaitRuns = <(int, int)>[];
  for (final (a, b) in runs) {
    var from = a;
    for (final k in _gaitChanges(a, b, minutes, phoneAnyAt)) {
      if (k - from >= kMinActivityMinutes && b - k + 1 >= kMinActivityMinutes) {
        gaitRuns.add((from, k - 1));
        from = k;
      }
    }
    gaitRuns.add((from, b));
  }

  // Split where the context changed (arriving somewhere, the phone going from
  // walking to still), as long as both sides are long enough to stand alone.
  final cuts = (boundaries.map((t) => t ~/ 60).toSet().toList())..sort();
  final contextRuns = <(int, int)>[];
  for (final (a0, b) in gaitRuns) {
    var a = a0;
    for (final k in cuts) {
      if (k - a >= kMinActivityMinutes && b - k + 1 >= kMinActivityMinutes) {
        contextRuns.add((a, k - 1));
        a = k;
      }
    }
    contextRuns.add((a, b));
  }

  // Cut every ride out, however short: averaged with the session it leads
  // to, a 20-minute scooter ride at 130 bpm made BJJ look like a two-hour
  // effort, and joined commutes to sessions all day (2026-10-22, -24).
  bool onFoot(int a, int b) {
    final moves = [for (var k = a; k <= b; k++) if (minutes[k] != null) minutes[k]!.movement]..removeWhere((v) => v.isNaN);
    moves.sort();
    var foot = 0;
    for (var k = a; k <= b; k++) {
      if (const {'walking', 'running'}.contains(phoneAnyAt(k * 60 + 30))) foot++;
    }
    return (moves.isNotEmpty && moves[moves.length ~/ 2] >= kRideMaxMovement) || foot * 2 >= b - a + 1;
  }

  final rides = [for (final r in rideSpans(speed)) if (!onFoot(r.$1, r.$2)) r];
  // A ride is kept even when shorter than an activity, so that what comes
  // before and after it never joins across it (2026-10-22 11:18, 8 min).
  final pieces = <(int, int)>[];
  final ridePieces = <(int, int)>{};
  for (final (a0, b) in contextRuns) {
    var a = a0;
    for (final (r0, r1) in rides) {
      if (r1 < a || r0 > b) continue;
      if (r0 > a) pieces.add((a, r0 - 1));
      final ride = (math.max(a, r0), math.min(b, r1));
      pieces.add(ride);
      if (ride.$2 - ride.$1 + 1 >= kRideMinMinutes) ridePieces.add(ride);
      a = r1 + 1;
    }
    if (a <= b) pieces.add((a, b));
  }

  final out = <DetectedActivity>[];
  for (final (a, b) in pieces) {
    if (b - a + 1 < kMinActivityMinutes && !ridePieces.contains((a, b))) continue;
    final start = a * 60, end = (b + 1) * 60;
    var imp = 0.0;
    var hrSum = 0.0, hrN = 0, peak = 0;
    for (final s in seconds) {
      if (s.ts < start || s.ts >= end) continue;
      final hr = s.hr;
      if (hr == null || hr <= 0) continue;
      imp += impulsePerSecond(hr, restingHr, hrMax);
      hrSum += hr;
      hrN++;
      peak = math.max(peak, hr);
    }
    final inRun = [for (var k = a; k <= b; k++) if (minutes[k] != null) minutes[k]!];
    final moves = [for (final m in inRun) m.movement]..removeWhere((v) => v.isNaN);
    moves.sort();
    final movement = moves.isEmpty ? double.nan : moves[moves.length ~/ 2];
    final activeMins = active.where((k) => k >= a && k <= b).length;

    // Phone label: share of the activity's minutes under each kind.
    final share = <String, int>{};
    for (var k = a; k <= b; k++) {
      final p = phoneAt(k * 60 + 30);
      if (p != null) share[p] = (share[p] ?? 0) + 1;
    }
    final total = b - a + 1;
    double frac(String k) => (share[k] ?? 0) / total;

    var riding = 0;
    for (final (r0, r1) in rides) {
      riding += math.max(0, math.min(b, r1) - math.max(a, r0) + 1).toInt();
    }

    ActivityKind kind;
    var byPhone = true;
    if (riding * 2 >= total) {
      kind = ActivityKind.commute;
    } else if (frac('vehicle') >= 0.5) {
      kind = ActivityKind.commute;
    } else if (frac('cycling') >= 0.5) {
      kind = ActivityKind.ride;
    } else if (frac('running') >= 0.3) {
      kind = ActivityKind.run;
    } else if (frac('walking') >= 0.5) {
      kind = ActivityKind.walk;
    } else {
      byPhone = false;
      final hrs = [for (final m in inRun) if (m.hr.length >= 30) m.meanHr];
      if (movement.isFinite && movement < kStillMovement && frac('stationary') >= 0.5) {
        kind = ActivityKind.raisedAtRest;
      } else {
        kind = _intermittent(hrs, restingHr, hrMax) ? ActivityKind.intermittent : ActivityKind.continuous;
      }
    }
    out.add(DetectedActivity(
      start: start,
      end: end,
      kind: kind,
      impulse: imp,
      meanHr: hrN == 0 ? 0 : hrSum / hrN,
      peakHr: peak,
      activeMinutes: activeMins,
      movement: movement,
      labelledByPhone: byPhone,
    ));
  }
  return out;
}

/// Spans of riding in [speed] (minute index → km/h), as inclusive minute
/// indexes: minutes at [kRideSpeedKmh] or more, joined across slower gaps of
/// up to [kRideGapMinutes]; kept when the speed was sustained, i.e. with
/// [kRideMinMinutes] fast minutes or more and fast for at least half the
/// span. Detection also drops spans on foot (wrist or phone).
List<(int, int)> rideSpans(Map<int, double> speed) {
  bool fast(int k) => (speed[k] ?? 0) >= kRideSpeedKmh;
  final keys = [for (final e in speed.entries) if (e.value >= kRideSpeedKmh) e.key]..sort();
  final out = <(int, int)>[];
  for (final k in keys) {
    if (out.isNotEmpty && k - out.last.$2 <= kRideGapMinutes + 1) {
      out[out.length - 1] = (out.last.$1, k);
    } else {
      out.add((k, k));
    }
  }
  bool sustained((int, int) r) {
    var n = 0;
    for (var k = r.$1; k <= r.$2; k++) {
      if (fast(k)) n++;
    }
    return n >= kRideMinMinutes && n * 2 >= r.$2 - r.$1 + 1;
  }

  return [for (final r in out) if (sustained(r)) r];
}

/// Speed per minute (minute index → median km/h) from GPS samples (unix
/// seconds, m/s, fix accuracy in m). Samples with no speed or a fix worse
/// than [maxAccuracyM] are left out.
Map<int, double> speedByMinute(Iterable<(int, double?, double)> samples, {double maxAccuracyM = 50}) {
  final by = <int, List<double>>{};
  for (final (t, mps, acc) in samples) {
    if (mps == null || mps < 0 || acc > maxAccuracyM) continue;
    by.putIfAbsent(t ~/ 60, () => []).add(mps * 3.6);
  }
  return {
    for (final e in by.entries) e.key: (e.value..sort())[e.value.length ~/ 2],
  };
}

/// Minutes looked at on each side of a change of gait.
const int kGaitWindowMinutes = 10;

/// A ride: the wrist steady (under [kFootMovementDetect]) in this share of the
/// window's minutes, the phone never saying walking or running, and moving
/// (vehicle, cycling or unknown, which is how a scooter reads) for at least
/// half of them. Rests between sets have a steady wrist too, with the phone
/// still or on a bench.
const double kGaitSteadyShare = 0.8;

/// A walk: the phone saying walking or running, or the wrist swinging, in this
/// share of the window's minutes.
const double kGaitFootShare = 0.5;

/// Wrist movement from which a minute looks like walking (deg/s); the same
/// value as recognition's kFootMovement.
const double kFootMovementDetect = 4.0;

/// Minutes in [a, b] where a walk becomes a ride or a ride becomes a walk: the
/// first minute of a steady, phone-not-walking window that follows a walking
/// window, or of a walking window that follows a steady one.
List<int> _gaitChanges(int a, int b, Map<int, _Minute> minutes, String? Function(int) phoneAt) {
  const w = kGaitWindowMinutes;
  bool phoneFoot(int k) => const {'walking', 'running'}.contains(phoneAt(k * 60 + 30));
  bool foot(int k) {
    final m = minutes[k];
    return phoneFoot(k) || (m != null && m.movement >= kFootMovementDetect);
  }

  bool steady(int k) {
    final m = minutes[k];
    return m != null && !phoneFoot(k) && m.movement.isFinite && m.movement < kFootMovementDetect;
  }

  bool riding(int k) => const {'vehicle', 'cycling', 'unknown'}.contains(phoneAt(k * 60 + 30));

  double share(int from, bool Function(int) f) {
    var n = 0;
    for (var k = from; k < from + w; k++) {
      if (f(k)) n++;
    }
    return n / w;
  }

  final out = <int>[];
  for (var k = a + w; k + w - 1 <= b; k++) {
    final toRide = steady(k) &&
        share(k, steady) >= kGaitSteadyShare &&
        share(k, riding) >= 0.5 &&
        !List.generate(w, (i) => phoneFoot(k + i)).any((x) => x) &&
        share(k - w, foot) >= kGaitFootShare;
    final toWalk = foot(k) &&
        share(k - w, steady) >= kGaitSteadyShare &&
        share(k - w, riding) >= 0.5 &&
        share(k, foot) >= kGaitFootShare;
    if (toRide || toWalk) {
      out.add(k);
      k += w - 1;
    }
  }
  return out;
}

/// Bursts with recoveries: at least 3 rises of 15 % of heart-rate reserve
/// from a local low within the activity (sets, rounds, sprints).
bool _intermittent(List<double> minuteHr, double restingHr, double hrMax) {
  if (minuteHr.length < 6) return false;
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
  return rises >= 3;
}
