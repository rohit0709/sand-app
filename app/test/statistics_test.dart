import 'package:flutter_test/flutter_test.dart';
import 'package:training_os/design/statistics.dart';

void main() {
  final s = SeriesStats.of([2, 4, 4, 4, 5, 5, 7, 9]);

  test('mean, sample SD and CV by hand', () {
    expect(s.mean, 5);
    // Σ(x−5)² = 9+1+1+1+0+0+4+16 = 32; 32/7
    expect(s.sd, closeTo(2.13809, 1e-5));
    expect(s.cv, closeTo(42.7618, 1e-3));
  });

  test('percentiles interpolate linearly', () {
    expect(s.percentile(50), 4.5);
    expect(s.percentile(0), 2);
    expect(s.percentile(100), 9);
    // rank 0.9·7 = 6.3 → 7 + 0.3·(9−7)
    expect(s.percentile(90), closeTo(7.6, 1e-9));
  });

  test('latest value placed against the earlier ones', () {
    // Earlier: 2,4,4,4,5,5,7 → mean 31/7, SD from Σ(x−m)²
    final earlier = SeriesStats.of([2, 4, 4, 4, 5, 5, 7]);
    expect(s.zLast, closeTo((9 - earlier.mean) / earlier.sd!, 1e-9));
    expect(s.rankLast, 100);
  });

  test('trend: a perfect line has its slope and no uncertainty', () {
    final days = [for (var i = 0; i < 10; i++) DateTime(2026, 10, 1 + i)];
    final line = SeriesStats.of([for (var i = 0; i < 10; i++) 50.0 + 2 * i], days);
    final t = line.weeklyTrend!;
    expect(t.$1, closeTo(14, 1e-9)); // 2 per day = 14 per week
    expect(t.$2, closeTo(0, 1e-9));
  });

  test('gaps in days are respected by the slope', () {
    final days = [DateTime(2026, 10, 1), DateTime(2026, 10, 2), DateTime(2026, 10, 5), DateTime(2026, 10, 6), DateTime(2026, 10, 9)];
    final t = SeriesStats.of([0, 1, 4, 5, 8], days).weeklyTrend!;
    expect(t.$1, closeTo(7, 1e-9)); // 1 per calendar day
  });

  test('too few values give no z, rank or trend', () {
    final small = SeriesStats.of([1, 2, 3]);
    expect(small.zLast, isNull);
    expect(small.rankLast, isNull);
    expect(small.weeklyTrend, isNull);
  });
}
