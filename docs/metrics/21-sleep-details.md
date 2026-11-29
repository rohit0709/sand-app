# Spec: sleep details, regularity, breathing rate, need and debt (v1)

Status: implemented 2026-10-17 (`packages/metrics/lib/src/sleep.dart`, `sleep_details.dart`). Builds on `20-sleep.md`. Validation on the user's nights pending.

## Published methods, implemented in SAND (OpenStrap's versions replaced 2026-10-21)
| Measure | SAND function | Basis |
|---|---|---|
| Sleep Regularity Index | `sleepRegularityIndex` | Phillips et al. 2017 (Sci Rep 7:3216): probability of being in the same state 24 h apart, −100…100; needs ≥ 7 days |
| Night–day heart-rate dip | `heartRateDip` (`breathing.dart`) | (day mean − night mean) / day mean; ≥ 10 % "dipper", the convention borrowed from blood-pressure dipping |
| Breathing rate in sleep | `nightBreathRate` (`breathing.dart`) | Respiratory sinus arrhythmia: the beat series oscillates at the breathing rate. Lomb–Scargle spectrum on uneven beat times (Lomb 1976; Scargle 1982), 6–30 /min, per 5-min window, the peak refined to a tenth of the 0.3 /min grid (breath-v3: on the grid alone, nights moved in 0.3 /min steps and a 7-night spread could be 0.2 /min); a window counts when its peak holds ≥ 10 % of the band's power and its beats resolve 24 /min (DeBoer et al. 1984); the night = median of ≥ 6 windows; confidence = share of windows within 2 /min of it. Review: Charlton et al. 2016 (Physiol Meas 37:610). Comparison: prior-art/breathing.md |

Beat times for the breathing spectrum: within a contiguous run, each beat = previous beat + its interval; at every gap the clock re-anchors to the record's second (`beatSeries`).

## Our own (reasons stated)
| Measure | Rule | Why |
|---|---|---|
| Awakenings | Wake bouts inside the window lasting ≥ 2 min | Shorter breaks in stillness are repositioning. The 2-min threshold is our choice; reported with the longest awakening |
| Time still before sleep | Motion onset → heart-rate-confirmed onset | A latency estimate only possible because we fuse both windows; null without heart rate |
| Midpoint, bedtime/wake spread | Midpoint of the window; SD of bedtime and wake time over the nights shown | Simple, interpretable timing measures |
| Naps | Daytime minutes where heart rate is below the personal quantile **and** the wrist is still, 20–180 min, ≥ 1 h from the night | Perez-Pozuelo 2022 label naps as heart-rate sleep outside the main window; adding stillness removes quiet sitting |
| Sleep need | 75th percentile of time asleep on free nights (weekend nights by default; ≥ 7 needed), kept inside 6–10 h | OpenStrap uses the same p75-of-free-nights rule for "sleep when unconstrained". OpenStrap's other need formula adds a flat 45 min × strain/21 with no source; we leave strain out until there is evidence for its size |
| Sleep debt | Net shortfall against need over the nights of the last 7 calendar days (surplus repays), floored at 0; a missing night counts as neither shortfall nor surplus, and a cut-short night (`partial`) is left out of need and debt (S3, 2026-10-31) | Chronic short sleep accumulates real deficits (Van Dongen et al. 2003, Sleep 26:117) |
| Tonight's need | Need + debt ÷ 7, the repay at most 1 h; never over 10 h | Repay over about a week instead of an unrealistic single night |
| Sleep performance | Time asleep ÷ need, capped at 100 % | |

## Not built yet
- **Sleep stages.** OpenStrap's transparent stager, measured by OpenStrap on 49 held-out lab-scored wrist nights (DREAMT), reaches kappa 0.13 (deep: 11 % of calls right; REM: 22 %). That is too weak to show as fact. Stages need their own research step: what is achievable from 1 Hz heart rate, beat intervals and gravity, ideally validated on public lab data.
- Blood oxygen and skin temperature: the WHOOP 4.0 provides no calibrated values.

## Tests (synthetic day)
One awakening of 10 min counted; ~60 min of still reading before sleep estimated; the afternoon nap found and nothing else; dip > 30 % for a 51 vs ~85 bpm night/day; 15 breaths/min recovered within ±1 from breathing-modulated beats; identical nights give SRI 100; alternating 2-h shifts lower it; need and debt computed exactly on a constructed fortnight.

## Tonight (2026-10-20)
One plan gives every bedtime in the app (`TonightPlan`, `app/lib/data/tonight.dart`). It is used by the Sleep tab's Tonight card, the Sleep need Reading, and Today's sentence and timeline.

- **Need** = your usual need (75th percentile of free nights, above) + a seventh of the 7-night debt + the Reserve model's extra sleep for today's Load (`extraSleepTonight`, spec 30: the sleep that brings tomorrow's forecast back to your usual morning, at most 1 h) − today's naps.
  - A nap pays back only the debt and Load parts, never the usual need. Whether naps should count in full is unvalidated; this is the conservative reading.
- **Asleep by** = your usual wake (median of recent nights) − need ÷ your mean efficiency (time awake in the night, clamped 75–100 %).
- **In bed by** = asleep by − your usual time to fall asleep. That is the median of the still time before sleep onset (`stillBefore`), clamped to 5–45 min, or 15 min before there is any.
- **Wind down** 30 minutes before that, the usual sleep-hygiene advice.
- **Tomorrow:** the Reserve model's forecast for tomorrow morning, raised by its points per hour of sleep for the Load extra you sleep, but never above your usual morning.
- **Before the usual need is learned** (7 free nights), the plan uses 8 h, the middle of the 7–9 h the AASM and Sleep Research Society recommend for adults (Watson et al. 2015, Sleep 38:843). Debt is counted against that 8 h too, as the net shortfall over the last 7 calendar days. The screens say "a default 8 h" until your own need replaces it.
- **Usual wake** is the median wake time of the last 30 nights; with an even count, the mean of the middle two. It works from the first night.

## Plausible need (2026-10-31, S8)
On 31 Oct 2026 Today said "14 h 12 m of sleep, in bed by 17:17". The need came from three free nights (5.78, 6.94 and 10.35 h): their 75th percentile is the 10.35 h recovery night after the strap ran flat, and a seventh of the 8 h of debt against it added more than an hour. Four rules now keep the need and the bedtime plausible (`sleepNeed`, `TonightPlan`; tests `sleep_details_test.dart` and `app/test/tonight_test.dart` with those exact nights):

| Rule | Value | Why |
|---|---|---|
| Free nights before your own need replaces 8 h (`kMinFreeNights`) | 7 | With 3–6 nights the 75th percentile is the highest or second-highest night, so one recovery night sets the need. Seven is about a month of weekends; the p75 is then the 6th of 7 and one outlier moves it by a single rank. Our choice; to back-test once the owner has 7 free nights. |
| Learned need kept inside (`kMinNeedSeconds`, `kMaxNeedSeconds`) | 6–10 h | The National Sleep Foundation's "may be appropriate" range for adults (Hirshkowitz et al. 2015, Sleep Health 1:40). Outside it a need is more likely a measurement artefact than a person. |
| Debt repaid in one night (`kMaxRepaySeconds`) | at most 1 h | After a week of restriction, recovery sleep runs about 1–2 h over baseline on the first night and less after (Banks et al. 2010, Sleep 33:1013). More than an hour would only put the bedtime out of reach. Applies to the default 8 h as well. |
| Tonight's need in all (usual + repay + Load extra − naps) | never over 10 h | The same upper bound. |
| In bed by | never before now + 1 h | When the plan's time is past or within the hour, `TonightPlan.late` is true and `inBedBy` is now + 1 h; screens say "Sleep as soon as you can" with the need, no clock time (design spec data-gaps §3.2). Plans built by hand (tests) are never moved. |

With these rules the 31 Oct case gives the 8 h default (3 of 7 free nights), about 8 h 8 m plus the Load extra, and an evening bedtime. Status: **Estimate** (the constants are cited ranges and our choice of 7, not fitted).

