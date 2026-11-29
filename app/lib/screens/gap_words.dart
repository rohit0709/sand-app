import '../data/gaps.dart';
import '../design/charts.dart' show hhmm;
import '../design/sand_gaps.dart';

// The words for a strap that went quiet, copied from
// docs/design/data-gaps-and-notifications.md §2.2, §3.1–§3.7. Pure: screens
// pass in what they know, tests check the words.

/// "probably flat" or "strap flat" (§2.2): a flat gap the strap did not
/// confirm is hedged; off wrist never is.
String gapLabel(StrapGap g) => switch (g.cause) {
      GapCause.flat => g.confirmed ? 'strap flat' : 'probably flat',
      GapCause.offWrist => 'off wrist',
      GapCause.notSynced => 'not downloaded yet',
    };

/// The gaps charts draw: long enough to matter ([min]: 30 min on a daytime
/// strip, 10 min on a night), and never "not downloaded yet", which is still
/// coming and is not missing. Cut to [from]–[to].
List<GapSpan> gapSpans(Iterable<StrapGap> gaps, {DateTime? from, DateTime? to, Duration min = const Duration(minutes: 30)}) => [
      for (final g in gaps)
        if (g.cause != GapCause.notSynced && g.end.difference(g.start) >= min && (from == null || to == null || g.start.isBefore(to) && g.end.isAfter(from)))
          GapSpan(
            start: from != null && g.start.isBefore(from) ? from : g.start,
            end: to != null && g.end.isAfter(to) ? to : g.end,
            label: gapLabel(g),
          ),
    ];

/// The state a header line is worked out from.
class HeaderInput {
  const HeaderInput({
    required this.connected,
    required this.pct,
    required this.charging,
    required this.lastSyncAt,
    required this.contact,
    required this.gap,
    required this.now,
    this.syncing = false,
    this.offWristFor,
  });
  final bool connected;
  final double? pct;
  final bool charging;
  final DateTime? lastSyncAt;
  final StrapContact? contact;
  final GapState gap;
  final DateTime now;

  /// A download is running.
  final bool syncing;

  /// How long the live link has said off the wrist; null when worn or unknown.
  final Duration? offWristFor;
}

/// Today's header line 2, rows 2–9 of §3.1 (row 1, a live session, and row
/// 10, no strap, are the caller's). The flag is ember.
(String, bool)? todayHeaderLine(HeaderInput i) {
  final pct = i.pct == null ? '' : ' · ${i.pct!.round()} %';
  if (i.connected) {
    final at = i.lastSyncAt;
    // A backlog: the last download ended long ago. Short top-ups are not news.
    if (i.syncing && (at == null || i.now.difference(at) > const Duration(hours: 1))) {
      return ('Downloading from your strap', false);
    }
    if (i.charging) return ('Strap charging${i.pct == null ? '' : ' · ${i.pct!.round()} %'}', false);
    if ((i.offWristFor ?? Duration.zero) >= const Duration(minutes: 10)) {
      return ('Strap off your wrist${i.pct == null ? '' : ' · ${i.pct!.round()} %'}', false);
    }
    if (i.pct != null && i.pct! < 15) return ('Strap at ${i.pct!.round()} %, put the battery pack on', true);
    if (at == null) return ('Strap connected${i.pct == null ? '' : ' · ${i.pct!.round()} %'}', false);
    return ('Synced ${agoWords(at, i.now)}${i.pct == null ? '' : ' · strap ${i.pct!.round()} %'}', false);
  }
  final gap = i.gap;
  if (gap is ProbablyFlat) return ('Strap probably flat since ${gapTime(gap.last.at, now: i.now)}', true);
  if (gap is NotSeen) return ('Strap not seen since ${gapTime(gap.since, now: i.now)}', true);
  final c = i.contact;
  if (c != null) {
    final p = c.pct == null ? '' : ' · ${c.pct!.round()} %';
    return ('Strap last seen ${gapTime(c.at, now: i.now)}$p', false);
  }
  return ('Strap not connected$pct', false);
}

/// "just now", "12 min ago", "3 h ago".
String agoWords(DateTime at, DateTime now) {
  final mins = now.difference(at).inMinutes;
  return mins < 1
      ? 'just now'
      : mins < 60
      ? '$mins min ago'
      : '${mins ~/ 60} h ago';
}

/// Today's sentence when [gap] changes what is true (§3.2), else null and the
/// normal sentence stands. [noNight]: there is no night to read.
String? gapSentence(GapState gap, {required bool noNight}) {
  switch (gap) {
    case ProbablyFlat():
      return noNight
          ? 'Your strap probably ran flat before last night, so there is no night to read. Charge it and wear it tonight.'
          : null;
    case NotSeen():
      return noNight
          ? 'Last night hasn\'t come in yet. If you wore your strap, the night is on it; open SAND near it to download.'
          : null;
    case OffWristLastNight():
      return noNight ? 'Your strap was off your wrist last night, so there is no night to read.' : null;
    case DaysMissing(:final days):
      return noNight
          ? 'Your strap is back after $days ${days == 1 ? 'day' : 'days'}. Wear it tonight and Reserve returns in the morning.'
          : null;
    case NightCutShort():
    case NoGap():
      return null;
  }
}

/// "Measured until 05:10, when the strap ran flat." after the normal sentence
/// of a night cut short (§3.2); [confirmed] picks the §2.2 wording.
String nightCutLine(NightCutShort cut, {required bool confirmed}) {
  final until = hhmm(cut.measuredUntil);
  return switch (cut.cause) {
    GapCause.offWrist => 'Measured until $until, when the strap came off your wrist.',
    _ => 'Measured until $until, when the strap ${confirmed ? 'ran flat' : 'probably ran flat'}.',
  };
}

/// No night, and a gap says why: nothing to expect, so no Sync now and no
/// "Expected this morning" range (§3.2).
bool gapExplainsNoNight(GapState gap) => gap is ProbablyFlat || gap is OffWristLastNight || gap is DaysMissing;

/// The run of lost gaps the strap has just come back from: the latest ones,
/// joined across breaks under 30 min.
({DateTime start, DateTime end, Map<GapCause, Duration> by, bool confirmed})? lastRun(List<StrapGap> gaps) {
  final lost = [for (final g in gaps) if (g.cause != GapCause.notSynced) g]..sort((a, b) => a.start.compareTo(b.start));
  if (lost.isEmpty) return null;
  var start = lost.last.start;
  final end = lost.last.end;
  final run = [lost.last];
  for (var i = lost.length - 2; i >= 0; i--) {
    if (start.difference(lost[i].end) >= const Duration(minutes: 30)) break;
    if (lost[i].start.isBefore(start)) start = lost[i].start;
    run.add(lost[i]);
  }
  final by = <GapCause, Duration>{};
  for (final g in run) {
    by[g.cause] = (by[g.cause] ?? Duration.zero) + g.end.difference(g.start);
  }
  return (start: start, end: end, by: by, confirmed: run.every((g) => g.cause != GapCause.flat || g.confirmed));
}

/// "7 h 35 m", "5 d 6 h", "40 min".
String spanLength(Duration d) {
  if (d.inMinutes < 60) return '${d.inMinutes} min';
  if (d.inHours < 24) {
    final m = d.inMinutes % 60;
    return m == 0 ? '${d.inHours} h' : '${d.inHours} h $m m';
  }
  final h = d.inHours % 24;
  return h == 0 ? '${d.inDays} d' : '${d.inDays} d $h h';
}

/// The Back card's body once the backlog is in (§3.3); null when nothing was
/// lost (a plain "not synced" has no gap record: it healed).
String? backCardBody(List<StrapGap> gaps, {required GapState gap, required DateTime now}) {
  final run = lastRun(gaps);
  if (run == null) return null;
  final longest = run.by.entries.reduce((a, b) => a.value >= b.value ? a : b);
  final sameDay = run.end.difference(run.start) < const Duration(hours: 24);
  final from = sameDay ? hhmm(run.start) : gapTime(run.start, now: now);
  final endDay = DateTime(run.end.year, run.end.month, run.end.day);
  final today = DateTime(now.year, now.month, now.day);
  final to = sameDay ? hhmm(run.end) : (endDay == today ? '${hhmm(run.end)} today' : gapTime(run.end, now: now));
  final days = gap is DaysMissing ? gap.days : 1;
  // Mixed: the longest cause, then "and 2 h off your wrist".
  final other = run.by.entries.where((e) => e.key != longest.key).firstOrNull;
  final and = other == null ? '' : ' and ${spanLength(other.value)} ${other.key == GapCause.offWrist ? 'off your wrist' : 'flat'}';
  if (longest.key == GapCause.offWrist) {
    return 'It was off your wrist from $from to $to$and, so ${days > 1 ? 'those $days days have' : 'last night has'} no data.';
  }
  final was = run.confirmed ? 'It was flat' : 'It was probably flat';
  return '$was from $from to $to$and, so ${days > 1 ? 'those $days days have' : 'that day has'} no data. Your normals leave them out.';
}
