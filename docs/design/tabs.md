# Today, Activity, Nutrition and Data

> Superseded for Today, Activity, Nutrition and Data by [redesign-2026-10.md](redesign-2026-10.md) (2026-10-20).

Status: wireframes for review, 2026-10-19. These are built on `system.md` and follow the screen template: header, hero, one chart, up to three sections, links. Sleep is in `sleep-tab.md`.

## Today: how am I, what should I do, live
Lead hue: sand. Revised 2026-10-19 (v2): the Reserve line chart and the "So far today" rows were cluttered and abstract.

- **Header:**
  - the + (filled sand, the one add button in the app);
  - the avatar, whose ring is the strap battery. Tapping it opens You and the strap.
- **Hero:**
  - a sentence: what to do today, plus one thing for tonight;
  - Reserve now in Display;
  - "Woke at 82, about 41 by bedtime".
- **Three tiles: the day so far as pictures.** Each tile is a number plus one small picture, and opens its Reading.
  - **Load:** a bar against the usual-by-now tick.
  - **Stress:** the waking day as a stripe of calm and stressed stretches.
  - **Steps:** hourly columns, the rest of the day empty.
- **"Your day", a vertical timeline:**
  - the past sits above a **Now** line and the future below it, on a dashed spine;
  - past moments are one line each with what they did to Reserve, as a small chip (+38 sleep, −8 run). Unsure detections ask "Was this football?" with Confirm;
  - the **next planned session** is the rim-lit card with Start, placed in the timeline right after Now, at its time;
  - **bedtime** ends the day, with the Reserve expected to be left.
- Reserve's own chart moves to the Reserve Reading (tap the hero).

## Activity: what am I doing, and this week
Lead hue: ember. Revised 2026-10-19 (v2): the first half stays; the second half was a generic start card and a plain list.

- **Header:** Programs, and a Start pill that opens the start sheet (Run, Lift, BJJ, any sport).
- **Hero:**
  - sessions done against planned, and how the week compares;
  - Load this week in Display, against your usual.
- **Chart, the week:**
  - day columns from zero: training solid, walks and play faded, planned dashed;
  - your usual range as a band.
- **"Week 3 of <program>":**
  - the week's planned sessions as a checklist: done items show their key result, today's item has Start inline;
  - "Program" opens the program;
  - with several programs, they are merged by day.
- **Confirm banner:** one tinted strip per unsure detection ("Football at 13:02?", Yes, Edit). It disappears when answered.
- **Recent, as cards:**
  - each activity is a card with its sport's three key numbers and one picture: the route for runs, walks and rides, then a zone strip; PRs highlighted for lifts;
  - "All" opens the full history.

## Nutrition: am I eating for my goal today
Lead hue: sage.

- **Header:** barcode scan, and + (add food).
- **Hero:**
  - a sentence on how the day is going, naming the one thing left (usually protein);
  - calories left in Display;
  - the target and what the strap says you have burned so far.
- **Chart, "Against your targets":** bullet bars for calories, protein, carbs and fat. Protein and calories lead at full strength; carbs and fat are lighter.
- **Meals:**
  - each meal with its foods in one line, calories and protein;
  - "Add" for the next meal in the tab hue.
- **Body:**
  - weight and its 2-week trend;
  - supplements taken today.

Energy balance over weeks lives in Data, Weight and energy.

## Data: how am I trending, and why
Lead hue: none. Each row and chart carries its own metric's hue.

- **Header:** search (any metric) and a range picker.
- **Hero:**
  - this month in one sentence;
  - the biggest real change in Display (here, aerobic fitness +6 %).
- **Chart:**
  - the trend that moved most this month, chosen automatically, with your normal;
  - a caption says why it was picked.
- **Sections:**
  - **Sports:** Lifting, Running, BJJ, Training load. Each row shows one current number.
  - **Body:** Sleep; Heart and HRV; Weight and energy.
  - **Understand:** What moves your numbers; Reports; Explore any metric.
- Export and methods sit at the bottom of Understand.

## Shared decisions
- **The + is only on Today.** Activity and Nutrition have their own in-context add (Start card, + for food), which open the same sheet filtered to that tab.
- **One hero number per tab:**
  - Today: Reserve now.
  - Sleep: hours asleep, or tonight's bedtime in the evening.
  - Activity: Load this week.
  - Nutrition: calories left.
  - Data: the month's biggest change.
- **The theme's light takes the tab's hue:**
  - sand on Today;
  - dusk on Sleep (warm in the morning, dusk at night);
  - ember on Activity;
  - sage on Nutrition;
  - faint sand on Data.

## Open questions
1. Should Today's sentence come from rules only, or should an on-device model write it from the rules' output?
2. Should Data's "biggest change" also come with a notification, as the monthly report?
3. Nutrition targets depend on a goal (cut, maintain, gain). Should it be set once in You, or on the Nutrition tab?
