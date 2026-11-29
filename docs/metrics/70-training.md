# Spec: training (v1)

Status: built 2026-10-18 (`packages/metrics/lib/src/training.dart`; app: `app/lib/data/training.dart`, `app/lib/screens/training/`). Tests: `packages/metrics/test/training_test.dart`, `app/test/training_test.dart`. Plans: `docs/areas/program-builder.md`, `session-logging.md`, `exercise-library.md`.

## Programs
- A program has a goal, a start, an optional length in weeks, active or paused, and can be a **fixed commitment** (a class or match you attend). Several run at once and share one week.
- A **session** has a sport and a schedule: weekdays (Mon, Thu), times per week (any days), or every N days; an optional time of day.
- An **item** is an exercise from the library or a free item (a drill, a class part), with a target: sets × reps × kg (optional RPE), time, distance, rounds × minutes, or just done; rest seconds.
- **Due:** weekdays on those days; every N days counted from the last time done (or the start); times per week until done that many times this week. Programs past their length or paused are skipped.
- **Progression** (optional per item): what (kg, reps, sets, seconds, metres), step (negative for faster times), every N sessions, only counting sessions where every set was hit, optional deload every Nth session at 60 %. Today's target = base + steps.

## Logging
- **Starting a planned session** fills every set at today's target. Where an item has no weight, last time's numbers fill it.
- **One tap per set** marks it done as it stands; changing a number is a tap on − or +.
- **Rest timer** starts on each ticked set (the item's rest, default 2 minutes); when it ends the phone and the **strap buzz** (OpenStrap `cmdBuzz`, RUN_HAPTICS_PATTERN).
- **Swap** offers exercises with the same movement pattern and a shared primary muscle. Hold a weight for the plates per side (20 kg bar, standard plates) and warm-up sets (bar, then about 40, 60 and 80 %).
- **Finish** asks for session RPE (Foster's 0–10 scale) and notes.
- **Afterwards:** "Log sets, rounds or laps for this" on a detected activity creates the session with that activity's start and end, and labels the activity, so recognition learns from it.

## Measures
| Measure | Definition | Source |
|---|---|---|
| e1RM | kg × (1 + reps/30); the weight itself at 1 rep; none above 12 reps | Epley 1985; accuracy best under 10 reps (LeSuer et al. 1997) |
| PR | a set beating every earlier set on e1RM, or the heaviest at its rep count; a first-ever set is not a PR | |
| Volume | Σ kg × reps of working sets | |
| Sets per muscle | 1 per working set for primary muscles, 0.5 for secondary | Convention; 10 sets a week as a reference (Schoenfeld et al. 2017) |
| Session load | RPE × minutes (AU) | Foster et al. 2001 |
| Heart rate and Load | from the strap for the session's window | spec 30 |

## Library
876 exercises from free-exercise-db (public domain), bundled at `app/assets/data/exercises.json` by `app/tool/build_exercises.py`. Movement pattern and training qualities are assigned by rule and marked so (`assigned: rule`), for review later. "Look it up" opens a web search for form videos.
