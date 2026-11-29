# Spec: a BJJ class's number to beat, and its effort default (v1)

Status: decided 2026-10-22 (Opus, Science), for the BJJ live session (feature, [design](../design/bjj-session.md) §3.6, §9, §10). Code: `packages/metrics/lib/src/bjj.dart`. Tests: `packages/metrics/test/bjj_test.dart`.

**Confidence: Unvalidated (descriptive).**
- These numbers summarise the class you just had against your own past classes. They do not predict anything and are not checked against an outside standard.
- The heart-rate measures underneath are the existing ones of [80-performance-and-plan.md](80-performance-and-plan.md) §7 (`bjjRounds`), reused unchanged.
- The thresholds below are SAND's choices and say so.

## Questions
1. **Number to beat:** before round 1, what one number should I chase today to get fitter, and did I beat it?
2. **Class effort default:** after class, what is a sensible starting value for "How hard was the class?", so I confirm rather than think?

## Inputs
- **Rounds come only from SAND's round timer.** Each round's `start` and `end` (epoch s) are the timer's, so they are exact. No round is guessed from heart rate here (that is B07).
- A round with `status: sat_out` is **excluded everywhere**: from the rounds rolled, from heart rate in rounds, from the drop after a round, and from the class effort. The time spent sitting out is rest.
  - A sat-out round is not a round "in the way" of the drop after the round before it: you rest through it, so the minute after the earlier round is still a minute of recovery.
- **The plan:** `roundsPlan` = `{count, roundSec, restSec}`. An open count (`count: null`, "until you stop") is passed as `planned = 0`.
- Each class is summarised as `BjjClassSummary {planned, rolled, roundSec, restSec, hr}`, where `hr` is `bjjRounds(seconds, rolled rounds)`. `bjjClassSummary(...)` builds it from the timer's rounds and drops sat-out rounds.

## 1. The three goals
| Goal | Today's value | Better is | Shown as |
|---|---|---|---|
| `drop` | `hr.dropAfter`: the median fall in heart rate over the minute after a round (80 §7, Cole et al. 1999, N Engl J Med 341:1351) | higher | "Drop 27 bpm in the minute after" |
| `hr` | `hr.meanHr`: the mean heart rate in rounds of 3 minutes or longer (80 §7) | lower | "Average 152 bpm on 6 × 5:00" |
| `rounds` | rounds rolled (not sat out) | more | "Roll all 6 rounds" |

- **Why these:** a faster fall in heart rate after effort reflects quicker parasympathetic reactivation and tracks aerobic fitness (Cole 1999 for 60 s recovery; Daanen et al. 2012, Int J Sports Physiol Perform 7:251, review of heart-rate recovery as a training marker). A lower heart rate for the same work is the classic sign of a fitter heart. Rounds rolled is the plain one: show up and don't sit out.
- **Why `hr` only on the same plan:** heart rate in rounds depends on the round's length and the rest before it (shorter rests leave heart rate higher going in). So a class counts as **comparable** for `hr` only when its round length is within ±30 s of today's and its rest within ±15 s. The windows are one step on the setup wheels for the round (the shortest steps are 1:00) and about one step for the rest (0:15), so "6 × 5:00, 1:00" and "6 × 5:00, 1:15" compare, and "6 × 5:00, 1:30" does not.
- `drop` and `rounds` (open count) use any past class. The drop is measured over the first rest minute and only after a round with at least 65 s clear behind it, so the plan affects it less. **Limit:** a rest under 65 s gives no drop at all (`dropAfter` null), so with short rests the `drop` goal shows no value; the setup should not offer it then.

## 2. Targets
- **The target is the median of the last 4 classes that have a value** for that goal (comparable classes only for `hr`). `past` is newest last.
- **With fewer than 4, no target:** the setup reads "First classes: we're learning your numbers".
- **Why 4:**
  - it is the window `fitterOver` already uses for its start and end medians (80 §7), so the number to beat and the "Fitter" line speak about the same span;
  - a median of 4 ignores one odd class (a sick day, a smashed round with a heavy partner) where a mean or the last class would not;
  - at the owner's 2 to 3 classes a week it is the last 1½ to 2 weeks, recent enough to move as you get fitter.
- **`rounds` is the exception:**
  - with a planned count, the target is **the plan itself** (`planned`): you set it on the wheels, so it is the number to beat. No history is needed.
  - with an open count (`planned = 0`), the target is the median rounds rolled in the last 4 classes that rolled any, with the same "fewer than 4" rule.
- The target is shown rounded to a whole bpm or a whole round, and that rounded number is the one compared (§3).

## 3. Met
- `drop` is met when today's value ≥ target; `hr` when today's value ≤ target; `rounds` when rolled ≥ target (the plan).
- **Both are compared as the whole numbers shown** (`round()` on each). Otherwise "27 to beat" with a measured 26.6 would show "27" and still say not beaten.
- **No value or no target → no verdict** (`null`): the tile shows the target only, or nothing.
- **No margin.** This is a goal to chase, not a claim that you changed. Because the target is your own recent median, you beat it on about half of ordinary classes, and that is the point: it is reachable, and it moves up as you do. Ties count as beaten.
  - The claim "you got fitter" keeps its margin: `fitterOver` needs both measures to move by more than the session-to-session spread (median absolute deviation). The summary never says "fitter" from one beaten goal.
  - **Limit:** day-to-day noise is a few bpm for both measures, so one beaten or missed target means little. Read it over weeks.

## 4. Class effort default
The starting value of "How hard was the class?" (0–10, Foster's session-RPE scale, Foster et al. 2001, J Strength Cond Res 15:109).

- **Formula:** a time-weighted mean over the class:
  `effort = round( (Σ round_seconds × round_effort + before_seconds × 3) / (Σ round_seconds + before_seconds) )`, limited to 0–10.
  - **Rounds** use their logged effort (Easy 4, Hard 7, All out 9 from the lock screen; 0–10 in the app).
  - A round with no effort uses the **median of the logged ones**; if none were logged, **7** ("Hard": a live roll is close to maximal work, and the feature doc's middle lock-screen answer).
  - **Before-rounds time** (warm-up and drilling, from the session start to `roundsStart`) uses a **fixed 3** ("moderate" on the CR-10 scale). Warm-ups and technique drilling are steady, conversational work, well below live rounds; 3 is the scale's verbal anchor for that. It is SAND's choice, not fitted (there are no logged classes yet).
  - **Rests between rounds** are left out of both sums: they belong to the rounds block, and counting them at a low effort would pull the default down for long rests that the person does not feel as easy work.
  - Sat-out rounds are left out (they are rest).
  - With no rounds and no time before them, the default is the round fallback (7).
- **Sensitivity to the fixed 3:** the default moves by the before-rounds share of the time for each point. In the owner's usual class (about 30 min before rounds and 6 × 5:00 of rounds at 7) the share is 0.5, so the default is 5 with 3, 5 with 2 (4.5 rounds up), and 6 with 4. A ±1 change moves it by at most one step.
- **Limit:** a session RPE is a whole-class judgement, often weighted towards the hardest part, so a time-weighted mean can sit a point below what people say. That is why it is **only a starting value**: the row is one tap to correct.
- **Session load stays the owner's confirmed RPE × minutes** (`sessionCost`, 80 §1 and 70). The default never enters Load unless it is confirmed.
- The setup row runs 4–10 (design §9); the app clamps the default into that row.

## Code
- `enum BjjGoal { drop, hr, rounds }`
- `class BjjClassSummary { int planned, rolled; int roundSec, restSec; RoundsSummary hr; }`
- `BjjClassSummary bjjClassSummary({seconds, rounds, planned, roundSec, restSec})`: drops sat-out rounds, counts rolled, runs `bjjRounds`.
- `double? goalTarget(BjjGoal g, BjjClassSummary today, List<BjjClassSummary> past)`
- `double? goalValue(BjjGoal g, BjjClassSummary today)`
- `bool? goalMet(BjjGoal g, double? value, double? target)`
- `int classEffortDefault({required List<({int seconds, int? effort})> rounds, required int beforeRoundsSec})`: callers pass rolled rounds only.

## Not yet
- Validation: once there are 8 or more timed classes, check that the drop and heart rate in rounds are stable across classes with nothing changed (test-retest) and that the effort default lands within one point of the confirmed RPE on most classes; refit the fixed 3 if it does not.
