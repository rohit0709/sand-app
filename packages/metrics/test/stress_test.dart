import 'dart:math' as math;

import 'package:metrics/metrics.dart';
import 'package:test/test.dart';

/// [minutes] of still wrist from [t0], beats around [rr] ms varying by ±[spread].
List<Second> _still(int t0, int minutes, int rr, int spread, {double move = 0}) {
  final rnd = math.Random(1);
  final out = <Second>[];
  for (var i = 0; i < minutes * 60; i++) {
    final a = (20 + (i.isEven ? move : 0)) * math.pi / 180;
    final beats = <int>[];
    var acc = 0;
    while (acc < 1000) {
      final b = rr + rnd.nextInt(2 * spread + 1) - spread;
      beats.add(b);
      acc += b;
    }
    out.add(Second(ts: t0 + i, hr: (60000 / rr).round(), rrMs: beats, ax: math.cos(a), ay: 0, az: math.sin(a)));
  }
  return out;
}

void main() {
  group('Baevsky stress index', () {
    test('worked example: Mo 0.825 s, AMo 40 %, MxDMn 0.3 s gives 40 / (2 · 0.825 · 0.3)', () {
      final nn = <double>[
        ...List.filled(40, 810), // modal bin 800–850 ms, centre 825
        ...List.filled(30, 760),
        ...List.filled(28, 900),
        700, 1000, // range 0.3 s
      ];
      expect(baevskySi(nn), closeTo(40 / (2 * 0.825 * 0.3), 1e-9));
    });
    test('order does not matter, ties go to the shorter bin', () {
      final a = <double>[...List.filled(10, 810), ...List.filled(10, 910), 700];
      expect(baevskySi(a), baevskySi(a.reversed.toList()));
      expect(baevskySi(a), closeTo((10 / 21 * 100) / (2 * 0.825 * 0.21), 1e-9));
    });
    test('a range under 10 ms is timing resolution, not an answer', () {
      expect(baevskySi([1000, 1001, 1000, 1009]), isNull);
      expect(baevskySi([800]), isNull);
    });
  });

  // Levels are only judged once your own bands are learned; these tests check
  // the levels themselves, on bands marked as learned.
  setUp(() => stressBands = const StressBands(50, 150, 500, personal: true));
  tearDown(() => stressBands = StressBands.population);

  const t0 = 1000 * 300;

  test('a relaxed, variable heart is calm; a narrow, fast one is stressed', () {
    final calm = stressWindows(_still(t0, 30, 1000, 150), restingHr: 55, hrMax: 202);
    expect(calm, isNotEmpty);
    expect(calm.every((w) => w.level == StressLevel.calm), isTrue);

    final tense = stressWindows(_still(t0, 30, 700, 12), restingHr: 55, hrMax: 202);
    expect(tense, isNotEmpty);
    expect(tense.every((w) => w.level == StressLevel.stressed || w.level == StressLevel.high), isTrue);
    expect(StressDay(windows: tense).stretches.single.$2 - StressDay(windows: tense).stretches.single.$1, 1800);
  });

  test('moving, or inside an activity, is not scored', () {
    expect(stressWindows(_still(t0, 30, 700, 12, move: 10), restingHr: 55, hrMax: 202), isEmpty);
    expect(stressWindows(_still(t0, 30, 700, 12), restingHr: 55, hrMax: 202, exclude: [(t0, t0 + 1800)]), isEmpty);
  });

  test('heart rate in exercise territory is not scored', () {
    expect(stressWindows(_still(t0, 30, 500, 10), restingHr: 55, hrMax: 202), isEmpty); // 120 bpm
  });

  group('personal bands', () {
    test('need 72 still windows (six hours of stillness)', () {
      expect(StressBands.fromHistory(List.filled(71, 80.0)), isNull);
      expect(StressBands.fromHistory([for (var i = 0; i < 72; i++) 80.0 + i])!.personal, isTrue);
    });

    test('learning bands report how far learning has got and are not personal', () {
      const b = StressBands.learning(30);
      expect(b.personal, isFalse);
      expect(b.windows, 30);
    });

    test('centre on your own median, wider for a wider spread', () {
      // Log-normal around 120 with a modest spread.
      final si = [for (var i = 0; i < 400; i++) 120 * math.exp(0.4 * math.sin(i * 1.7))];
      final b = StressBands.fromHistory(si)!;
      expect(b.personal, isTrue);
      expect(b.calm, lessThan(120));
      expect(b.stressed, greaterThan(120));
      expect(b.high, greaterThan(b.stressed));
      expect(b.levelOf(120), StressLevel.normal);
      expect(b.levelOf(b.high * 1.1), StressLevel.high);
    });

    test('the population bands stay the default', () {
      expect(stressLevelOf(40), StressLevel.calm);
      expect(stressLevelOf(200), StressLevel.stressed);
    });
  });
}
