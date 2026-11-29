// Gaps in the strap's record (docs/design/data-gaps-and-notifications.md §2):
// which minutes have data, which of them were worn, and the spans that are
// missing, with their cause. Pure functions here; storage in database.dart.

/// Why a span has no worn data (spec §2.1).
enum GapCause {
  /// The battery ran out: the strap recorded nothing.
  flat,

  /// The strap was alive but not worn: it stores no records off the wrist.
  offWrist,

  /// The strap was worn and recording but the phone did not hear from it.
  /// Healed once downloaded: the data is in.
  notSynced,
}

/// A stored gap. [confirmed] is set on a flat gap when the strap said so
/// (low battery before, or back charging or with its clock wrong); without
/// it, "no records at all" is the only sign.
class StrapGap {
  const StrapGap({required this.start, required this.end, required this.cause, this.confirmed = false});

  final DateTime start;
  final DateTime end;
  final GapCause cause;
  final bool confirmed;

  Duration get length => end.difference(start);

  @override
  bool operator ==(Object other) =>
      other is StrapGap && other.start == start && other.end == end && other.cause == cause && other.confirmed == confirmed;

  @override
  int get hashCode => Object.hash(start, end, cause, confirmed);

  @override
  String toString() => 'StrapGap(${cause.name}, $start – $end${confirmed ? ', confirmed' : ''})';
}

/// The shortest gap stored: spec §2.3's smallest threshold (10 min inside a
/// night). Screens apply the larger daytime one (30 min) themselves.
const kGapMinMinutes = 10;

/// Minutes of other data inside a gap that do not split it (a strap on the
/// desk now and then reads a pulse that isn't there).
const kGapBridgeMinutes = 2;

/// One UTC hour's minutes as two 60-bit masks (bit i = minute i): any record
/// at all, and worn (heart rate in at least half of its recorded seconds).
class MinuteMasks {
  const MinuteMasks(this.recorded, this.worn);
  final int recorded;
  final int worn;

  bool has(int minute) => (recorded >> minute) & 1 == 1;
  bool wornAt(int minute) => (worn >> minute) & 1 == 1;
  int get wornMinutes => _bits(worn);

  static int _bits(int v) {
    var n = 0;
    for (var x = v; x != 0; x &= x - 1) {
      n++;
    }
    return n;
  }
}

/// Masks by UTC hour start (unix seconds) from seconds of data: each second's
/// time and whether it had a heart rate.
Map<int, MinuteMasks> minuteMasksOf(Iterable<(int, bool)> seconds) {
  final total = <int, int>{}, withHr = <int, int>{};
  for (final (t, hr) in seconds) {
    final m = t - t % 60;
    total[m] = (total[m] ?? 0) + 1;
    if (hr) withHr[m] = (withHr[m] ?? 0) + 1;
  }
  final rec = <int, int>{}, worn = <int, int>{};
  for (final e in total.entries) {
    final hour = e.key - e.key % 3600, bit = 1 << ((e.key - hour) ~/ 60);
    rec[hour] = (rec[hour] ?? 0) | bit;
    final h = withHr[e.key] ?? 0;
    if (h > 0 && h * 2 >= e.value) worn[hour] = (worn[hour] ?? 0) | bit;
  }
  return {for (final h in rec.keys) h: MinuteMasks(rec[h]!, worn[h] ?? 0)};
}

/// A stretch the phone heard nothing from the strap, and whether what the
/// strap said around it points to a flat battery. Unix seconds.
typedef AwayWindow = ({int from, int to, bool flat});

/// Off-wrist stretches from the strap's WRIST_ON/OFF events ((time, on),
/// oldest first). Neither strap stores seconds while off the wrist (P7), so
/// a stretch runs from WRIST_OFF to the next WRIST_ON, or to the next minute
/// recorded worn, whichever is first. One with neither before [to] ends at
/// [to], unless the strap went quiet with signs of a flat battery ([away]):
/// then it ends where that silence began, and the rest counts as flat.
List<(int, int)> offWristSpans(
  List<(int, bool)> events, {
  required MinuteMasks? Function(int hour) masks,
  required int to,
  List<AwayWindow> away = const [],
}) {
  int? nextWorn(int from) {
    for (var t = from - from % 60 + 60; t < to; t += 60) {
      final h = t - t % 3600, m = masks(h);
      if (m != null && m.wornAt((t - h) ~/ 60)) return t;
    }
    return null;
  }

  final out = <(int, int)>[];
  for (var i = 0; i < events.length; i++) {
    final (t, on) = events[i];
    if (on || (out.isNotEmpty && t < out.last.$2)) continue;
    int? end;
    for (var j = i + 1; j < events.length; j++) {
      if (events[j].$2) {
        end = events[j].$1;
        break;
      }
    }
    final worn = nextWorn(t);
    if (worn != null && (end == null || worn < end)) end = worn;
    if (end == null) {
      end = to;
      for (final a in away) {
        if (a.flat && a.from >= t && a.from < end!) end = a.from;
      }
    }
    if (end! > t) out.add((t, end));
  }
  return out;
}

/// The gaps in [from, to) (unix seconds, whole minutes), per spec §2.2 as
/// corrected by P7: no records → flat, unless inside an off-wrist stretch
/// ([offWrist], from [offWristSpans]); records not worn → off wrist; worn
/// records from a time the phone was away ([away]) → not synced. Runs of one cause are joined
/// across [kGapBridgeMinutes] of anything else, and kept from
/// [kGapMinMinutes]. [masks] is looked up by UTC hour start.
List<StrapGap> gapsOf({
  required int from,
  required int to,
  required MinuteMasks? Function(int hour) masks,
  List<AwayWindow> away = const [],
  List<(int, int)> offWrist = const [],
}) {
  from -= from % 60;
  bool off(int t) => offWrist.any((o) => t + 60 > o.$1 && t < o.$2);
  bool inAway(int t) => away.any((a) => t >= a.from && t < a.to);
  // Raw runs: [start, end, cause] in unix seconds.
  final runs = <(int, int, GapCause)>[];
  int? hour;
  MinuteMasks? mm;
  for (var t = from; t < to; t += 60) {
    final h = t - t % 3600;
    if (h != hour) {
      hour = h;
      mm = masks(h);
    }
    final i = (t - h) ~/ 60;
    final GapCause? c;
    if (mm == null || !mm.has(i)) {
      c = off(t) ? GapCause.offWrist : GapCause.flat;
    } else if (!mm.wornAt(i)) {
      c = GapCause.offWrist;
    } else {
      c = inAway(t) ? GapCause.notSynced : null;
    }
    if (c == null) continue;
    if (runs.isNotEmpty && runs.last.$3 == c && runs.last.$2 == t) {
      runs.last = (runs.last.$1, t + 60, c);
    } else {
      runs.add((t, t + 60, c));
    }
  }
  // Join runs of one cause across short interruptions.
  final joined = <(int, int, GapCause)>[];
  for (final r in runs) {
    final i = joined.lastIndexWhere((j) => j.$3 == r.$3);
    if (i >= 0 && r.$1 - joined[i].$2 <= kGapBridgeMinutes * 60 &&
        joined.skip(i + 1).every((j) => j.$2 - j.$1 <= kGapBridgeMinutes * 60)) {
      joined[i] = (joined[i].$1, r.$2, r.$3);
      joined.removeRange(i + 1, joined.length);
    } else {
      joined.add(r);
    }
  }
  return [
    for (final (s, e, c) in joined)
      if (e - s >= kGapMinMinutes * 60)
        StrapGap(
          start: DateTime.fromMillisecondsSinceEpoch(s * 1000),
          end: DateTime.fromMillisecondsSinceEpoch(e * 1000),
          cause: c,
          confirmed: c == GapCause.flat && away.any((a) => a.flat && a.from < e && a.to > s),
        ),
  ];
}
