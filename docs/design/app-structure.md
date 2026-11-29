# App structure: what goes where

Status: decided 2026-10-18; tab structure built the same day (see "Built so far"). It covers everything planned, built or not, so that each new feature has a place before it is built. Supersedes the tab list in `section-0-skeleton.md`. Area detail stays in `docs/areas/`.

## Principles
1. **Every number has one home.** A metric can appear in many places, but every tap on it opens the same Reading (`analytics-language.md`).
2. **Every tab is a dashboard.** Cards with small pictures. A card opens a Reading or an area page.
3. **At most three taps to any number:** tab → area or Reading → detail or raw data.
4. **Detected first, logged second.** The strap and phone fill in what they can. Typing is only for what no sensor can know: weights, reps, food, laps, notes.
5. **Nothing empty ships.** A tab or card appears when there is something real to show.
6. **One way to add anything.** A single + at the top of Today.
7. **Space is for information.** No oversized heroes. The top of a tab is one compact row, so more of the day fits on the first screen.
8. **Recent in the tabs, deep in Data.** Sleep, Activity and Nutrition show today and this week. Everything over months, every trend and every comparison lives in Data.

## Tabs
The name is the structure: SAND = Sleep, Activity, Nutrition, Data. Today comes first.

The tab bar, left to right: **Today, Sleep, Activity, Nutrition, Data.** Until Nutrition is built, the bar has four tabs.

| Tab | Question it answers |
|---|---|
| **Today** | How much do I have, what has the day done, and what is next? |
| **Sleep** | How did I recover last night, how stressed am I today, and what do I need tonight? |
| **Activity** | What did I do this week, what is planned, and what am I doing right now? |
| **Nutrition** | What did I eat today against what I burned? |
| **Data** | How is everything trending, in every sport and in my body, and why? |

**You** (profile, devices, places, settings) is not a tab. It opens from the avatar and the strap chip at the top of Today.

### The + button (decided 2026-10-18)
A sand-coloured + in Today's header, beside the strap chip. It opens one sheet with everything you can add by hand:

| Group | Options |
|---|---|
| **Start** | the session planned for today (first, when there is one); a run, walk or ride (GPS); an unplanned session |
| **Log** | food; weight and measurements; journal (alcohol, caffeine, illness, notes) |
| **Create** | a program; an exercise; a saved meal; a place |

Recently used options float to the top. Long-press the + to start today's planned session straight away. Activity and Nutrition also have their own Start and Add buttons in context, which open the same sheet filtered to that tab.

### Logging lives inside sessions (decided 2026-10-18)
The strap already records that you trained, when, and how hard. The only thing left to type is what it cannot know: weights, reps, laps, rounds. So there is no separate logging screen. Numbers are entered in one of two places:
- **A planned session.** The program has already filled in every exercise, set and target. You confirm with one tap or change a number.
- **A detected activity.** The timeline card asks "What was this?" Pick a program session, and its exercises appear ready for numbers. Pick "unplanned" for an empty session where you add exercises as you go; the exercise picker suggests your usual ones for that place and time.

Either way the strap's heart rate, Load and timing are attached on their own. Logging during the session or hours later works the same: values are prefilled, you only correct them.

---

## Today
The landing page. Short: the day and nothing else.

1. **Header:** the date, the strap chip (battery), the + and the avatar (You).
2. **Headline:** one sentence for the day.
3. **Reserve, one compact row:** a small sand clock, Reserve now (live) against this morning's refill, and on the right the level at bedtime and tomorrow's range. About 80 pt tall; tap it for the Reserve Reading.
4. **Next up:** the next planned session from your programs, with Start. Shown only when one is due.
5. **The day as a timeline.** All of it is detected or logged, never re-entered:
   - waking, with the night's refill
   - activities: detected and labelled, or logged live
   - commutes, shown greyed and not counted as training
   - stress stretches longer than about 20 minutes, and calm stretches
   - meals and weigh-ins, as small markers only
   - Now
   - the projected bedtime
6. **Four summary cards:** last night, Load, food against target, steps. Each opens its tab.

**Not here:** the full body dashboard, trends, and any statistics.

---

## Sleep
Sleep and everything about recovery: the night, the body overnight, and stress by day (the other side of recovery).

**Dashboard sections and Readings:**

| Section | Readings |
|---|---|
| **Last night** | **Last night** (the night as a picture: timing, awakenings, efficiency, stages once validated); **Overnight refill** |
| **Tonight** | **Sleep need**: suggested bedtime, tonight's need, and sleep debt over 7 days |
| **Overnight body** | **HRV**; **Resting heart rate**; **Breathing**; **Heart-rate dip**; **Skin temperature** (if the strap's history carries it) |
| **Stress** | **Stress and calm**: the day as a band, minutes stressed and calm, and what came before them |
| **Patterns** | **Consistency** (Sleep Regularity Index, Phillips 2017); **Naps**; **Every night** (the list) |

**Sleep stages:**
- Being researched in its own session.
- Shown only once validated against your WHOOP nights, and labelled as estimates.
- Until then, Last night shows asleep and awake only.

**Stress method** (needs its own spec, `docs/metrics/50-stress.md`):
- Scored only while you are still (low motion), as Firstbeat does. Movement makes wrist HRV unreadable, so no score is given during movement.
- A minute counts as stress when heart rate is above your resting level and RMSSD is below your personal baseline for that time of day, beyond what posture explains.
- Labelled as an estimate. The page says plainly that caffeine, heat, digestion and illness also raise it.
- Later, possibly: stress adds a drain to Reserve and calm adds a small refill. This needs validating against next-morning levels before it changes the tank.

---

## Activity
Doing and planning: today, this week, and what is next. Trends live in Data.

1. **Start:** the session planned for today, or start something else (the + sheet, filtered to sessions).
2. **This week:** activities as a strip of days, Load against your usual, and planned against done.
3. **Sessions:** every activity this week, newest first: detected, labelled, and waiting for numbers where a program expects them.
4. **Today's training:** **Load today**, **Zones** today.
5. **Daily movement:** **Steps**, **Active minutes**, **Heart rate, all day**.
6. **Programs and Library:** they open the builder and the exercise library.

### Every activity, whatever the sport
One **Activity** Reading. It is opened from the timeline, a sport page or the list. It shows:
- the heart-rate curve with zones, Load and calories
- heart-rate recovery: the drop in the first minute after stopping
- session RPE and notes
- planned against done, when it came from a program

Detected activities can be relabelled to any sport with one tap, which adds that sport's fields. Everything counts toward Load.

### Sport pages
Each sport has three parts: **live** (while doing it) and **summary** (after) live in Activity; **progress** (over time) is that sport's page in Data.

#### Run (and walk and ride), Strava-level
- **Live:**
  - a map
  - distance, current and average pace, time
  - heart rate and zone, Load
  - auto-pause, and auto-lap every km with a strap buzz
  - audio cues
  - interval workouts from a program
  - a Live Activity on the lock screen
- **Summary:**
  - the route coloured by pace or heart rate
  - a splits table
  - pace, heart rate and elevation charts
  - cadence, when the phone is carried
  - best efforts in the run (400 m, 1 km, 1 mile, 5 km, 10 km, half marathon) with PR flags
  - aerobic decoupling: how much pace drifts against heart rate
  - same-route comparison
- **Progress:**
  - weekly distance
  - pace at a fixed heart rate, the aerobic-fitness trend
  - a PR table
  - personal segments: stretches you save and race yourself on. There is no global leaderboard, because that needs Strava's crowd.
  - shoe mileage
- **Out:** GPX export, and optional upload to Strava through its API.
- **Needs:** phone GPS with background location, the iPhone's barometer for elevation, and maps (Apple Maps, or flutter_map with OpenStreetMap).

#### Lift
- **Live:**
  - the session from your program, or an empty one
  - each exercise shows today's target and last time's numbers
  - one-tap sets
  - a rest timer with a strap buzz
  - warm-up sets and a plate calculator
  - supersets
  - live heart rate, e1RM, PR flags, and a Live Activity
- **Summary:**
  - volume, and sets per muscle
  - PRs
  - the heart-rate and Load chart with each set marked
  - session RPE
- **Progress:**
  - per exercise: e1RM (Epley), best sets, and a table of rep PRs
  - weekly sets per muscle against 10–20 (Schoenfeld 2017), on a body map
  - strength relative to bodyweight, linked to Nutrition › Weight

#### BJJ
- **Live:**
  - a round timer (work and rest) with strap buzzes
  - class phases: warm-up, drilling, sparring
  - per round, optional: partner, result (submission for or against, sweep, pass), notes
- **Summary:**
  - mat time and rounds
  - heart rate per round (rounds found from the heart-rate pattern)
  - Load and session RPE
  - techniques covered
- **Progress:**
  - mat hours, and classes per week
  - a belt and stripe timeline
  - submissions for and against, by type
  - round intensity over time
  - a **technique journal**: searchable notes tagged by position (guard, passing, back, leg locks, and so on)

#### Swim
- **Logged:** pool length, sets and laps, stroke, and time. The strap cannot count laps, and Bluetooth does not work underwater.
- **Measured:** heart rate and Load from the strap's stored history after you surface.
- **Progress:** distance per week, and pace per 100 m.

#### Football
- **Logged:** match or training, minutes, position.
- **Measured:** heart rate and Load. Distance and sprints come from GPS only if the phone is carried.
- **Progress:** minutes, Load, and matches per month.

### Programs
The builder, as planned in `docs/areas/program-builder.md`:
- goals, sessions, items, targets, progression and schedule
- several programs at once, with fixed commitments (BJJ classes, football)
- a week calendar, adherence, and progress per goal

### Library
The exercise catalog, as planned in `docs/areas/exercise-library.md`:
- filters by muscle, pattern, equipment and quality
- your own exercises
- "Look it up"


---

## Nutrition
Energy in, energy out, and weight. Calories burned live here: what you eat only means something against what you burned.

**Dashboard sections and Readings:**

| Section | Readings |
|---|---|
| **Today** | **Food today**: calories and macros against target, meal by meal |
| **Balance** | **Energy balance**: in against out by day and week; **Expenditure**: resting and active burn, from the strap |
| **Body** | today's weigh-in and the two-week weight trend (smoothed as in *The Hacker's Diet*). Months of weight, body composition, measurements and progress photos are in Data › Body |
| **Habits** | **Protein** against target (1.6 g per kg, Morton 2018); **Water**; **Caffeine** and **Alcohol**, which also feed sleep insights |
| **Supplements** | what you take and when, ticked off daily; each with its evidence grade and dose from position stands (e.g. creatine 3–5 g a day, ISSN 2017; caffeine 3–6 mg/kg before training, ISSN 2021); vitamin D and iron only against a blood test |

**Logging:**
- search, barcode scan, recent foods, favourites, saved meals and quick add
- **food data:** the Indian Food Composition Tables (NIN, 2017) for Indian dishes (licence to check), Open Food Facts for barcodes, and USDA FoodData Central for everything else
- **weight:** entered by hand, or read from Apple Health (smart scales)

**Targets:**
- set from your measured expenditure and a goal (cut, maintain, gain)
- **adaptive expenditure:** once intake and weight have been logged for 2–3 weeks, the change in weight against what you ate gives your real expenditure. That also checks the strap's calorie estimate: a built-in validation.

---

## Data
Deep analysis of everything. Each section is a dashboard of its own, with the same Reading pattern: summary first, then charts, then statistics and raw data.

| Section | What is in it |
|---|---|
| **Training** | **Training load over weeks** (this week against your usual, monotony); load by sport; **Zones** over weeks; consistency (sessions per week, planned against done) |
| **Lifting** | per exercise: e1RM, best sets, rep PRs; weekly sets per muscle on a body map; volume trend; strength relative to bodyweight; program progress per goal |
| **Running** (and walking, riding) | weekly distance; pace at a fixed heart rate (aerobic fitness); best efforts and PRs; personal segments; routes; shoe mileage |
| **BJJ** | mat hours; classes per week; round intensity; submissions for and against; belt timeline; the technique journal |
| **Swimming** | distance per week; pace per 100 m; sets |
| **Football** | minutes; Load per match and training; matches per month |
| **Records** | every PR from every sport in one list |
| **Fitness** | **VO₂max** (estimate); **Resting heart rate, long term**; **Max heart rate**; heart-rate recovery trend |
| **Body** | sleep, HRV, resting heart rate, breathing and stress over months; weight and body composition trend; energy balance over weeks |
| **What moves your numbers** | journal entries (alcohol, late meals, caffeine, screens, illness) against HRV, sleep and Reserve; training against the next morning. Starts from your 450 days of WHOOP journal |
| **Explore** | any metric, any range, two metrics compared, raw tables |
| **Reports** | a weekly and a monthly summary, each one page; year in review |
| **Export and methods** | CSV, GPX and Apple Health write-back; every metric's spec, citations, validation and confidence |

---

## You
Opened from the avatar on Today.
- **Body:** age, sex, height, weight (linked to Nutrition), HR max and zones, goals.
- **Devices:** WHOOP 4.0 (later WHOOP 5.0 and chest straps), the phone, battery, sync history.
- **Places:** home, office, gym, academy, pool, pitch. Detection uses them.
- **Sports:** which you do, pool length, belt and stripes, shoes.
- **Connections:** Apple Health, Strava.
- **Notifications:** the morning briefing, session reminders, sync.
- **Appearance, data and backup, about.**

---

## Quality of life
Small things that remove effort. The ones marked ★ are the ones I would build first.

**Training**
- ★ **One tap per set:** sets are prefilled from the plan and last time; tap if done as planned, swipe to change weight or reps by one step.
- ★ **Rest timer that starts itself** when a set is ticked, ending with a strap buzz, so the phone can stay in your pocket.
- ★ **Lock screen and Dynamic Island:** the current set, the rest countdown, and buttons to tick the set without unlocking (iOS interactive Live Activities).
- ★ **Fill in later:** a detected workout waits on the timeline with its exercises ready, and a gentle reminder in the evening if numbers are missing.
- **Your gym's equipment:** available plates, dumbbell steps and machines, so targets round to weights that exist and the plate calculator is right.
- **Swap when a station is taken:** alternatives with the same movement pattern and muscles, one tap.
- **Notes that carry forward:** "seat on 4, close grip" shows next time on that exercise.
- **Auto-end:** a forgotten session ends itself after inactivity, using the strap to find when you actually stopped.
- **Recovery-aware suggestions:** on a low-Reserve morning, offer a lighter version of today's session. A suggestion only; you decide.
- **Voice entry:** "100 for 5" through on-device speech recognition.
- **Rep counting** from the strap's live 100 Hz motion stream. Experimental, and shown only once it is reliable.

**Sleep and recovery**
- ★ **Bedtime nudge** from tonight's sleep need, at the time that keeps tomorrow's Reserve where you want it.
- **Caffeine cutoff:** a reminder based on bedtime and caffeine's half-life (about 5 hours) when caffeine is logged.
- **Strap alarm:** a silent buzz on the wrist, in a lighter moment within a window you set. Only if the WHOOP 4.0 protocol allows it; to check.
- ★ **Illness early warning:** resting heart rate, breathing and skin temperature rising together, flagged before you feel it.
- **Day tags:** mark a day "sick", "travel" or "alcohol". Those days are kept out of your baselines, so one bad week does not shift your normal.
- **Time zones:** sleep and baselines follow local time when you travel.

**Everyday**
- ★ **Home and lock-screen widgets:** Reserve and the next session.
- ★ **Morning briefing:** one sentence when you wake (already decided).
- **Siri and Shortcuts:** "What's my Reserve?", "Start lower strength".
- **Strap charge planner:** a reminder to charge before bed when the battery will not last the night, at the time you usually charge.
- **Places learned automatically:** a place you visit often is suggested for naming ("Is this your gym?").
- **Undo instead of confirmation dialogs** everywhere, with haptic feedback on every tick.
- **Search everything:** exercises, sessions, nights, foods, notes.

**Food and weight**
- ★ **Same as yesterday, and saved meals:** most meals repeat, so repeating one is one tap.
- **Protein left today** shown on the + sheet.
- **Morning weigh-in reminder,** and the trend shown instead of the day's noise.
- **Photo of a meal** kept with the entry, for your own reference.

**Data**
- ★ **Weekly report** on Sunday evening: one page on what went well, what moved, and what is coming.
- **Automatic backup** to iCloud Drive, and export at any time.
- **Compare two periods:** this block against the last, before and after a change.
- **Year in review.**

## Where each metric lives

| Metric | Home | Also shown on |
|---|---|---|
| Reserve now, at bedtime, tomorrow | Today | Sleep (refill), Activity (Load) |
| Overnight refill | Sleep | Today (waking moment) |
| Sleep, stages, efficiency, awakenings | Sleep › Last night | Today card |
| Sleep need, debt, bedtime | Sleep › Tonight | Today headline |
| HRV, resting HR, breathing, dip, skin temperature | Sleep › Overnight body | Data |
| Stress and calm | Sleep › Stress | Today timeline |
| Consistency, naps | Sleep › Patterns | |
| An activity (any sport) | Activity › Activity | Today timeline, sport page |
| Load today, zones today | Activity | Today card |
| Load over weeks, zones over weeks | Data › Training | |
| Sport progress (lifting, running, BJJ, swimming, football) | Data › that sport | sport summaries |
| PRs | Data › Records | session summaries |
| VO₂max, long-term resting HR, max HR | Data › Fitness | |
| Steps, active minutes, all-day HR | Activity › Daily movement | Today card |
| Calories burned | Nutrition › Expenditure | activity summaries |
| Calories eaten, macros, protein, water | Nutrition | Today card |
| Weight, body composition | Data › Body (logged from +) | Nutrition, Data › Lifting |
| Journal | logged from Log; insights in Data | |
| Strap battery and sync | You › Devices | Today strap chip |

## Built so far (2026-10-18)
- Tabs: Today, Sleep, Activity, Nutrition, Data. You opens from Today's header.
- Today: compact Reserve row, the timeline, and four cards (sleep, Load, steps, calories) that open their tab. The + opens Add: weight, a place, your body.
- Sleep: last night and the overnight body. Activity: today's activities (one tap to say what each was), today's numbers, and heart-rate zones. Nutrition: goal, today's calorie and macro targets (`docs/metrics/60-nutrition-targets.md`), energy out. Data: Explore, body over time, fitness.
- Train and Programs are gone as tabs; programs live inside Activity.
- Training (same day): Activity starts with today's plan and Start, then Programs (builder, week ahead), Library (876 exercises) and recent sessions. Lifting logs sets with one tap, rest timer with strap buzz, swaps, plates and warm-ups, PRs and RPE. Runs, walks and rides record GPS with a live map, splits, best efforts, climb, cadence, decoupling and GPX. BJJ has a round timer with strap buzzes, phases, a round log, a technique journal and belt. Data has Lifting, Running and BJJ progress (`docs/metrics/70-training.md`, `71-running.md`).
- History: Today moves to any day; Data › Calendar.

## Build order (proposal)
1. **Restructure:** the new tabs and You, Today trimmed, Sleep and Activity dashboards from the readings that exist today.
2. **The Activity Reading and the missing readings:** steps, calories, zones, fitness, sleep need, consistency.
3. **Lift:** live logging, the library and progress. This needs the program builder's data model.
4. **Programs:** the builder and calendar.
5. **Run, walk and ride:** GPS, maps, splits, best efforts.
6. **BJJ:** round timer, round log, technique journal.
7. **Nutrition:** food logging, weight, energy balance.
8. **Stress:** spec, validation, then the page.
9. **Swim and football:** fields and progress.
10. **Data:** insights, reports, export.

Sleep stages arrive when their research session concludes. WHOOP 5.0 support arrives after the device interface.

## Open decisions
1. Tab names: Sleep, Activity, Nutrition, Data (matching SAND), or plainer names?
2. ~~Data as a header icon~~ Decided 2026-10-18: Data is a tab; the + sits on Today.
3. Build order: Lift and Programs before Run (proposed), or Run first?
4. Strava: upload your runs there too, or keep everything in SAND?
