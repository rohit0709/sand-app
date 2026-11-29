# The October redesign: one app, one way of reading it

Status: decided 2026-10-20 by the owner after the study in today-study.md. Canvas (the picture of every screen): . Built through the R tasks in docs/tasks/QUEUE.md.

**What it replaces:**
- the Today section of [tabs.md](tabs.md);
- the order in home-dashboard.md;
- the Activity, Nutrition and Data sections of [tabs.md](tabs.md).

**What still holds:** [system.md](system.md) (type, colour, spacing, motion), [dashboard-cards.md](dashboard-cards.md) (cards, `DashStatus`) and [analytics-language.md](analytics-language.md) (Readings). Where this file and they disagree, this file wins.

Metric definitions used here: [docs/metrics/80-performance-and-plan.md](../metrics/80-performance-and-plan.md).

---

## 1. Rules for every tab

1. **The header names the period.** There is no large title, because the tab bar already names the tab.

   | Tab | Header line 1 | Header line 2 |
   |---|---|---|
   | Today | "Monday 19 October" | the sync line |
   | Sleep | "Last night" | the night's dates and times in bed |
   | Activity | "This week" | the dates and the program's week |
   | Nutrition | "Eating today" | the target line |
   | Data | "Last 12 weeks" | what it is compared with |

   - Line 1 ends in a chevron. Tapping it drops the picker down (§2).
   - Line 2 is Footnote, secondary.
2. **Under the header, always the same three things:**
   - one verdict sentence (Title);
   - one number in Display, with a status word beside it (§3);
   - one bar against your usual, where the number has a scale.
3. **One lit card per screen:** the thing to do next (Next, Tonight in the evening, the live session). It is the only card with the rim.
4. **Every shared piece looks the same everywhere** (§5): the Next card, the Tonight card, the week chart, moment rows, dashboard cards.
5. **Today borrows summaries; it never copies a tab's card.** Each summary opens that tab's Reading or page.
6. **Nothing blank:**
   - while loading, a skeleton in the final layout;
   - with no data yet, what is known plus what to do;
   - a card with nothing to say is hidden, never shown as "—".
7. **Both themes, every screen.** The canvas is drawn in light; dark uses the same tokens.

## 2. The period picker (reuses `DaySwitcher` and `showDayCalendar`)

**Opening and closing:**
- Tapping the header's line 1 drops a card down under the header, and the chevron turns up.
- Tapping line 1 again, picking a day, or scrolling the page more than 80 pt closes it.
- It opens and closes with the standard spring.

**What it holds per tab:**

| Tab | Holds |
|---|---|
| Today, Sleep, Nutrition | The existing `DaySwitcher` week strip: seven days, dots for days with data, swipe for earlier weeks |
| Activity | Week chips: the last 8 weeks, "This week" selected |
| Data | Range chips: 4 weeks, 12 weeks, 6 months, 1 year |

- **Under the strip:** a hairline, then "Swipe for earlier weeks" on the left and a calendar link with the month name on the right. The link opens `showDayCalendar`.
- **Picking a day** loads it as today does (the `turn` animation), and line 1 becomes that day's name.
- **"Latest":** while a past day is shown, a small "Latest" link appears at the right of line 1 and returns to today.
- **Swiping the status block** left or right still steps a day.

## 3. One verdict engine

`app/lib/data/verdict.dart` writes every tab's sentence. Rules:
- **Status words come from `DashStatus.of`**, so a sentence and the cards under it never disagree:
  - "Usual";
  - "A little low/high";
  - "↓ Below usual" / "↑ Above usual".
- **A sentence names its cause** when one is off: "Slept short and your HRV is down." It lists at most two causes, in this order: sleep against need, HRV, resting heart rate, breathing, skin temperature.
- **A sentence ends with what to do**, when the tab can say:
  - Today: room for Load;
  - Sleep: tonight's bedtime;
  - Activity: the week's shape;
  - Nutrition: protein left;
  - Data: what moved.
- **"A little" counts as off.** The body-normal check on Sleep counts just-outside as off too, so "Your body is at its normal" is never shown beside an "A little low" card.

### Today's sentence by state

| State | Sentence |
|---|---|
| No night since you woke | "Last night hasn't come in yet. Keep the strap near your phone and it arrives in about a minute." |
| First night ever pending | "Wear the strap tonight." |
| Learning | "Slept 7 h 12 m, 93 % of your time in bed." plus a reason when the night was short or broken |
| Normal morning | cause(s) + "A lighter day suits: about N pts of room." or "Room for a hard day: about N pts." or "A usual morning: about N pts of room." |
| Midday, Load past room | "{biggest moment} used most of today's room." + "Tonight's session would take you about N pts past it." when a session is still planned |
| In a session | the session card leads; no sentence |
| Just finished a session | "{record if any}. The session cost N, so tonight moves M min earlier." (M from `TonightPlan`; omit when under 5 min) |
| Evening (from wind-down minus 60 min) | "Time to wind down." or "Wind down at HH:MM." + "In bed by HH:MM puts tomorrow back near your usual." |
| Illness watch | the illness note leads; the sentence becomes "Your body is fighting something. Rest or keep it easy." |

## 4. The tabs

### Today: decide now

**The blocks, top to bottom (morning):**
1. Header.
2. Status:
   - the sentence;
   - "Reserve now" and its status word;
   - the **Reserve track** (`LevelTrack`): 0–100, your usual waking band above it, the fill to now, today's used part pale, a dashed marker at the bedtime projection, "woke N" and "~N by bed" under it.
3. **Why row**, until midday or the first training: Asleep against need, HRV, Resting HR, each with an arrow word. Each opens its Reading.
4. **Next card** (§5).
5. **Your day:** the agenda (§5).
6. **So far today** (from the first moment after waking): a `DashGrid`.
   - Load against usual-by-now;
   - Active, with steps under it;
   - Burned, with "eat N today";
   - Stress, only once it has data.
7. **This week:** the week chart (§5) in a wide card, "N hard days planned, usual M". Opens Activity.
8. **Tonight**, compact: "Tonight: in bed by HH:MM" and why. Opens the Sleep Tonight Reading.

**Time of day.** Order is decided in one function `todayOrder(now, tank, plan, live)`:

| When | Order |
|---|---|
| Morning | as above |
| A session is open (endUtc null, started today) | Live session card, compact Reserve row, agenda, Tonight row |
| Up to 2 h after a session ends, before wind-down | Status (sentence mentions the session), Done card, Tonight row (lit), Eat row, agenda |
| From wind-down − 60 min | Tonight card (the same widget as Sleep's) leads, then compact Reserve row, agenda (collapsed), totals, week, tomorrow's first session |

**Special states:**
- **Learning:** Reserve shows "Reserve starts in N nights" with seven ticks. The why row shows the raw values with the last three nights under each.
- **No night:**
  - the header's line 2 turns ember: "Last synced 23:40 yesterday";
  - a Sync now button;
  - "Expected this morning" from yesterday's `Forecast`, drawn as a hatched range on the track;
  - the Next card and a "Yesterday" summary card stay.
- **Loading:** a skeleton of header, sentence lines, number and track, never a blank area.
- **Scrolled:** the header and status bar get a blur material once content passes under them (no text under the clock).

### Sleep: last night and tonight
1. Header "Last night".
2. Status: the sentence; time asleep in Display ("6 h 40 m"), "of 7 h 50 m needed"; a bar of asleep against need.
3. **The night** (wide): `StageChart` compact, then deep, REM and awake shares. Opens Last night.
4. **Your body overnight**, a grid: HRV, Resting heart rate, Breathing, Skin temperature, Overnight refill, Sleep debt. Night vs day stays inside the Resting heart rate Reading.
5. **When you sleep**, wide: `WindowsPicture`, 7 nights. Opens Consistency.
6. **Tonight:** the Tonight card. In the evening it moves under the status block.
7. Stress leaves Sleep: it lives on Today (So far today) and in Data.

### Activity: this week and the plan
1. Header "This week".
2. Status: the sentence about the week's shape; Load so far in Display, "pts so far, about N planned"; the **week chart**.
3. The Next card.
4. **By sport:** a grid of the four sports (Lifting, BJJ, Running, Swimming) against this week's plan: sessions, hours or km. Each opens its Data page. A sport with no plan and nothing this week is hidden.
5. **The plan:** one row per day, Monday to Sunday.
   - Done sessions show a sage tick.
   - Planned sessions show a dashed ring and a small bar of their usual cost.
   - Rest days say "Rest".
   - Edit opens Programs.
6. **Recent:** what needs an answer first, then the latest activities, each with its sport's picture:
   - BJJ: rounds by heart rate;
   - Swimming: one bar per 100 m;
   - Lifting: top sets with PRs;
   - Running: route and pace at heart rate;
   - Other: heart-rate strip.

   "All activities" sits underneath.
7. The header's Start button goes; Start lives on the Next card and in the + sheet.

### Nutrition: eating against what you burn
1. Header "Eating today".
2. Status: the sentence; kcal eaten in Display "of N kcal" (until logging exists: the target in Display and "eat today"); a bar against usual-by-now.
3. Protein, carbs and fat bars.
4. Meals and quick re-log (needs food logging, backlog 21).
5. This week: eaten against burned, and weight.
6. What you take: supplements, and coffee with the caffeine cut-off for tonight's bedtime.

Until logging exists, steps 2 and 3 show targets only and steps 4–6 are hidden.

### Data: your performance
1. Header "Last 12 weeks" (range picker).
2. Status: the sentence about the biggest change in your sports; records in the period in Display, against the period before.
3. Sport chips: All, Lifting, BJJ, Running, Swimming.
4. **One card per sport**, each opening its page:
   - Lifting: estimated 1-rep max lines and a row per main lift, with PR or "stuck N wk";
   - BJJ: mat time per week, heart rate in open rounds, the drop in the minute after a round;
   - Running: pace at your reference heart rate, best 5 km;
   - Swimming: pace per 100 m, best 1.5 km.
5. **Personal records:** a dated list, all sports.
6. **Your body:** Reserve on waking against Load per week, then VO2max, Weight, HRV and Asleep. Then "Every measure, and export" (Explore, Calendar, Accuracy, Export).

**Sport pages** (each a `ReadingPage`):

| Page | Contents |
|---|---|
| Lifting | 4 of 6 main lifts rising; a row per lift with sparkline and change; hard sets per body area against before; records; every exercise |
| Exercise | estimated 1-rep max per session (records filled); best at 1, 3, 5, 8 reps; weekly volume (deload grey); sessions; the method |
| BJJ | mat time per week by kind (drilling, positional, open rounds); your gas tank (heart rate in rounds, drop in the minute after); what you work on (technique tags); hardest sessions |
| Running | pace at reference heart rate per run; best efforts (1 km, 5 km, 10 km, longest); km per week; time in zones against the 80 % easy reference; runs |
| Swimming | first against last 500 m of each swim; best efforts (100 m, 400 m, 1 km, 1.5 km); km per week; last swim lap by lap |

## 5. Shared parts (`app/lib/design/sand_parts.dart`)
| Part | What it is | Used on |
|---|---|---|
| `PeriodHeader` | two lines, chevron, optional trailing buttons, drop-down slot | every tab |
| `VerdictBlock` | sentence, Display number with unit, label and status word, optional child (track or bar) | every tab |
| `LevelTrack` | 0–100 track: fill, used part, usual band, markers with labels | Today, Reserve Reading |
| `WhyRow` | three equal columns: label, value, arrow word; each tappable | Today morning |
| `NextCard` | lit card: "Next · HH:MM", program, title, cost bar (usual cost against room), Start; optional missed row with Later and Skip | Today, Activity |
| `LiveSessionCard` | lit, ember: elapsed, heart rate now and the session's curve, the set in hand, rest left, Set done, Open session | Today |
| `DoneCard` | ticked "Done · HH:MM – HH:MM", 4 stats, record row (sage) opening the exercise, "felt N of 10" from RPE | Today |
| `AgendaRow`, `NowRow`, `AgendaQuestion` | time column 40 pt, tinted icon tile (dashed when still to come), title, detail, chip; Now is a sand capsule and a hairline; a question row adds Yes and Something else | Today |
| `WeekChart` | 7 columns: done solid, planned dashed at usual cost, today split, usual-day band, weekday letters | Activity, Today |
| `CompactRow` | icon tile, two lines, chevron, optional rim | Tonight row, Eat row, Tomorrow row |
| `TonightCard` | in bed by, `TonightLine`, need parts, tomorrow | Sleep, Today evening |
| `SportCard` | sport icon, value against plan, progress bar, one line | Activity |

## 6. What has to exist underneath
| Need | Where | Task |
|---|---|---|
| Verdict engine | `data/verdict.dart` | R02 |
| A session's cost, from the person's resting HR | `data/training.dart` `sessionCost` | R03 |
| Usual cost of a planned session; hard days; planned week Load | `data/plan_cost.dart` | R03 |
| Live session state shared outside `SessionScreen` (rest end, set in hand) | `data/live_session.dart` | R08 |
| Skipped and moved planned sessions | schema 12, `PlanChanges` | R11 (Opus) |
| Lift trend and stall | `packages/metrics` | R13 |
| BJJ heart rate in rounds, drop in the minute after | `packages/metrics` | R14 |
| Running pace at reference heart rate | `packages/metrics` | R15 |
| Swimming laps and pace fade | swim logging + `packages/metrics` | R16 |
| Food logging | backlog 21, its own series | later |
