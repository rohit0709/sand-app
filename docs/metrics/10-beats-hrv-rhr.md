# Spec: beat cleaning, HRV, resting heart rate (v1)

Status: researched and implemented 2026-10-17 (`packages/metrics`). Validation on the user's own nights pending (needs strap data).

## 1. Prior art reviewed

| Topic | OpenStrap analytics | NOOP | WHOOP / Oura / Garmin (as published) |
|---|---|---|---|
| Beat cleaning | Lipponen & Tarvainen 2019 adaptive classification; spline-correct isolated beats, drop runs; refuses windows whose beat time exceeds wall time by >10 % (duplicated beats) | Range 300–2000 ms, then Malik 20 % deviation from a 5-beat local median; gap-aware differences | WHOOP: proprietary filter |
| Nightly HRV | Median (and mean) of 5-min RMSSD windows, ≥20 clean differences per window | RMSSD pooled over deep-sleep 5-min windows ("WHOOP-style") | WHOOP: dynamic average weighted to the last slow-wave sleep; Oura and Garmin: average of 5-min windows over the whole night |
| Resting HR | Lowest 30-min rolling mean during sleep (coverage-gated) | Lowest 5-min bin of the main sleep | Garmin: lowest 30-min average in 24 h |

## 2. Evidence

- **Definitions:** RMSSD, SDNN, 5-min short-term recordings (Task Force of ESC/NASPE 1996).
- **Wrist PPG at night is valid for RMSSD:** in 536 nights against ECG, WHOOP 4.0 nocturnal RMSSD had CCC 0.94 and MAPE 8.2 %; Oura (5-min windows averaged over the night) 0.97–0.99. The ECG reference was whole-night averages processed in Kubios with automatic beat correction (Lipponen–Tarvainen) (Dial et al. 2025, Physiol Rep, 13 adults).
- **Filter for WHOOP pulse intervals:** a strong 200 ms threshold filter gave the lowest bias and limits of agreement for ln RMSSD against ECG (bias 1.7 ± 1.8 %, LoA ±5.9 %) (Miller et al. 2021, WHOOP 2.0, 15 nights).
- **Artefacts bias HRV:** missed and extra beats distort RMSSD; adaptive correction reduces but does not remove bias as artefacts increase (Lipponen & Tarvainen 2019; Rogers et al. 2021).
- **Which part of the night:** HRV is most reproducible in slow-wave sleep (Herzig et al. 2018, 15 subjects); other work finds N2/SWS/REM all reliable in stable sleep. Locating SWS from a wrist is itself an estimate.
- **Trend tracking:** use ln RMSSD; a 7-day rolling average tracks adaptation far better than single days; changes count only beyond the smallest worthwhile change (Plews et al. 2012, 2013; Buchheit 2014).
- **Resting HR:** "lowest" values are artefact-prone; sustained troughs or averages are more stable (Altini, practitioner view; Garmin uses a 30-min window).

## 3. Our choices

### Beat cleaning (per night, before any HRV)
1. Keep beats in 300–2000 ms (30–200 bpm).
2. Flag a beat when it differs from the median of its ±5 neighbours by more than **max(200 ms, 20 %)**. 200 ms is the filter with the best agreement for WHOOP pulse intervals (Miller 2021); the 20 % arm catches large relative jumps at high heart rates (Malik). Flagged beats are **dropped, never interpolated**, and successive differences are never taken across a dropped beat (gap-aware), because interpolation manufactures smooth beats that lower RMSSD.
3. Per 5-min window, beat coverage = Σ kept RR ÷ window length. A window counts only if coverage is 0.6–1.1 (below: too little signal; above: duplicated beats, a known WHOOP 4.0 record quirk).

Why not Lipponen–Tarvainen as the primary step: it is designed for ECG R-peaks and uses time-varying thresholds tuned on ECG; the only WHOOP-specific evidence favours a fixed 200 ms threshold. We keep L–T as a candidate and compare both on the user's nights (night-to-night stability, fraction of beats kept).

### Nightly HRV
- **Primary:** median of valid 5-min RMSSD windows across the main sleep period (needs ≥ 6 valid windows = 30 min). Median, not mean, so a few noisy windows cannot move it. Matches how the validated devices and the ECG reference summarise the night.
- **Also computed (research):** RMSSD of the windows with the lowest heart rate and lowest motion (a slow-wave-sleep proxy, Herzig 2018). We keep whichever proves more stable night to night on the user's data (lower coefficient of variation on comparable nights).
- Also stored: ln RMSSD, SDNN index (mean of 5-min SDNN), mean NN, number of valid windows, fraction of beats kept → confidence.

### Resting heart rate
- **Primary:** lowest 30-min rolling mean of HR during the main sleep, windows need ≥ 80 % valid seconds.
- **Also stored:** whole-sleep mean HR (what ECG validation references use), lowest 5-min mean.

**Two roles (2026-10-21).** The lowest 30 minutes is the *night's* resting HR (shown on Sleep, used by the morning level against its own baseline). The base of heart-rate reserve for every waking number is different: the **mean sleeping HR, median of the last 7 nights** (`wakingRestingHr`), which reads like awake lying rest. Why and the replay: prior-art/waking-rest.md.

### Baseline and "your normal"
- Trend value: 7-day rolling mean of nightly ln RMSSD (Plews 2013), needs ≥ 3 nights in the week.
- Normal range: mean ± 0.5 SD of nightly ln RMSSD over the last 60 nights (≥ 14 nights), the smallest worthwhile change convention (Plews 2012; Buchheit 2014). Same rule for resting HR on the raw scale.

## 4. Validation plan
1. Unit tests against hand-computed vectors and the Task Force definitions.
2. Cross-check RMSSD/SDNN against NeuroKit2 on the same cleaned intervals (`tools/research`).
3. On the user's nights: fraction of beats kept, number of valid windows, night-to-night CV, and agreement between primary and SWS-proxy HRV.

## References
Task Force ESC/NASPE 1996 (Circulation 93:1043). Dial et al. 2025 (Physiol Rep 13:e70527). Miller et al. 2021 (Sensors, WHOOP 2.0 validation). Lipponen & Tarvainen 2019 (J Med Eng Technol 43:173). Rogers et al. 2021 (Sensors 21:821). Herzig et al. 2018 (Front Physiol 8:1100). Plews et al. 2012 (Eur J Appl Physiol), 2013 (IJSPP). Buchheit 2014 (Front Physiol).
