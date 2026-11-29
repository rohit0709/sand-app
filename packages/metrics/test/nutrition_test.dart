import 'package:metrics/metrics.dart';
import 'package:test/test.dart';

void main() {
  test('maintain: the burn, 1.6 g/kg protein, fat 25 %, carbs the rest', () {
    final t = macroTargets(expenditureKcal: 2800, weightKg: 75, goal: NutritionGoal.maintain);
    expect(t.kcal, 2800);
    expect(t.proteinG, closeTo(120, 1e-9));
    expect(t.fatG, closeTo(2800 * 0.25 / 9, 1e-9));
    expect(t.proteinG * 4 + t.fatG * 9 + t.carbG * 4, closeTo(2800, 1e-6));
  });

  test('lose: 0.5 % of body weight a week, more protein', () {
    final t = macroTargets(expenditureKcal: 2800, weightKg: 80, goal: NutritionGoal.lose);
    expect(t.adjustKcal, closeTo(-440, 1)); // 0.4 kg a week
    expect(t.proteinG, closeTo(176, 1e-9));
  });

  test('gain: 10 % above the burn', () {
    final t = macroTargets(expenditureKcal: 3000, weightKg: 75, goal: NutritionGoal.gain);
    expect(t.kcal, closeTo(3300, 1e-9));
  });

  test('fat never falls below 0.6 g/kg, carbs never negative', () {
    final t = macroTargets(expenditureKcal: 1200, weightKg: 100, goal: NutritionGoal.lose);
    expect(t.fatG, greaterThanOrEqualTo(60));
    expect(t.carbG, greaterThanOrEqualTo(0));
  });
}
