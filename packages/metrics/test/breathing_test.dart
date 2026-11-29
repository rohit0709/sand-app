import 'dart:math' as math;

import 'package:metrics/metrics.dart';
import 'package:test/test.dart';

/// A beat series at [hr] bpm whose intervals swing ±[amp] ms at [brpm]
/// breaths per minute (respiratory sinus arrhythmia), for [minutes].
(List<double>, List<double>) rsa(double hr, double brpm, {double amp = 40, int minutes = 40, double noise = 0, int seed = 1}) {
  final r = math.Random(seed);
  final t = <double>[], nn = <double>[];
  var now = 0.0;
  while (now < minutes * 60) {
    final v = 60000 / hr + amp * math.sin(2 * math.pi * brpm / 60 * now) + noise * (r.nextDouble() * 2 - 1);
    now += v / 1000;
    t.add(now);
    nn.add(v);
  }
  return (t, nn);
}

void main() {
  group('breathing rate (Lomb–Scargle on beats)', () {
    test('finds a known breathing rhythm within the 0.3 /min grid', () {
      for (final b in [8.0, 12.0, 15.0, 20.0]) {
        final (t, nn) = rsa(60, b);
        final (rate, conf) = nightBreathRate(t, nn);
        expect(rate, closeTo(b, 0.31), reason: '$b /min');
        expect(conf, greaterThan(0.9));
      }
    });
    test('a rate between grid steps is found between them, not rounded to the 0.3 /min grid', () {
      for (final b in [12.15, 13.1, 16.4]) {
        final (t, nn) = rsa(60, b);
        expect(nightBreathRate(t, nn).$1, closeTo(b, 0.08), reason: '$b /min');
      }
    });
    test('still finds it under beat-to-beat noise as large as the swing', () {
      final (t, nn) = rsa(55, 13, noise: 40);
      expect(nightBreathRate(t, nn).$1, closeTo(13, 0.5));
    });
    test('white noise alone has no breathing rate', () {
      final (t, nn) = rsa(60, 12, amp: 0, noise: 50);
      expect(nightBreathRate(t, nn).$1, isNull);
    });
    test('a rhythm above half the beat rate is withheld, not reported as a slower rate', () {
      // 45 bpm: beats every 1.33 s resolve at most 22.5 /min; breathing at 27.
      final (t, nn) = rsa(45, 27);
      expect(nightBreathRate(t, nn).$1, isNull);
    });
    test('Lomb–Scargle on even samples peaks at the sine\'s frequency', () {
      final t = [for (var i = 0; i < 300; i++) i.toDouble()];
      final y = [for (final x in t) math.sin(2 * math.pi * 0.2 * x)];
      expect(lombScargle(t, y, 0.2), greaterThan(10 * lombScargle(t, y, 0.3)));
      // For a pure sine of amplitude A over N samples the peak power is ≈ N·A²/4.
      expect(lombScargle(t, y, 0.2), closeTo(300 / 4, 1));
    });
  });

  group('night–day heart-rate dip', () {
    test('day 75, night 60 is a 20 % dip: dipper', () {
      final d = heartRateDip(List.filled(300, 75), List.filled(300, 60))!;
      expect(d.pct, closeTo(20, 1e-9));
      expect(d.band, 'dipper');
    });
    test('bands at 10 % and 0 %', () {
      expect(heartRateDip(List.filled(300, 70), List.filled(300, 66.5))!.band, 'non_dipper');
      expect(heartRateDip(List.filled(300, 60), List.filled(300, 62))!.band, 'riser');
    });
    test('under 5 minutes on either side is no answer', () {
      expect(heartRateDip(List.filled(299, 70), List.filled(300, 60)), isNull);
    });
  });
}
