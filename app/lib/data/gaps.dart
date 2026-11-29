import 'dart:math' as math;

import 'gap_sources.dart';
import 'nightly.dart';

export 'gap_sources.dart';

// When the strap goes quiet: which gap Today is in, and how much of a day or
// night was measured. Design spec: docs/design/data-gaps-and-notifications.md
// §2–§3; Science's answers (S1–S8) in its §6 and docs/metrics/30 §"Gaps".

/// How much of a day or a night has data (spec §2.3).
enum DayCoverage { measured, partial, notMeasured }

/// Gap thresholds (spec §2.3, kept by Science 2026-10-31).
const Duration kNightGapMin = Duration(minutes: 10);
const Duration kDayMissingPartial = Duration(hours: 3);
const Duration kDayDataMin = Duration(hours: 2);
const int kNightNotMeasuredSeconds = 2 * 3600;

/// A night with less sleep than this is shown but gives no Reserve (S2): the
/// HRV of a short night is mostly light sleep and early-night slow-wave sleep,
/// which reads differently from a whole night's (Herzig et al. 2018, Front
/// Physiol 8:1100: night-time HRV depends on the sleep stage it is taken
/// in). Three hours holds about two sleep cycles.
const int kMinScoredSleepSeconds = 3 * 3600;

/// Not heard for this long is "not seen" (header row 9, N4).
const Duration kNotSeenAfter = Duration(hours: 6);

/// A stretch of the waking day without data shows from this long (§2.3).
const Duration kDayGapMin = Duration(minutes: 30);

/// The default waking day, until the nights say otherwise.
const int kDayFromHour = 7, _dayToHour = 23;

/// Minutes with data between [from] and [to], from Platform's coverage per
/// hour. Minutes in an hour are not placed, so an hour only partly inside
/// the span counts at most its overlap.
int coveredMinutes(Map<DateTime, int> byHour, DateTime from, DateTime to) {
  var total = 0;
  var h = DateTime(from.year, from.month, from.day, from.hour);
  while (h.isBefore(to)) {
    final next = DateTime(h.year, h.month, h.day, h.hour + 1);
    final a = from.isAfter(h) ? from : h, b = to.isBefore(next) ? to : next;
    final overlap = b.difference(a).inMinutes;
    if (overlap > 0) total += math.min(byHour[h] ?? 0, overlap);
    h = next;
  }
  return total;
}

/// The waking day of [day] (local date): from [wake] (that morning's wake)
/// to [sleep] (that evening's sleep onset), else 07:00–23:00; today only as
/// far as [now].
///
/// **Partial** when more than 3 h of it is missing; **not measured** when,
/// on top of that, under 2 h of it has data. "On top of that" is Science's
/// one change to §2.3: early in the morning the day so far is short, and an
/// hour of data in the first hour is a measured day, not an unmeasured one.
///
/// [syncedTo]: the end of the downloaded data. The day counts only that far,
/// as what is after it is still on the strap, not missing (audit-gaps-2026-11
/// cause 3); a day with none of it downloaded yet is not measured.
DayCoverage dayCoverage(DateTime day,
    {required Map<DateTime, int> byHour, DateTime? wake, DateTime? sleep, DateTime? now, DateTime? syncedTo}) {
  final from = wake ?? DateTime(day.year, day.month, day.day, kDayFromHour);
  var to = sleep ?? DateTime(day.year, day.month, day.day, _dayToHour);
  if (now != null && now.isBefore(to)) to = now;
  if (!to.isAfter(from)) return DayCoverage.measured;
  if (syncedTo != null && syncedTo.isBefore(to)) {
    if (!syncedTo.isAfter(from)) return DayCoverage.notMeasured;
    to = syncedTo;
  }
  final span = to.difference(from).inMinutes;
  final data = coveredMinutes(byHour, from, to);
  final missing = span - data;
  if (missing <= kDayMissingPartial.inMinutes) return DayCoverage.measured;
  return data < kDayDataMin.inMinutes ? DayCoverage.notMeasured : DayCoverage.partial;
}

/// A stretch of a day with no data; [cause] from the gaps record, null while
/// nothing says why (the strap has not come back).
typedef NotCounted = ({DateTime start, DateTime end, GapCause? cause});

/// The stretches of [kDayGapMin] or more between [from] and [to] with no
/// data. [heard]: seconds with a heart rate, oldest first.
List<NotCounted> notCounted(List<int> heard, DateTime from, DateTime to, List<StrapGap> gaps) {
  final out = <NotCounted>[];
  void stretch(DateTime a, DateTime b) {
    if (b.difference(a) < kDayGapMin) return;
    GapCause? cause;
    var most = Duration.zero;
    for (final g in gaps) {
      final s = g.start.isAfter(a) ? g.start : a, e = g.end.isBefore(b) ? g.end : b;
      if (e.difference(s) > most) {
        most = e.difference(s);
        cause = g.cause;
      }
    }
    out.add((start: a, end: b, cause: cause));
  }

  var prev = from;
  for (final t in heard) {
    final at = DateTime.fromMillisecondsSinceEpoch(t * 1000);
    stretch(prev, at);
    prev = at;
  }
  stretch(prev, to);
  return out;
}

/// Where a night was cut short: the start of the first flat or off-wrist gap
/// of 10 min or more inside it. A flat battery ends the stored night where it
/// died, so a flat gap starting within 10 min after the stored wake counts
/// too; an off-wrist gap there is just the strap coming off after waking.
({DateTime until, GapCause cause, bool confirmed})? nightCut(StoredNight n, List<StrapGap> gaps) {
  final onset = DateTime.fromMillisecondsSinceEpoch(n.onset * 1000);
  final wake = DateTime.fromMillisecondsSinceEpoch(n.wake * 1000);
  for (final g in gaps) {
    if (g.cause == GapCause.notSynced || g.end.difference(g.start) < kNightGapMin) continue;
    final end = g.cause == GapCause.flat ? wake.add(kNightGapMin) : wake;
    if (g.start.isBefore(end) && g.end.isAfter(onset)) {
      return (until: g.start.isBefore(onset) ? onset : g.start, cause: g.cause, confirmed: g.confirmed);
    }
  }
  return null;
}

/// How much of night [n] was measured: **not measured** under 2 h asleep;
/// **partial** ("cut short") when a gap of 10 min or more falls inside it
/// ([nightCut]) or more than 10 min of its window has no data; else measured.
DayCoverage nightCoverage(StoredNight n, {Map<DateTime, int>? byHour, List<StrapGap> gaps = const []}) {
  if (n.asleep < kNightNotMeasuredSeconds) return DayCoverage.notMeasured;
  if (nightCut(n, gaps) != null) return DayCoverage.partial;
  if (byHour != null) {
    final onset = DateTime.fromMillisecondsSinceEpoch(n.onset * 1000);
    final wake = DateTime.fromMillisecondsSinceEpoch(n.wake * 1000);
    final missing = wake.difference(onset).inMinutes - coveredMinutes(byHour, onset, wake);
    if (missing > kNightGapMin.inMinutes) return DayCoverage.partial;
  }
  return DayCoverage.measured;
}

/// How long past the time-left estimate before "probably flat" is said (spec
/// §4.2, N3).
const Duration kFlatMargin = Duration(minutes: 30);

/// When the strap has probably run flat, from the last contact (S6): the
/// time-left estimate plus [kFlatMargin]. The one rule for [ProbablyFlat] and
/// N3: the notification engine schedules N3 at this same time, and
/// gaps_test.dart holds the two together. Unvalidated: out of sight the strap
/// streams nothing and may drain more slowly than the rate measured while
/// connected, so this can err early. Null when charging or when no drain is
/// known.
DateTime? probablyFlatAt(StrapContact c, double? hoursLeft) {
  if (c.charging == true || hoursLeft == null) return null;
  return c.at.add(Duration(seconds: (hoursLeft * 3600).round())).add(kFlatMargin);
}

/// Which gap Today is in (spec §3.1–§3.3). First match wins.
sealed class GapState {
  const GapState();
}

/// Not heard since the battery would have run out (§2.2).
class ProbablyFlat extends GapState {
  const ProbablyFlat(this.last);
  final StrapContact last;
}

/// Not heard for 6 h or more, battery not projected flat.
class NotSeen extends GapState {
  const NotSeen(this.since);
  final DateTime since;
}

/// The strap is back; it was off the wrist over last night, so there is no
/// night.
class OffWristLastNight extends GapState {
  const OffWristLastNight();
}

/// Last night is in, but a gap cut it short at [measuredUntil].
class NightCutShort extends GapState {
  const NightCutShort(this.measuredUntil, this.cause, {this.confirmed = false});
  final DateTime measuredUntil;
  final GapCause cause;

  /// A flat gap the strap's own signs confirm (`StrapGap.confirmed`): "ran
  /// flat", else "probably ran flat" (§2.2).
  final bool confirmed;
}

/// The strap is back after missing [days] mornings; [cause] when the whole
/// span had one.
class DaysMissing extends GapState {
  const DaysMissing(this.days, this.cause);
  final int days;
  final GapCause? cause;
}

class NoGap extends GapState {
  const NoGap();
}

/// Today's gap from the last contact, the gaps record and the nights.
///
/// [hoursLeft]: the battery's time left at the last contact's %.
/// [gaps]: recent gaps, oldest first. [lastNight]: the latest stored night.
/// [usualWake]: minutes after midnight (07:00 until learned).
GapState gapState({
  required DateTime now,
  StrapContact? contact,
  double? hoursLeft,
  List<StrapGap> gaps = const [],
  StoredNight? lastNight,
  int usualWake = 7 * 60,
}) {
  if (contact != null) {
    final flat = probablyFlatAt(contact, hoursLeft);
    if (flat != null && now.isAfter(flat)) return ProbablyFlat(contact);
    if (now.difference(contact.at) >= kNotSeenAfter) return NotSeen(contact.at);
  }
  final lost = [for (final g in gaps) if (g.cause != GapCause.notSynced && !g.end.isAfter(now)) g];
  final lastWake = lastNight == null ? null : DateTime.fromMillisecondsSinceEpoch(lastNight.wake * 1000);
  // The strap is back after a gap with no night in it: said until the first
  // night after it. A night that ends where the gap starts was cut short.
  if (lost.isNotEmpty) {
    final span = _lastSpan(lost);
    final back = now.difference(span.end) < const Duration(hours: 24) && (lastWake == null || lastWake.isBefore(span.start));
    final missed = _wakesIn(span.start, span.end, usualWake);
    if (back && missed > 0) {
      return missed == 1 && span.cause == GapCause.offWrist ? const OffWristLastNight() : DaysMissing(missed, span.cause);
    }
  }
  if (lastNight != null && lastWake != null && now.difference(lastWake) < const Duration(hours: 20)) {
    final cut = nightCut(lastNight, lost);
    if (cut != null) return NightCutShort(cut.until, cut.cause, confirmed: cut.confirmed);
  }
  return const NoGap();
}

/// The latest run of gaps, joined across breaks of under 30 min (a few
/// frames between two flat stretches); cause null when they differ.
({DateTime start, DateTime end, GapCause? cause}) _lastSpan(List<StrapGap> gaps) {
  var start = gaps.last.start, end = gaps.last.end;
  GapCause? cause = gaps.last.cause;
  for (var i = gaps.length - 2; i >= 0; i--) {
    final g = gaps[i];
    if (start.difference(g.end) >= const Duration(minutes: 30)) break;
    if (g.start.isBefore(start)) start = g.start;
    if (g.cause != cause) cause = null;
  }
  return (start: start, end: end, cause: cause);
}

/// Usual-wake moments inside [from]–[to]: the mornings without a night.
int _wakesIn(DateTime from, DateTime to, int wakeMinutes) {
  var n = 0;
  var d = DateTime(from.year, from.month, from.day, wakeMinutes ~/ 60, wakeMinutes % 60);
  if (d.isBefore(from)) d = DateTime(d.year, d.month, d.day + 1, d.hour, d.minute);
  while (d.isBefore(to)) {
    n++;
    d = DateTime(d.year, d.month, d.day + 1, d.hour, d.minute);
  }
  return n;
}
