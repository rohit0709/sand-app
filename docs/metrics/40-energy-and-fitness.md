# Spec: calories, steps, zones and fitness (v1)

Status: built 2026-10-18 (`packages/metrics/lib/src/energy.dart`, `fitness.dart`; phone data via `app/lib/devices/phone_motion.dart`). Tests: `packages/metrics/test/energy_fitness_test.dart`.

## Steps, distance, floors
- Source: the iPhone's motion coprocessor (CoreMotion `CMPedometer`), since local midnight. The WHOOP 4.0 records its accelerometer once per second, far too coarsely to count steps (walking cadence is about 2 steps per second), so the strap is not used for steps.
- Needs the Motion & Fitness permission. Counts only when the phone is carried.
- **Which day (day-v7, 2026-11-03).** Steps and calories belong to the calendar day you woke on, midnight to midnight. Up past midnight, Today keeps that day's total; the hours after midnight belong to the next wake's day, so nothing is counted twice or lost. Before day-v7 the window started at the midnight before the *next* sleep, so a day ending at 03:00 kept only 3 hours (the owner's stored days: 36–4,121 kcal, steps 0–44 on four of seven days). Steps stored before day-v7 are not kept when a day is rebuilt after the phone has dropped them (7 days): unknown, not too few.

## Calories
- **Method: FLEX-HR** (Spurr et al. 1988; Ceesay et al. 1989). Heart rate tracks energy use well during exercise but poorly at rest, so:
  - below the flex heart rate: resting energy;
  - above it: a heart-rate equation.
- **Resting energy:** Mifflin–St Jeor (1990).
  - BMR = 10 W + 6.25 H − 5 A + 5 (men) or − 161 (women).
  - The Academy of Nutrition and Dietetics review (Frankenfield et al. 2005) found it the most accurate common equation for healthy adults.
  - Awake and sitting or standing: × 1.3 (Ainsworth Compendium, 1.0–1.5 MET).
  - Asleep: × 0.95 (sleeping metabolic rate is about 5 % below basal).
- **Active energy:** Keytel et al. 2005 (J Sports Sci 23:289), the sex-specific equation without VO₂max, in kJ/min:
  - men: −55.0969 + 0.6309 HR + 0.1988 W + 0.2017 A;
  - women: −20.4022 + 0.4472 HR − 0.1263 W + 0.074 A.
  - Only the part above the resting rate counts as active.
- **Flex heart rate (2026-10-21):** 40 % of heart-rate reserve above the waking base (mean sleeping HR, 7-night median). It was 30 % over the sleep trough, which priced ordinary pottering with an exercise equation. 40 % is the start of moderate intensity and sits just above the lowest intensity Keytel fitted. Comparison with OpenStrap, NOOP and the %HRR ≈ %VO₂R method: prior-art/calories.md.
- **Time without strap data** counts as resting: no reading, no activity claimed.
- **Needs** sex, birth year, height and weight (You → Your body).
- **Checked against your WHOOP history:**
  - WHOOP's workout calories are almost perfectly linear in average heart rate (R² 0.95, 703 workouts), with a steeper slope (0.82 vs Keytel's 0.63 kJ/min per bpm).
  - WHOOP uses its own model. Neither is ground truth without a lab measurement, so SAND uses the published equation and says so.
  - Your WHOOP days: median 2300 kcal (10–90 %: 1680–3160).

## Heart-rate zones and active minutes
- **Zones by % of heart-rate reserve** (Karvonen), with ACSM intensity bands (Guidelines, 11th ed.):

  | Zone | Intensity | % of reserve |
  |---|---|---|
  | 1 | very light | < 30 |
  | 2 | light | 30–39 |
  | 3 | moderate | 40–59 |
  | 4 | vigorous | 60–89 |
  | 5 | near maximal | ≥ 90 |

- **Active minutes:** WHO 2020 guidelines (Bull et al. 2020). Moderate minutes count once and vigorous minutes twice, toward 150–300 moderate-equivalent minutes a week. Minutes inside every detected activity count, walks included (changed 2026-10-19; before, only training activities counted); commutes and raised heart rate at rest never do. Training load stays training-only.

## VO₂max estimate
- Uth et al. 2004 (Eur J Appl Physiol 91:111): VO₂max ≈ 15.3 × HR max ÷ HR rest, in ml/kg/min.
- HR max = 202 (from your workouts). HR rest = median resting HR of the last 14 nights; needs 5 nights.
- Validated in trained men, with about ±10–15 % individual error. It is labelled an estimate and is not a substitute for a lab or field test.

## Load over weeks (built, shown once daily loads are stored)
- **Acute and chronic load:** exponentially weighted daily Load, over 7 and 28 days (Williams et al. 2017, λ = 2/(N+1)). Shown as "this week vs your usual", not as injury risk: its injury-prediction claims are disputed (Impellizzeri et al. 2020).
- **Foster 1998:** monotony = mean ÷ SD of daily load over 7 days; training strain = weekly load × monotony.

## Not available from this strap
- Blood oxygen and skin temperature: the WHOOP 4.0 gives no calibrated values.
- Body composition: no sensor for it.

**VO₂max update (2026-10-21):** factor 14.5 for women (Uth et al. 2005), rest = waking base, max = the person's own. Comparison and next method: prior-art/vo2max.md.
