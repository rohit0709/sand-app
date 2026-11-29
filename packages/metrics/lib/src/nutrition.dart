import 'dart:math' as math;

// Daily energy and macro targets. Spec: docs/metrics/60-nutrition-targets.md.

enum NutritionGoal {
  lose('Lose fat'),
  maintain('Maintain'),
  gain('Build muscle');

  const NutritionGoal(this.title);
  final String title;
}

class MacroTargets {
  const MacroTargets({required this.kcal, required this.proteinG, required this.fatG, required this.carbG, required this.adjustKcal});
  final double kcal;
  final double proteinG;
  final double fatG;
  final double carbG;

  /// Calories added to (positive) or taken from (negative) the day's burn.
  final double adjustKcal;
}

/// Energy in one kilogram of body-weight change, the usual rule of thumb
/// (it varies with body composition; Hall 2008).
const double kKcalPerKg = 7700;

/// Targets for a day that burns [expenditureKcal], for a body of [weightKg].
///
/// - Lose: 0.5 % of body weight a week (Helms et al. 2014 advise 0.5–1 % for
///   lifters, to keep muscle), protein 2.2 g/kg (Helms 2014: 2.3–3.1 g/kg of
///   lean mass when cutting).
/// - Maintain: the day's burn, protein 1.6 g/kg (Morton et al. 2018: gains
///   from protein level off around 1.6 g/kg).
/// - Gain: 10 % above the burn (Iraki et al. 2019: 10–20 % for lean gains),
///   protein 1.6 g/kg.
/// - Fat 25 % of energy and at least 0.6 g/kg (ACSM 2016: 20–35 %); carbs
///   the rest.
MacroTargets macroTargets({required double expenditureKcal, required double weightKg, required NutritionGoal goal}) {
  final adjust = switch (goal) {
    NutritionGoal.lose => -weightKg * 0.005 * kKcalPerKg / 7,
    NutritionGoal.maintain => 0.0,
    NutritionGoal.gain => expenditureKcal * 0.10,
  };
  final kcal = expenditureKcal + adjust;
  final protein = weightKg * (goal == NutritionGoal.lose ? 2.2 : 1.6);
  final fat = math.max(0.6 * weightKg, 0.25 * kcal / 9);
  final carbs = math.max(0.0, (kcal - protein * 4 - fat * 9) / 4);
  return MacroTargets(kcal: kcal, proteinG: protein, fatG: fat, carbG: carbs, adjustKcal: adjust);
}
