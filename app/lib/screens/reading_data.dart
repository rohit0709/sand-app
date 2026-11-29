import 'dart:math' as math;

import '../data/nightly.dart';
import '../design/analytics.dart' show Verdict;
import '../design/trend_chart.dart';

/// One point per calendar day over the last [days] days ending on the last
/// night's waking day, null on days without a night (so gaps show).
List<TrendPoint> nightSeries(List<StoredNight> nights, double? Function(StoredNight) pick, {int days = 30}) {
  if (nights.isEmpty) return const [];
  DateTime dayOf(StoredNight n) {
    final w = DateTime.fromMillisecondsSinceEpoch(n.wake * 1000);
    return DateTime(w.year, w.month, w.day);
  }

  final last = dayOf(nights.last);
  final byDay = {for (final n in nights) dayOf(n): pick(n)};
  final span = math.min(days, last.difference(dayOf(nights.first)).inDays + 1);
  return [
    for (var k = span - 1; k >= 0; k--)
      () {
        final d = DateTime(last.year, last.month, last.day - k);
        return TrendPoint(d, byDay[d]);
      }(),
  ];
}

/// Your normal for a series: mean ± 0.5 SD once there are 7 values.
(double, double)? normalOf(Iterable<double?> values) {
  final v = values.whereType<double>().toList();
  if (v.length < 7) return null;
  final m = v.reduce((a, b) => a + b) / v.length;
  final sd = math.sqrt(v.map((x) => (x - m) * (x - m)).reduce((a, b) => a + b) / (v.length - 1));
  return (m - 0.5 * sd, m + 0.5 * sd);
}

/// Usual and normal for the latest value, from the values before it (oldest
/// first, up to the last 30): the one baseline every card, verdict, sentence
/// and finding about that value uses, so they never disagree.
({double? usual, (double, double)? normal}) baselineOf(List<double?> values) {
  if (values.length < 2) return (usual: null, normal: null);
  final earlier = values.sublist(0, values.length - 1);
  final recent = earlier.length > 30 ? earlier.sublist(earlier.length - 30) : earlier;
  return (usual: Verdict.usualOf(recent), normal: normalOf(recent));
}
