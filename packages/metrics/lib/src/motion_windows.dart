import 'dart:math' as math;
import 'dart:typed_data';

import 'motion_cnn.dart';

/// Window length and hop, in strap seconds (spec 44: 10 s, 50 % overlap).
const int kMotionWindowSeconds = 10;
const int kMotionWindowHop = 5;

/// A window whose magnitude varies less than this (g) is stillness: dropped.
const double kMotionStillStd = 0.02;

/// Fewer windows than this (1 minute of moving) gives no guess.
const int kMotionMinWindows = 6;

typedef MotionSecond = ({int ts, int count, double countsPerG, Uint8List samples});

/// Cuts captured motion seconds into model input windows: channels
/// magnitude, x, y, z in g, 10 s at 100 Hz, 50 % overlap, from consecutive
/// seconds only. Still windows are dropped; at most [maxWindows] are kept,
/// evenly spaced.
List<List<Float32List>> motionWindows(List<MotionSecond> seconds, {int maxWindows = 60}) {
  final sorted = [...seconds]..sort((a, b) => a.ts.compareTo(b.ts));
  // Candidate windows as indices into [sorted], where 10 seconds are consecutive.
  final starts = <int>[];
  var runStart = 0;
  for (var i = 0; i < sorted.length; i++) {
    if (i > 0 && sorted[i].ts != sorted[i - 1].ts + 1) runStart = i;
    final first = i - kMotionWindowSeconds + 1;
    if (first >= runStart && (first - runStart) % kMotionWindowHop == 0) starts.add(first);
  }
  final out = <List<Float32List>>[];
  for (final s in starts) {
    final w = _window(sorted.sublist(s, s + kMotionWindowSeconds));
    if (w != null) out.add(w);
  }
  if (out.length <= maxWindows) return out;
  return [for (var k = 0; k < maxWindows; k++) out[(k * out.length / maxWindows).floor()]];
}

List<Float32List>? _window(List<MotionSecond> secs) {
  var n = 0;
  for (final s in secs) {
    if (s.count <= 0 || s.samples.length < s.count * 6) return null;
    n += s.count;
  }
  final mag = Float32List(n), x = Float32List(n), y = Float32List(n), z = Float32List(n);
  var o = 0;
  for (final s in secs) {
    final d = ByteData.sublistView(s.samples);
    for (var i = 0; i < s.count; i++) {
      final ax = d.getInt16(2 * i, Endian.little) / s.countsPerG;
      final ay = d.getInt16(2 * (s.count + i), Endian.little) / s.countsPerG;
      final az = d.getInt16(2 * (2 * s.count + i), Endian.little) / s.countsPerG;
      x[o] = ax;
      y[o] = ay;
      z[o] = az;
      mag[o] = math.sqrt(ax * ax + ay * ay + az * az);
      o++;
    }
  }
  var mean = 0.0;
  for (final v in mag) {
    mean += v;
  }
  mean /= n;
  var ss = 0.0;
  for (final v in mag) {
    ss += (v - mean) * (v - mean);
  }
  if (math.sqrt(ss / n) < kMotionStillStd) return null;
  return [mag, x, y, z];
}

/// The mean of the window probabilities, or null with fewer than
/// [kMotionMinWindows] windows. [all] is highest first.
({String top, double p, List<(String, double)> all})? motionGuess(MotionCnn m, List<List<Float32List>> windows) {
  if (windows.length < kMotionMinWindows) return null;
  final sum = List<double>.filled(m.classes.length, 0);
  for (final w in windows) {
    final p = m.probabilities(w);
    for (var i = 0; i < sum.length; i++) {
      sum[i] += p[i];
    }
  }
  final all = [for (var i = 0; i < sum.length; i++) (m.classes[i], sum[i] / windows.length)]
    ..sort((a, b) => b.$2.compareTo(a.$2));
  return (top: all.first.$1, p: all.first.$2, all: all);
}
