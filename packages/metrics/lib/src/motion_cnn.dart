import 'dart:math' as math;
import 'dart:typed_data';

/// Motion classifier inference in pure Dart (spec 44, step 5).
///
/// Reads the `sand-motion-cnn/1` JSON described in
/// docs/metrics/calibration/recognition/model-format.md and turns one
/// 10-s window of wrist motion into class probabilities.
class MotionCnn {
  MotionCnn._(this.classes, this.channels, this.length, this._mean, this._std,
      this._layers);

  factory MotionCnn.fromJson(Map<String, Object?> j) {
    final format = j['format'];
    if (format != 'sand-motion-cnn/1') {
      throw FormatException('Unknown model format: $format');
    }
    final classes = _list(j['classes'], 'classes').cast<String>().toList();
    final input = j['input'];
    if (input is! Map) throw const FormatException('Missing input');
    final channels = _int(input['channels'], 'input.channels');
    final length = _int(input['length'], 'input.length');
    final mean = _floats(input['mean'], 'input.mean');
    final std = _floats(input['std'], 'input.std');
    if (mean.length != channels || std.length != channels) {
      throw const FormatException('input.mean/std do not match channels');
    }
    // Track the shape through the layers: channels × len, then a vector.
    var c = channels, len = length;
    var flat = false;
    final layers = <_Layer>[];
    for (final raw in _list(j['layers'], 'layers')) {
      if (raw is! Map) throw const FormatException('Bad layer entry');
      final type = raw['type'];
      switch (type) {
        case 'conv1d':
          if (flat) throw const FormatException('conv1d after gap');
          final l = _Conv(
            _int(raw['in'], 'conv1d.in'),
            _int(raw['out'], 'conv1d.out'),
            _int(raw['kernel'], 'conv1d.kernel'),
            _int(raw['stride'], 'conv1d.stride'),
            _int(raw['padding'], 'conv1d.padding'),
            _floats(raw['weight'], 'conv1d.weight'),
            _floats(raw['bias'], 'conv1d.bias'),
          );
          if (l.inC != c) {
            throw FormatException('conv1d expects ${l.inC} channels, has $c');
          }
          if (l.stride < 1 || l.kernel < 1 || l.padding < 0) {
            throw const FormatException('conv1d: bad kernel/stride/padding');
          }
          if (l.weight.length != l.outC * l.inC * l.kernel ||
              l.bias.length != l.outC) {
            throw const FormatException('conv1d: weight/bias size mismatch');
          }
          len = (len + 2 * l.padding - l.kernel) ~/ l.stride + 1;
          if (len < 1) throw const FormatException('conv1d: no output');
          c = l.outC;
          layers.add(l);
        case 'relu':
          layers.add(const _Relu());
        case 'batchnorm':
          if (flat) throw const FormatException('batchnorm after gap');
          final n = _int(raw['channels'], 'batchnorm.channels');
          final l = _BatchNorm(
            n,
            _floats(raw['mean'], 'batchnorm.mean'),
            _floats(raw['var'], 'batchnorm.var'),
            _floats(raw['gamma'], 'batchnorm.gamma'),
            _floats(raw['beta'], 'batchnorm.beta'),
            (raw['eps'] as num).toDouble(),
          );
          if (n != c ||
              l.mean.length != n ||
              l.variance.length != n ||
              l.gamma.length != n ||
              l.beta.length != n) {
            throw const FormatException('batchnorm: size mismatch');
          }
          layers.add(l);
        case 'gap':
          if (flat) throw const FormatException('gap after gap');
          flat = true;
          layers.add(const _Gap());
        case 'dense':
          if (!flat) throw const FormatException('dense before gap');
          final l = _Dense(
            _int(raw['in'], 'dense.in'),
            _int(raw['out'], 'dense.out'),
            _floats(raw['weight'], 'dense.weight'),
            _floats(raw['bias'], 'dense.bias'),
          );
          if (l.inN != c) {
            throw FormatException('dense expects ${l.inN} inputs, has $c');
          }
          if (l.weight.length != l.outN * l.inN || l.bias.length != l.outN) {
            throw const FormatException('dense: weight/bias size mismatch');
          }
          c = l.outN;
          layers.add(l);
        case 'softmax':
          if (!flat) throw const FormatException('softmax before gap');
          layers.add(const _Softmax());
        default:
          throw FormatException('Unknown layer type: $type');
      }
    }
    if (!flat || c != classes.length) {
      throw FormatException(
          'Model ends with $c outputs for ${classes.length} classes');
    }
    return MotionCnn._(classes, channels, length, mean, std, layers);
  }

  /// Class names, in output order.
  final List<String> classes;

  /// Channels and samples per channel of one input window.
  final int channels, length;

  final Float32List _mean, _std;
  final List<_Layer> _layers;

  /// Probabilities per class for [window]: `channels` rows of `length`
  /// samples (magnitude, x, y, z in g). Normalised per channel inside.
  List<double> probabilities(List<Float32List> window) {
    if (window.length != channels) {
      throw FormatException(
          'Window has ${window.length} channels, expected $channels');
    }
    var x = Float32List(channels * length);
    for (var c = 0; c < channels; c++) {
      if (window[c].length != length) {
        throw FormatException(
            'Channel $c has ${window[c].length} samples, expected $length');
      }
      final m = _mean[c], s = _std[c];
      for (var t = 0; t < length; t++) {
        x[c * length + t] = (window[c][t] - m) / s;
      }
    }
    var len = length;
    for (final l in _layers) {
      final r = l.run(x, len);
      x = r.$1;
      len = r.$2;
    }
    return x.toList(growable: false);
  }
}

abstract class _Layer {
  const _Layer();

  /// Runs on [x] (channel-major, [len] samples per channel); returns the
  /// output and its per-channel length.
  (Float32List, int) run(Float32List x, int len);
}

class _Conv extends _Layer {
  _Conv(this.inC, this.outC, this.kernel, this.stride, this.padding,
      this.weight, this.bias);
  final int inC, outC, kernel, stride, padding;
  final Float32List weight, bias;

  @override
  (Float32List, int) run(Float32List x, int len) {
    final n = (len + 2 * padding - kernel) ~/ stride + 1;
    final y = Float32List(outC * n);
    for (var o = 0; o < outC; o++) {
      for (var t = 0; t < n; t++) {
        final start = t * stride - padding;
        var acc = bias[o];
        for (var i = 0; i < inC; i++) {
          final wBase = (o * inC + i) * kernel, xBase = i * len;
          for (var k = 0; k < kernel; k++) {
            final p = start + k;
            if (p < 0 || p >= len) continue;
            acc += weight[wBase + k] * x[xBase + p];
          }
        }
        y[o * n + t] = acc;
      }
    }
    return (y, n);
  }
}

class _Relu extends _Layer {
  const _Relu();
  @override
  (Float32List, int) run(Float32List x, int len) {
    final y = Float32List(x.length);
    for (var i = 0; i < x.length; i++) {
      final v = x[i];
      y[i] = v > 0 ? v : 0;
    }
    return (y, len);
  }
}

class _BatchNorm extends _Layer {
  _BatchNorm(this.channels, this.mean, this.variance, this.gamma, this.beta,
      this.eps);
  final int channels;
  final Float32List mean, variance, gamma, beta;
  final double eps;

  @override
  (Float32List, int) run(Float32List x, int len) {
    final y = Float32List(x.length);
    for (var c = 0; c < channels; c++) {
      final scale = gamma[c] / math.sqrt(variance[c] + eps);
      final shift = beta[c] - mean[c] * scale;
      for (var t = 0; t < len; t++) {
        y[c * len + t] = x[c * len + t] * scale + shift;
      }
    }
    return (y, len);
  }
}

class _Gap extends _Layer {
  const _Gap();
  @override
  (Float32List, int) run(Float32List x, int len) {
    final c = x.length ~/ len;
    final y = Float32List(c);
    for (var i = 0; i < c; i++) {
      var s = 0.0;
      for (var t = 0; t < len; t++) {
        s += x[i * len + t];
      }
      y[i] = s / len;
    }
    return (y, 1);
  }
}

class _Dense extends _Layer {
  _Dense(this.inN, this.outN, this.weight, this.bias);
  final int inN, outN;
  final Float32List weight, bias;

  @override
  (Float32List, int) run(Float32List x, int len) {
    final y = Float32List(outN);
    for (var o = 0; o < outN; o++) {
      var acc = bias[o];
      for (var i = 0; i < inN; i++) {
        acc += weight[o * inN + i] * x[i];
      }
      y[o] = acc;
    }
    return (y, 1);
  }
}

class _Softmax extends _Layer {
  const _Softmax();
  @override
  (Float32List, int) run(Float32List x, int len) {
    var m = x[0];
    for (final v in x) {
      if (v > m) m = v;
    }
    final e = List<double>.generate(x.length, (i) => math.exp(x[i] - m));
    final s = e.fold<double>(0, (a, b) => a + b);
    final y = Float32List(x.length);
    for (var i = 0; i < x.length; i++) {
      y[i] = e[i] / s;
    }
    return (y, 1);
  }
}

List<Object?> _list(Object? v, String name) {
  if (v is! List) throw FormatException('$name is not a list');
  return v;
}

int _int(Object? v, String name) {
  if (v is! num) throw FormatException('$name is not a number');
  return v.toInt();
}

Float32List _floats(Object? v, String name) {
  final l = _list(v, name);
  final out = Float32List(l.length);
  for (var i = 0; i < l.length; i++) {
    final e = l[i];
    if (e is! num) throw FormatException('$name has a non-number');
    out[i] = e.toDouble();
  }
  return out;
}
