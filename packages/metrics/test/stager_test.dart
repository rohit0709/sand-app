import 'dart:math' as math;

import 'package:metrics/metrics.dart';
import 'package:metrics/src/stage_weights.dart';
import 'package:metrics/src/stager.dart';
import 'package:test/test.dart';

/// A synthetic eight-hour night at 1 Hz: low, flat heart rate and stillness in
/// the first two hours; a restless, raised stretch (awake) at hour 4; a still
/// stretch with raised, irregular heart rate (REM-like) at hour 6.
({List<double?> hr, List<(double, double, double)?> g}) _night({double hrOffset = 0, double motionScale = 1}) {
  final rnd = math.Random(7);
  final hr = <double?>[], g = <(double, double, double)?>[];
  for (var s = 0; s < 8 * 3600; s++) {
    final h = s / 3600;
    final awake = h >= 4 && h < 4.25;
    final remLike = h >= 6 && h < 6.5;
    final deepLike = h >= 0.5 && h < 2;
    var bpm = 58 + 4 * math.sin(s / 1800) + rnd.nextDouble() * 2;
    if (deepLike) bpm = 52 + rnd.nextDouble() * 0.5;
    if (remLike) bpm = 62 + 6 * math.sin(s / 40) + rnd.nextDouble() * 3;
    if (awake) bpm = 75 + rnd.nextDouble() * 6;
    hr.add(bpm + hrOffset);
    final jitter = (awake ? 0.08 : (s % 1200 == 0 ? 0.05 : 0.0005)) * motionScale;
    g.add((jitter * (rnd.nextDouble() - 0.5), jitter * (rnd.nextDouble() - 0.5), -1 + jitter * (rnd.nextDouble() - 0.5)));
  }
  return (hr: hr, g: g);
}

void main() {
  group('stager features', () {
    test('one row per whole epoch, all finite', () {
      final n = _night();
      final f = stagerFeatures(n.hr, n.g);
      expect(f.length, 8 * 3600 ~/ 30);
      expect(f.every((r) => r.length == stagerFeatureNames.length && r.every((v) => v.isFinite)), isTrue);
    });

    test('night-relative: a higher resting heart rate changes nothing', () {
      final a = stagerFeatures(_night().hr, _night().g);
      final b = stagerFeatures(_night(hrOffset: 12).hr, _night().g);
      for (var e = 0; e < a.length; e += 37) {
        for (var j = 0; j < a[e].length; j++) {
          expect(b[e][j], closeTo(a[e][j], 1e-6));
        }
      }
    });

    test('night-relative: a quieter accelerometer (WHOOP 5.0) reads the same', () {
      final a = stagerFeatures(_night().hr, _night().g);
      final quiet = _night(motionScale: 0.25);
      final b = stagerFeatures(quiet.hr, quiet.g);
      for (var e = 0; e < a.length; e += 37) {
        for (var j = 0; j < a[e].length; j++) {
          expect(b[e][j], closeTo(a[e][j], 1e-6));
        }
      }
    });

    test('heart-rate gaps are bridged, not zeros', () {
      final n = _night();
      final hr = [...n.hr];
      for (var s = 3600; s < 3900; s++) {
        hr[s] = null;
      }
      final f = stagerFeatures(hr, n.g);
      expect(f[3700 ~/ 30][0], closeTo(stagerFeatures(n.hr, n.g)[3700 ~/ 30][0], 1.5));
    });
  });

  group('shipped model', () {
    final n = _night();
    final stages = sandStageModel.decode(stagerFeatures(n.hr, n.g));

    test('never goes from wake straight to deep or REM', () {
      for (var i = 1; i < stages.length; i++) {
        if (stages[i - 1] == 0) expect(stages[i], isNot(anyOf(2, 3)));
      }
    });

    test('reads the obvious parts of a night', () {
      int mode(int fromH, int toH) {
        final c = List.filled(4, 0);
        for (var e = fromH * 120; e < toH * 120; e++) {
          c[stages[e]]++;
        }
        return [0, 1, 2, 3].reduce((a, b) => c[a] >= c[b] ? a : b);
      }

      // Low, flat and still early in the night: deep.
      expect(stages.sublist(60, 240).where((s) => s == 2).length, greaterThan(60));
      // Restless with a raised heart rate: wake.
      expect(stages.sublist(4 * 120 + 5, 4 * 120 + 25).where((s) => s == 0).length, greaterThan(10));
      expect(mode(2, 4), isNot(0));
    });

    test('probabilities sum to one', () {
      final p = sandStageModel.probabilities(stagerFeatures(n.hr, n.g)[100]);
      expect(p.reduce((a, b) => a + b), closeTo(1, 1e-9));
    });
  });

  group('stageNight', () {
    test('keeps the detector\'s wake bouts and its own epochs', () {
      final n = _night();
      final onset = 1700000000;
      final seconds = [
        for (var s = 0; s < n.hr.length; s++)
          Second(ts: onset + s, hr: n.hr[s]!.round(), ax: n.g[s]!.$1, ay: n.g[s]!.$2, az: n.g[s]!.$3),
      ];
      final bout = (onset + 3 * 3600, onset + 3 * 3600 + 600);
      final st = stageNight(seconds, onset, onset + n.hr.length, wakeBouts: [bout])!;
      expect(st.epochs.length, n.hr.length ~/ 30);
      for (var e = 3 * 120; e < 3 * 120 + 20; e++) {
        expect(st.epochs[e], Stage.wake);
      }
      // Outside the detector's bouts there is no wake: asleep time agrees.
      expect(st.epochs.where((s) => s == Stage.wake).length, 20);
      expect(SleepStages.decode(st.encode(), start: onset).epochs, st.epochs);
    });

    test('abstains on too little heart rate', () {
      final seconds = [for (var s = 0; s < 1800; s++) Second(ts: s, hr: 55)];
      expect(stageNight(seconds, 0, 1800), isNull);
    });
  });
}
