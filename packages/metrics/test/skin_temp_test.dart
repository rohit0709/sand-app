import 'package:metrics/metrics.dart';
import 'package:test/test.dart';

void main() {
  test('the night value ignores the first 30 minutes and needs 2 hours', () {
    const onset = 0, wake = 8 * 3600;
    final night = [
      for (var t = onset; t < wake; t++) Second(ts: t, skinTempC: t < 1800 ? 30.0 : 34.5),
    ];
    expect(nightlySkinTemp(night, onset, wake), 34.5);
    expect(nightlySkinTemp(night.sublist(0, 3600), onset, wake), isNull);
  });

  test('a WHOOP 4.0 night has no skin temperature', () {
    final night = [for (var t = 0; t < 8 * 3600; t++) Second(ts: t, hr: 55)];
    expect(nightlySkinTemp(night, 0, 8 * 3600), isNull);
  });

  test('deviation against your normal, and a flag after two warm nights', () {
    final dates = [for (var d = 1; d <= 30; d++) '2026-09-${d.toString().padLeft(2, '0')}'];
    final temps = <double?>[
      for (var d = 0; d < 28; d++) 34.0 + (d % 3 - 1) * 0.1,
      35.2,
      35.3,
    ];
    final s = skinTempSeries(dates, temps);
    expect(s[10]!.deviation, closeTo(0, 0.15));
    expect(s[29]!.deviation, closeTo(1.3, 0.15));
    expect(s[29]!.elevated, isTrue);
    expect(s[10]!.elevated, isFalse);
  });

  test('worked flag: baseline 34.0 ± 0.1 °C, then 34.4 twice', () {
    final dates = [for (var d = 1; d <= 23; d++) 'd$d'];
    final temps = <double?>[for (var d = 0; d < 21; d++) d.isEven ? 34.1 : 33.9, 34.4, 34.4];
    final s = skinTempSeries(dates, temps);
    // Night 21 against nights 0–19: median 34.0, MAD 0.1 → scale 0.148 °C, z 2.7.
    expect(s[21]!.z, closeTo(0.4 / 0.14826, 1e-9));
    expect(s[21]!.elevated, isFalse); // one warm night is not enough
    expect(s[22]!.elevated, isTrue);
  });

  test('one warm night between normal ones is never flagged; under 7 nights there is no z', () {
    final temps = <double?>[for (var d = 0; d < 21; d++) 34.0, 35.0, 34.0, 35.0];
    final s = skinTempSeries([for (var d = 0; d < 24; d++) 'd$d'], temps);
    expect(s.any((n) => n!.elevated), isFalse);
    expect(skinTempSeries(['a', 'b'], [34.0, 36.0])[1]!.z, isNull);
  });
}
