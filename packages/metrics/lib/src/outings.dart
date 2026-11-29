import 'dart:math' as math;

import 'activity.dart';
import 'recognition.dart';
import 'reserve.dart' show impulsePerSecond, loadPoints;
import 'second.dart';

// From detected pieces to the activities you see.
// Spec: docs/metrics/41-activity-detection.md ("Outings" and "Noise floor").
//
// 1. Merge: pieces of one outing become one entry. Detection splits at every
//    context change (the phone going from walking to unknown, a place), so a
//    scooter ride to the shops, the shopping and the ride back came out as
//    three or four entries (2026-10-18).
// 2. Noise floor: an entry is shown as an activity only when it lasted 15
//    minutes or more and was either moderate by heart rate, 30 minutes or
//    more at detection level, real walking or travel by the phone, or an
//    outing on foot. Everything below still counts
//    toward the day's Load ("Everyday movement"). Housework at home reached
//    110 bpm for 29 minutes (36 % of reserve, light) and was listed as
//    exercise under the first floor (2026-10-19).

/// Pieces of one outing join across gaps up to this long: a till queue, a
/// stop at a shop with the heart rate settling, parking.
const int kOutingGapMinutes = 15;

/// While you are away from home (Places on), pieces join across gaps up to
/// this long: you have not come back yet, so it is still the same outing.
const int kAwayGapMinutes = 60;

/// A walk shorter than this beside errands or travel is part of the outing
/// (walking from the parking to the shop); a longer one stands on its own.
const int kWalkJoinsOutingMinutes = 15;

/// Labels an outing is made of: getting somewhere and doing things there.
const kOutingLabels = {ActivityLabel.chores, ActivityLabel.commute};

/// The noise floor. 15 minutes is the minimum Fitbit SmartTrack and WHOOP
/// both use for automatically found exercise.
const int kShownMinutes = 15;

/// Mean heart rate at or above this fraction of reserve, counted from your
/// overnight resting rate as detection and Load are: ACSM's lower bound of
/// moderate intensity (40 %). Light (30–39 %) is housework, cooking and
/// pottering: Load, not an activity, unless it goes on (below).
/// Until 2026-10-20 this counted from the daytime resting rate, which hid an
/// 88-minute gym session at 114 bpm (it needed 125).
const double kShownHrFraction = 0.40;

/// A stretch this long with its mean at detection level (30 % of reserve,
/// [kActiveFraction]) is always listed: hiding a long effort is the worst
/// outcome, and when SAND cannot name it, it asks ("Exercise?").
const int kShownLongMinutes = 30;

/// On the move by the phone, at medium or high confidence: walking, running
/// or cycling for at least half the minutes; a vehicle at any confidence
/// (scooters often read as a low-confidence vehicle) ...
const double kShownPhoneMoving = 0.5;

/// ... or at least 60 steps a minute on average: Tudor-Locke's (2018) bands
/// put 1–59 as incidental movement and 60–99 as purposeful, slow walking.
const double kShownStepsPerMin = 60;

/// An outing (errands, a commute) on foot: 20 steps a minute is enough, since
/// shopping is slow walking with stops.
const double kShownOutingStepsPerMin = 20;

/// Commutes, errands and chores are kept off the day (the timeline and the
/// activity list) unless they cost at least this many Load points, or this
/// share of the day's Load so far, whichever is lower. Below that they count
/// only inside "Everyday movement". The day lists exercise, not everything
/// (owner, 2026-10-20). Starting values from the Lead's plan: the labelled
/// days' outings cost 0.7–0.9 points of 8.7–10.4, so all are hidden; no
/// costly outing has been labelled yet to set the bar from.
const double kOutingListedPoints = 1.5;
const double kOutingListedShare = 0.25;

/// One detected piece, as the merge sees it: its span and the label it shows.
class OutingPart {
  const OutingPart(this.start, this.end, this.label, {this.fixed = false, this.weak = false});

  /// Unix seconds; [end] exclusive.
  final int start;
  final int end;

  /// What it is shown as (null: SAND has no guess).
  final ActivityLabel? label;

  /// You named it (an answer or a logged session): it merges only with
  /// pieces showing the same label.
  final bool fixed;

  /// Its heart rate alone would not list it: a mean under [kShownHrFraction]
  /// of reserve. Such pieces do not lengthen a session at either end.
  final bool weak;

  double get minutes => (end - start) / 60;
}

/// Indexes of [parts] (oldest first) grouped into entries. Neighbours join
/// when they show the same label, or both belong to an outing (errands,
/// travel, a short walk), and the gap is at most [kOutingGapMinutes], or at
/// most [kAwayGapMinutes] while one [away] span (from leaving home to coming
/// back) covers both.
///
/// A session does not end on weak pieces ([OutingPart.weak]): after a long
/// session the heart rate stays near 100 bpm for an hour (excess
/// post-exercise oxygen consumption; Børsheim & Bahr 2003), and those
/// minutes chained onto it made 24 Oct's session a 250-min entry (audit
/// 2026-11). Trailing weak pieces become an entry of their own
/// ([recoveryAfter]); weak pieces before or between strong ones stay, since
/// a warm-up or a slower stretch is part of the session.
List<List<int>> groupOutings(List<OutingPart> parts, {List<(int, int)> away = const []}) {
  final out = <List<int>>[];
  for (final g in _groupOutings(parts, away)) {
    var last = g.length - 1;
    while (last >= 0 && _peelable(parts[g[last]])) {
      last--;
    }
    if (last < 0 || last == g.length - 1 || kOutingLabels.contains(parts[g[last]].label)) {
      out.add(g);
      continue;
    }
    out.add(g.sublist(0, last + 1));
    out.add(g.sublist(last + 1));
  }
  return out;
}

bool _peelable(OutingPart p) => p.weak && !p.fixed && !kOutingLabels.contains(p.label);

/// For each of [groups] (from [groupOutings]): whether it is recovery, weak
/// pieces only, starting within [kOutingGapMinutes] of a session that had a
/// strong piece. Recovery counts toward Load but is not listed by the
/// 30-minute rule ([kShownLongMinutes]): it is the session's tail, not a
/// second effort.
List<bool> recoveryAfter(List<List<int>> groups, List<OutingPart> parts) => [
      for (var i = 0; i < groups.length; i++)
        i > 0 &&
            groups[i].every((j) => _peelable(parts[j])) &&
            groups[i - 1].any((j) => !parts[j].weak && !kOutingLabels.contains(parts[j].label) && parts[j].label != ActivityLabel.walk) &&
            parts[groups[i].first].start - parts[groups[i - 1].last].end <= kOutingGapMinutes * 60,
    ];

List<List<int>> _groupOutings(List<OutingPart> parts, List<(int, int)> away) {
  bool outing(OutingPart p) =>
      kOutingLabels.contains(p.label) ||
      (p.label == ActivityLabel.walk && !p.fixed && p.minutes < kWalkJoinsOutingMinutes);
  bool sameAway(int a, int b) => away.any((s) => s.$1 <= a && b <= s.$2);

  final groups = <List<int>>[];
  for (var i = 0; i < parts.length; i++) {
    if (groups.isNotEmpty) {
      final prev = parts[groups.last.last];
      final p = parts[i];
      final gap = p.start - prev.end;
      final same = p.label != null && p.label == prev.label;
      // Your answers are kept apart from anything you called something else.
      final related = same || (!prev.fixed && !p.fixed && outing(prev) && outing(p));
      final close = gap <= kOutingGapMinutes * 60 || (gap <= kAwayGapMinutes * 60 && sameAway(prev.end, p.start));
      if (related && close) {
        groups.last.add(i);
        continue;
      }
    }
    groups.add([i]);
  }
  return groups;
}

/// One entry spanning [parts] (oldest first). Load, mean and peak heart rate
/// are measured over the whole span from [seconds], gaps included: the gaps
/// were part of the outing (the ride between shops), and they leave
/// "Everyday movement" by the same amount, so the day's Load is unchanged.
DetectedActivity joinActivities(
  List<DetectedActivity> parts,
  List<Second> seconds, {
  required double restingHr,
  required double hrMax,
}) {
  if (parts.length == 1) return parts.single;
  final start = parts.first.start, end = parts.last.end;
  final (imp, meanHr, peak) = measureSpan(start, end, seconds, restingHr: restingHr, hrMax: hrMax);
  final longest = parts.reduce((a, b) => (b.end - b.start) > (a.end - a.start) ? b : a);
  final moves = [for (final p in parts) if (p.movement.isFinite) (p.movement, p.end - p.start)];
  final moveTime = moves.fold(0, (a, m) => a + m.$2);
  return DetectedActivity(
    start: start,
    end: end,
    kind: longest.kind,
    impulse: imp,
    meanHr: meanHr,
    peakHr: peak,
    activeMinutes: parts.fold(0, (a, p) => a + p.activeMinutes),
    movement: moveTime == 0 ? double.nan : moves.fold(0.0, (a, m) => a + m.$1 * m.$2) / moveTime,
    labelledByPhone: parts.any((p) => p.labelledByPhone),
  );
}

/// Banister impulse, mean and peak heart rate over [start, end) of [seconds].
(double, double, int) measureSpan(int start, int end, List<Second> seconds, {required double restingHr, required double hrMax}) {
  var imp = 0.0, hrSum = 0.0, hrN = 0, peak = 0;
  for (final s in seconds) {
    if (s.ts < start || s.ts >= end) continue;
    final hr = s.hr;
    if (hr == null || hr <= 0) continue;
    imp += impulsePerSecond(hr, restingHr, hrMax);
    hrSum += hr;
    hrN++;
    peak = math.max(peak, hr);
  }
  return (imp, hrN == 0 ? 0.0 : hrSum / hrN, peak);
}

/// What one entry made of several recognised pieces was: each label's
/// probability is the minute-weighted mean over the pieces, and the evidence
/// says it was one outing, then the strongest pieces' own reasons.
Recognition mergeRecognitions(List<(Recognition, double)> parts) {
  if (parts.length == 1) return parts.single.$1;
  final total = parts.fold(0.0, (a, p) => a + p.$2);
  final probs = <ActivityLabel, double>{};
  for (final (r, minutes) in parts) {
    for (final (l, p) in r.probabilities) {
      probs[l] = (probs[l] ?? 0) + p * minutes / math.max(1e-9, total);
    }
  }
  var ranked = probs.entries.map((e) => (e.key, e.value)).toList()..sort((a, b) => b.$2.compareTo(a.$2));
  final why = <String>['one outing of ${parts.length} parts, gaps under $kOutingGapMinutes min'];
  // An outing with a ride in it is getting somewhere: a commute. The walking
  // or errands around the ride are the way to and from it (2026-10-20: a walk
  // of 17 min, then 13 min riding).
  const travel = {ActivityLabel.commute, ActivityLabel.chores, ActivityLabel.walk};
  if (parts.any((p) => p.$1.top == ActivityLabel.commute) && parts.every((p) => travel.contains(p.$1.top))) {
    final p = travel.fold(0.0, (a, l) => a + (probs[l] ?? 0));
    ranked = [
      (ActivityLabel.commute, p),
      for (final (l, v) in ranked) if (!travel.contains(l)) (l, v),
      for (final (l, _) in ranked) if (l != ActivityLabel.commute && travel.contains(l)) (l, 0.0),
    ];
    why.add('a ride in it: travel');
  }
  for (final (r, _) in [...parts]..sort((a, b) => b.$2.compareTo(a.$2))) {
    for (final e in r.evidence) {
      if (!why.contains(e)) why.add(e);
    }
  }
  final neutrals = {for (final (r, _) in parts) r.neutral};
  return Recognition(
    ranked,
    why,
    byRule: parts.every((p) => p.$1.byRule),
    learnedFrom: parts.map((p) => p.$1.learnedFrom).reduce(math.max),
    neutral: neutrals.length == 1 ? neutrals.single : null,
  );
}

/// Whether an entry is shown as an activity (the noise floor). [restingHr]
/// is the overnight resting rate, as for detection and Load. Entries you
/// named or logged are always shown; call this only for the rest.
///
/// [outing]: the entry is shown as errands or a commute.
///
/// [recovery]: the tail of a session ([recoveryAfter]); the 30-minute rule
/// does not apply.
bool clearsNoiseFloor(DetectedActivity a, ActivityFeatures? f,
    {required double restingHr, required double hrMax, bool outing = false, bool recovery = false}) {
  if ((a.end - a.start) < kShownMinutes * 60) return false;
  final reserve = math.max(1.0, hrMax - restingHr);
  if (a.meanHr >= restingHr + kShownHrFraction * reserve) return true;
  if (!recovery && (a.end - a.start) >= kShownLongMinutes * 60 && a.meanHr >= restingHr + kActiveFraction * reserve) return true;
  if (f == null) return false;
  final moving = f.p('walking') + f.p('running') + f.p('cycling') + f.any('vehicle');
  final spm = f.stepsPerMin ?? 0;
  return moving >= kShownPhoneMoving || spm >= kShownStepsPerMin || (outing && spm >= kShownOutingStepsPerMin);
}

/// Whether an entry is listed on the day: above the noise floor, and for a
/// commute or errands ([label]), costly enough ([kOutingListedPoints]).
/// [dayLoadPoints] is the day's Load so far. Entries you named or logged are
/// always listed; call this only for the rest.
bool listedOnDay(DetectedActivity a, ActivityFeatures? f, ActivityLabel? label,
    {required double restingHr, required double hrMax, required double dayLoadPoints, bool recovery = false}) {
  final outing = kOutingLabels.contains(label);
  if (!clearsNoiseFloor(a, f, restingHr: restingHr, hrMax: hrMax, outing: outing, recovery: recovery)) return false;
  return !outing || loadPoints(a.impulse) >= math.min(kOutingListedPoints, kOutingListedShare * dayLoadPoints);
}
