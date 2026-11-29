// Findings: the "What stands out" part of a Reading
// (docs/design/analytics-language.md). Each rule looks at plain numbers and
// returns a Finding only when there is something true and worth saying, with
// the evidence to draw under it. Rules never return filler; a Reading with no
// findings says "Nothing unusual this week".
//
// Thresholds are deliberately conservative: a finding someone acts on must be
// clearly outside ordinary night-to-night change.

import 'dart:math' as math;

/// How a finding reads: attention first, then a change, then good news.
enum FindingTone { attention, change, good }

/// The evidence drawn under a finding's sentence.
sealed class Proof {
  const Proof();
}

/// A short series: values oldest first, your normal as a band, the last
/// [highlight] points emphasised, an optional second line (7-night average)
/// and an optional threshold line.
class SeriesProof extends Proof {
  const SeriesProof(this.values, {this.normal, this.highlight = 1, this.line, this.threshold});
  final List<double?> values;
  final (double, double)? normal;
  final int highlight;
  final List<double?>? line;
  final double? threshold;
}

/// Amounts per night or day as columns from zero, the last [highlight]
/// emphasised, an optional target line.
class BarsProof extends Proof {
  const BarsProof(this.values, {this.target, this.highlight = 1});
  final List<double?> values;
  final double? target;
  final int highlight;
}

/// Time windows on one clock, in minutes after local noon (so a night does
/// not wrap): the last one emphasised, an optional usual window behind them.
class ClockProof extends Proof {
  const ClockProof(this.windows, {this.usual});
  final List<(int, int)> windows;
  final (int, int)? usual;
}

/// Two or three parts side by side ("first third", "rest of the night").
class SplitProof extends Proof {
  const SplitProof(this.parts, {this.emphasis = 0});
  final List<(String, double)> parts;
  final int emphasis;
}

/// Stretches through a day (unix seconds): all of them faint, one lit.
class StripProof extends Proof {
  const StripProof({required this.from, required this.to, required this.stretches, required this.lit});
  final int from;
  final int to;
  final List<(int, int)> stretches;
  final (int, int) lit;
}

class Finding {
  const Finding(this.text, this.tone, [this.proof]);
  final String text;
  final FindingTone tone;
  final Proof? proof;

  @override
  String toString() => 'Finding($tone, $text)';
}

/// The findings to show: attention, then change, then good; at most [max].
List<Finding> rankFindings(Iterable<Finding?> all, {int max = 3}) {
  final list = all.whereType<Finding>().toList();
  list.sort((a, b) => a.tone.index.compareTo(b.tone.index));
  return list.take(max).toList();
}

// ---------------------------------------------------------------------------
// Helpers.
// ---------------------------------------------------------------------------

double? median(Iterable<num?> v) {
  final s = v.whereType<num>().map((e) => e.toDouble()).toList()..sort();
  if (s.isEmpty) return null;
  final m = s.length ~/ 2;
  return s.length.isOdd ? s[m] : (s[m - 1] + s[m]) / 2;
}

double _mean(List<double> v) => v.reduce((a, b) => a + b) / v.length;

double _sd(List<double> v) {
  if (v.length < 2) return 0;
  final m = _mean(v);
  return math.sqrt(v.map((x) => (x - m) * (x - m)).reduce((a, b) => a + b) / (v.length - 1));
}

/// Mean of each point and the [n] - 1 before it (nulls skipped; null until
/// [min] values are in the window).
List<double?> rollingMean(List<double?> v, {int n = 7, int min = 4}) => [
      for (var i = 0; i < v.length; i++)
        () {
          final w = v.sublist(math.max(0, i - n + 1), i + 1).whereType<double>().toList();
          return w.length < min ? null : _mean(w);
        }(),
    ];

/// Least-squares slope per step, over the non-null points.
double? slope(List<double?> v) {
  final pts = [for (final (i, y) in v.indexed) if (y != null) (i.toDouble(), y)];
  if (pts.length < 2) return null;
  final mx = pts.map((p) => p.$1).reduce((a, b) => a + b) / pts.length;
  final my = pts.map((p) => p.$2).reduce((a, b) => a + b) / pts.length;
  var num = 0.0, den = 0.0;
  for (final (x, y) in pts) {
    num += (x - mx) * (y - my);
    den += (x - mx) * (x - mx);
  }
  return den == 0 ? null : num / den;
}

/// "1 h 20 m", "45 min".
String hm(num seconds) {
  final m = (seconds.abs() / 60).round();
  if (m < 60) return '$m min';
  return m % 60 == 0 ? '${m ~/ 60} h' : '${m ~/ 60} h ${m % 60} m';
}

String _clock(int afterNoon) {
  final m = (afterNoon + 12 * 60) % 1440;
  return '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
}

String _count(int n) => const ['No', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven'][n.clamp(0, 7)];

/// Unix seconds → minutes after local noon.
int afterNoon(int epoch) {
  final t = DateTime.fromMillisecondsSinceEpoch(epoch * 1000);
  final m = t.hour * 60 + t.minute - 12 * 60;
  return m < 0 ? m + 1440 : m;
}

// ---------------------------------------------------------------------------
// Last night.
// ---------------------------------------------------------------------------

/// Fell asleep at least 30 min earlier or later than usual (median of the
/// earlier nights, from 3 of them). [windows] are (onset, wake) in minutes
/// after noon, oldest first, last night last.
Finding? onsetShift(List<(int, int)> windows) {
  if (windows.length < 4) return null;
  final earlier = windows.sublist(0, windows.length - 1);
  final usualOn = median(earlier.map((w) => w.$1))!.round();
  final usualWake = median(earlier.map((w) => w.$2))!.round();
  final d = windows.last.$1 - usualOn;
  if (d.abs() < 30) return null;
  return Finding(
    'Asleep ${hm(d * 60)} ${d > 0 ? 'later' : 'earlier'} than usual, at ${_clock(windows.last.$1)}.',
    FindingTone.change,
    ClockProof([windows.last], usual: (usualOn, usualWake)),
  );
}

/// Time awake inside the night against usual: at least 10 min and half again
/// more or less than the median of the earlier nights (from 3).
/// [awakeSeconds] oldest first; [wakeUps] is last night's count.
Finding? awakeAgainstUsual(List<double> awakeSeconds, int wakeUps) {
  if (awakeSeconds.length < 4) return null;
  final last = awakeSeconds.last;
  final usual = median(awakeSeconds.sublist(0, awakeSeconds.length - 1))!;
  final d = last - usual;
  if (d.abs() < 600 || (usual > 0 && (d.abs() / usual) < 0.5)) return null;
  final ups = wakeUps == 1 ? 'One wake-up' : '${_count(wakeUps)} wake-ups';
  final proof = BarsProof(
    [for (final s in awakeSeconds.length > 7 ? awakeSeconds.sublist(awakeSeconds.length - 7) : awakeSeconds) s / 60],
    target: usual / 60,
  );
  return d > 0
      ? Finding('$ups, ${hm(last)} awake: more broken than usual (${hm(usual)}).', FindingTone.change, proof)
      : Finding('$ups, ${hm(last)} awake: less broken than usual (${hm(usual)}).', FindingTone.good, proof);
}

/// Where deep sleep fell. Most of it belongs early in the night; under a
/// third of it in the first third is unusual. Needs 20 min of deep sleep.
Finding? deepTiming({required int deepFirstThird, required int deepTotal}) {
  if (deepTotal < 20 * 60) return null;
  final share = deepFirstThird / deepTotal;
  final proof = SplitProof([('first third', deepFirstThird / 60), ('rest of the night', (deepTotal - deepFirstThird) / 60)],
      emphasis: share >= 0.5 ? 0 : 1);
  if (share >= 0.5) {
    return Finding('Most deep sleep came in the first third of the night, as it should.', FindingTone.good, proof);
  }
  if (share < 1 / 3) return Finding('Deep sleep came late; it usually leads the night.', FindingTone.change, proof);
  return null;
}

/// How many of the last nights (up to 7) reached the need: shown as the
/// comparison under Last night, and as a finding when 3 or more fell short.
Finding? nightsMeetingNeed(List<double> asleepSeconds, double needSeconds) {
  final last7 = asleepSeconds.length > 7 ? asleepSeconds.sublist(asleepSeconds.length - 7) : asleepSeconds;
  if (last7.length < 3) return null;
  // Within 15 minutes counts as meeting it.
  final met = last7.where((s) => s >= needSeconds - 900).length;
  final short = last7.length - met;
  return Finding(
    '$met of the last ${last7.length} nights met your need.',
    short >= 3 ? FindingTone.change : FindingTone.good,
    BarsProof([for (final s in last7) s / 3600], target: needSeconds / 3600, highlight: 1),
  );
}

// ---------------------------------------------------------------------------
// Sleep need.
// ---------------------------------------------------------------------------

/// Why tonight's need is what it is: always true once a need exists. Names
/// each part over your usual need (debt, today's Load) and a nap's credit.
Finding needWhy(
    {required double usualSeconds, double repay = 0, double training = 0, double napCredit = 0, bool learned = true}) {
  final usual = learned ? 'Your usual ${hm(usualSeconds)}' : 'The default ${hm(usualSeconds)}';
  final extras = [
    if (repay >= 60) '${hm(repay)} to repay this week',
    if (training >= 60) '${hm(training)} for today\'s Load',
  ];
  final total = usualSeconds + repay + training - napCredit;
  if (extras.isEmpty) {
    return Finding('Tonight is ${learned ? 'your usual' : 'the default'} ${hm(usualSeconds)}: nothing to repay.', FindingTone.good,
        SplitProof([('usual', usualSeconds / 60)]));
  }
  final nap = napCredit >= 60 ? ', less ${hm(napCredit)} you napped' : '';
  return Finding(
    '$usual, plus ${extras.join(' and ')}$nap: ${hm(total)} in all.',
    FindingTone.change,
    SplitProof([
      ('usual', usualSeconds / 60),
      if (repay >= 60) ('repay', repay / 60),
      if (training >= 60) ('Load', training / 60),
    ], emphasis: 1),
  );
}

/// Debt over the last 7 nights, when it is 30 min or more.
Finding? debtBehind({required double debtSeconds, required List<double> asleepSeconds, required double usualSeconds}) {
  if (debtSeconds < 30 * 60) return null;
  final last7 = asleepSeconds.length > 7 ? asleepSeconds.sublist(asleepSeconds.length - 7) : asleepSeconds;
  return Finding(
    "You're ${hm(debtSeconds)} behind over the last ${last7.length} nights.",
    FindingTone.attention,
    BarsProof([for (final s in last7) s / 3600], target: usualSeconds / 3600, highlight: 0),
  );
}

// ---------------------------------------------------------------------------
// Consistency.
// ---------------------------------------------------------------------------

/// Which end of the night varies more, when one spreads at least 10 min and
/// half again more than the other. [windows] as in [onsetShift].
Finding? looseEnd(List<(int, int)> windows, {required double? onsetSdMin, required double? wakeSdMin}) {
  if (onsetSdMin == null || wakeSdMin == null) return null;
  final d = onsetSdMin - wakeSdMin;
  if (d.abs() < 10 || math.min(onsetSdMin, wakeSdMin) * 1.5 > math.max(onsetSdMin, wakeSdMin)) return null;
  final shown = windows.length > 14 ? windows.sublist(windows.length - 14) : windows;
  return Finding(
    d > 0
        ? 'Bedtime is the loose end: it varies by ± ${onsetSdMin.round()} min, waking by ± ${wakeSdMin.round()} min.'
        : 'Waking is the loose end: it varies by ± ${wakeSdMin.round()} min, bedtime by ± ${onsetSdMin.round()} min.',
    FindingTone.change,
    ClockProof(shown),
  );
}

/// Bedtime drifting later or earlier: a slope of 20 min or more across the
/// last 14 nights (from 7 of them).
Finding? bedtimeDrift(List<(int, int)> windows) {
  final shown = windows.length > 14 ? windows.sublist(windows.length - 14) : windows;
  if (shown.length < 7) return null;
  final s = slope([for (final w in shown) w.$1.toDouble()]);
  if (s == null) return null;
  final total = s * (shown.length - 1);
  if (total.abs() < 20) return null;
  return Finding(
    'Your bedtime has moved ${hm(total * 60)} ${total > 0 ? 'later' : 'earlier'} over ${shown.length} nights.',
    FindingTone.change,
    SeriesProof([for (final w in shown) w.$1.toDouble()], highlight: 1),
  );
}

// ---------------------------------------------------------------------------
// Levels over nights or mornings (refill, HRV, resting HR, breathing, …).
// ---------------------------------------------------------------------------

/// The latest value is the lowest (or highest) in at least 14 values.
/// [what] names it ("refill"); [span] names the period from the count.
Finding? extremeIn(List<double?> values, {required String what, bool lowest = true, bool lowIsBad = true}) {
  final v = values.whereType<double>().toList();
  if (v.length < 14 || values.last == null) return null;
  final last = values.last!;
  final earlier = v.sublist(0, v.length - 1);
  final isIt = lowest ? earlier.every((x) => last < x) : earlier.every((x) => last > x);
  if (!isIt) return null;
  final weeks = (v.length / 7).floor();
  final span = weeks >= 2 ? '$weeks weeks' : '${v.length} nights';
  final bad = lowest == lowIsBad;
  return Finding('${lowest ? 'Lowest' : 'Highest'} $what in $span.', bad ? FindingTone.attention : FindingTone.good,
      SeriesProof(values, highlight: 1));
}

/// [k] or more values in a row outside the normal on one side, ending with
/// the latest. [noun] is plural ("mornings", "nights").
Finding? streakOutside(List<double?> values, (double, double)? normal,
    {required String noun, required String low, required String high, bool lowIsBad = true, int k = 3}) {
  if (normal == null) return null;
  var below = 0, above = 0;
  for (final v in values.reversed) {
    if (v == null) break;
    if (v < normal.$1 && above == 0) {
      below++;
    } else if (v > normal.$2 && below == 0) {
      above++;
    } else {
      break;
    }
  }
  final n = math.max(below, above);
  if (n < k) return null;
  final isLow = below > 0;
  final bad = isLow == lowIsBad;
  return Finding('${_count(n)} ${isLow ? low : high} $noun in a row.', bad ? FindingTone.attention : FindingTone.good,
      SeriesProof(values, normal: normal, highlight: n));
}

/// The 7-night average against your normal: the signal that matters more
/// than one night (Plews et al. 2013). Says when it left the normal, or that
/// it is still inside after a night outside it.
Finding? averageAgainstNormal(List<double?> values, (double, double)? normal,
    {required String what, bool lowIsBad = true}) {
  if (normal == null) return null;
  final avg = rollingMean(values);
  final last = avg.isEmpty ? null : avg.last;
  if (last == null) return null;
  final out = last < normal.$1 || last > normal.$2;
  final proof = SeriesProof(values, normal: normal, line: avg, highlight: 1);
  if (out) {
    final low = last < normal.$1;
    var days = 0;
    for (final a in avg.reversed) {
      if (a == null || (low ? a >= normal.$1 : a <= normal.$2)) break;
      days++;
    }
    final when = days <= 1 ? 'last night' : '$days nights ago';
    return Finding('Your 7-night average $what left your normal $when, on the ${low ? 'low' : 'high'} side.',
        low == lowIsBad ? FindingTone.attention : FindingTone.good, proof);
  }
  // Only a night clearly off (beyond one band width, as on the card) counts.
  final night = values.last;
  final w = normal.$2 - normal.$1;
  if (night != null && (night < normal.$1 - w || night > normal.$2 + w)) {
    return Finding('One ${night < normal.$1 ? 'low' : 'high'} night, but your 7-night average is still inside your normal.',
        FindingTone.change, proof);
  }
  return null;
}

/// This week far more up and down than usual: the 7-night spread at least
/// half again the median 7-night spread before it (from 21 values). For HRV
/// pass ln RMSSD (Plews 2012 uses its coefficient of variation).
Finding? swingier(List<double?> values) {
  final v = values.whereType<double>().toList();
  if (v.length < 21) return null;
  double cv(List<double> w) => _sd(w) / _mean(w).abs();
  final now = cv(v.sublist(v.length - 7));
  final before = [for (var i = 7; i <= v.length - 7; i++) cv(v.sublist(i - 7, i))];
  final usual = median(before);
  if (usual == null || usual == 0 || now < usual * 1.5) return null;
  return Finding('Unusually up and down this week: more than any normal week.', FindingTone.change,
      SeriesProof(values.length > 21 ? values.sublist(values.length - 21) : values, highlight: 7));
}

/// The last [k] nights all at least [by] above the usual (median of the
/// nights before them, from 7). Resting heart rate: by 3 bpm; breathing:
/// by 1 /min.
Finding? risenFor(List<double?> values, {required double by, required String text, int k = 3}) {
  final v = values.whereType<double>().toList();
  if (v.length < 7 + k || values.length < k) return null;
  final recent = values.sublist(values.length - k);
  if (recent.any((x) => x == null)) return null;
  final usual = median(values.sublist(0, values.length - k))!;
  if (recent.any((x) => x! < usual + by)) return null;
  return Finding(text, FindingTone.attention, SeriesProof(values, highlight: k, threshold: usual + by));
}

/// HRV through the night: the first half at least 15 % below the second.
Finding? firstHalfLow({required double? firstHalf, required double? secondHalf}) {
  if (firstHalf == null || secondHalf == null || secondHalf <= 0) return null;
  if (firstHalf > secondHalf * 0.85) return null;
  return Finding('HRV stayed low in the first half of the night; it usually peaks in deep sleep, early on.',
      FindingTone.change, SplitProof([('first half', firstHalf), ('second half', secondHalf)]));
}

/// Night vs day dip under 10 % on 3 or more of the last 7 nights.
Finding? smallDips(List<double?> dips) {
  final last7 = dips.length > 7 ? dips.sublist(dips.length - 7) : dips;
  final measured = last7.whereType<double>().toList();
  if (measured.length < 3) return null;
  final small = measured.where((d) => d < 10).length;
  if (small < 3) return null;
  return Finding('Under the healthy 10 % dip on $small of the last ${measured.length} nights.', FindingTone.attention,
      BarsProof(last7, target: 10, highlight: 0));
}

// ---------------------------------------------------------------------------
// Stress.
// ---------------------------------------------------------------------------

/// The longest tense stretch of the day: stressed windows merged across gaps
/// under 15 min, at least 20 min long. [stressed] are (start, end) unix s.
Finding? tenseStretch(List<(int, int)> stressed, {required int from, required int to}) {
  if (stressed.isEmpty) return null;
  final s = [...stressed]..sort((a, b) => a.$1.compareTo(b.$1));
  final merged = <(int, int)>[];
  for (final r in s) {
    if (merged.isNotEmpty && r.$1 - merged.last.$2 < 15 * 60) {
      merged[merged.length - 1] = (merged.last.$1, math.max(merged.last.$2, r.$2));
    } else {
      merged.add(r);
    }
  }
  merged.sort((a, b) => (b.$2 - b.$1).compareTo(a.$2 - a.$1));
  final top = merged.first;
  if (top.$2 - top.$1 < 20 * 60) return null;
  String t(int e) => _clock(afterNoon(e));
  return Finding('The tense stretch was ${t(top.$1)} to ${t(top.$2)}.', FindingTone.change,
      StripProof(from: from, to: to, stretches: s, lit: top));
}

/// Today's stressed minutes ranked against up to 14 earlier days (from 7):
/// calmer or tenser than at least 70 % of them (10 of 14).
Finding? stressRank(double today, List<double> earlier) {
  final e = earlier.length > 14 ? earlier.sublist(earlier.length - 14) : earlier;
  if (e.length < 7) return null;
  final calmer = e.where((x) => today < x).length;
  final tenser = e.where((x) => today > x).length;
  final need = (e.length * 0.7).ceil();
  final proof = BarsProof([...e, today], highlight: 1);
  if (calmer >= need) return Finding('Calmer than $calmer of your last ${e.length} days.', FindingTone.good, proof);
  if (tenser >= need) return Finding('Tenser than $tenser of your last ${e.length} days.', FindingTone.change, proof);
  return null;
}
