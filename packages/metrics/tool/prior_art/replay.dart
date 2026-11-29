// Loads dumped strap seconds and splits them into SAND's analysis days: each
// local noon to the next, with its main sleep and the waking hours after it.
import 'dart:io';

import 'package:metrics/metrics.dart';

/// India Standard Time, where both datasets were recorded.
const int kUtcOffset = 330 * 60;

class Day {
  Day(this.label, this.sleep, this.night, this.awake);

  /// Local date of waking.
  final String label;
  final SleepNight sleep;

  /// Seconds inside the main sleep.
  final List<Second> night;

  /// Seconds from waking to the next main sleep (or the end of the data).
  final List<Second> awake;
}

class Person {
  Person(this.name, this.sex, this.seconds, this.days);

  final String name;
  final Sex sex;
  final List<Second> seconds;
  final List<Day> days;

  static Person load(String name, List<String> files, {required Sex sex}) {
    final byTs = <int, Second>{};
    for (final path in files) {
      for (final line in File(path).readAsLinesSync()) {
        final c = line.split('\t');
        double? d(String v) => v.isEmpty ? null : double.parse(v);
        final ts = int.parse(c[0]);
        byTs[ts] = Second(
          ts: ts,
          hr: c[1].isEmpty ? null : int.parse(c[1]),
          rrMs: c[2].isEmpty ? const [] : [for (final r in c[2].split(';')) int.parse(r)],
          ax: d(c[3]),
          ay: d(c[4]),
          az: d(c[5]),
          skinTempC: c.length > 6 ? d(c[6]) : null,
        );
      }
    }
    final seconds = byTs.values.toList()..sort((a, b) => a.ts.compareTo(b.ts));
    return Person(name, sex, seconds, _days(seconds));
  }
}

int _localNoonBefore(int ts) {
  final local = ts + kUtcOffset;
  return local - (local - 12 * 3600) % 86400 - kUtcOffset;
}

List<Day> _days(List<Second> seconds) {
  if (seconds.isEmpty) return const [];
  final nights = <SleepNight>[];
  for (var noon = _localNoonBefore(seconds.first.ts); noon < seconds.last.ts; noon += 86400) {
    final n = detectSleep(seconds, noon);
    if (n != null && n.windowSeconds >= 3 * 3600) nights.add(n);
  }
  return [
    for (var i = 0; i < nights.length; i++)
      () {
        final n = nights[i];
        final end = i + 1 < nights.length ? nights[i + 1].onset : seconds.last.ts + 1;
        final d = DateTime.fromMillisecondsSinceEpoch((n.wake + kUtcOffset) * 1000, isUtc: true);
        return Day(
          '${d.month}-${d.day}',
          n,
          [for (final s in seconds) if (s.ts >= n.onset && s.ts < n.wake) s],
          [for (final s in seconds) if (s.ts >= n.wake && s.ts < end) s],
        );
      }(),
  ];
}

String hm(int ts) {
  final d = DateTime.fromMillisecondsSinceEpoch((ts + kUtcOffset) * 1000, isUtc: true);
  return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

/// One line of ~/sand-data/replay/labels.txt.
class Label {
  Label(this.day, this.from, this.to, this.kind);
  final String day, from, to, kind;
}

List<Label> readLabels() => [
      for (final l in File('${Platform.environment['HOME']}/sand-data/replay/labels.txt').readAsLinesSync())
        if (!l.startsWith('#') && l.trim().isNotEmpty)
          if (l.split(RegExp(r'\s+')) case [final d, final f, final t, final k, ...] when f.contains(':')) Label(d, f, t, k),
    ];

/// Unix seconds of a label's local hh:mm on the waking day (after midnight
/// runs on: times before the wake hour belong to the next calendar day).
(int, int) labelSpan(Label l, Day d) {
  int at(String hhmm) {
    final p = hhmm.split(':');
    final local = DateTime.utc(int.parse(l.day.substring(0, 4)), int.parse(l.day.substring(5, 7)), int.parse(l.day.substring(8)),
        int.parse(p[0]), int.parse(p[1]));
    var t = local.millisecondsSinceEpoch ~/ 1000 - kUtcOffset;
    if (t < d.sleep.wake - 6 * 3600) t += 86400;
    return t;
  }

  return (at(l.from), at(l.to));
}

int _overlap((int, int) a, (int, int) b) => (a.$2 < b.$2 ? a.$2 : b.$2) - (a.$1 > b.$1 ? a.$1 : b.$1);

/// "found/total": labels of [kinds] covered ≥ 50 % by detected spans.
String scoreLabels(List<Label> labels, List<(int, int)> spans, Day d, Set<String> kinds) {
  final mine = [for (final l in labels) if (kinds.contains(l.kind)) labelSpan(l, d)];
  final hit = mine.where((m) => spans.fold(0, (a, s) => a + (_overlap(m, s) > 0 ? _overlap(m, s) : 0)) >= 0.5 * (m.$2 - m.$1)).length;
  return '$hit/${mine.length}';
}

/// Detected minutes outside every labelled span (optional ones included).
int unlabelledMinutes(List<Label> labels, List<(int, int)> spans, Day d) {
  final ls = [for (final l in labels) labelSpan(l, d)];
  var sec = 0;
  for (final s in spans) {
    for (var t = s.$1; t < s.$2; t += 60) {
      if (!ls.any((l) => t >= l.$1 && t < l.$2)) sec += 60;
    }
  }
  return sec ~/ 60;
}
