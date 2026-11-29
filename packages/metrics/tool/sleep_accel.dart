// PhysioNet sleep-accel loader and the stage report shared by the sleep-stage
// tools (docs/metrics/22-sleep-stages.md).
//
// Dataset: PhysioNet sleep-accel v1.0.0 (Walch et al. 2019, SLEEP 42(12)
// zsz180; Open Data Commons Attribution 1.0). Apple Watch heart rate and
// accelerometer, 31 subjects, human-scored PSG in 30-s epochs. Never stored
// in this repository.

import 'dart:io';
import 'dart:math' as math;

const classes = ['wake', 'light', 'deep', 'REM'];

int? truthClass(int psg) => switch (psg) {
      0 => 0,
      1 || 2 => 1,
      3 || 4 => 2,
      5 => 3,
      _ => null, // -1: unscored
    };

/// Rows of numbers; lines that are blank, malformed or short are skipped.
List<List<double>> readRows(File f, int columns) => [
      for (final line in f.readAsLinesSync())
        if (line.trim().isNotEmpty)
          () {
            final v = [for (final x in line.trim().split(RegExp(r'[ ,]+'))) double.tryParse(x)];
            return v.length >= columns && v.every((x) => x != null) ? [for (final x in v) x!] : null;
          }(),
    ].whereType<List<double>>().toList();

/// One subject's night over the labelled span, at 1 Hz from its first epoch.
class Night {
  Night(this.id, this.hr, this.gravity, this.truth);
  final String id;

  /// bpm, 0 = no reading within 10 s.
  final List<double> hr;
  final List<(double, double, double)?> gravity;

  /// PSG class per 30-s epoch from the span start (null = unscored).
  final List<int?> truth;
}

Directory datasetRoot(String path) {
  var root = Directory(path);
  if (!Directory('${root.path}/labels').existsSync()) {
    root = root.listSync().whereType<Directory>().firstWhere((d) => Directory('${d.path}/labels').existsSync());
  }
  return root;
}

List<String> subjectIds(Directory root) => [
      for (final f in Directory('${root.path}/labels').listSync().whereType<File>())
        f.uri.pathSegments.last.split('_').first,
    ]..sort();

/// Loads one subject; null when a file is empty or unreadable. With [cache],
/// the 1-Hz series are kept there after the first read (outside the repo).
Night? loadNight(Directory root, String id, {Directory? cache}) {
  final cached = cache == null ? null : File('${cache.path}/$id.csv');
  if (cached != null && cached.existsSync()) {
    final hr = <double>[], g = <(double, double, double)?>[], truth = <int?>[];
    for (final line in cached.readAsLinesSync()) {
      final p = line.split(',');
      if (p[0] == 'T') {
        truth.add(p[1].isEmpty ? null : int.parse(p[1]));
        continue;
      }
      hr.add(double.parse(p[0]));
      g.add(p[1].isEmpty ? null : (double.parse(p[1]), double.parse(p[2]), double.parse(p[3])));
    }
    return Night(id, hr, g, truth);
  }
  final labels = readRows(File('${root.path}/labels/${id}_labeled_sleep.txt'), 2);
  final hrRows = readRows(File('${root.path}/heart_rate/${id}_heartrate.txt'), 2);
  final mRows = readRows(File('${root.path}/motion/${id}_acceleration.txt'), 4);
  if (labels.isEmpty || hrRows.isEmpty || mRows.isEmpty) return null;
  final t0 = labels.first[0].round();
  final t1 = labels.last[0].round() + 30;
  final secs = t1 - t0;

  // 1 Hz heart rate: last reading within 10 s (the watch samples every few seconds).
  final hr = List<double>.filled(secs, 0);
  var j = 0;
  for (var s = 0; s < secs; s++) {
    final t = t0 + s;
    while (j + 1 < hrRows.length && hrRows[j + 1][0] <= t) {
      j++;
    }
    if (hrRows[j][0] <= t && t - hrRows[j][0] <= 10) hr[s] = hrRows[j][1];
  }
  // 1 Hz gravity: mean of the samples in each second.
  final sx = List<double>.filled(secs, 0), sy = List<double>.filled(secs, 0), sz = List<double>.filled(secs, 0);
  final cnt = List<int>.filled(secs, 0);
  for (final r in mRows) {
    final s = (r[0] - t0).floor();
    if (s < 0 || s >= secs) continue;
    sx[s] += r[1];
    sy[s] += r[2];
    sz[s] += r[3];
    cnt[s]++;
  }
  final g = [
    for (var s = 0; s < secs; s++) cnt[s] == 0 ? null : (sx[s] / cnt[s], sy[s] / cnt[s], sz[s] / cnt[s]),
  ];
  final truth = List<int?>.filled(secs ~/ 30 + 1, null);
  for (final l in labels) {
    final e = ((l[0] - t0) / 30).round();
    if (e >= 0 && e < truth.length) truth[e] = truthClass(l[1].round());
  }
  final night = Night(id, hr, g, truth);
  if (cached != null) {
    final b = StringBuffer();
    for (var s = 0; s < secs; s++) {
      final v = g[s];
      b.writeln('${hr[s]},${v == null ? ',,' : '${v.$1},${v.$2},${v.$3}'}');
    }
    for (final t in truth) {
      b.writeln('T,${t ?? ''}');
    }
    cached.writeAsStringSync(b.toString());
  }
  return night;
}

double kappa(List<List<int>> m) {
  final n = m.expand((r) => r).fold(0, (a, b) => a + b);
  if (n == 0) return double.nan;
  var po = 0.0, pe = 0.0;
  for (var i = 0; i < 4; i++) {
    po += m[i][i];
    final row = m[i].fold(0, (a, b) => a + b);
    final col = [for (final r in m) r[i]].fold(0, (a, b) => a + b);
    pe += row * col;
  }
  po /= n;
  pe /= n * n;
  return (po - pe) / (1 - pe);
}

/// Epoch-by-epoch agreement with PSG, pooled and per subject.
class StageReport {
  final pooled = List.generate(4, (_) => List.filled(4, 0));
  final perSubjectKappa = <double>[];
  final predShare = List.filled(4, 0.0), truthShare = List.filled(4, 0.0);
  final deepShareErrors = <double>[];
  var subjects = 0;

  /// Adds one subject: [pred] per epoch from the span start (0–3).
  void add(String id, List<int?> truth, List<int> pred, {bool quiet = false}) {
    final m = List.generate(4, (_) => List.filled(4, 0));
    var scored = 0;
    final p = List.filled(4, 0), tr = List.filled(4, 0);
    for (var e = 0; e < truth.length && e < pred.length; e++) {
      final t = truth[e];
      if (t == null) continue;
      m[t][pred[e]]++;
      pooled[t][pred[e]]++;
      p[pred[e]]++;
      tr[t]++;
      scored++;
    }
    if (scored == 0) return;
    subjects++;
    final k = kappa(m);
    perSubjectKappa.add(k);
    for (var i = 0; i < 4; i++) {
      predShare[i] += p[i] / scored;
      truthShare[i] += tr[i] / scored;
    }
    deepShareErrors.add((p[2] - tr[2]) / scored * 100);
    if (!quiet) {
      stdout.writeln('$id  epochs $scored  kappa ${k.toStringAsFixed(3)}  '
          'pred ${[for (var i = 0; i < 4; i++) '${classes[i]} ${(p[i] / scored * 100).toStringAsFixed(1)}%'].join(', ')}  '
          'PSG ${[for (var i = 0; i < 4; i++) '${classes[i]} ${(tr[i] / scored * 100).toStringAsFixed(1)}%'].join(', ')}');
    }
  }

  double get pooledKappa => kappa(pooled);
  double get meanKappa {
    final ks = perSubjectKappa.where((k) => k.isFinite).toList();
    return ks.reduce((a, b) => a + b) / ks.length;
  }

  void print() {
    final total = pooled.expand((r) => r).fold(0, (a, b) => a + b);
    stdout.writeln('\n$subjects subjects, $total scored epochs');
    stdout.writeln('Pooled four-class kappa: ${pooledKappa.toStringAsFixed(3)}');
    final ks = perSubjectKappa.where((k) => k.isFinite).toList()..sort();
    stdout.writeln('Mean per-subject kappa: ${meanKappa.toStringAsFixed(3)}  '
        '(median ${ks[ks.length ~/ 2].toStringAsFixed(3)}, range ${ks.first.toStringAsFixed(3)} – ${ks.last.toStringAsFixed(3)})');
    final acc = [for (var i = 0; i < 4; i++) pooled[i][i]].fold(0, (a, b) => a + b) / total;
    stdout.writeln('Pooled accuracy: ${(acc * 100).toStringAsFixed(1)} %');
    stdout.writeln('\nStage shares, mean of per-subject % of night (predicted vs PSG):');
    for (var i = 0; i < 4; i++) {
      stdout.writeln('  ${classes[i].padRight(6)} ${(predShare[i] / subjects * 100).toStringAsFixed(1)} %  vs  '
          '${(truthShare[i] / subjects * 100).toStringAsFixed(1)} %');
    }
    final absErr = deepShareErrors.map((e) => e.abs()).reduce((a, b) => a + b) / deepShareErrors.length;
    final bias = deepShareErrors.reduce((a, b) => a + b) / deepShareErrors.length;
    final sd = math.sqrt(deepShareErrors.map((e) => (e - bias) * (e - bias)).reduce((a, b) => a + b) /
        math.max(1, deepShareErrors.length - 1));
    stdout.writeln('  deep share per subject: bias ${bias.toStringAsFixed(1)} pp, mean |error| '
        '${absErr.toStringAsFixed(1)} pp, SD ${sd.toStringAsFixed(1)} pp');
    stdout.writeln('\nPer stage (pooled): precision, recall, F1');
    for (var i = 0; i < 4; i++) {
      final tp = pooled[i][i];
      final predN = [for (final r in pooled) r[i]].fold(0, (a, b) => a + b);
      final truthN = pooled[i].fold(0, (a, b) => a + b);
      final pr = predN == 0 ? 0.0 : tp / predN, rc = truthN == 0 ? 0.0 : tp / truthN;
      final f1 = pr + rc == 0 ? 0.0 : 2 * pr * rc / (pr + rc);
      stdout.writeln('  ${classes[i].padRight(6)} ${pr.toStringAsFixed(3)}  ${rc.toStringAsFixed(3)}  ${f1.toStringAsFixed(3)}');
    }
    stdout.writeln('\nConfusion (rows PSG, columns predicted): ${classes.join(' / ')}');
    for (var i = 0; i < 4; i++) {
      stdout.writeln('  ${classes[i].padRight(6)} ${pooled[i].map((v) => v.toString().padLeft(6)).join()}');
    }
  }
}
