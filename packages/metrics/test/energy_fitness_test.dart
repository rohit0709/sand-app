import 'package:metrics/metrics.dart';
import 'package:test/test.dart';

const _man = BodyProfile(sex: Sex.male, age: 30, heightCm: 178, weightKg: 75);
const _woman = BodyProfile(sex: Sex.female, age: 30, heightCm: 165, weightKg: 60);

void main() {
  test('flex point: 40 % of reserve over the waking base', () {
    expect(flexHr(60, 190), closeTo(112, 1e-9));
  });

  group('energy', () {
    test('Mifflin–St Jeor by hand', () {
      // 10·75 + 6.25·178 − 5·30 + 5 = 750 + 1112.5 − 150 + 5
      expect(bmrKcalPerDay(_man), closeTo(1717.5, 1e-9));
      // 10·60 + 6.25·165 − 5·30 − 161 = 600 + 1031.25 − 150 − 161
      expect(bmrKcalPerDay(_woman), closeTo(1320.25, 1e-9));
    });

    test('Keytel by hand', () {
      // (−55.0969 + 0.6309·150 + 0.1988·75 + 0.2017·30) / 4.184
      final kj = -55.0969 + 0.6309 * 150 + 0.1988 * 75 + 0.2017 * 30;
      expect(keytelKcalPerMin(150, _man), closeTo(kj / 4.184, 1e-9));
      expect(keytelKcalPerMin(150, _man), closeTo(14.46, 0.01));
    });

    test('a resting day is basal × 1.3 awake, × 0.95 asleep, nothing active', () {
      final day = [for (var t = 0; t < 86400; t++) Second(ts: t, hr: 55)];
      final e = energy(day, profile: _man, restingHr: 55, hrMax: 200, asleep: (t) => t < 8 * 3600);
      expect(e.activeKcal, 0);
      expect(e.restingKcal, closeTo(1717.5 * (8 / 24 * 0.95 + 16 / 24 * 1.3), 0.5));
    });

    test('an hour at 150 bpm adds Keytel above the resting rate', () {
      final hour = [for (var t = 0; t < 3600; t++) Second(ts: t, hr: 150)];
      final e = energy(hour, profile: _man, restingHr: 55, hrMax: 200);
      final restHour = 1717.5 / 24 * 1.3;
      expect(e.activeKcal, closeTo(14.4596 * 60 - restHour, 0.5));
      expect(e.totalKcal, closeTo(14.4596 * 60, 0.5));
    });

    test('below the flex heart rate nothing active is claimed', () {
      // Flex = 55 + 0.3·145 = 98.5
      final walkAbout = [for (var t = 0; t < 3600; t++) Second(ts: t, hr: 95)];
      expect(energy(walkAbout, profile: _man, restingHr: 55, hrMax: 200).activeKcal, 0);
    });
  });

  group('fitness', () {
    test('zones by heart-rate reserve', () {
      // Rest 50, max 200: reserve 150. 120 bpm = 46.7 % → moderate (zone 3, index 2).
      final z = zoneSeconds([for (var t = 0; t < 600; t++) Second(ts: t, hr: 120)], restingHr: 50, hrMax: 200);
      expect(z, [0, 0, 600, 0, 0]);
      final v = zoneSeconds([for (var t = 0; t < 60; t++) Second(ts: t, hr: 150)], restingHr: 50, hrMax: 200);
      expect(v[3], 60); // 66.7 % → vigorous
      expect(zoneSeconds([const Second(ts: 0, hr: 50)], restingHr: 50, hrMax: 200)[0], 1);
    });

    test('WHO minutes: vigorous counts double', () {
      expect(whoEquivalentMinutes([0, 0, 30 * 60, 10 * 60, 0]), 50);
    });

    test('Uth VO₂max by hand', () {
      expect(vo2maxUth(hrMax: 202, restingHr: 55), closeTo(15.3 * 202 / 55, 1e-9));
      expect(vo2maxUth(hrMax: 180, restingHr: 50, sex: Sex.female), closeTo(14.5 * 180 / 50, 1e-9));
    });

    test('load trend: steady training gives a ratio of 1; a spike raises it', () {
      final steady = loadTrend(List.filled(42, 10.0));
      expect(steady.ratio, closeTo(1, 1e-6));
      expect(steady.weekTotal, 70);
      expect(steady.monotony, isNull); // identical days: SD 0
      final spike = loadTrend([...List.filled(35, 5.0), ...List.filled(7, 20.0)]);
      expect(spike.ratio!, greaterThan(1.5));
      final mixed = loadTrend([...List.filled(28, 5.0), 0, 10, 0, 20, 0, 10, 5]);
      expect(mixed.monotony, isNotNull);
      expect(mixed.weekStrain, closeTo(mixed.weekTotal * mixed.monotony!, 1e-9));
    });

    test('no ratio before 3 weeks of days', () {
      expect(loadTrend(List.filled(20, 10.0)).ratio, isNull);
    });
  });
}
