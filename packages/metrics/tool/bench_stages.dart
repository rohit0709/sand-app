// Sleep-stage benchmark against polysomnography (docs/metrics/22-sleep-stages.md).
//
// Dataset: PhysioNet sleep-accel v1.0.0 (see sleep_accel.dart). Never stored
// in this repository: pass its folder as the first argument.
//
//   dart run tool/bench_stages.dart <sleep-accel folder> [--cache <dir>]
//
// Scores a stager epoch by epoch, four classes (wake / light = N1+N2 /
// deep = N3+N4 / REM), over the labelled span, as NOOP's SleepPSG tool does
// for its own stager, so the numbers compare. By default it scores SAND's
// shipped model, which was fitted on these same 30 subjects, so this is an
// in-sample number; the honest one is tool/fit_stages.dart's leave-one-
// subject-out score. OpenStrap's cardio stager (stages-v1) was scored here
// until openstrap_analytics left SAND (2026-10-21): κ 0.18, recorded in
// docs/metrics/prior-art/stages.md. No beat intervals exist in this dataset,
// so beat-interval features are silent: a lower bound for a WHOOP night.

import 'dart:io';

import 'package:metrics/src/stage_weights.dart';
import 'package:metrics/src/stager.dart';

import 'sleep_accel.dart';

void main(List<String> args) {
  if (args.isEmpty) {
    stderr.writeln('usage: dart run tool/bench_stages.dart <sleep-accel folder> [--cache <dir>]');
    exit(64);
  }
  final root = datasetRoot(args.first);
  final ci = args.indexOf('--cache');
  final cache = ci >= 0 ? (Directory(args[ci + 1])..createSync(recursive: true)) : null;
  stdout.writeln('SAND stager, shipped weights (in-sample)\n');

  final report = StageReport();
  for (final id in subjectIds(root)) {
    final night = loadNight(root, id, cache: cache);
    if (night == null) continue;
    final pred = sandStageModel.decode(stagerFeatures(night.hr, night.gravity));
    report.add(id, night.truth, pred);
  }
  report.print();
}
