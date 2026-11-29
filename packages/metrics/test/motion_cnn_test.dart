import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:metrics/metrics.dart';
import 'package:test/test.dart';

List<Float32List> _window(Object? rows) => [
      for (final r in rows as List)
        Float32List.fromList([for (final v in r as List) (v as num).toDouble()])
    ];

/// The spec-44 network with random weights, in the file format.
Map<String, Object?> _fullSize(math.Random rnd) {
  List<double> rand(int n, double s) =>
      List.generate(n, (_) => (rnd.nextDouble() * 2 - 1) * s);
  final layers = <Map<String, Object?>>[];
  var c = 4;
  for (final o in [32, 32, 64, 64]) {
    layers.add({
      'type': 'conv1d', 'in': c, 'out': o, 'kernel': 9, 'stride': 2,
      'padding': 4, 'weight': rand(o * c * 9, 0.1), 'bias': rand(o, 0.1),
    });
    layers.add({'type': 'relu'});
    layers.add({
      'type': 'batchnorm', 'channels': o, 'mean': rand(o, 0.1),
      'var': List.filled(o, 1.0), 'gamma': List.filled(o, 1.0),
      'beta': rand(o, 0.1), 'eps': 1e-5,
    });
    c = o;
  }
  layers.add({'type': 'gap'});
  layers.add({
    'type': 'dense', 'in': 64, 'out': 64, 'weight': rand(64 * 64, 0.1),
    'bias': rand(64, 0.1),
  });
  layers.add({'type': 'relu'});
  layers.add({
    'type': 'dense', 'in': 64, 'out': 10, 'weight': rand(640, 0.1),
    'bias': rand(10, 0.1),
  });
  layers.add({'type': 'softmax'});
  return {
    'format': 'sand-motion-cnn/1',
    'classes': List.generate(10, (i) => 'c$i'),
    'input': {
      'channels': 4, 'length': 1000, 'rate_hz': 100,
      'mean': [0, 0, 0, 0], 'std': [1, 1, 1, 1],
    },
    'layers': layers,
  };
}

void main() {
  final fixture = jsonDecode(
          File('test/fixtures/motion_cnn_parity.json').readAsStringSync())
      as Map<String, Object?>;

  test('matches the numpy reference within 1e-4', () {
    final model = MotionCnn.fromJson(
        (fixture['model'] as Map).cast<String, Object?>());
    final windows = fixture['windows'] as List;
    final expected = fixture['expected'] as List;
    expect(windows, hasLength(5));
    for (var w = 0; w < windows.length; w++) {
      final p = model.probabilities(_window(windows[w]));
      final e = (expected[w] as List).cast<num>();
      expect(p, hasLength(model.classes.length));
      expect(p.fold<double>(0, (a, b) => a + b), closeTo(1, 1e-5));
      for (var i = 0; i < p.length; i++) {
        expect(p[i], closeTo(e[i].toDouble(), 1e-4), reason: 'window $w, $i');
      }
    }
  });

  test('full-size network timing (no assertion)', () {
    final rnd = math.Random(1);
    final model = MotionCnn.fromJson(_fullSize(rnd));
    final window = [
      for (var c = 0; c < 4; c++)
        Float32List.fromList(List.generate(1000, (_) => rnd.nextDouble()))
    ];
    model.probabilities(window); // warm-up
    final sw = Stopwatch()..start();
    const runs = 10;
    late List<double> p;
    for (var i = 0; i < runs; i++) {
      p = model.probabilities(window);
    }
    sw.stop();
    print('full-size window: ${sw.elapsedMicroseconds / runs / 1000} ms');
    expect(p.fold<double>(0, (a, b) => a + b), closeTo(1, 1e-5));
  });

  test('unknown layer type throws FormatException', () {
    final j = _fullSize(math.Random(2));
    (j['layers'] as List)[1] = {'type': 'tanh'};
    expect(() => MotionCnn.fromJson(j), throwsFormatException);
  });

  test('size mismatch throws FormatException', () {
    final j = _fullSize(math.Random(3));
    ((j['layers'] as List)[0] as Map)['weight'] = [1.0];
    expect(() => MotionCnn.fromJson(j), throwsFormatException);
  });
}
