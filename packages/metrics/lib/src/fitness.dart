import 'dart:math' as math;

import 'energy.dart' show Sex;
import 'second.dart';

// Fitness metrics. Spec: docs/metrics/40-energy-and-fitness.md.

// ---------------------------------------------------------------------------
// Heart-rate zones (% of heart-rate reserve, Karvonen; ACSM intensity bands).
// ---------------------------------------------------------------------------

/// Zone lower bounds as fractions of heart-rate reserve: 1 very light,
/// 2 light, 3 moderate, 4 vigorous, 5 near maximal (ACSM Guidelines, 11th ed.,
/// Table 6.1: very light <30 %, light 30–39 %, moderate 40–59 %, vigorous
/// 60–89 %, near-maximal ≥90 % HRR).
const kZoneFloors = <double>[0.0, 0.30, 0.40, 0.60, 0.90];
const kZoneNames = ['Very light', 'Light', 'Moderate', 'Vigorous', 'Near max'];

/// Seconds in each zone (index 0–4). Seconds without heart rate are skipped.
List<int> zoneSeconds(Iterable<Second> seconds, {required double restingHr, required double hrMax}) {
  final out = List<int>.filled(5, 0);
  for (final s in seconds) {
    final hr = s.hr;
    if (hr == null || hr <= 0) continue;
    final x = (hr - restingHr) / (hrMax - restingHr);
    var z = 0;
    for (var i = kZoneFloors.length - 1; i >= 0; i--) {
      if (x >= kZoneFloors[i]) {
        z = i;
        break;
      }
    }
    out[z]++;
  }
  return out;
}

/// WHO 2020 activity minutes: moderate counts once, vigorous twice (150–300
/// moderate-equivalent minutes a week recommended; Bull et al. 2020).
/// Only minutes inside bouts count, so a single fast stair climb does not.
int whoEquivalentMinutes(List<int> zoneSec) => ((zoneSec[2] + 2 * (zoneSec[3] + zoneSec[4])) / 60).round();

// ---------------------------------------------------------------------------
// VO₂max estimate from heart rates (Uth et al. 2004).
// ---------------------------------------------------------------------------

/// VO₂max ≈ k × HRmax / HRrest, ml/kg/min: k = 15.3 for men (Uth, Sørensen,
/// Overgaard & Pedersen 2004, Eur J Appl Physiol 91:111; 46 trained men,
/// SEE ≈ 4.5 %) and 14.5 for women (Uth et al. 2005, Int J Sports Med; 27
/// trained women, SEE ≈ 6.8 %). Uth's rest was taken lying awake: SAND passes
/// the waking base (mean sleeping HR trend), never the sleep trough.
/// Estimate only: it is mostly resting HR rescaled
/// (docs/metrics/prior-art/vo2max.md).
double vo2maxUth({required double hrMax, required double restingHr, Sex sex = Sex.male}) =>
    (sex == Sex.female ? 14.5 : 15.3) * hrMax / restingHr;

// ---------------------------------------------------------------------------
// Load over weeks.
// ---------------------------------------------------------------------------

class LoadTrend {
  const LoadTrend({
    required this.acute,
    required this.chronic,
    required this.ratio,
    required this.weekTotal,
    required this.monotony,
    required this.weekStrain,
  });

  /// Exponentially weighted daily load: 7-day (acute) and 28-day (chronic),
  /// Williams et al. 2017 (Br J Sports Med 51:209), λ = 2 / (N + 1).
  final double acute;
  final double chronic;

  /// Acute ÷ chronic. Shown as "this week vs your usual", not as injury risk:
  /// its injury-prediction claims are disputed (Impellizzeri et al. 2020).
  final double? ratio;

  /// Last 7 days' load, and Foster's monotony (mean ÷ SD of daily load) and
  /// training strain (week load × monotony) (Foster 1998).
  final double weekTotal;
  final double? monotony;
  final double? weekStrain;
}

/// [daily]: one load value per day, oldest first, no gaps (0 for rest days).
LoadTrend loadTrend(List<double> daily) {
  double ewma(int n) {
    final l = 2 / (n + 1);
    var v = daily.isEmpty ? 0.0 : daily.first;
    for (final d in daily.skip(1)) {
      v = l * d + (1 - l) * v;
    }
    return v;
  }

  final acute = ewma(7), chronic = ewma(28);
  final week = daily.length >= 7 ? daily.sublist(daily.length - 7) : daily;
  final total = week.fold(0.0, (a, b) => a + b);
  double? monotony;
  if (week.length == 7) {
    final mean = total / 7;
    final sd = math.sqrt(week.map((d) => (d - mean) * (d - mean)).reduce((a, b) => a + b) / 6);
    monotony = sd > 0 ? mean / sd : null;
  }
  return LoadTrend(
    acute: acute,
    chronic: chronic,
    ratio: daily.length >= 21 && chronic > 0 ? acute / chronic : null,
    weekTotal: total,
    monotony: monotony,
    weekStrain: monotony == null ? null : total * monotony,
  );
}
