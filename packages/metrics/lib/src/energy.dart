import 'second.dart';

// Energy expenditure (calories). Spec: docs/metrics/40-energy-and-fitness.md.
//
// FLEX-HR method (Spurr et al. 1988; Ceesay et al. 1989): below a "flex"
// heart rate, heart rate says little about energy, so resting energy is used;
// above it, a heart-rate equation. Resting energy: Mifflin–St Jeor (1990), the
// equation the Academy of Nutrition and Dietetics found most accurate for
// healthy adults (Frankenfield et al. 2005). Active: Keytel et al. 2005
// (J Sports Sci 23:289), the sex-specific equation without VO₂max.

enum Sex { male, female }

class BodyProfile {
  const BodyProfile({required this.sex, required this.age, required this.heightCm, required this.weightKg});
  final Sex sex;
  final double age;
  final double heightCm;
  final double weightKg;
}

/// Basal metabolic rate, kcal per day (Mifflin–St Jeor 1990).
double bmrKcalPerDay(BodyProfile p) =>
    10 * p.weightKg + 6.25 * p.heightCm - 5 * p.age + (p.sex == Sex.male ? 5 : -161);

/// Keytel et al. 2005, kcal per minute at heart rate [hr].
double keytelKcalPerMin(double hr, BodyProfile p) {
  final kj = p.sex == Sex.male
      ? -55.0969 + 0.6309 * hr + 0.1988 * p.weightKg + 0.2017 * p.age
      : -20.4022 + 0.4472 * hr - 0.1263 * p.weightKg + 0.074 * p.age;
  return kj / 4.184;
}

/// Share of heart-rate reserve where Keytel's exercise equation takes over:
/// the start of moderate intensity (40 %, ACSM), just above the lowest
/// intensity Keytel et al. 2005 fitted (35 % of VO₂max ≈ 35 % of reserve,
/// Swain & Leutholtz 1997). Below it the awake resting rate holds. At 30 % an
/// ordinary day priced pottering at 100 bpm as 6–7 kcal/min
/// (docs/metrics/prior-art/calories.md).
const double kFlexFraction = 0.40;

/// Flex heart rate over the waking base ([restingHr]).
double flexHr(double restingHr, double hrMax) => restingHr + kFlexFraction * (hrMax - restingHr);

/// Energy below the flex point, as a multiple of basal rate: awake and
/// sitting/standing about 1.3× (Ainsworth Compendium, 1.0–1.5 MET), asleep
/// about 0.95× (sleeping metabolic rate ≈ 5 % below basal).
const double kAwakeRestFactor = 1.3;
const double kSleepFactor = 0.95;

class EnergyBreakdown {
  const EnergyBreakdown({required this.restingKcal, required this.activeKcal, required this.coveredSeconds});

  /// What the body would have used anyway (basal, adjusted for sleep and
  /// light waking), over the covered time.
  final double restingKcal;

  /// Energy above that, from minutes above the flex heart rate.
  final double activeKcal;
  final int coveredSeconds;

  double get totalKcal => restingKcal + activeKcal;
}

/// Energy over [seconds] (1 Hz). [asleep] says whether a second was asleep.
/// Seconds without heart rate count as resting (no reading, no activity claimed).
EnergyBreakdown energy(
  Iterable<Second> seconds, {
  required BodyProfile profile,
  required double restingHr,
  required double hrMax,
  bool Function(int ts)? asleep,
}) {
  final basalPerSec = bmrKcalPerDay(profile) / 86400;
  final flex = flexHr(restingHr, hrMax);
  var rest = 0.0, active = 0.0;
  var n = 0;
  for (final s in seconds) {
    n++;
    final sleeping = asleep?.call(s.ts) ?? false;
    final restHere = basalPerSec * (sleeping ? kSleepFactor : kAwakeRestFactor);
    rest += restHere;
    final hr = s.hr;
    if (!sleeping && hr != null && hr >= flex) {
      final perSec = keytelKcalPerMin(hr.toDouble(), profile) / 60;
      if (perSec > restHere) active += perSec - restHere;
    }
  }
  return EnergyBreakdown(restingKcal: rest, activeKcal: active, coveredSeconds: n);
}
