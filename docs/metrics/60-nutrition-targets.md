# Spec: daily energy and macro targets (v1)

Status: built 2026-10-18 (`packages/metrics/lib/src/nutrition.dart`, shown on the Nutrition tab). Tests: `packages/metrics/test/nutrition_test.dart`.

## Energy out
- **So far today:** the strap's measured energy since midnight of the day you woke on (spec 40, "Which day"; Mifflin–St Jeor resting burn, Keytel 2005 above the flex heart rate).
- **Rest of the day:** resting burn until that day's midnight (none once it has passed), at the awake factor until your projected bedtime and the sleep factor after it.
- So the target starts near your resting burn in the morning and **rises as you move**. A training day earns more food than a rest day, and nothing is guessed in advance.
- **Validation planned:** once food and weight are logged for 2–3 weeks, the change in weight against intake gives the true burn (energy balance, about 7,700 kcal per kg; Hall 2008). That checks the strap's figure.

## Targets by goal
| Goal | Calories | Protein | Source |
|---|---|---|---|
| Lose fat | burn − 0.5 % of body weight per week (≈ 410 kcal/day at 75 kg) | 2.2 g/kg | Helms et al. 2014 (0.5–1 %/week for lifters; 2.3–3.1 g/kg lean mass) |
| Maintain | burn | 1.6 g/kg | Morton et al. 2018 (benefit levels off at about 1.6 g/kg) |
| Build muscle | burn + 10 % | 1.6 g/kg | Iraki et al. 2019 (10–20 % surplus) |

Fat is 25 % of calories, and never under 0.6 g/kg (ACSM 2016: 20–35 %). Carbs are the rest.

## Limits
- The 7,700 kcal per kg rule is approximate; real change depends on body composition.
- Protein targets are per kg of body weight. At high body fat, per kg of lean mass would be better; body composition is not entered yet.
