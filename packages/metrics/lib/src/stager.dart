import 'dart:math' as math;

// SAND's own sleep stager. Spec: docs/metrics/22-sleep-stages.md.
//
// Written for SAND from published methods, not from any other stager's code:
// - night-relative heart-rate and movement features per 30-s epoch (Walch et
//   al. 2019, SLEEP 42(12) zsz180: heart rate, its local variability, motion
//   and time in bed; NOOP's published SleepStagerV2 description: z-scored
//   emissions, a deep heart-rate flatness signal, a sleep-cycle prior);
// - a multinomial logistic model turning them into stage probabilities;
// - a four-state hidden Markov model decoded with Viterbi, so stages run in
//   bouts the way sleep does, with wake → deep and wake → REM forbidden
//   (AASM: sleep enters through light).
//
// Every feature is relative to the night itself (ranks and robust z-scores),
// so the same model reads a WHOOP 4.0, a WHOOP 5.0 or a watch: their heart
// rate and accelerometer differ in noise and scale, not in how a night moves.

/// Stage indices used by the model: 0 wake, 1 light, 2 deep, 3 REM.
const stageNames = ['wake', 'light', 'deep', 'REM'];

const epochSeconds = 30;

/// Feature names, in the order [stagerFeatures] returns them.
const stagerFeatureNames = [
  'hr', // epoch heart rate, robust z against the night
  'hrSmooth', // the same, smoothed over ~5 min
  'hrLocal', // heart rate against its own 20-min surroundings
  'hrFlat5', // heart-rate variability over 5 min (low = flat, deep-like)
  'hrFlat10', // the same over 10 min
  'hrTrend', // heart-rate change over the next vs last 5 min
  'move', // movement in the epoch, relative to the night
  'moveNear', // movement over the surrounding ~5 min
  'sinceMove', // time since the last real movement (log)
  'untilMove', // time until the next real movement (log)
  'elapsed', // hours since the span began / 8
  'elapsed2', // its square
  'hrXflat', // low heart rate and flat together (deep)
  'stillXlocal', // still body with locally raised heart rate (REM)
];

/// Per-epoch features for a span of 1-Hz samples starting at its first epoch.
/// [hr] in bpm (null or ≤ 0 = missing); [g] the gravity vector per second
/// (null = missing). Returns one row per whole 30-s epoch.
List<List<double>> stagerFeatures(List<double?> hr, List<(double, double, double)?> g) {
  final n = math.min(hr.length, g.length);
  final epochs = n ~/ epochSeconds;
  if (epochs == 0) return const [];

  // Heart rate per epoch: mean of the readings it has; gaps filled linearly.
  final h = List<double>.filled(epochs, double.nan);
  for (var e = 0; e < epochs; e++) {
    var s = 0.0, c = 0;
    for (var i = e * epochSeconds; i < (e + 1) * epochSeconds; i++) {
      final v = hr[i];
      if (v != null && v > 0) {
        s += v;
        c++;
      }
    }
    if (c > 0) h[e] = s / c;
  }
  _fillGaps(h);

  // Movement per epoch: summed change of the gravity vector between seconds.
  final a = List<double>.filled(epochs, 0);
  (double, double, double)? prev;
  for (var i = 0; i < epochs * epochSeconds; i++) {
    final v = g[i];
    if (v != null && prev != null) {
      final dx = v.$1 - prev.$1, dy = v.$2 - prev.$2, dz = v.$3 - prev.$3;
      a[i ~/ epochSeconds] += math.sqrt(dx * dx + dy * dy + dz * dz);
    }
    prev = v;
  }

  final hz = _robustZ(h);
  final hrSmooth = _robustZ(_gauss(h, 5));
  final h40 = _gauss(h, 40), h6 = _gauss(h, 6);
  final local = [for (final (i, v) in _gauss(h, 2).indexed) v - h40[i]];
  final hrLocal = _robustZ(local);
  final resid = [for (final (i, v) in h.indexed) v - h6[i]];
  final hrFlat5 = _robustZ([for (final v in _rollingSd(resid, 5)) math.log(v + 0.05)]);
  final hrFlat10 = _robustZ([for (final v in _rollingSd(resid, 10)) math.log(v + 0.05)]);
  final trend = List<double>.filled(epochs, 0);
  final cum = _prefix(h);
  for (var e = 0; e < epochs; e++) {
    final lo = math.max(0, e - 10), hi = math.min(epochs, e + 11);
    final before = (cum[e] - cum[lo]) / math.max(1, e - lo);
    final after = (cum[hi] - cum[e + 1]) / math.max(1, hi - e - 1);
    trend[e] = (e - lo == 0 || hi - e - 1 == 0) ? 0 : after - before;
  }
  final hrTrend = _robustZ(trend);

  // Movement relative to the night: log, against the night's own floor and
  // spread, so a quieter accelerometer reads the same.
  final sorted = [...a]..sort();
  double q(double p) => sorted[((sorted.length - 1) * p).round()];
  final floor = math.max(q(0.10), 1e-6);
  final la = [for (final v in a) math.log(v + floor)];
  final move = _robustZ(la);
  final moveNear = _robustZ(_gauss(la, 10));
  // A real movement: well above the night's typical epoch.
  final moveThreshold = math.max(4 * q(0.5), q(0.5) + 3 * (q(0.75) - q(0.25))) + floor;
  final moved = [for (final v in a) v > moveThreshold];
  final since = List<double>.filled(epochs, 0), until = List<double>.filled(epochs, 0);
  var last = -1;
  for (var e = 0; e < epochs; e++) {
    if (moved[e]) last = e;
    since[e] = math.log(1 + (last < 0 ? e + 20 : e - last) / 2); // minutes
  }
  var next = -1;
  for (var e = epochs - 1; e >= 0; e--) {
    if (moved[e]) next = e;
    until[e] = math.log(1 + (next < 0 ? epochs - e + 20 : next - e) / 2);
  }

  return [
    for (var e = 0; e < epochs; e++)
      () {
        final t = e * epochSeconds / 3600 / 8;
        return [
          hz[e],
          hrSmooth[e],
          hrLocal[e],
          hrFlat5[e],
          hrFlat10[e],
          hrTrend[e],
          move[e],
          moveNear[e],
          since[e],
          until[e],
          t,
          t * t,
          // Interactions a linear model cannot form on its own.
          math.max(0.0, -hrSmooth[e]) * math.max(0.0, -hrFlat10[e]),
          math.max(0.0, -moveNear[e]) * math.max(0.0, hrLocal[e]),
        ];
      }(),
  ];
}

/// A fitted stager: logistic weights per stage over standardised features,
/// and the log transition matrix and stage shares of the training nights.
class StageModel {
  const StageModel({
    required this.mean,
    required this.scale,
    required this.weights,
    required this.logTransition,
    required this.logPrior,
    this.bias = const [0, 0, 0, 0],
  });

  final List<double> mean, scale;

  /// weights[stage] = [intercept, w_1 … w_F].
  final List<List<double>> weights;
  final List<List<double>> logTransition;
  final List<double> logPrior;

  /// Added to each stage's log score before decoding (share calibration).
  final List<double> bias;

  /// Stage probabilities for one feature row (softmax).
  List<double> probabilities(List<double> x) {
    final z = [
      for (final w in weights)
        () {
          var s = w[0];
          for (var j = 0; j < x.length; j++) {
            s += w[j + 1] * (x[j] - mean[j]) / scale[j];
          }
          return s;
        }(),
    ];
    final m = z.reduce(math.max);
    final ex = [for (final v in z) math.exp(v - m)];
    final sum = ex.reduce((a, b) => a + b);
    return [for (final v in ex) v / sum];
  }

  /// Most likely stage sequence (0 wake, 1 light, 2 deep, 3 REM).
  List<int> decode(List<List<double>> features) {
    final n = features.length;
    if (n == 0) return const [];
    // Scaled likelihoods: posterior over training share (hybrid HMM).
    final emit = [
      for (final x in features)
        [for (final (k, p) in probabilities(x).indexed) math.log(p + 1e-9) - logPrior[k] + bias[k]],
    ];
    var score = [for (var k = 0; k < 4; k++) logPrior[k] + emit[0][k]];
    final back = List.generate(n, (_) => List<int>.filled(4, 0));
    for (var i = 1; i < n; i++) {
      final nextScore = List<double>.filled(4, double.negativeInfinity);
      for (var k = 0; k < 4; k++) {
        var best = double.negativeInfinity, arg = 0;
        for (var j = 0; j < 4; j++) {
          final v = score[j] + logTransition[j][k];
          if (v > best) {
            best = v;
            arg = j;
          }
        }
        nextScore[k] = best + emit[i][k];
        back[i][k] = arg;
      }
      score = nextScore;
    }
    var k = 0;
    for (var j = 1; j < 4; j++) {
      if (score[j] > score[k]) k = j;
    }
    final out = List<int>.filled(n, 0);
    for (var i = n - 1; i >= 0; i--) {
      out[i] = k;
      k = back[i][k];
    }
    return out;
  }
}

// --- helpers -----------------------------------------------------------------

void _fillGaps(List<double> v) {
  final known = [for (var i = 0; i < v.length; i++) if (!v[i].isNaN) i];
  if (known.isEmpty) {
    v.fillRange(0, v.length, 0);
    return;
  }
  for (var i = 0; i < known.first; i++) {
    v[i] = v[known.first];
  }
  for (var i = known.last + 1; i < v.length; i++) {
    v[i] = v[known.last];
  }
  for (var k = 0; k + 1 < known.length; k++) {
    final a = known[k], b = known[k + 1];
    for (var i = a + 1; i < b; i++) {
      v[i] = v[a] + (v[b] - v[a]) * (i - a) / (b - a);
    }
  }
}

/// (x − median) / (IQR / 1.349), clamped to ±5.
List<double> _robustZ(List<double> x) {
  final s = [...x]..sort();
  double q(double p) => s[((s.length - 1) * p).round()];
  final med = q(0.5);
  final sd = math.max((q(0.75) - q(0.25)) / 1.349, 1e-6);
  return [for (final v in x) ((v - med) / sd).clamp(-5.0, 5.0)];
}

/// Gaussian smoothing with σ in epochs, renormalised at the edges.
List<double> _gauss(List<double> x, double sigma) {
  final r = (3 * sigma).ceil();
  final k = [for (var i = -r; i <= r; i++) math.exp(-i * i / (2 * sigma * sigma))];
  return [
    for (var i = 0; i < x.length; i++)
      () {
        var s = 0.0, w = 0.0;
        for (var j = -r; j <= r; j++) {
          final t = i + j;
          if (t < 0 || t >= x.length) continue;
          s += k[j + r] * x[t];
          w += k[j + r];
        }
        return s / w;
      }(),
  ];
}

List<double> _prefix(List<double> x) {
  final c = List<double>.filled(x.length + 1, 0);
  for (var i = 0; i < x.length; i++) {
    c[i + 1] = c[i] + x[i];
  }
  return c;
}

/// Standard deviation over ±[half] epochs.
List<double> _rollingSd(List<double> x, int half) {
  final c = _prefix(x), c2 = _prefix([for (final v in x) v * v]);
  return [
    for (var i = 0; i < x.length; i++)
      () {
        final lo = math.max(0, i - half), hi = math.min(x.length, i + half + 1);
        final n = hi - lo;
        final m = (c[hi] - c[lo]) / n;
        return math.sqrt(math.max(0.0, (c2[hi] - c2[lo]) / n - m * m));
      }(),
  ];
}
