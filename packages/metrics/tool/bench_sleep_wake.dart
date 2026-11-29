// Sleep and wake timing against polysomnography (docs/metrics/20-sleep.md,
// docs/metrics/prior-art/sleep-wake.md).
//
// Dataset: PhysioNet sleep-accel v1.0.0 (see sleep_accel.dart). Never stored
// in this repository: pass its folder as the first argument.
//
//   dart run tool/bench_sleep_wake.dart <sleep-accel folder>
//
// Runs SAND's detector as the app does (detectSleep, then extendForResleep)
// on a 24-h analysis day centred on the lab night: heart rate for the whole
// day (the watch recorded the days before), motion only where the watch
// recorded it (from shortly before lights-off to shortly after lights-on).
// PSG truth: onset = first scored sleep epoch, wake = end of the last one.
// Also scores sleep vs wake epoch by epoch inside the scored span.

import 'dart:io';
import 'dart:math' as math;

import 'package:metrics/metrics.dart';

import 'sleep_accel.dart';

const int kBase = 1700000000; // shifts the dataset's relative seconds to positive unix-like seconds

class Row {
  Row(this.id, this.psgOn, this.psgOff, this.psgTst, this.recOn, this.recOff, this.n, this.raw);
  final String id;
  final int psgOn, psgOff, psgTst, recOn, recOff;
  final SleepNight n, raw;
}

void main(List<String> args) {
  if (args.isEmpty) {
    stderr.writeln('usage: dart run tool/bench_sleep_wake.dart <sleep-accel folder>');
    exit(64);
  }
  final root = datasetRoot(args.first);
  final rows = <Row>[];
  // Epoch agreement inside the scored span: [truth sleep?][pred sleep?].
  final m = [
    [0, 0],
    [0, 0],
  ];
  for (final id in subjectIds(root)) {
    final labels = readRows(File('${root.path}/labels/${id}_labeled_sleep.txt'), 2);
    final hrRows = readRows(File('${root.path}/heart_rate/${id}_heartrate.txt'), 2);
    final mRows = readRows(File('${root.path}/motion/${id}_acceleration.txt'), 4);
    if (labels.isEmpty || hrRows.isEmpty || mRows.isEmpty) continue;
    final scored = [for (final l in labels) if (l[1] >= 0) l];
    final sleepEp = [for (final l in scored) if (l[1] >= 1) l[0].round()];
    if (sleepEp.isEmpty) continue;
    final psgOn = sleepEp.first, psgOff = sleepEp.last + 30;
    final mid = (labels.first[0] + labels.last[0]) ~/ 2;
    final dayStart = mid - 43200;
    final seconds = _seconds(hrRows, mRows, dayStart, 86400);
    final raw = detectSleep(seconds, kBase + dayStart);
    if (raw == null) {
      stdout.writeln('$id  no sleep found');
      continue;
    }
    final rest0 = restingHr([for (final s in seconds) if (s.ts >= raw.onset && s.ts < raw.wake) s], raw.onset, raw.wake).lowest30;
    final n = extendForResleep(raw, seconds, restingHr: rest0 ?? 55);
    final mOn = mRows.first[0].round(), mOff = mRows.last[0].round();
    rows.add(Row(id, psgOn, psgOff, sleepEp.length * 30, mOn, mOff, n, raw));

    bool predAsleep(int t) {
      final ts = kBase + t;
      if (ts < n.onset || ts >= n.wake) return false;
      return !n.wakeBouts.any((b) => ts >= b.$1 && ts < b.$2);
    }

    for (final l in scored) {
      final t = l[0].round() + 15;
      m[l[1] >= 1 ? 1 : 0][predAsleep(t) ? 1 : 0]++;
    }
    String hm(int rel) => _clock(rel - psgOn);
    stdout.writeln('$id  PSG ${hm(psgOn)}–${hm(psgOff)} TST ${(sleepEp.length * 30 / 3600).toStringAsFixed(1)} h  '
        'SAND ${hm(n.onset - kBase)}–${hm(n.wake - kBase)} asleep ${(n.asleepSeconds / 3600).toStringAsFixed(1)} h  '
        'motion ${hm(n.motionOnset! - kBase)}–${hm(n.motionWake! - kBase)}  '
        'hr ${n.hrOnset == null ? '-' : '${hm(n.hrOnset! - kBase)}–${hm(n.hrWake! - kBase)}'}  '
        'record ${hm(mOn)}–${hm(mOff)}');
  }

  stdout.writeln('\n${rows.length} nights. Errors = SAND − PSG, minutes.');
  void summary(String name, List<double> e) {
    e.sort();
    final mu = e.reduce((a, b) => a + b) / e.length;
    final sd = math.sqrt(e.map((x) => (x - mu) * (x - mu)).reduce((a, b) => a + b) / (e.length - 1));
    final mae = e.map((x) => x.abs()).reduce((a, b) => a + b) / e.length;
    int within(int w) => e.where((x) => x.abs() <= w).length;
    stdout.writeln('${name.padRight(26)} bias ${mu.toStringAsFixed(0).padLeft(4)}  SD ${sd.toStringAsFixed(0).padLeft(3)}  '
        'MAE ${mae.toStringAsFixed(0).padLeft(3)}  median ${e[e.length ~/ 2].toStringAsFixed(0).padLeft(4)}  '
        '≤15 ${within(15)}  ≤30 ${within(30)}  range ${e.first.toStringAsFixed(0)}…${e.last.toStringAsFixed(0)}');
  }

  double mins(int s) => s / 60;
  summary('onset (SAND)', [for (final r in rows) mins(r.n.onset - kBase - r.psgOn)]);
  summary('onset (motion only)', [for (final r in rows) mins(r.n.motionOnset! - kBase - r.psgOn)]);
  summary('onset (HR window)', [for (final r in rows) if (r.n.hrOnset != null) mins(r.n.hrOnset! - kBase - r.psgOn)]);
  summary('wake (SAND)', [for (final r in rows) mins(r.n.wake - kBase - r.psgOff)]);
  summary('wake (before re-sleep)', [for (final r in rows) mins(r.raw.wake - kBase - r.psgOff)]);
  summary('wake (motion only)', [for (final r in rows) mins(r.n.motionWake! - kBase - r.psgOff)]);
  summary('wake (HR window)', [for (final r in rows) if (r.n.hrWake != null) mins(r.n.hrWake! - kBase - r.psgOff)]);
  summary('time asleep (SAND)', [for (final r in rows) mins(r.n.asleepSeconds - r.psgTst)]);
  summary('sleep period (SAND)', [for (final r in rows) mins(r.n.windowSeconds - (r.psgOff - r.psgOn))]);
  // Guard: the heart-rate window may trim the motion window only when it
  // covers at least this share of it.
  for (final r0 in [0.0, 0.5, 0.6, 0.7, 0.8, 1.01]) {
    final on = <double>[], off = <double>[];
    for (final r in rows) {
      final mOn = r.n.motionOnset!, mOff = r.n.motionWake!;
      var a = mOn, b = r.raw.motionWake!;
      if (r.n.hrOnset != null) {
        final ov = math.min(mOff, r.n.hrWake!) - math.max(mOn, r.n.hrOnset!);
        if (ov > 0 && ov >= r0 * (mOff - mOn)) {
          a = math.max(mOn, r.n.hrOnset!);
          b = math.min(mOff, r.n.hrWake!);
        }
      }
      on.add(mins(a - kBase - r.psgOn));
      off.add(mins(b - kBase - r.psgOff));
    }
    summary('onset, guard ${r0.toStringAsFixed(2)}', on);
    summary('wake*, guard ${r0.toStringAsFixed(2)}', off);
  }
  final psgLat = [for (final r in rows) mins(r.psgOn)]..sort();
  stdout.writeln('PSG sleep latency from lights-off: median ${psgLat[psgLat.length ~/ 2].toStringAsFixed(0)} min, '
      'range ${psgLat.first.toStringAsFixed(0)}…${psgLat.last.toStringAsFixed(0)}');
  final edgeOn = rows.where((r) => (r.n.motionOnset! - kBase - r.recOn).abs() <= 300).length;
  final edgeOff = rows.where((r) => (r.recOff - (r.n.motionWake! - kBase)).abs() <= 300).length;
  stdout.writeln('Motion window touching the start / end of the motion record (≤ 5 min): $edgeOn / $edgeOff nights');
  final tp = m[1][1], fn = m[1][0], fp = m[0][1], tn = m[0][0];
  stdout.writeln('\nEpochs inside the scored span (30 s): sensitivity ${(tp / (tp + fn) * 100).toStringAsFixed(1)} %, '
      'specificity ${(tn / (tn + fp) * 100).toStringAsFixed(1)} %, accuracy ${((tp + tn) / (tp + tn + fp + fn) * 100).toStringAsFixed(1)} %  '
      '(sleep $tp/${tp + fn}, wake $tn/${tn + fp})');
}

String _clock(int rel) {
  final sign = rel < 0 ? '-' : '+';
  final a = rel.abs() ~/ 60;
  return '$sign${a ~/ 60}:${(a % 60).toString().padLeft(2, '0')}';
}

/// 1-Hz seconds over [dayStart, dayStart + len): heart rate = last reading
/// within 10 s, gravity = mean of the samples in each second.
List<Second> _seconds(List<List<double>> hrRows, List<List<double>> mRows, int dayStart, int len) {
  final hr = List<int?>.filled(len, null);
  var j = 0;
  for (var s = 0; s < len; s++) {
    final t = dayStart + s;
    while (j + 1 < hrRows.length && hrRows[j + 1][0] <= t) {
      j++;
    }
    if (hrRows[j][0] <= t && t - hrRows[j][0] <= 10) hr[s] = hrRows[j][1].round();
  }
  final sx = List<double>.filled(len, 0), sy = List<double>.filled(len, 0), sz = List<double>.filled(len, 0);
  final cnt = List<int>.filled(len, 0);
  for (final r in mRows) {
    final s = (r[0] - dayStart).floor();
    if (s < 0 || s >= len) continue;
    sx[s] += r[1];
    sy[s] += r[2];
    sz[s] += r[3];
    cnt[s]++;
  }
  return [
    for (var s = 0; s < len; s++)
      if (hr[s] != null || cnt[s] > 0)
        Second(
          ts: kBase + dayStart + s,
          hr: hr[s],
          ax: cnt[s] == 0 ? null : sx[s] / cnt[s],
          ay: cnt[s] == 0 ? null : sy[s] / cnt[s],
          az: cnt[s] == 0 ? null : sz[s] / cnt[s],
        ),
  ];
}
