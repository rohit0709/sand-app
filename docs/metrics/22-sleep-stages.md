# Spec: sleep stages (v2)

Status: **v2 shipped 2026-10-19**: SAND's own stager (`packages/metrics/lib/src/stager.dart`, weights in `stage_weights.dart`, called from `stages.dart`; algorithm `stages-v2`). It replaced v1, OpenStrap's cardio stager, after the PSG benchmark below: leave-one-subject-out κ 0.43 against 0.18, deep 15.0 % of the night against 14.8–14.9 % in the lab.

## Decision: reuse, then measure
Two open projects already stage WHOOP nights:

| Stager | Method | Validation it reports | Can SAND use it? |
|---|---|---|---|
| **OpenStrap `cardioStager`** (analytics, AGPL, pinned `458ba36`) | Per 30-s epoch: heart rate, its within-epoch spread, beat-interval R(k), SDNN, LF/HF, each z-scored against the night itself; stage scores weighted by effect sizes measured on 99 PSG-labelled wrist nights (DREAMT); REM gated by stillness (atonia); cut-offs set so stage shares land in normative ranges on real WHOOP 4.0 nights | Held-out DREAMT (sleep-clinic cohort): four-class κ 0.13; deep 56 % sensitivity, REM 52 % | **Yes**: AGPL like SAND, already a dependency |
| **NOOP `SleepStagerV2`** (Swift) | Z-scored emissions, a deep-sleep heart-rate flatness gate, a sleep-cycle prior and a 4-state Viterbi HMM; motion thresholds relative to the night's own median | PhysioNet sleep-accel (31 healthy adults, PSG): four-class κ ≈ 0.36; deep 15.1 % predicted against 14.8 % true | **Method only**: PolyForm Noncommercial licence, so its code cannot be copied into SAND |

For scale: consumer wrist devices score κ 0.21–0.53 against PSG, and the WHOOP firmware on this band about 0.37 (OpenStrap's survey). κ above 0.6 needs continuous PPG or true beat timestamps, which the WHOOP 4.0 does not record.

**SAND first shipped OpenStrap's stager (v1)**, and ran it through the same benchmark NOOP published (`tool/bench_stages.dart`: PhysioNet sleep-accel, four classes, pooled and per-subject κ, stage shares, per-stage F1). It scored well below NOOP's 0.36 on the same data, so SAND wrote its own (v2, below) and kept whichever measured better: v2.

## v1 benchmark result (2026-10-18)
`tool/bench_stages.dart` on PhysioNet sleep-accel, 30 of 31 subjects (one file was unreadable), 25,828 PSG-scored epochs:

| | OpenStrap cardio stager | NOOP SleepStagerV2 (published, same data) |
|---|---|---|
| Four-class κ, pooled | **0.18** | 0.37 |
| Mean per-subject κ | 0.18 | 0.36 |
| Accuracy | 54 % | – |
| Deep, % of night (true 14.8 %) | **3.8 %** | 15.2 % |
| REM, % of night (true 21.3 %) | 19.1 % | 27.0 % |
| Wake, % of night (true 8.9 %) | 7.6 % | – |
| F1: wake / light / deep / REM | 0.21 / 0.69 / 0.15 / 0.40 | – |

The dataset has no beat intervals, so beat-interval features are silent for both; on a WHOOP night they are live. Even so, OpenStrap's stager misses most deep sleep, so it fell short of the bar set above, and SAND wrote its own (next section).

## v2: SAND's own stager
Written for SAND from published descriptions, not from any other stager's code: Walch et al. 2019 (SLEEP 42(12) zsz180: heart rate, its local variability, motion and time in bed predict stages) and NOOP's published SleepStagerV2 description (night-relative emissions, a deep heart-rate flatness signal, a sleep-cycle prior, a sticky four-state Viterbi HMM, wake → deep and wake → REM forbidden). NOOP's code (PolyForm Noncommercial) was not read.

**Inputs:** per-second heart rate (from beat intervals when the strap gives beats but no rate) and the gravity vector, exactly what a WHOOP 4.0 or 5.0 records. Beat-interval HRV is not used: no PSG dataset with wrist beat intervals is available to fit it, and an unfitted weight would be a guess.

**Per 30-s epoch, 14 features, all relative to the night itself** (robust z-scores: median and IQR of that night), so a higher resting heart rate, a quieter accelerometer (WHOOP 5.0 is about 4× less noisy than 4.0) or a watch read the same; the unit tests check both invariances exactly:
- heart rate: the epoch, smoothed over ~5 min, against its own 20-min surroundings, its variability over 5 and 10 min (flat = deep-like), and its change from the last 5 min to the next;
- movement: summed change of the gravity vector, in the epoch and over ~5 min, against the night's own floor; time since the last and until the next real movement;
- time since the span began (and its square): REM grows and deep fades across the night;
- two interactions a linear model cannot form: low and flat heart rate (deep), and a still body with locally raised heart rate (REM).

**Model:** multinomial logistic regression (L2) gives each epoch's stage probabilities. A four-state HMM turns them into a hypnogram: emissions are probability over training share, transitions are counted from the training nights' hypnograms (wake → deep and wake → REM set to zero, AASM), and Viterbi finds the most likely sequence. A per-stage bias is then calibrated **on the training nights only** so their decoded shares match their PSG shares; without it the HMM over-calls the rarer stages (deep 24.9 %).

**Fitted, so scored leave-one-subject-out.** Every subject is staged by a model fitted on the other 29; the shipped weights are fitted on all 30. Regenerate with:

```
cd packages/metrics
dart run tool/fit_stages.dart <sleep-accel folder> [--cache <dir outside the repo>] [--exclude 7749105] [--write]
```

`--write` regenerates `lib/src/stage_weights.dart`; the fit is deterministic (two runs, identical output). `tool/bench_stages.dart` scores the shipped weights (in-sample) or, with `--openstrap`, v1.

### Result (2026-10-19, PhysioNet sleep-accel, 30 subjects, 25,828 PSG-scored epochs)

| | v1 OpenStrap | **v2 SAND, leave-one-subject-out** | v2, same 29 subjects as v1 | v2 shipped weights, in-sample | NOOP V2 (published) |
|---|---|---|---|---|---|
| Four-class κ, pooled | 0.18 | **0.43** (0.426) | 0.44 | 0.45 | 0.37 |
| Mean per-subject κ | 0.18 | **0.42** (median 0.44, range 0.11–0.68) | 0.43 | 0.44 | 0.36 |
| Accuracy | 54 % | **64.5 %** | 65.6 % | 66.0 % | – |
| Deep, % of night (PSG 14.9 %) | 3.8 % | **15.0 %** | 14.5 % | 14.9 % | 15.2 % |
| REM, % of night (PSG 21.2 %) | 19.0 % | 20.1 % | 20.2 % | 20.3 % | 27.0 % |
| Wake, % of night (PSG 9.3 %) | 7.8 % | 8.9 % | 8.8 % | 9.3 % | – |
| Light, % of night (PSG 54.6 %) | 69.4 % | 55.9 % | 56.5 % | 55.5 % | – |
| F1 wake / light / deep / REM | 0.21 / 0.69 / 0.15 / 0.39 | 0.44 / 0.73 / 0.58 / 0.55 | 0.46 / 0.74 / 0.60 / 0.56 | – | – |

v1 abstains on subject 7749105 (heart rate on only 16 % of its seconds), so it scores 29 subjects (24,883 epochs); the "same 29" column is v2 on exactly those.

Per stage, v2 leave-one-subject-out (pooled), precision / recall: wake 0.45 / 0.43, light 0.73 / 0.73, deep 0.58 / 0.59, REM 0.55 / 0.55. Deep share per subject: bias +0.2 percentage points, mean absolute error 7.2 pp, SD 9.4 pp.

Confusion, v2 leave-one-subject-out (rows PSG, columns predicted):

| | wake | light | deep | REM |
|---|---|---|---|---|
| wake | 1010 | 691 | 104 | 530 |
| light | 795 | 10459 | 1193 | 1815 |
| deep | 88 | 1236 | 2093 | 160 |
| REM | 353 | 1972 | 228 | 3101 |

For comparison, v1 on its 29 subjects: wake 441 / 1412 / 7 / 270; light 390 / 10777 / 503 / 2203; deep 89 / 2848 / 315 / 192; REM 1077 / 2356 / 14 / 1989.

### How far to trust it
- **Held out, but one dataset.** Leave-one-subject-out stops a night being scored by weights that saw it, but all 30 nights come from one lab, healthy adults, and an Apple Watch, not a WHOOP. The design was checked against the held-out score twice (the features as written: κ 0.39 with deep over-called at 24.9 %; then the training-fold share calibration: 0.43); nothing else was tuned on it, but that is still a small amount of selection on these 30 subjects.
- **Nightly deep is uncertain for one person.** Shares are right on average (bias 0.2 pp) but a single night's deep is off by about 7 pp on average (SD 9 pp). One subject (3.6 % deep in the lab) was given 15.7 %: the share calibration pulls nights towards the training average. Trends over many nights are more trustworthy than one night.
- **Wake is the weakest stage** (F1 0.44), mostly quiet wake read as light or REM. In the app this matters less: SAND's sleep detector, which you confirmed, decides wake, and a stager "wake" inside sleep becomes light.
- **Time in bed.** The benchmark span starts at lights-off; in the app it starts at the detected sleep onset, usually 10–30 min later, which moves the time-of-night features slightly.
- **WHOOP 5.0:** the features are night-relative and the tests check accelerometer-scale invariance, but this has not yet been measured on a WHOOP 5.0 night. Next: a second tester's WHOOP 5.0 nights against WHOOP's own stages (plausibility, not PSG), and your own nights against your WHOOP history (validation plan, item 2).

## How SAND uses it
- SAND's own detector decides **sleep vs awake**: you confirmed its times, and every screen's time asleep must agree. Epochs inside its wake bouts are awake; a stager "wake" inside sleep becomes light sleep.
- The stager splits sleep into **light, deep and REM**. Stored per night as one letter per 30-s epoch (`stages` in the night's payload, algorithm `stages-v2`; nights staged by v1 are recomputed).
- Shown as a hypnogram and the minutes and shares of each stage, always labelled an estimate.

## Validation plan
1. **PSG benchmark** (above): done; v2 passes (κ 0.43 held out, deep share on target).
2. **Your own nights against your WHOOP history:** over 804 nights (3 h or more asleep), WHOOP put your deep sleep at 21 % of sleep (middle half 16.5–25.6 %), REM at 27.9 % (23.4–33.0 %), light at 49.6 % (43.2–56.2 %). WHOOP's own staging is itself an estimate (κ about 0.37), so this is a range to land in, not a truth. Over the coming weeks, SAND's shares should fall in the same range. This checks plausibility, not accuracy per epoch.
3. **Personalisation:** not in v2. Any per-user adjustment must be checked against held-out nights first, as above.

## Limits
- No EEG: stages are inferred from heart and movement. Deep and REM are the least certain.
- WHOOP 4.0 beats carry their record's second, not their own time, which limits beat-interval features; v2 uses none (no PSG data to fit them on).
