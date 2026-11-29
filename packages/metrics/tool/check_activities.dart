// Replays a stored day's activities through merging, the noise floor and the
// sport-label rule (docs/metrics/41-activity-detection.md), and prints the
// list before and after.
//
// The phone's motion history is not in the database, so the pieces and their
// features are the ones the app stored for the day (daily_summaries.payload),
// and the strap seconds give each span's heart rate and Load. Export, keeping
// personal data out of the repository:
//   sqlite3 -csv sand.sqlite "select ts_epoch, ifnull(hr,''), ifnull(accel_x,''), ifnull(accel_y,''),
//     ifnull(accel_z,'') from strap_samples where ts_epoch >= <wake> order by ts_epoch" > day.csv
//   sqlite3 sand.sqlite "select payload from daily_summaries where ..." > day.json
// Usage: dart run tool/check_activities.dart day.csv day.json [utcOffsetMinutes]
//
// Labelled days (~/sand-data/replay or $SAND_REPLAY_DIR, spec 41 "Replay on
// labelled days"): every entry, nap and score per day, against the baseline.
//   dart run tool/check_activities.dart --days [--write-baseline] [--no-phone]
// --no-phone replays the days without the phone's activity and steps, as a
// recompute does once iOS has dropped them (7 days); not checked against the baseline.
import 'dart:convert';
import 'dart:io';

import 'package:metrics/metrics.dart';

import '../test/days/replay.dart';

void main(List<String> args) {
  if (args.isNotEmpty && args.first == '--days') return _days(write: args.contains('--write-baseline'), withPhone: !args.contains('--no-phone'));
  final secs = <Second>[];
  for (final line in File(args[0]).readAsLinesSync()) {
    final p = [for (final v in line.trim().split(',')) v.replaceAll('"', '')];
    double? d(String v) => v.isEmpty ? null : double.parse(v);
    secs.add(Second(ts: int.parse(p[0]), hr: p[1].isEmpty ? null : int.parse(p[1]), ax: d(p[2]), ay: d(p[3]), az: d(p[4])));
  }
  final day = jsonDecode(File(args[1]).readAsStringSync()) as Map<String, Object?>;
  final offset = Duration(minutes: args.length > 2 ? int.parse(args[2]) : 330);
  final rest = ((day['wakingRestHr'] ?? day['restingHr']) as num).toDouble();
  final hrMax = (day['hrMax'] as num?)?.toDouble() ?? 202;
  final dayRest = dayHeartRate(secs, restingHr: rest, hrMax: hrMax)?.lowest30 ?? rest;
  String t(int ts) => DateTime.fromMillisecondsSinceEpoch(ts * 1000, isUtc: true).add(offset).toString().substring(11, 16);

  print('resting ${rest.toStringAsFixed(1)} (night), ${dayRest.toStringAsFixed(1)} (daytime), hrMax $hrMax');
  print('day Load ${loadPoints(impulse(secs, restingHr: rest, hrMax: hrMax)).toStringAsFixed(2)} points\n');

  final stored = [for (final a in (day['activities'] as List)) a as Map<String, Object?>];
  print('BEFORE (as the app stored it)');
  for (final a in stored) {
    print('  ${t(a['start'] as int)}–${t(a['end'] as int)}  ${a['label']}${a['confirmed'] == true ? ' (yours)' : ''}  '
        '${(((a['end'] as int) - (a['start'] as int)) / 60).round()} min, '
        '${((a['points'] as num).toDouble()).toStringAsFixed(2)} pts');
  }

  // The pieces, rebuilt from the strap over each stored span.
  final pieces = <(DetectedActivity, ActivityFeatures, Recognition, ActivityLabel?)>[];
  for (final a in stored) {
    final start = a['start'] as int, end = a['end'] as int;
    final f = ActivityFeatures.fromJson((a['features'] as Map).cast<String, Object?>());
    final (imp, meanHr, peak) = measureSpan(start, end, secs, restingHr: rest, hrMax: hrMax);
    final da = DetectedActivity(
      start: start, end: end, kind: ActivityKind.continuous, impulse: imp, meanHr: meanHr, peakHr: peak,
      activeMinutes: (end - start) ~/ 60, movement: f.movement, labelledByPhone: false,
    );
    final confirmed = a['confirmed'] == true ? ActivityLabel.byName(a['label'] as String?) : null;
    pieces.add((da, f, recognise(f), confirmed));
  }

  // Strap only (no phone, no place): what the label rule does on its own.
  print('\nLABELS from the strap alone (phone features removed)');
  for (final (a, f, _, _) in pieces) {
    final bare = ActivityFeatures.fromJson({...f.toJson(), 'phone': {}, 'phoneAny': {}, 'stepsPerMin': null});
    final r = recognise(bare);
    print('  ${t(a.start)}–${t(a.end)}  scored ${r.top.title} ${(r.confidence * 100).round()} %'
        ' → shown ${shownLabel(r)?.title ?? 'Exercise?'}${r.certainty == Certainty.ask ? ', asks' : ''}');
  }

  final groups = groupOutings([
    for (final (a, _, r, c) in pieces) OutingPart(a.start, a.end, shownLabel(r, confirmed: c), fixed: c != null),
  ]);
  print('\nAFTER (merged, then the noise floor)');
  for (final g in groups) {
    final parts = [for (final i in g) pieces[i]];
    final a = joinActivities([for (final p in parts) p.$1], secs, restingHr: rest, hrMax: hrMax);
    final f = ActivityFeatures.merge([for (final p in parts) p.$2]);
    final r = mergeRecognitions([for (final p in parts) (p.$3, p.$1.minutes.toDouble())]);
    final confirmed = parts.map((p) => p.$4).nonNulls.firstOrNull;
    final shown = confirmed != null || clearsNoiseFloor(a, f, restingHr: rest, hrMax: hrMax);
    final label = shownLabel(r, confirmed: confirmed)?.title ?? 'Exercise?';
    final raisedBy = (a.meanHr - rest) / (hrMax - rest);
    print('  ${t(a.start)}–${t(a.end)}  ${shown ? label : '(below the floor: Everyday movement)'}'
        '${confirmed != null ? ' (yours)' : ''}  ${a.minutes} min, ${loadPoints(a.impulse).toStringAsFixed(2)} pts, '
        'mean ${a.meanHr.round()} bpm (${(raisedBy * 100).round()} % of reserve), '
        '${f.stepsPerMin?.round() ?? '-'} steps/min${g.length > 1 ? ', ${g.length} pieces' : ''}');
    if (g.length > 1) print('      evidence: ${r.evidence.take(2).join('; ')}');
  }
}

void _days({required bool write, bool withPhone = true}) {
  final dir = daysDir();
  if (dir == null) {
    print('No labelled days: put them in ~/sand-data/replay (tools/day_fixture.dart) or set SAND_REPLAY_DIR.');
    return;
  }
  final all = replayAll(dir, withPhone: withPhone);
  final base = File('${dir.path}/baseline.txt');
  final before = base.existsSync() ? readBaseline(base) : const <String, (int, int, int, double)>{};
  for (final (s, r, d) in all) {
    String t(int ts) => DateTime.fromMillisecondsSinceEpoch(ts * 1000, isUtc: true).add(d.utcOffset).toString().substring(11, 16);
    print('${s.passes ? 'PASS' : 'FAIL'}  ${s.line}');
    final b = before[s.day];
    if (b != null) print('      baseline: missed ${b.$1}  invented ${b.$2}  misnamed ${b.$3}  agreement ${(b.$4 * 100).toStringAsFixed(1)} %');
    print('      day Load ${r.dayLoad.toStringAsFixed(2)} pts');
    for (final e in r.entries) {
      final f = e.features;
      print('      ${e.listed ? 'listed' : 'hidden'}  ${t(e.a.start)}–${t(e.a.end)}  ${e.label?.title ?? 'Exercise?'}  '
          '${e.a.minutes} min, ${e.points.toStringAsFixed(2)} pts, mean ${e.a.meanHr.round()} bpm, '
          '${f.stepsPerMin?.round() ?? '-'} steps/min, still ${(f.stillShare * 100).round()} %  [${e.recognition.evidence.take(2).join('; ')}]');
    }
    for (final n in r.naps) {
      print('      nap     ${t(n.$1)}–${t(n.$2)}');
    }
    for (final n in s.notes) {
      print('      → $n');
    }
  }
  print('');
  for (final l in sportLines(all, File('${dir.path}/labels.txt').readAsStringSync())) {
    print(l);
  }
  if (write && withPhone) {
    base.writeAsStringSync('${baselineText([for (final a in all) a.$1])}\n');
    print('baseline written: ${base.path}');
  }
}
