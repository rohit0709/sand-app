# Spec: stress while awake (v1)

Status: built 2026-10-18; v3 2026-10-20 (cleaned beats, personal bands from 72 windows). Code: `packages/metrics/lib/src/stress.dart`. Tests: `packages/metrics/test/stress_test.dart`.

## What it measures
Autonomic tension: how much the sympathetic ("fight or flight") side is driving the heart, seen as narrow, regular beat intervals. It is not your feelings: caffeine, heat, digestion, illness and posture raise it as well as pressure.

## Method
1. **Only when still.** Waking time is cut into 5-minute windows. A window is scored only if the wrist is still for 80 % of its seconds (forearm angle changing under 2° per second), heart rate is present for 80 %, the mean heart rate is under 30 % of heart-rate reserve, and it is outside every detected activity. Movement makes wrist heart-rate variability unreadable, which is why Firstbeat (Garmin) also scores stress only at rest.
2. **Clean beats first** (v3). The window's beats go through the same cleaning as HRV (`cleanBeats`: 300–2000 ms, and within max(200 ms, 20 %) of the local median). A window is skipped when under 60 % of its beats survive, or fewer than 120 clean beats remain. Before v3, raw beats were passed in, although OpenStrap's index expects cleaned ones. One misread beat widens the range (MxDMn) and drives the index towards zero.
3. **The score: Baevsky Stress Index**, SI = AMo ÷ (2 · Mo · MxDMn) over the clean intervals, with SAND's own `baevskySi` (50-ms bins; windows whose beat range is under 10 ms are timing resolution and are dropped). Kubios HRV reports the same index.
4. **Levels against your own range** (v3). Baevsky's bands (under 50 calm, 50–150 normal, 150–500 stressed, over 500 high) come from ECG at rest. Wrist pulse timing is noisier, which lowers the index across the board. On the owner's strap, 17–19 October 2026:
   - raw beats: 89 windows, median 10, none above 50;
   - cleaned beats: median 25, 12 of 89 above 50, none above 150.
   Against Baevsky's bands every day therefore read 0 min stressed. Levels are now judged only against your own still windows: calm below your median − 1 robust SD (1.4826 × MAD, log scale), stressed above + 1, high above + 2. They start from 72 windows, about six hours of stillness or a day or two. Until then every window reads "normal", and the screens say how far learning has got ("learning, 30 of 72"), never "0 min stressed".
5. **The day:** minutes at each level, the median index, and stretches of 20 minutes or more of stress (one calmer window inside does not break a stretch), which appear on the timeline.

## Shown
- Sleep tab: "Stress today" (stressed minutes, split by level).
- Its Reading: the waking day as 5-minute blocks, minutes per level, stressed minutes per day over stored days.
- Today's timeline: stress stretches, marked not training.

## Not yet
- ~~Personal bands~~ built 2026-10-19 (stress-v2), from 72 windows and with no population fallback since v3. They are set app-wide from stored days (`StressBands.fromHistory`). Stored days are recomputed on the day-v3 rebuild.
- **Reserve:** stress does not change Reserve yet. Whether it should, and by how much, needs checking against your next-morning levels first (spec 30).
- **Validation:** none against a reference yet. Planned: compare with your own notes (journal: stressful day, caffeine) once logging exists.

## Limits
- WHOOP 4.0 beats carry their record's second, not their own time, which coarsens the beat histogram.

**2026-10-21:** the index is SAND's own implementation of Baevsky's definition (`baevskySi`), replacing OpenStrap's; still windows are gated on the waking base. Comparison: prior-art/stress.md.
