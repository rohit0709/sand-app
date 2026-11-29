# Spec: automatic activity detection (v1)

Status: built 2026-10-18 (`packages/metrics/lib/src/activity.dart`; phone labels via `app/lib/devices/phone_motion.dart`). Merging and the noise floor added 2026-10-19 (`outings.dart`, applied in `app/lib/data/tank.dart`). Decision rules revised 2026-10-21 after 2026-10-20 (listing bar, show less, walk-to-ride split; activity-detection-fixes). Tests: `packages/metrics/test/activity_test.dart`, `outings_test.dart`, and the replay on labelled days (`days_test.dart`, below).

**Next:** [44-recognition-v3.md](44-recognition-v3.md) (WHOOP's pipeline: motion-first detection and naming) replaces the floors here once it beats them on the replay.

## Goal
Every activity found without asking, and commutes never counted as training. WHOOP 5 failed both for this user in India: it logged commutes as workouts and left 29 % of workouts as a plain "Activity".

## Method
1. **Minutes.** Mean heart rate (from ≥ 30 readings) and wrist movement (mean change in forearm angle per second, the same signal the sleep detector uses).
2. **Active minute.** Heart rate ≥ 30 % of reserve (ACSM "light" and up), **or** the phone says walking, running or cycling with at least medium confidence. Easy walks count even when heart rate stays low.
3. **Merge.** Active minutes join across pauses of up to 6 minutes, so rest between sets and rounds does not split a session. Stretches of 10 minutes or more are activities, so a stair climb is not.
   - **Riding is cut out by speed** (2026-11-03, `day-v7`, audit): minutes whose GPS speed (median of the minute's fixes, accuracy ≤ 50 m) is **15 km/h** or more, joined across slower gaps of up to 3 min, are a piece of their own whatever their length, so nothing merges across a ride. A piece riding for half its minutes is a commute, and recognition's first rule is the same (`rideShare ≥ 0.5`), before the phone's own labels. Riding a scooter raised the owner's heart rate to 105–148 bpm, more than lifting; only speed separates them. A ride needs at least 3 fast minutes, fast in half its span, a steady wrist (median under 6°/s) and the phone not on foot, so a run at 16–18 km/h stays a run.
   - **A session does not end on its recovery** (2026-11-03): pieces at the end of a session with a mean under 40 % of reserve become their own entry, which counts toward Load but is not listed by the 30-minute rule (step 7).
   - **A walk that turns into a ride splits at the change** (2026-10-21), before any other split: 10 minutes on foot (the phone saying walking or running, or the wrist swinging at 4°/s or more, in half of them), then 10 minutes riding (the wrist steady under 4°/s in 80 % of them, the phone never saying walking and moving, as vehicle, cycling or unknown, in half). The same the other way round. Both sides need 10 minutes. Averaged together, the 2026-10-20 commute (17 min on foot, 13 min on a ride) looked like slow errands at 21 steps a minute. Rests between sets have a steady wrist too, but the phone is still or on a bench, so a gym session does not split.
4. **Label, phone first.** iOS CoreMotion classifies from the phone's own accelerometer and its history covers 7 days. Shares are of the activity's minutes, with confidence ≥ medium:

   | Phone says | Share needed | Label |
   |---|---|---|
   | vehicle | ≥ 50 % | Commute (never training) |
   | cycling | ≥ 50 % | Ride |
   | running | ≥ 30 % | Run |
   | walking | ≥ 50 % | Walk |

5. **Otherwise the strap's heart-rate pattern decides.** Typically the phone is in a bag or on a bench.
   - **Raised heart rate at rest** (never training): wrist movement under 1°/s and the phone stationary. This catches heat, stress or illness.
   - **Workout, intermittent:** at least 3 rises of 15 % of reserve from a local low. These are sets, rounds or sprints: lifting, BJJ, football.
   - **Workout, continuous:** heart rate held up steadily, e.g. swimming or a class.
6. **One outing, one entry** (built 2026-10-19, `packages/metrics/lib/src/outings.dart`). Step 3 splits a stretch at every context change, so a scooter ride to the shops, the shopping and the ride back came out as three entries. After recognition, neighbouring pieces join into one entry when:
   - they show the same label, **or** both belong to an outing: errands, travel, or a walk under 15 min (walking from the parking to the shop); and
   - the gap between them is at most **15 min** (a till queue, parking), or at most **60 min** while you are still away from home (Places on, Home named: from leaving Home to arriving back).
   - A piece you named (an answer or a logged session) joins only pieces showing the same label. Your 38-min walk on 2026-10-18 stays its own entry next to the shopping.

   **An outing with a ride in it is a Commute** (2026-10-21): when one piece is a commute and the others are walks or errands, the entry is a Commute; the walking around the ride is the way to and from it. An outing with no ride stays Errands and chores.

   The entry runs from the first piece's start to the last piece's end. Its Load, mean and peak heart rate are measured over the whole span, gaps included. The gaps leave "Everyday movement" by the same amount, so the day's Load does not change. Features are the minute-weighted means of the pieces. The evidence starts with "one outing of N parts", followed by the pieces' own reasons.
7. **Noise floor** (built 2026-10-19; revised 2026-10-21 after an 88-min gym session at 114 bpm was hidden on 2026-10-20). An entry is shown as an activity only when it lasts **15 min or more** and has at least one of:
   - **Heart rate:** mean ≥ **40 % of reserve, counted from the overnight resting rate**, as detection and Load are. 40 % is ACSM's lower bound of *moderate* intensity; light (30–39 %) is housework, cooking and pottering, which belong in Load, not in the activity list. Until 2026-10-21 this counted from the daytime resting rate (lowest 30-min mean awake): on 2026-10-20 that was 74 bpm, so the bar was 125 bpm and the gym was hidden.
   - **Duration:** **30 min or more** with its mean at detection level (30 % of reserve). Hiding a long effort is the worst outcome; when SAND can't name it, it shows as "Exercise?" and asks with one tap. Housework at 110 bpm for 29 min (2026-10-19) stays below both bars.
   - **Phone motion:** walking, running or cycling at medium or high confidence for ≥ 50 % of its minutes, or a vehicle at any confidence (scooters read as a low-confidence vehicle); **or** ≥ 60 steps a minute on average, the lower edge of purposeful walking in Tudor-Locke's cadence bands (2018). 1–59 is incidental movement.
   - **An outing on foot:** shown as errands or a commute, with ≥ 20 steps a minute (shopping is slow walking with stops).

   **Show less** (owner, 2026-10-20). The day lists exercise, not everything. A **commute or errands** entry is listed only when it also costs **1.5 Load points or a quarter of the day's Load so far**, whichever is lower (`listedOnDay`, `kOutingListedPoints`, `kOutingListedShare`). The labelled outings cost 0.7–0.9 points of 8.7–10.4 and are hidden; no costly outing has been labelled yet, so the bar is still the plan's starting value. Naming them right still matters: it keeps them out of training.

   **Sessions left open** (a Start tapped and never finished) used to name every later activity: a BJJ session opened at 08:17 called the morning's housework "BJJ" (2026-10-19). An open session now counts as running for at most 4 hours. On launch, an abandoned session with nothing logged is removed; one with logged sets is closed at its last set. Starting a new session tidies any other left open.

   The 15 min comes from the products already doing this: Fitbit SmartTrack recognises exercise of 15 min or more by default, and WHOOP's auto-detection needs about 15 min of raised heart rate. Entries you named or logged are always shown. Everything below the floor still counts in full toward the day's Load, under "Everyday movement" ("and N short bouts"). It is still kept out of nap and stress detection.
8. **Cost.** Each activity's Load is its Banister impulse in Reserve points (spec 30). All of it drains Reserve, because a commute's raised heart rate is real. Only training activities count toward active minutes and, later, training load.

## What it cannot do yet, and the plan
- **Exact sport names from the strap alone** (lifting vs BJJ vs football). At 1 Hz there is no cadence or stroke signal. Plan, as in `docs/areas/session-logging.md`: match the activity to the planned session at that time; use the location (saved gym, mat, pool); and learn from the label you give the first few times. Each of these is checked against your confirmed labels.
- **Swimming:** heart rate under water is unreliable on wrist PPG. Pool sessions will come from the plan and location, not the strap.
- **Validation:** once you have confirmed a couple of weeks of activities, measure start and end agreement and label accuracy against them, and publish the numbers here. Until then, the replay on labelled days (below) is the check.

## Sanity check on real data (2026-10-17 evening, no phone labels)
One activity was found, 22:22–22:36: 14 min, mean 108 bpm, peak 126, high wrist movement, cost 0.3 points. The evening's total Load was 3.1 points and heart rate never went above 145. This is plausible for a quiet evening; confirming it needs your account of what you did.

## Replay of 2026-10-18 (merging and the noise floor, 2026-10-19)
`dart run tool/check_activities.dart day.csv day.json` replays the pieces and features the app stored for the day, with strap seconds from the export. Daytime resting was 63.8 bpm; the night's was 49.0. The day's Load was 6.44 points before and after.

| Before (as stored) | After |
|---|---|
| 13:02–13:15 Errands, 13 min, 0.31 pts | below the floor (13 min): in Everyday movement |
| 17:21–17:59 Walk (yours), 38 min, 0.85 pts | 17:21–17:59 Walk (yours) |
| 17:59–18:10 Errands, 11 min, 0.25 pts | 17:59–18:46 **Errands and chores**, 47 min, 0.93 pts, one outing of 3 parts |
| 18:10–18:31 Errands, 21 min, 0.37 pts | ↑ |
| 18:31–18:46 Errands, 15 min, 0.31 pts | ↑ |

Caveat: the outing passes the floor on steps alone, at 20.1 a minute against a bar of 20. Its heart rate was 27 % of reserve above daytime resting. Once Places is on, being away from home will be firmer evidence. Until then, this threshold is the first one to check against your answers.

## Replay on labelled days (built 2026-10-21)
Every bad day becomes a permanent test. The labelled days are personal health data, so they live outside git in `~/sand-data/replay/` (or `SAND_REPLAY_DIR`): one fixture per day, made by `tools/day_fixture.dart` from a copy of the phone's database: per-minute heart rate, wrist movement (mean and largest forearm-angle change), gravity's direction, and the phone's activity and steps. No seconds, beats, names or places. The app does not store the phone's activity per minute, only each listed activity's shares and steps, so inside those spans the fixture rebuilds them (the most-moving minutes get walking, 90 steps a minute; see the tool). Outside them the phone is unknown. The replay runs the day as `loadTank` does (detection, features, recognition, one outing one entry, listing, naps) without places, your answers, logged sessions or the wrist-motion model (not in the phone build).

`labels.txt` (same folder) says what happened, in plain lines you can correct. Each day is scored on events **found / missed / invented / misnamed** and **minute agreement** (the share of the day's minutes where what is shown matches the label). `baseline.txt` holds the scores; `dart test` (and so `tools/check.sh` on the Mac that has the folder) fails if any day does worse. Without the folder those tests are skipped; a made-up day in `packages/metrics/test/days_test.dart` keeps the replay code itself tested everywhere. See every entry with `dart run tool/check_activities.dart --days`; after an improvement, record it with `--write-baseline`.

| Day | What happened | 2026-10-20 rules | 2026-10-21 rules |
|---|---|---|---|
| 2026-10-18 | walk 17:21–17:59; scooter and shopping 17:59–18:46; football at home ~13:00 (13 min); no nap | passes, 99.9 % | passes, 99.9 %; the shopping is now kept off the day |
| 2026-10-19 | housework 09:02–09:31 at 110 bpm, not exercise; no nap | passes, 100 % | passes, 100 % |
| 2026-10-20 | commute 15:11–15:43; gym 16:38–18:06; no nap | **fails all three**: commute called a walk and an unnamed piece, gym detected but hidden (2.83 pts), nap invented at 21:43; 86.0 % | passes, 96.5 %: commute named and kept off the day, gym listed as "Exercise?", no nap |

**21 Oct – 2 Nov** (added 2026-11-03, `day-v7`): 27 scooter rides from GPS speed and 7 logged or named sessions; see audit-activity-2026-11.md. Rides kept off exercise went from 11/27 to 27/27, and exercise precision from 63 % to 94 %. All 9 days pass. `--no-phone` replays the days as a recompute sees them after iOS drops its 7 days of motion history.

Two stretches nobody has labelled yet are now listed as "Exercise?" by the 30-minute rule: 2026-10-19 11:18–11:56 (101 bpm) and 2026-10-20 12:01–12:51 (104 bpm). They are marked "optional" in the labels until you say what they were. Limits: three days, one person; the commute's mode and the gym's times are still to confirm; the rebuilt phone readings follow the strap's wrist movement, so the walk-to-ride split is checked against a reconstruction, not the phone's own minute-by-minute record.
