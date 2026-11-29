import 'dart:math' as math;

import 'second.dart';

// Skin temperature at night. Spec: docs/metrics/23-skin-temperature.md.
//
// The night's value is the median of settled readings (after the first 30
// minutes, while the sensor warms to the skin). What matters is the change
// against your own recent nights (Smarr et al. 2020: illness shows as a
// sustained rise; Oura and WHOOP show the same deviation). The illness flag
// ([skinTempSeries]): robust z against a trailing 21-night baseline, raised
// only after 2 consecutive elevated nights (docs/metrics/prior-art/skin-temp.md).

/// Nights in the trailing baseline of the illness flag, and the fewest it needs.
const int kTempBaselineNights = 21, kTempMinNights = 7;

/// Robust z a night must reach, on 2 nights in a row. Smarr et al. 2020 give
/// the size of the rise (about +0.6 °C), not a threshold; 2 is ours.
const double kTempElevatedZ = 2.0;

/// Smallest spread (°C) a night is judged against: below it the baseline's
/// spread is sensor resolution, not physiology.
const double kTempMinScaleC = 0.1;

/// Settled skin temperature for the night (°C), or null with under 2 hours
/// of plausible readings.
double? nightlySkinTemp(List<Second> night, int onset, int wake) {
  final v = [
    for (final s in night)
      if (s.ts >= onset + 1800 && s.ts < wake && s.skinTempC != null && s.skinTempC! > 25 && s.skinTempC! < 42)
        s.skinTempC!,
  ];
  if (v.length < 7200) return null;
  v.sort();
  return v[v.length ~/ 2];
}

class SkinTempNight {
  const SkinTempNight({required this.celsius, this.deviation, this.elevated = false, this.z});
  final double celsius;

  /// Against the median of up to 30 earlier nights (from 7), °C.
  final double? deviation;

  /// Raised for 2 nights in a row beyond your normal (possible illness).
  final bool elevated;
  final double? z;
}

/// Deviation and illness flag for each night (oldest first). [dates] are
/// 'YYYY-MM-DD' wake days; [temps] the nightly values, null where missing.
List<SkinTempNight?> skinTempSeries(List<String> dates, List<double?> temps) {
  // Robust z of each night against up to 21 earlier nights, leaving out the
  // night before, so both nights of a two-night rise meet the same normal.
  final z = <double?>[
    for (var i = 0; i < temps.length; i++)
      () {
        final base = [for (var j = math.max(0, i - 1 - kTempBaselineNights); j < i - 1; j++) if (temps[j] != null) temps[j]!];
        if (temps[i] == null || base.length < kTempMinNights) return null;
        final med = median(base);
        final mad = median([for (final v in base) (v - med).abs()]);
        return (temps[i]! - med) / math.max(1.4826 * mad, kTempMinScaleC);
      }(),
  ];
  return [
    for (var i = 0; i < temps.length; i++)
      temps[i] == null
          ? null
          : () {
              final earlier = [
                for (var j = math.max(0, i - 30); j < i; j++)
                  if (temps[j] != null) temps[j]!,
              ]..sort();
              return SkinTempNight(
                celsius: temps[i]!,
                deviation: earlier.length >= 7 ? temps[i]! - earlier[earlier.length ~/ 2] : null,
                elevated: i > 0 && (z[i] ?? 0) >= kTempElevatedZ && (z[i - 1] ?? 0) >= kTempElevatedZ,
                z: z[i],
              );
            }(),
  ];
}
