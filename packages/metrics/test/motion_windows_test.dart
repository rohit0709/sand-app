import 'dart:math' as math;
import 'dart:typed_data';

import 'package:metrics/metrics.dart';
import 'package:test/test.dart';

/// One strap second of 100 samples: planar int16 x, y, z. [f] gives the
/// magnitude-ish z value in g at time t (s); x and y are small constants.
MotionSecond _second(int ts, double Function(double t) f) {
  final d = ByteData(600);
  for (var i = 0; i < 100; i++) {
    final t = ts + i / 100;
    d.setInt16(2 * i, 400, Endian.little);
    d.setInt16(2 * (100 + i), -200, Endian.little);
    d.setInt16(2 * (200 + i), (f(t) * 4096).round(), Endian.little);
  }
  return (ts: ts, count: 100, countsPerG: 4096.0, samples: d.buffer.asUint8List());
}

double _walk(double t) => 1 + 0.4 * math.sin(2 * math.pi * 2 * t);
double _still(double t) => 1.0;

List<MotionSecond> _run(int from, int n, double Function(double) f) =>
    [for (var i = 0; i < n; i++) _second(from + i, f)];

/// A tiny model: gap over the raw 4x1000 input, dense 4 -> 3, softmax.
MotionCnn _tiny() => MotionCnn.fromJson({
      'format': 'sand-motion-cnn/1',
      'classes': ['walking', 'running', 'other'],
      'input': {'channels': 4, 'length': 1000, 'rate_hz': 100, 'mean': [1, 0, 0, 1], 'std': [1, 1, 1, 1]},
      'layers': [
        {'type': 'gap'},
        {
          'type': 'dense', 'in': 4, 'out': 3,
          'weight': [1.0, 0, 0, 0, 0, 1.0, 0, 0, 0, 0, 0, 1.0],
          'bias': [0.0, 0.0, 0.0],
        },
        {'type': 'softmax'},
      ],
    });

void main() {
  test('120 s of walking-like motion gives 23 windows of 4 x 1000 and a guess', () {
    final w = motionWindows(_run(1000, 120, _walk));
    expect(w.length, 23);
    expect(w.first.length, 4);
    expect(w.first.first.length, 1000);
    expect(w.first.first.first, closeTo(math.sqrt(1 + 0.0977 * 0.0977 + 0.0488 * 0.0488), 0.2));
    final g = motionGuess(_tiny(), w);
    expect(g, isNotNull);
    expect(g!.all.length, 3);
    expect(g.all.fold<double>(0, (a, b) => a + b.$2), closeTo(1, 1e-6));
    expect(g.p, g.all.first.$2);
  });

  test('a gap splits windows: no window spans a missing second', () {
    // 14 s + 14 s with one missing second: 1 window each, not 3 over 29 s.
    final secs = [..._run(0, 14, _walk), ..._run(15, 14, _walk)];
    expect(motionWindows(secs).length, 2);
    // 9 s, a hole, then 10 s: only the second run is long enough.
    expect(motionWindows([..._run(0, 9, _walk), ..._run(10, 10, _walk)]).length, 1);
  });

  test('still windows are dropped', () {
    final secs = [..._run(0, 30, _still), ..._run(30, 30, _walk)];
    final w = motionWindows(secs);
    // Windows start every 5 s: those wholly in the still half are gone.
    expect(w.length, lessThan(11));
    expect(w.length, greaterThan(4));
    expect(motionWindows(_run(0, 60, _still)), isEmpty);
  });

  test('at most 60 windows, evenly spaced', () {
    final w = motionWindows(_run(0, 1000, _walk));
    expect(w.length, 60);
    expect(motionWindows(_run(0, 1000, _walk), maxWindows: 10).length, 10);
  });

  test('fewer than 6 windows gives no guess', () {
    final five = motionWindows(_run(0, 30, _walk)); // (30-10)/5+1 = 5
    expect(five.length, 5);
    expect(motionGuess(_tiny(), five), isNull);
    expect(motionGuess(_tiny(), motionWindows(_run(0, 35, _walk))), isNotNull);
  });
}
