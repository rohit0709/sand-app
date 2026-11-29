// Fits SAND's sleep stager (lib/src/stager.dart) on PhysioNet sleep-accel and
// scores it leave-one-subject-out: each subject is staged by a model fitted
// on the other 29, so no night is scored by weights that saw it.
// docs/metrics/22-sleep-stages.md.
//
//   dart run tool/fit_stages.dart <sleep-accel folder> [--cache <dir>] [--write] [--exclude <id>]
//
// --exclude also reports the score without one subject (e.g. the night
// OpenStrap's stager abstains on), for a like-for-like comparison.
// --cache keeps the 1-Hz series outside the repo for faster reruns.
// --write fits on all subjects and writes lib/src/stage_weights.dart.

import 'dart:io';
import 'dart:math' as math;

import 'package:metrics/src/stager.dart';

import 'sleep_accel.dart';

class Sample {
  Sample(this.features, this.truth);
  final List<List<double>> features;
  final List<int?> truth;
}

/// Multinomial logistic regression with L2, full-batch Adam on standardised
/// features. Plus transition counts and stage shares from the same nights.
StageModel fit(List<Sample> train,
    {double l2 = 1e-3, int iterations = 400, List<double>? classWeight, bool calibrate = true}) {
  final xs = <List<double>>[], ys = <int>[];
  for (final s in train) {
    for (var e = 0; e < s.truth.length && e < s.features.length; e++) {
      final t = s.truth[e];
      if (t == null) continue;
      xs.add(s.features[e]);
      ys.add(t);
    }
  }
  final f = xs.first.length, n = xs.length;
  final mean = List<double>.filled(f, 0), scale = List<double>.filled(f, 0);
  for (final x in xs) {
    for (var j = 0; j < f; j++) {
      mean[j] += x[j] / n;
    }
  }
  for (final x in xs) {
    for (var j = 0; j < f; j++) {
      scale[j] += (x[j] - mean[j]) * (x[j] - mean[j]) / n;
    }
  }
  for (var j = 0; j < f; j++) {
    scale[j] = math.max(math.sqrt(scale[j]), 1e-6);
  }
  final z = [
    for (final x in xs) [1.0, for (var j = 0; j < f; j++) (x[j] - mean[j]) / scale[j]],
  ];
  final cw = classWeight ?? const [1.0, 1.0, 1.0, 1.0];
  var wsum = 0.0;
  for (final y in ys) {
    wsum += cw[y];
  }
  final w = List.generate(4, (_) => List<double>.filled(f + 1, 0));
  final m1 = List.generate(4, (_) => List<double>.filled(f + 1, 0));
  final m2 = List.generate(4, (_) => List<double>.filled(f + 1, 0));
  const lr = 0.05, b1 = 0.9, b2 = 0.999;
  for (var it = 1; it <= iterations; it++) {
    final grad = List.generate(4, (_) => List<double>.filled(f + 1, 0));
    for (var i = 0; i < n; i++) {
      final x = z[i];
      final s = List<double>.filled(4, 0);
      for (var k = 0; k < 4; k++) {
        var v = 0.0;
        for (var j = 0; j <= f; j++) {
          v += w[k][j] * x[j];
        }
        s[k] = v;
      }
      final mx = s.reduce(math.max);
      var sum = 0.0;
      for (var k = 0; k < 4; k++) {
        s[k] = math.exp(s[k] - mx);
        sum += s[k];
      }
      final wt = cw[ys[i]] / wsum;
      for (var k = 0; k < 4; k++) {
        final d = (s[k] / sum - (ys[i] == k ? 1 : 0)) * wt;
        for (var j = 0; j <= f; j++) {
          grad[k][j] += d * x[j];
        }
      }
    }
    for (var k = 0; k < 4; k++) {
      for (var j = 0; j <= f; j++) {
        final g = grad[k][j] + (j == 0 ? 0 : l2 * w[k][j]);
        m1[k][j] = b1 * m1[k][j] + (1 - b1) * g;
        m2[k][j] = b2 * m2[k][j] + (1 - b2) * g * g;
        final mh = m1[k][j] / (1 - math.pow(b1, it)), vh = m2[k][j] / (1 - math.pow(b2, it));
        w[k][j] -= lr * mh / (math.sqrt(vh) + 1e-8);
      }
    }
  }

  // Transitions between consecutive scored epochs, add-one smoothed; wake →
  // deep and wake → REM forbidden (sleep is entered through light).
  final counts = List.generate(4, (_) => List<double>.filled(4, 1));
  final share = List<double>.filled(4, 1);
  for (final s in train) {
    for (var e = 0; e < s.truth.length; e++) {
      final t = s.truth[e];
      if (t == null) continue;
      share[t]++;
      final u = e + 1 < s.truth.length ? s.truth[e + 1] : null;
      if (u != null) counts[t][u]++;
    }
  }
  counts[0][2] = counts[0][3] = 0;
  final logT = [
    for (final row in counts)
      [for (final c in row) c == 0 ? -1e9 : math.log(c / row.reduce((a, b) => a + b))],
  ];
  final total = share.reduce((a, b) => a + b);
  var model = StageModel(
    mean: mean,
    scale: scale,
    weights: w,
    logTransition: logT,
    logPrior: [for (final s in share) math.log(s / total)],
  );
  if (!calibrate) return model;

  // Share calibration, on the training nights only: nudge each stage's bias
  // until the decoded shares of those nights match their PSG shares.
  final bias = List<double>.filled(4, 0);
  final decoded = [for (final s in train) s.features];
  for (var round = 0; round < 12; round++) {
    final pred = List<double>.filled(4, 1), truth = List<double>.filled(4, 1);
    for (var i = 0; i < train.length; i++) {
      final d = model.decode(decoded[i]);
      for (var e = 0; e < d.length && e < train[i].truth.length; e++) {
        final t = train[i].truth[e];
        if (t == null) continue;
        pred[d[e]]++;
        truth[t]++;
      }
    }
    for (var k = 0; k < 4; k++) {
      bias[k] += 0.7 * math.log(truth[k] / pred[k]);
    }
    final b0 = bias[1];
    model = StageModel(
      mean: mean,
      scale: scale,
      weights: w,
      logTransition: logT,
      logPrior: model.logPrior,
      bias: [for (final b in bias) b - b0],
    );
  }
  return model;
}

String _list(List<double> v) => '[${v.map((x) => x.toStringAsPrecision(6)).join(', ')}]';

void main(List<String> args) {
  if (args.isEmpty) {
    stderr.writeln('usage: dart run tool/fit_stages.dart <sleep-accel folder> [--cache <dir>] [--write]');
    exit(64);
  }
  final root = datasetRoot(args.first);
  final ci = args.indexOf('--cache');
  final cache = ci >= 0 ? (Directory(args[ci + 1])..createSync(recursive: true)) : null;
  final write = args.contains('--write');

  final ids = <String>[], samples = <Sample>[];
  for (final id in subjectIds(root)) {
    final night = loadNight(root, id, cache: cache);
    if (night == null) continue;
    ids.add(id);
    samples.add(Sample(stagerFeatures(night.hr, night.gravity), night.truth));
  }
  stdout.writeln('Leave-one-subject-out, ${ids.length} subjects\n');

  final xi = args.indexOf('--exclude');
  final exclude = xi >= 0 ? args[xi + 1] : null;
  final report = StageReport(), without = StageReport();
  for (var i = 0; i < samples.length; i++) {
    final model = fit([for (var j = 0; j < samples.length; j++) if (j != i) samples[j]]);
    final pred = model.decode(samples[i].features);
    report.add(ids[i], samples[i].truth, pred);
    if (ids[i] != exclude) without.add(ids[i], samples[i].truth, pred, quiet: true);
  }
  report.print();
  if (exclude != null) {
    stdout.writeln('\n--- without $exclude ---');
    without.print();
  }

  if (write) {
    final m = fit(samples);
    final out = StringBuffer()
      ..writeln('// GENERATED by tool/fit_stages.dart --write on PhysioNet sleep-accel')
      ..writeln('// (${ids.length} subjects, all of them). Do not edit by hand.')
      ..writeln('// Features: ${stagerFeatureNames.join(', ')}.')
      ..writeln()
      ..writeln("import 'stager.dart';")
      ..writeln()
      ..writeln('const sandStageModel = StageModel(')
      ..writeln('  mean: ${_list(m.mean)},')
      ..writeln('  scale: ${_list(m.scale)},')
      ..writeln('  weights: [')
      ..writeln([for (final w in m.weights) '    ${_list(w)},'].join('\n'))
      ..writeln('  ],')
      ..writeln('  logTransition: [')
      ..writeln([for (final r in m.logTransition) '    ${_list(r)},'].join('\n'))
      ..writeln('  ],')
      ..writeln('  logPrior: ${_list(m.logPrior)},')
      ..writeln('  bias: ${_list(m.bias)},')
      ..writeln(');');
    File('lib/src/stage_weights.dart').writeAsStringSync(out.toString());
    stdout.writeln('\nWrote lib/src/stage_weights.dart');
  }
}
