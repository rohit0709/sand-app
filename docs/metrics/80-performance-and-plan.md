# Spec: performance and the plan (v1)

Status: decided 2026-10-20 (Opus), for the October redesign ([docs/design/redesign-2026-10.md](../design/redesign-2026-10.md)). Each measure says where it is computed. Pure functions live in `packages/metrics/lib/src/performance.dart` and have unit tests in `packages/metrics/test/performance_test.dart`.

**These are descriptive measures:**
- they summarise what was logged or measured;
- they do not predict;
- none is validated against an outside standard;
- where a published convention exists it is cited, and the thresholds that are SAND's own choice say so.

## 1. A session's cost
- **Cost = `loadPoints(impulse(seconds, restingHr: r))`** over the strap seconds from the session's start to its end, where r is the person's resting heart rate.
  - r is the median `rhr` of the last 14 stored nights.
  - With no nights, use 60, the value `TankToday` already uses before a baseline exists.
- **Null** when fewer than 60 seconds carry heart rate.
- This replaces the fixed `restingHr: 55` in `SessionSummaryScreen`, so a session's cost matches the Load the day already counts for the same minutes.
- **Code:** `sessionCost(AppDatabase db, TrainingSessionRow s)` in `app/lib/data/training.dart`.

## 2. Usual cost of a planned session
- The median cost (§1) of the last 5 finished sessions with the same `plannedId` that have a cost.
- With fewer than 2 of those, fall back to the last 5 finished sessions of the same sport with a cost.
- With fewer than 2 again, null: the Next card and the plan show no cost bar.
- Shown rounded to whole points with "~" ("~6").
- **Code:** `usualCost` in `app/lib/data/plan_cost.dart`.

## 3. Room
Today's room is the existing `TankToday.loadRoom` (docs/metrics/30 §4). Nothing new.

## 4. Hard days
- **A finished day is hard** when its Load is at or above the 75th percentile of the person's day Loads over the 28 days before it. It needs at least 14 recorded days in those 28; otherwise no day is called hard and the hard-day lines are hidden.
  - The threshold is SAND's convention, chosen so about one day in four is hard for anyone. It is not a physiological cut-off.
- **A planned day is hard** when the sum of its planned sessions' usual costs (§2), plus the median non-training Load of the last 28 days, reaches the same threshold. Non-training Load is a day's `load − trainingLoad`.
- **Usual hard days per week:** the mean count over the last 4 complete weeks that each have at least 5 recorded days. It needs 2 such weeks.
- **Code:** `hardThreshold`, `isHardDay` and `usualHardDays` in `app/lib/data/plan_cost.dart`.

## 5. This week's planned Load
- **For finished days and today so far:** recorded Load.
- **For each day still to come:** the median non-training Load (§4), plus the usual costs of that day's planned sessions not yet done.
- The total is shown as "about N planned". It is hidden when no planned session has a usual cost.
- **Code:** `plannedWeekLoad` in `app/lib/data/plan_cost.dart`.

## 6. Lifting: trend and stall
- **Per session estimate:** the best `e1rm` (Epley, `training.dart`) of an exercise's done, non-warm-up sets with 1–10 reps.
- **Main lifts:** the 6 exercises with the most sessions in the range. Ties go to the higher latest estimate.
- **Change over the range:** the best estimate of the last 3 sessions, minus the best of the first 3 sessions in the range.
- **Status:**
  - *Rising:* the latest 4 weeks hold a new best (for the whole history) that beats the previous best by at least 1 %.
  - *Stuck N wk:* at least 3 sessions in the latest 4 weeks and none beat the previous best by 1 %. N counts the whole weeks since the last best, from 4 upwards.
  - *Down:* the last 3 sessions' best is 2.5 % or more under the previous best.
  - *Steady:* anything else.
  - The 1 % and 2.5 % are SAND's thresholds: about one small plate step on a 100 kg lift, and twice that.
- **Records:** `isPr` (estimate, or weight at a rep count), as now.
- **Best at a rep count:** the heaviest done set at exactly 1, 3, 5 and 8 reps.
- **Code:** `liftTrend(List<LoggedSet> sets, {DateTime from, DateTime to, DateTime now})` returns `{change, status, stuckWeeks, perSession}`.

## 7. BJJ
Sessions with sport `bjj`. Rounds come from `extra.rounds` (start and end, unix s) and phases from `extra.phases` (Warm-up, Drilling, Sparring, Open mat).
- **Mat time by kind:** the time from each phase mark to the next (the last runs to the session's end), summed per week. Time in logged rounds counts as rounds.
- **Heart rate in rounds:** the mean strap heart rate inside rounds of 3 minutes or longer. Per session, the mean over its rounds. Trend: the sessions in the range, with the change between the first and last 4 sessions' medians.
- **Drop in the minute after a round:**
  - heart rate at the round's end (mean of its last 10 s), minus heart rate 60 s later (mean of seconds 55–65 after the end);
  - only rounds followed by at least 65 s without another round;
  - per session, the median;
  - this is heart-rate recovery at 60 s, the convention of Cole et al. 1999 (N Engl J Med 341:1351), applied between rounds.
- **"Fitter"** may be said only when heart rate in rounds fell AND the drop rose, both by more than the session-to-session spread (the median absolute deviation) over the range.
- **What you work on:** counts of `extra.techniques[].tag` (`kBjjTags`) in the range.
- **Hardest sessions:** the top 3 by cost (§1).
- **Code:** `bjjRounds` in `packages/metrics/lib/src/performance.dart`, from seconds and round windows.

## 8. Running
Runs are sessions with sport `run` and a route track.
- **Pace at your reference heart rate:**
  - Per run of 15 minutes or longer: the moving minutes with strap heart rate, as (heart rate, pace) pairs, after dropping the first 5 minutes (warm-up drift).
  - Fit a least-squares line of pace on heart rate.
  - Evaluate it at the reference heart rate: the median heart rate of all those minutes over the last 12 weeks, rounded to 5 bpm.
  - A run counts only when the reference lies inside its middle 80 % of heart rates.
  - This is a form of Friel's efficiency factor (speed per heartbeat), held at one heart rate so runs compare.
- **Best efforts:** `bestEfforts` (spec 71), plus the longest run.
- **Time in zones:** `zoneSeconds` over all run seconds in the range.
  - "Easy" is zones 1–2.
  - The 80 % reference is the polarised-training distribution of Seiler 2010 (Int J Sports Physiol Perform 5:276).
- **Code:** `paceAtHr(List<(double hr, double secPerKm)> minutes, double ref)` in `performance.dart`.

## 9. Swimming
- **Logging:**
  - a swim session logs laps as `SetLogs` rows with `meters` and `seconds`, one row per lap, title "Lap";
  - the pool length is set at the start (25 or 50 m, remembered);
  - a Lap button adds one length; a long press edits the last.
- **Pace per 100 m:** total seconds ÷ total metres × 100.
- **Pace fade:**
  - pace per 100 m over the last third of the distance, minus the first third;
  - only swims of 600 m or more;
  - shown as first against last.
- **Best efforts:** the fastest contiguous laps covering 100, 400, 1000 and 1500 m, using two pointers as in running's `bestEfforts`.
- **Code:** `swimFade` and `swimBests` in `performance.dart`.

## 10. Records in a period
A record counts in a period when it was set inside it:
- a lifting PR (§6);
- a running best effort that beats every earlier run;
- a swimming best effort (§9) that beats every earlier swim.

## Not yet
- Planned running and swimming distances come from the plan's `target.meters` when given, otherwise the plan shows session counts.
- Football performance is out of scope for now (the owner, 2026-10-20).
