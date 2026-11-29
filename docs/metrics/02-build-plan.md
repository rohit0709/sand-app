# Metrics build plan

Status: started 2026-10-17. Rule: `00-process.md` (question → definition → literature → candidates → prototype → validate → spec → build). OpenStrap and NOOP are reviewed as prior art, never copied blindly: every formula is checked against its primary source, and where they disagree or a better-supported method exists, we choose on evidence.

## Order (each family depends on the ones above it)

| # | Family | Metrics | Depends on |
|---|---|---|---|
| 0 | **Data capture** | Strap history download (1 Hz records, ~14 days on the strap), raw archive, live samples | — |
| 1 | **Beat cleaning** | RR artefact detection and correction, signal-quality / coverage | 0 |
| 2 | **Heart** | Resting HR, HRV (RMSSD, ln RMSSD, SDNN), personal baselines, smallest worthwhile change | 1 |
| 3 | **Sleep** | Sleep window, time asleep, efficiency, wake after sleep onset, regularity; stages as estimates | 0, 2 |
| 4 | **Breathing** | Respiratory rate during sleep (from RR) | 1, 3 |
| 5 | **Load** | HR-based load (TRIMP family), session RPE load, combined strain, fitness/fatigue | 2 |
| 6 | **Recovery** | Morning recovery from HRV, RHR, breathing, sleep, recent load | 2–5 |
| 7 | **Reserve** | The day-line forecast (`01-core-four.md`) | 6 |

## For every metric, the spec records
- What OpenStrap does (file, method, citation) and what NOOP does.
- What the primary literature says; where the two apps differ from it or from each other.
- Our choice and why; parameters; known limits on a wrist PPG strap at 1 Hz.
- Validation: reference implementation (e.g. NeuroKit2 / published test vectors), WHOOP export comparison where a comparable WHOOP number exists, and behaviour on the user's own data.

## Where code lives
- `packages/metrics/` — pure Dart, one file per metric family, each function cites its source in its doc comment, unit tests with hand-checked and reference vectors.
- `tools/research/` — Python notebooks used to prototype and cross-check against reference libraries on real captured data.
