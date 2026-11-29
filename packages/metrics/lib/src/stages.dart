import 'dart:math' as math;

import 'second.dart';
import 'stage_weights.dart';
import 'stager.dart';

// Sleep stages. Spec: docs/metrics/22-sleep-stages.md.
//
// SAND's own stager (stager.dart, stages-v2): night-relative heart-rate and
// movement features per 30-s epoch, a logistic model fitted on PSG-scored
// nights (PhysioNet sleep-accel, scored leave-one-subject-out) and a four-
// state HMM decoded with Viterbi. It replaced OpenStrap's cardio stager
// (stages-v1), which scored κ 0.18 on the same benchmark against 0.43.
// SAND's own sleep detector decides wake, so time asleep matches every other
// screen; the stager splits sleep into light, deep and REM. A wrist
// estimate, never EEG.

enum Stage { wake, light, deep, rem }

class SleepStages {
  const SleepStages({required this.start, required this.epochSec, required this.epochs, required this.confidence});

  /// Unix seconds of the first epoch (sleep onset).
  final int start;
  final int epochSec;
  final List<Stage> epochs;

  /// Share of the night with both heart rate and motion, 0–1.
  final double confidence;

  int seconds(Stage s) => epochs.where((e) => e == s).length * epochSec;

  /// Share of time asleep (light + deep + REM).
  double shareOfSleep(Stage s) {
    final asleep = epochs.where((e) => e != Stage.wake).length;
    return asleep == 0 ? 0 : epochs.where((e) => e == s).length / asleep;
  }

  /// Runs of one stage: (start unix s, end unix s, stage).
  List<(int, int, Stage)> get runs {
    final out = <(int, int, Stage)>[];
    for (var i = 0; i < epochs.length; i++) {
      final t = start + i * epochSec;
      if (out.isNotEmpty && out.last.$3 == epochs[i]) {
        out[out.length - 1] = (out.last.$1, t + epochSec, epochs[i]);
      } else {
        out.add((t, t + epochSec, epochs[i]));
      }
    }
    return out;
  }

  /// Compact storage: 'w', 'l', 'd', 'r' per epoch.
  String encode() => epochs.map((e) => 'wldr'[e.index]).join();

  static SleepStages decode(String s, {required int start, int epochSec = 30, double confidence = 0}) => SleepStages(
        start: start,
        epochSec: epochSec,
        epochs: [for (final ch in s.split('')) Stage.values['wldr'.indexOf(ch)]],
        confidence: confidence,
      );
}

/// Stages for the night from [onset] to [wake], given the seconds that cover
/// it and the detector's wake bouts. Null when the stager abstains (under an
/// hour of heart rate).
SleepStages? stageNight(List<Second> seconds, int onset, int wake, {List<(int, int)> wakeBouts = const []}) {
  final byTs = {for (final s in seconds) s.ts: s};
  final hr = <double?>[];
  final g = <(double, double, double)?>[];
  var withHr = 0, withG = 0;
  for (var t = onset; t < wake; t++) {
    final s = byTs[t];
    var bpm = s?.hr?.toDouble();
    // No heart rate but beats this second: their mean interval.
    final rr = s?.rrMs ?? const <int>[];
    if ((bpm == null || bpm <= 0) && rr.isNotEmpty) bpm = 60000 * rr.length / rr.reduce((a, b) => a + b);
    if (bpm != null && (bpm < 25 || bpm > 220)) bpm = null;
    if (bpm != null) withHr++;
    hr.add(bpm);
    final x = s?.ax, y = s?.ay, z = s?.az;
    final ok = x != null && y != null && z != null;
    if (ok) withG++;
    g.add(ok ? (x, y, z) : null);
  }
  if (withHr < 3600) return null;
  final features = stagerFeatures(hr, g);
  if (features.isEmpty) return null;
  final decoded = sandStageModel.decode(features);
  final epochs = <Stage>[];
  for (var i = 0; i < decoded.length; i++) {
    final mid = onset + i * epochSeconds + epochSeconds ~/ 2;
    final awake = wakeBouts.any((b) => mid >= b.$1 && mid < b.$2);
    epochs.add(awake
        ? Stage.wake
        : switch (decoded[i]) {
            // The detector, which you confirmed, decides wake; a stager "wake"
            // inside sleep is treated as light sleep.
            0 || 1 => Stage.light,
            2 => Stage.deep,
            _ => Stage.rem,
          });
  }
  final n = math.max(1, wake - onset);
  return SleepStages(start: onset, epochSec: epochSeconds, epochs: epochs, confidence: math.min(withHr, withG) / n);
}
