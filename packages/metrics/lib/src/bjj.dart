import 'performance.dart';
import 'second.dart';

/// A BJJ class's number to beat and its effort default.
/// Spec: docs/metrics/72-bjj-class.md.

enum BjjGoal { drop, hr, rounds }

/// One class, as the goals read it (spec "Inputs").
class BjjClassSummary {
  const BjjClassSummary({
    required this.planned,
    required this.rolled,
    required this.roundSec,
    required this.restSec,
    required this.hr,
  });

  /// Rounds planned on the wheels; 0 for an open count ("until you stop").
  final int planned;

  /// Rounds rolled (sat-out rounds not counted).
  final int rolled;

  /// The plan's round and rest lengths (s).
  final int roundSec, restSec;

  /// `bjjRounds` over the rolled rounds only.
  final RoundsSummary hr;
}

/// Builds a class summary from the timer's rounds, leaving out sat-out ones
/// everywhere (spec "Inputs").
BjjClassSummary bjjClassSummary({
  required List<Second> seconds,
  required List<({int start, int end, bool satOut})> rounds,
  required int planned,
  required int roundSec,
  required int restSec,
}) {
  final rolled = [
    for (final r in rounds)
      if (!r.satOut) (r.start, r.end),
  ];
  return BjjClassSummary(
    planned: planned,
    rolled: rolled.length,
    roundSec: roundSec,
    restSec: restSec,
    hr: bjjRounds(seconds, rolled),
  );
}

/// Classes needed before a target is shown (spec §2: `fitterOver`'s window).
const _targetClasses = 4;

/// Today's value for [g] (spec §1).
double? goalValue(BjjGoal g, BjjClassSummary today) => switch (g) {
  BjjGoal.drop => today.hr.dropAfter,
  BjjGoal.hr => today.hr.meanHr,
  BjjGoal.rounds => today.rolled.toDouble(),
};

bool _samePlan(BjjClassSummary a, BjjClassSummary b) =>
    (a.roundSec - b.roundSec).abs() <= 30 &&
    (a.restSec - b.restSec).abs() <= 15;

/// The number to beat (spec §2): the median of the last 4 classes with a value,
/// comparable plans only for [BjjGoal.hr]; null with fewer than 4. For
/// [BjjGoal.rounds] a planned count is its own target. [past] is newest last.
double? goalTarget(
  BjjGoal g,
  BjjClassSummary today,
  List<BjjClassSummary> past,
) {
  if (g == BjjGoal.rounds && today.planned > 0) {
    return today.planned.toDouble();
  }
  final values = [
    for (final c in past)
      if (g != BjjGoal.hr || _samePlan(c, today))
        if (goalValue(g, c) case final v?)
          if (g != BjjGoal.rounds || v > 0) v,
  ];
  if (values.length < _targetClasses) return null;
  return median(values.sublist(values.length - _targetClasses));
}

/// Whether today beat the target (spec §3), compared as the whole numbers shown,
/// ties beaten, no margin. Null when either is missing.
bool? goalMet(BjjGoal g, double? value, double? target) {
  if (value == null || target == null) return null;
  final v = value.round(), t = target.round();
  return g == BjjGoal.hr ? v <= t : v >= t;
}

/// Effort of the time before rounds (CR-10 "moderate"; spec §4).
const _beforeRoundsEffort = 3;

/// Effort of a round when none was logged in the class (spec §4).
const _roundEffortFallback = 7.0;

/// Starting value for "How hard was the class?" (spec §4): the time-weighted
/// effort over the rolled rounds and the time before rounds, 0–10. Rounds with
/// no effort take the median of the logged ones, or 7. Pass rolled rounds only.
int classEffortDefault({
  required List<({int seconds, int? effort})> rounds,
  required int beforeRoundsSec,
}) {
  final logged = [
    for (final r in rounds)
      if (r.effort != null) r.effort!.toDouble(),
  ];
  final fill = logged.isEmpty ? _roundEffortFallback : median(logged);
  var weighted = 0.0;
  var total = 0;
  for (final r in rounds) {
    final s = r.seconds < 0 ? 0 : r.seconds;
    weighted += s * (r.effort?.toDouble() ?? fill);
    total += s;
  }
  final before = beforeRoundsSec < 0 ? 0 : beforeRoundsSec;
  weighted += before * _beforeRoundsEffort;
  total += before;
  if (total == 0) return fill.round().clamp(0, 10);
  return (weighted / total).round().clamp(0, 10);
}
