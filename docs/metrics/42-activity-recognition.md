# Spec: recognising what the activity was (v2, proposal)

Status: first part built 2026-10-18 (see "Built so far"). It extends `41-activity-detection.md`. Detection (that you were active, when, and how hard) stays as built. This spec is about **recognition**: naming the activity correctly.

**Superseded in direction (2026-10-19):** naming moves to [44-recognition-v3.md](44-recognition-v3.md), a motion model at 100 Hz following WHOOP's patent, with place, plan and routine only as supporting factors. The rules here run until v3 beats them.

## The problem
v1 names an activity only when the phone is sure (commute, walk, run, ride). Everything else becomes "Workout, intermittent", "Workout, continuous" or "Raised at rest".

Example, 2026-10-18: kicking a football around the house was found correctly as activity, because heart rate rose and Load was real. But SAND could only call it a workout. The aim is that it says what it was, or asks once and then knows.

Two separate questions, answered separately:
1. **What was it?** Walk, commute, run, ride, lift, BJJ, swim, football, play, chores, and so on.
2. **Was it training?** It follows from the answer: lift, BJJ, run, swim and football are training by default; commute, chores and errands never are; walks and play are your choice per label. Load counts either way, because the body does not care why the heart rate rose.

## Signals available
| Signal | Source | When available | What it separates |
|---|---|---|---|
| Heart-rate level and shape | strap history, 1 Hz | always | intermittent (sets, rounds, sprints) from steady; easy from hard |
| Wrist movement amount | strap history, 1 Hz | always | still (lifting rest, driving) from busy (grappling, play) |
| **Wrist orientation** | strap history, 1 Hz (gravity in the accelerometer) | always | arm hanging (walking), held forward (cycling, driving), overhead and horizontal (swimming), changing constantly (grappling) |
| **Wrist motion at 100 Hz** | strap live stream | only while connected | cadence (steps 1.5–3 per s), stroke rate, impacts, rep rhythm. The strongest strap signal |
| Phone activity | iOS CoreMotion, 7 days of history | phone on you | walking, running, cycling, vehicle, stationary |
| Phone steps and cadence | iOS pedometer | phone on you | walking against running, and how fast |
| **Phone with you or not** | phone motion against strap motion | always | if the strap moves and the phone is still, the phone is on a bench or in a bag |
| **Place** | iOS visits and saved places | needs location permission | home, office, gym, academy, pool, pitch |
| Speed and route | GPS | during GPS sessions, or significant location changes | commute against run against ride |
| Bluetooth drops | the strap link | always | the strap underwater drops the connection again and again: a swim signature, to verify |
| Plan | your programs | once programs exist | a session due at that time |
| Your history | labels you confirmed | grows over time | your own routine: what you do where and when |

The 1 Hz history alone cannot tell lifting from BJJ from football; several signals together can. Place and the plan are the strongest for your routine, and the live 100 Hz stream is the strongest physical signal.

## Method
### 1. Split better
v1 finds one block of raised activity. v2 also splits it where the context changes, so "walk to the gym, lift, walk home" becomes three activities:
- arriving at or leaving a place
- the phone's activity changing (walking to stationary)
- wrist orientation and movement changing for more than 3 minutes

### 2. Describe each activity as a set of features
- Duration and time of day.
- Heart rate: level, peaks, number of bursts, and the share of time in each zone.
- Wrist movement: mean, variability, and the share of still minutes.
- Wrist orientation: the share of time in each posture.
- The phone's activity shares, and whether the phone was on you.
- Place, speed, and the plan.
- Live data, when it exists: cadence and dominant motion frequency.

### 3. Score every label
- **Firm rules first,** for physics that cannot be wrong:
  - vehicle speed with the phone saying vehicle → commute
  - GPS running pace with the phone saying running → run
- **Then a model of your own activities.** It starts from priors written down here: for example, at the academy with intermittent heart rate and busy wrists → BJJ. Once you have confirmed about 5 of a label, a small model learns from your confirmed activities (nearest neighbours over the features above) and takes over from the priors for that label.
- **The output is a probability for each label,** with the evidence behind it ("at the academy, Tuesday 19:00, 9 bursts, wrist busy → BJJ, 92 %").

### 3b. A sport needs strong evidence (built 2026-10-19)
Lifting, BJJ, football and swimming are named only with strong evidence. That means one of: the matching place (gym, academy, pitch, pool), at least 2 of your answers for that sport, a logged session over the time, or a sure score (≥ 80 % and 30 points ahead of the next).

Otherwise the activity is shown under a neutral label and SAND asks:
- **Active play** at home (not training);
- **Exercise** elsewhere (training, as a workout you have not named yet).

The scored label and its probability stay in the choices and in the record ("could be BJJ (56 %), but nothing confirms a sport"). This is because heart rate and wrist movement alone cannot tell BJJ from football from play: 13 min of football at home was called BJJ on 2026-10-18. Firm phone rules (commute, ride, run, walk, errands) are unaffected. The titles changed: "Play" is now "Active play", and "Other workout" is now "Exercise".

### 4. Decide how to show it
| Confidence | What you see |
|---|---|
| Top label ≥ 80 %, well ahead of the next | Labelled silently, e.g. "BJJ" |
| Top label 40–80 % | "Football?" with the top three guesses one tap away |
| Nothing ≥ 40 % | "What was this?" with the most likely options first |

A correction is one tap and teaches the model. In the football example it would ask once: *"Active at home, 20 min, bursts: football, play, chores?"*. After a couple of answers, that pattern at home is recognised.

### 5. Live motion when it matters (experiment)
When the live link sees heart rate rise into an activity, SAND switches on the 100 Hz motion stream in short windows (for example 10 s each minute) and stores only the features: cadence, dominant frequency, impact count. This is what tells walking from running from rowing from grappling.

Cost to the strap's and phone's batteries is unknown, so it is measured first. If it is too high, recognition still works from the other signals, with lower confidence.

## What each activity relies on
| Activity | Main signals |
|---|---|
| Commute | vehicle (phone), speed, moving between saved places |
| Walk, run | phone steps and cadence, GPS pace, arm-swing orientation, live cadence |
| Ride | phone cycling, speed, forward-held wrist, steady heart rate |
| Lift | gym place, plan, bursts with long still rests, wrist still between sets |
| BJJ | academy place, plan, bursts, wrist busy and orientation changing constantly |
| Football | pitch place, plan, bursts with high wrist movement, phone left behind, GPS sprints if the phone is carried |
| Swim | pool place, plan, horizontal and overhead orientation, repeated Bluetooth drops, phone still on the poolside |
| Play, chores | home place, no plan, short, irregular. Asked about until your pattern is learned |
| Raised at rest | wrist and phone still, heart rate up |

## Validation
- **Labelled weeks:** for the first 2–3 weeks, every activity shows its guess, and you confirm or correct it with one tap. That gives the ground truth; nothing else can.
- **Numbers published here:** accuracy per label, a confusion table, the share labelled silently, and the share **labelled silently and wrong**. That last figure is the one that matters; target under 5 %.
- **Replay:** every change to the method is re-run on all labelled days before it ships, so accuracy can only go up. Built 2026-10-21: days in `~/sand-data/replay/` (outside git), part of `tools/check.sh` (spec 41, "Replay on labelled days").

## Needed to build
1. **Location:** iOS visits and significant location changes (cheap on battery), saved places, and suggestions to name places you visit often. Permission: "Always", for background visits.
2. **Splitting and features** from stored seconds (`packages/metrics`), including wrist orientation.
3. **Labels:** stored on each activity, with the confidence and the evidence.
4. **The correction card** on the timeline and on the Activity Reading.
5. **The scorer:** rules, priors, then the per-user model.
6. **The live-motion experiment,** with its battery measurement.
7. **The replay tool** and the validation table.

## Decided (2026-10-18)
- Location "Always" is fine.
- Walks, casual play and chores add to Load only. They are not training unless a program planned them (once programs exist). Commutes and raised heart rate at rest are never training.

## Built so far (2026-10-18)
| Part | Where | Notes |
|---|---|---|
| Places from iOS visits | `AppDelegate.swift` (SandPlaces), `app/lib/devices/phone_places.dart`, `app/lib/data/places.dart` | Low-power visit monitoring; visits kept on the phone and copied to the `visits` table. Places named by you (`places` table, 150 m radius); unnamed places learned as ~100 m grid cells |
| Splitting | `detectActivities(boundaries:)` | At phone-activity changes lasting ≥ 5 min and at place arrivals and departures, when both sides are ≥ 10 min. Splitting on wrist motion alone is not done: rests between sets look like a change, so it waits for labelled data |
| Features | `activityFeatures` in `packages/metrics/lib/src/recognition.dart` | All features in "Describe each activity", except plan and live motion |
| Scorer | `recognise` | Firm rules, written priors, then nearest neighbours over your confirmed activities (k = 5, from 3 labels; weight grows to 0.85 at 20 labels) |
| Answers | `activity_labels` table; `labelBout` | Stores the label, training choice, features, and what was guessed with what confidence, which is the validation data |
| Correction card | `app/lib/screens/activity_sheet.dart`; Places in You | One tap on a timeline activity: likely answers with %, everything else, the training switch, the place (name it once), and why it guessed |

Not built yet: the plan signal (needs programs), the live 100 Hz motion experiment, Bluetooth drops as a swim signal, and the validation table (the replay on labelled days was built 2026-10-21). Thresholds such as busy wrist movement (6°/s) are first values, to be tuned on your confirmed activities.

## Fixes from your first real day (2026-10-18)
You reported: a 23-minute "nap" right after waking while still in bed (you woke at 9:37); playing around the house at 1 pm; a correct walk at 5:21; a scooter ride and grocery shopping counted as activities.

| Problem | Fix |
|---|---|
| Morning "nap" while still in bed | Back to sleep within 45 min of waking is still the night (sleep-v3, `extendForResleep`): the wake moves to the real end and the gap becomes a wake bout. Daytime naps cannot start in the first hour after waking |
| Scooter ride | A low-confidence "vehicle" from the phone now counts (≥ 30 % of the activity), and so does a moving phone with almost no steps (under 5 a minute): travel, not training |
| Shopping | Slow, stop-start steps (8–70 a minute, from the phone's pedometer over the activity) with a light heart rate (< 45 % of reserve) and no bursts: Errands and chores, not training. A brisk walk (90+ steps a minute) stays a walk. Since 2026-10-21 the steps must also be spread over the minutes: walking evidence (the phone saying walking or running, or the wrist moving 4°/s or more) in at least 60 % of them (`footShare`). The 2026-10-18 shopping had it in 73–88 %; the ride on 2026-10-20 in 17 % |
| Play at home | Recognised from your Home place and your answer; name Home and answer once. Since 2026-10-19: under 15 min it is below the noise floor (spec 41) and only adds to Load; longer, without a place, it shows as "Exercise" and asks rather than "BJJ" |

The rules are first values from one day; they will be checked against your answers and the exported day.

### Checked on the exported day (same evening)
With the readings now stored per activity:
- **Night:** wake 09:37:00, matching yours; no morning nap.
- **Scooter ride:** the phone never said "vehicle", not even at low confidence; it said "unknown" for 82–90 % of each stretch, and each stretch mixes riding with walking in the shop (15–30 steps a minute). Nothing the phone recorded separates the ride from the shopping, so the outing is labelled errands: not training, which is right, but not ride-specific. **Location is off for SAND (no visits recorded)**; with it on, the time between leaving one place and arriving at the next marks the ride.
- **Bug found and fixed:** your 17:21 walk averaged 52 steps a minute (with stops), so the errands rule would have called it errands; the phone saying "walking" for most of an activity now wins. The shopping test now uses the real trip's readings.
- **Follow-up (2026-10-19):** the shopping trip's pieces now merge into one entry, 17:59–18:46 "Errands and chores", 47 min (spec 41, "One outing, one entry").

## Fixes from 2026-10-20 (built 2026-10-21)
The 15:11 commute was called "Errands and chores": the phone said "unknown" for 66 % of it, and the walk to the ride and the ride averaged 21 steps a minute. Now a walk that turns into a steady-wrist ride splits at the change (spec 41, step 3), the errands rule needs walking evidence in most of its minutes (above), and an outing with a ride in it is a Commute (spec 41, step 6). Location-based speed (feature plan, fix 1) will make the ride itself firm.
