// Looks for exercise SAND did not list (docs/metrics/audit-activity-2026-11.md,
// "Missed exercise"). On every replayed day, a candidate is a stretch of 10
// minutes or more with the heart rate at least 35 % of reserve above the
// waking rest (the owner: about 105 bpm), slower minutes up to 3 min bridged,
// leaving out riding (GPS 15 km/h or more) and anything labelled a ride,
// errand or housework. Each candidate is captured when entries listed as
// exercise cover half of it; otherwise the entries over it say why not.
//
//   dart run tool/missed_exercise.dart [replay dir]
import 'dart:io';
import 'dart:math' as math;

import 'package:metrics/metrics.dart';

import '../test/days/replay.dart';

const double kCandidateFraction = 0.30;
const int kCandidateMinutes = 10;
const int kCandidateGap = 3;

void main(List<String> args) {
  final dir = args.isNotEmpty ? Directory(args.first) : daysDir();
  if (dir == null) {
    print('No labelled days.');
    return;
  }
  final days = loadDays(dir);
  final labels = readLabels(File('${dir.path}/labels.txt').readAsStringSync(), days);
  var total = 0, captured = 0, afterRides = 0;
  for (final day in days.keys.toList()..sort()) {
    final d = days[day]!;
    final ls = labels[day]?.labels ?? const <DayLabel>[];
    String t(int ts) => DateTime.fromMillisecondsSinceEpoch(ts * 1000, isUtc: true).add(d.utcOffset).toString().substring(11, 16);
    final bar = d.restingHr + kCandidateFraction * (d.hrMax - d.restingHr);
    bool excluded(int m) => ls.any((l) => (l.kind == Truth.outing || l.kind == Truth.light || l.kind == Truth.walk) && m >= l.start && m < l.end);
    final hot = <int>[];
    for (final r in d.rows) {
      final m = r[0] as int, hrN = r[2] as int;
      final hr = (r[3] as num?)?.toDouble();
      final speed = r.length > 11 ? (r[11] as num?)?.toDouble() : null;
      if (hr == null || hrN < 30 || hr < bar || (speed ?? 0) >= 15 || excluded(m)) continue;
      hot.add(m ~/ 60);
    }
    final runs = <(int, int)>[];
    for (final k in hot) {
      if (runs.isNotEmpty && k - runs.last.$2 <= kCandidateGap + 1) {
        runs[runs.length - 1] = (runs.last.$1, k);
      } else {
        runs.add((k, k));
      }
    }
    final r = replay(d);
    for (final (a, b) in runs) {
      if (b - a + 1 < kCandidateMinutes) continue;
      final s = a * 60, e = (b + 1) * 60;
      total++;
      int ov(Entry x) => math.max(0, math.min(x.a.end, e) - math.max(x.a.start, s));
      final over = [for (final x in r.entries) if (ov(x) > 0) x];
      final listedEx = over.where((x) => x.listed && !const {
            ActivityLabel.walk, ActivityLabel.chores, ActivityLabel.commute, ActivityLabel.raisedAtRest,
          }.contains(x.label));
      final ok = listedEx.fold(0, (n, x) => n + ov(x)) * 2 >= e - s;
      if (ok) captured++;
      final hrs = [
        for (final row in d.rows)
          if ((row[0] as int) >= s && (row[0] as int) < e && row[3] != null) (row[3] as num).toDouble(),
      ];
      final mean = hrs.isEmpty ? 0 : hrs.reduce((x, y) => x + y) / hrs.length;
      // Starts as a ride ends: the heart rate still coming down from riding,
      // and the walk from the parking.
      final afterRide = d.rows.any((row) {
        final m = row[0] as int;
        final sp = row.length > 11 ? (row[11] as num?)?.toDouble() : null;
        return m >= s - 4 * 60 && m < s + 60 && (sp ?? 0) >= 15;
      }) || ls.any((l) => l.kind == Truth.outing && l.end >= s - 4 * 60 && l.end <= s + 60);
      if (afterRide) afterRides++;
      print('${ok ? 'captured' : 'MISSED  '}  $day ${t(s)}–${t(e)}  ${b - a + 1} min, mean ${mean.round()} bpm'
          '${afterRide ? '  · just after a ride' : ''}${over.isEmpty ? '  · not detected' : ''}');
      for (final x in over) {
        print('            ${x.listed ? 'listed' : 'hidden'} ${t(x.a.start)}–${t(x.a.end)} ${x.label?.title ?? 'Exercise?'}, '
            '${x.a.minutes} min, ${x.points.toStringAsFixed(2)} pts, mean ${x.a.meanHr.round()} bpm'
            '  [${x.recognition.evidence.take(1).join()}]');
      }
    }
  }
  print('\ncandidates captured: $captured/$total ($afterRides start as a ride ends)');
}
