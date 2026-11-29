// Makes a labelled-day fixture for the activity replay
// (docs/metrics/41-activity-detection.md, "Replay on labelled days").
//
//   dart run tools/day_fixture.dart <copy of training_os.sqlite> <YYYY-MM-DD> [out.json]
//
// Writes ~/sand-data/replay/<day>.json (or into SAND_REPLAY_DIR) by default.
// Fixtures are personal health data: they never go in git.
//
// Work on a copy of the phone's database (opening it may migrate it). The
// fixture keeps only what detection reads, aggregated per minute: heart rate,
// wrist movement (mean and largest change of forearm angle between seconds),
// the mean direction of gravity and how much it wandered, and the phone's
// activity and steps. No seconds, beats, raw packets, names or places.
//
// The phone's activity and steps per minute are not stored by the app; only
// each listed activity's shares and steps a minute are (daily_summaries). They
// are rebuilt here inside those spans: the minutes with the most wrist
// movement get the moving kinds (walking, running, cycling) in that order,
// then unknown, vehicle and stationary; steps go 90 a minute to walking and
// running minutes and the rest is spread evenly over the other moving minutes.
// Outside listed activities the phone is unknown (null).
//
// Speed (since 2026-10-21, speed_samples) is stored per second, so it is real:
// the median of the minute's samples with a fix better than 50 m, km/h, or
// null when the phone recorded none.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:drift/native.dart';
import 'package:store/store.dart';

const _offsetMinutes = 330;

Future<void> main(List<String> args) async {
  if (args.length < 2 || args.length > 3) {
    stderr.writeln('usage: dart run tools/day_fixture.dart <db copy> <YYYY-MM-DD> [out.json]');
    exit(64);
  }
  final env = Platform.environment;
  final dir = env['SAND_REPLAY_DIR'] ?? '${env['HOME']}/sand-data/replay';
  final outPath = args.length == 3 ? args[2] : '$dir/${args[1]}.json';
  File(outPath).parent.createSync(recursive: true);
  final db = AppDatabase(NativeDatabase(File(args[0])));
  final day = (await db.allDays()).firstWhere((r) => r.day == args[1]);
  final p = jsonDecode(day.payload) as Map<String, Object?>;
  final wake = p['wake'] as int;
  final nights = await db.nightsUpTo(wake + 40 * 3600);
  final next = nights.map((n) => n.onset).where((o) => o > wake).fold<int?>(null, (a, b) => a == null || b < a ? b : a);
  final end = next ?? wake + 20 * 3600;
  final rows = await db.strapSamplesBetween(wake, end);
  final speeds = <int, List<double>>{};
  for (final r in await db.speedBetween(wake, end)) {
    if (r.speedMps == null || r.accuracyM > 50) continue;
    speeds.putIfAbsent(r.t ~/ 60, () => []).add(r.speedMps! * 3.6);
  }
  await db.close();

  // Per minute, from the seconds.
  final byMin = <int, List<StrapSampleRow>>{};
  for (final r in rows) {
    byMin.putIfAbsent(r.tsEpoch ~/ 60, () => []).add(r);
  }
  final keys = byMin.keys.toList()..sort();
  final minutes = <int, List<Object?>>{};
  final moveOf = <int, double>{};
  for (final k in keys) {
    final ss = byMin[k]!..sort((a, b) => a.tsEpoch.compareTo(b.tsEpoch));
    final hrs = [for (final s in ss) if (s.hr != null && s.hr! > 0) s.hr!];
    double? prev;
    var sum = 0.0, n = 0, most = 0.0;
    var sx = 0.0, sy = 0.0, sz = 0.0, nG = 0;
    for (final s in ss) {
      final x = s.accelX, y = s.accelY, z = s.accelZ;
      if (x == null || y == null || z == null) continue;
      final ang = math.atan2(z, math.sqrt(x * x + y * y)) * 180 / math.pi;
      if (prev != null) {
        final d = (ang - prev).abs();
        sum += d;
        n++;
        most = math.max(most, d);
      }
      prev = ang;
      final m = math.sqrt(x * x + y * y + z * z);
      if (m < 1e-6) continue;
      sx += x / m;
      sy += y / m;
      sz += z / m;
      nG++;
    }
    double r(double v, int dp) => double.parse(v.toStringAsFixed(dp));
    final mx = nG == 0 ? 0.0 : sx / nG, my = nG == 0 ? 0.0 : sy / nG, mz = nG == 0 ? 0.0 : sz / nG;
    moveOf[k] = n == 0 ? 0 : sum / n;
    minutes[k] = [
      k * 60,
      ss.length,
      hrs.length,
      hrs.isEmpty ? null : r(hrs.reduce((a, b) => a + b) / hrs.length, 1),
      n == 0 ? null : r(sum / n, 2),
      n == 0 ? null : r(most, 2),
      nG == 0 ? null : r(mx, 3),
      nG == 0 ? null : r(my, 3),
      nG == 0 ? null : r(mz, 3),
      null, // phone
      null, // steps
      () {
        final v = speeds[k];
        if (v == null || v.isEmpty) return null;
        v.sort();
        return r(v[v.length ~/ 2], 1);
      }(),
    ];
  }

  // The phone, rebuilt inside each stored activity from its shares.
  const order = ['walking', 'running', 'cycling', 'unknown', 'vehicle', 'stationary'];
  for (final a in (p['activities'] as List).cast<Map<String, Object?>>()) {
    final f = (a['features'] as Map).cast<String, Object?>();
    final shares = ((f['phone'] as Map?) ?? const {}).cast<String, num>();
    final span = [for (var k = (a['start'] as int) ~/ 60; k < (a['end'] as int) ~/ 60; k++) if (minutes[k] != null) k]
      ..sort((x, y) => moveOf[y]!.compareTo(moveOf[x]!));
    final total = ((a['end'] as int) - (a['start'] as int)) ~/ 60;
    var i = 0;
    for (final kind in order) {
      final n = ((shares[kind] ?? 0) * total).round();
      for (var j = 0; j < n && i < span.length; j++) {
        minutes[span[i++]]![9] = kind;
      }
    }
    final spm = (f['stepsPerMin'] as num?)?.toDouble();
    if (spm == null) continue;
    var left = spm * total;
    final feet = [for (final k in span) if (const {'walking', 'running'}.contains(minutes[k]![9])) k];
    final others = [for (final k in span) if (!feet.contains(k) && minutes[k]![9] != 'stationary') k];
    final each = feet.isEmpty ? 0.0 : math.min(90.0, left / feet.length);
    for (final k in span) {
      minutes[k]![10] = 0;
    }
    for (final k in feet) {
      minutes[k]![10] = each.round();
      left -= each.round();
    }
    for (final k in others) {
      minutes[k]![10] = (math.max(0.0, left) / others.length).round();
    }
  }

  final out = {
    'day': args[1],
    'note': 'Per-minute features for the activity replay, made by tools/day_fixture.dart. '
        'Phone activity and steps are rebuilt from the shares stored per activity (see that file).',
    'utcOffsetMinutes': _offsetMinutes,
    'wake': wake,
    'end': end,
    'restingHr': double.parse((p['restingHr'] as num).toStringAsFixed(2)),
    if (p['wakingRestHr'] is num) 'wakingRestHr': double.parse((p['wakingRestHr'] as num).toStringAsFixed(2)),
    'hrMax': (p['hrMax'] as num?)?.toDouble() ?? 202,
    'columns': ['t', 'seconds', 'hrN', 'hr', 'move', 'moveMax', 'gx', 'gy', 'gz', 'phone', 'steps', 'speed'],
    'minutes': [for (final k in keys) minutes[k]],
  };
  final enc = StringBuffer('{\n');
  final entries = out.entries.toList();
  for (var i = 0; i < entries.length; i++) {
    final e = entries[i];
    final sep = i + 1 < entries.length ? ',' : '';
    if (e.key == 'minutes') {
      enc.writeln('  "minutes": [');
      final ms = e.value as List;
      for (var j = 0; j < ms.length; j++) {
        enc.writeln('    ${jsonEncode(ms[j])}${j + 1 < ms.length ? ',' : ''}');
      }
      enc.writeln('  ]$sep');
    } else {
      enc.writeln('  ${jsonEncode(e.key)}: ${jsonEncode(e.value)}$sep');
    }
  }
  enc.writeln('}');
  File(outPath).writeAsStringSync(enc.toString());
  stdout.writeln('${args[1]}: ${keys.length} minutes, '
      '${DateTime.fromMillisecondsSinceEpoch(wake * 1000, isUtc: true).add(const Duration(minutes: _offsetMinutes))} '
      'to ${DateTime.fromMillisecondsSinceEpoch(end * 1000, isUtc: true).add(const Duration(minutes: _offsetMinutes))}');
}
