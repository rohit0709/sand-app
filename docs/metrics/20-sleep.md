# Spec: sleep window, time asleep, efficiency (v1)

Status: researched and implemented 2026-10-17 (`packages/metrics/lib/src/sleep.dart`). Sleep stages are a later, separate spec. Validation on the user's nights pending.

## 1. Question
When did I fall asleep and wake up, how long was I actually asleep, and how continuous was it? The window also defines where nightly HRV and resting HR are measured.

## 2. Prior art
| | Window | Sleep vs wake inside it |
|---|---|---|
| OpenStrap | Simplified van Hees: 5° / 5-min sustained inactivity, longest block, gap-bridged | Same immobility mask; cardio stager for stages |
| NOOP | Gravity-stillness spine with heart rate confirming runs; Cole-Kripke as cross-check | Percentile-band classifier on HR/RMSSD features |

Both rely mainly on motion. Neither uses the published HDCZA threshold rule, and neither trims still-but-awake time with heart rate.

## 3. Evidence
- **HDCZA** (van Hees et al. 2018, Sci Rep 8:12975; PMC6113241): z-angle per 5 s; 5-min rolling median of absolute successive differences; threshold = 10th percentile (noon to noon) × 15; keep blocks > 30 min; merge gaps < 60 min; longest block = sleep period time (SPT) window. Against polysomnography, C-statistic 0.86 (clinic) and 0.83 (healthy); against diaries, SPT 10.9 and 2.9 min longer (men, women; 25,645 nights). Device-orientation invariant, works on gravity orientation alone, so it suits our 1 Hz gravity vector.
- **Sleep vs wake inside SPT** (van Hees et al. 2015, PLoS One; PMC4646630): sleep = sustained inactivity, no change in z-angle larger than 5° for more than 5 min.
- **Heart-rate window** (Perez-Pozuelo et al. 2022, Sci Rep 12:7956; PMC9106748): label minutes below a personal heart-rate quantile Q of the day as sleep; smooth with a 5-min rolling median; keep runs ≥ L; merge gaps < G; refine onset/offset to the nearest period of high heart-rate volatility (rolling 10-min SD ≥ 6 bpm) searched 240 min before to 60 min after. Best full-day parameters by grid search: Q = 0.325, L = 20 min, G = 90 min. Total sleep time 9.8 min longer than diaries; a wrist angle method overestimated far more in the same data. Built to separate quiet time in bed (reading) from sleep.
- **Why not Cole-Kripke / Sadeh:** they need activity counts from raw ~30–100 Hz acceleration; the strap's stored history is a 1 Hz gravity vector, so counts cannot be computed (OpenStrap reaches the same conclusion).

## 4. Our method
1. **Motion window (HDCZA)**, exactly as published, from the 1 Hz gravity vector averaged to 5-s z-angle epochs. The threshold is clamped to 0.13–0.50°, as in the authors' reference implementation (GGIR `R/HASPT.R`).
2. **Heart-rate window** (Perez-Pozuelo), with the full-day parameters Q = 0.325, L = 20, G = 90 and the volatility refinement.
3. **Main sleep = the overlap** of the HDCZA window with the heart-rate window that overlaps it most. Motion catches getting up; heart rate trims lying still awake. If heart rate is missing, HDCZA alone, with lower confidence. If the two disagree badly (overlap < 60 % of the shorter), the night is flagged. **Since sleep-v4:** heart rate trims only when its window covers at least 60 % of the HDCZA window; a shorter heart-rate window (a patchy record, a few low-HR hours inside a long still night) leaves the HDCZA window as it is. On 31 PSG nights (sleep-accel) the unguarded overlap put onset 111 min late on average; guarded, 5 min early (prior-art/sleep-wake.md).
4. **Inside the window:** sleep = sustained inactivity (van Hees 2015). Time asleep, wake after sleep onset (WASO), efficiency = asleep ÷ window.
5. Each night is analysed from noon to noon (local time), as in HDCZA.

Limits: this detects a rest-sleep window and wake from wrist stillness; it is not polysomnography. Wake while lying perfectly still is counted as sleep (the known weakness of all wrist actigraphy, low specificity).

## 5. Validation plan
- Synthetic tests: a still night with low HR is found to within minutes; still-but-awake time with high HR before sleep is trimmed; a 2-h afternoon still period is not chosen over the night.
- On the user's nights: compare onset/wake with what the user remembers (a quick morning check-in), and night-to-night stability.

## References
van Hees et al. 2018 (Sci Rep 8:12975). van Hees et al. 2015 (PLoS One 10:e0142533). Perez-Pozuelo et al. 2022 (Sci Rep 12:7956).
