# Analytics language: "Readings"

Status: decided 2026-10-18; Reading shape revised 2026-10-19. Every screen that shows a measurement (sleep, Reserve, overnight refill, Load, HRV, resting heart rate, breathing, Explore) is a **Reading** and follows this document, so the app reads as one continuous instrument. Components: `app/lib/design/analytics.dart`, `trend_chart.dart`, `night_chart.dart`, `day_chart.dart`.

## A Reading answers one question
Revised 2026-10-19 (owner: "these need to give proper analytics, not dump random things"). The plan for every Sleep Reading is in the Sleep map artifact; components are in `app/lib/design/reading_kit.dart`, and the finding rules are in `app/lib/data/findings.dart`.

A Reading opens to answer the question its card raises. It doesn't list everything SAND knows about the metric. It has five parts, in this order, and leaves out any part that has nothing true to say.

1. **The answer** (above the fold):
   - Eyebrow: the metric and when ("Last night", "Today so far").
   - Hero: the same number as the card that opened it, in tabular digits, units small and grey. Durations are "5 h 24 m".
   - Verdict: one chip against *your* normal ("Usual", "Above usual", "Below usual", "Learning").
   - Story: one or two plain sentences saying what it means for you.
2. **The picture:** exactly one chart, the one that answers the question (see "Choosing the chart"). It can be scrubbed.
3. **What stands out** (`Findings`):
   - Up to three findings. Each is a sentence plus a small chart that proves it (`FindingCard`).
   - A finding appears only when its rule fires; the rules and thresholds live in `findings.dart` and are tested.
   - With nothing notable the section says "Nothing unusual this week" and never shows a filler finding.
   - Order: anything that needs attention first, then what changed, then what is going well.
4. **Compared with:** one comparison, usually this week against your normal (`CompareDots`), or this week against last.
5. **What to do:** one line, only when there is a real action (`ActionLine`).

Then one row, `DetailLink` "Every night and how it's measured", opens **level 3**: full statistics (the per-metric list below), every row behind the chart (most recent first, a night opens that night), and the method. Level 3 is for checking, not for reading every morning.

**Statistics become sentences.** On a Reading itself: no SD, z, n, CV or tables of numbers. Say "in the middle of your normal", "3 bpm above your normal for 3 nights", "the most up and down week in a month". The numbers stay available on level 3.

**One home per number:** a Reading never repeats another Reading's metric as a value of its own. It may refer to it in a finding and link there (Overnight refill's drivers open HRV and resting heart rate).

### Level 3 statistics, per metric
| Metric | Statistics |
|---|---|
| HRV | n, latest, 7-night rolling mean, mean, SD, latest z, trend, and the 7-night CV of ln RMSSD (Plews 2012) |
| Resting heart rate | n, latest, 7-night mean, mean, latest vs mean, SD, trend |
| Breathing | n, latest, mean, latest vs mean (+1 /min is the illness flag), SD, min–max |
| Sleep, the night | window, awake inside it, awakenings and their total, mean sleeping HR, lowest 30 min and when it came, clean HRV windows, HRV first vs second half |
| Sleep, across nights | n, mean, SD (consistency), 7-night mean, min–max, latest vs mean, trend |
| Overnight refill | each input's value, z, weight and contribution to the composite |
| Reserve | the forecast's expected value, 50 % and 80 % ranges, back-test error, fitted effects |
| Load | time and share in each heart-rate zone |

A trend is shown only from 10 values, as a slope per week ± 95 % interval. No sign appears on values that round to zero.

## One chart grammar
Revised 2026-10-18 after the taste-skill audit ("tells" registry and critique rubric, github.com/leonxlnx/taste-skill): quieter, fewer marks, nothing that is not data.

| Thing | Always drawn as |
|---|---|
| A chart | one plot, or up to three **bands** on one time axis, separated by real space |
| A band | a label row above it: the name on the left, its range or one callout on the right ("46–94 bpm") |
| The metric | its own hue; lines 1.8–2 pt, smoothed with monotone cubic interpolation, which never invents a peak or dip; bars rounded, with gaps |
| Noisy minute data | a short rolling mean (heart rate ±4 min) before smoothing |
| Your normal | a soft band of the metric's hue at about 9 %; the legend names it, nothing is written inside the plot |
| Latest / now | a filled dot with a canvas-coloured ring |
| Estimate or forecast | the same hue, dashed and lighter |
| Missing data | a gap, never interpolated |
| Grid | none inside the plot; one baseline under the last band with small ticks and time labels (every 1, 2 or 3 h by span; dates at the ends and the middle) |
| Annotations | at most one per band (e.g. "lowest 49" at the trough) |
| Scale | fitted to the data with padding, never a fixed 0–100 that flattens the shape |
| Legend | only on single-plot charts; on banded charts the label rows are the legend |
| Scrub | a thin vertical line across all bands; the values go in the readout line above the chart, which stays empty until you touch |
| Fills | flat and light (8–12 %), never gradients; no shaded blocks |

## Choosing the chart: by the question
Pick the chart for what the reader is asking, never for variety (after Datylon's chart catalogue, 2022, which sorts charts by function).

| Question | Chart | In SAND |
|---|---|---|
| How does a level move over days? (HRV, resting heart rate, morning level, weight) | Smoothed line with your normal as a band; the axis fits the data | `TrendChart` |
| How much each day? (Load, steps, calories, active minutes) | Columns from zero: a total is an amount, so its length must start at zero | `DayColumns` |
| Did I reach it? (sleep need, steps, protein, calories) | Bullet: the bar is the value, the tick is the target | `BulletMini` |
| What is it made of? (stages, resting vs active energy, macros) | One stacked bar, parts of 100 %; never a pie | `BarMini(parts:)` |
| When did it happen? (sleep windows, activities in the day) | Range bars on a clock axis | `SleepWindowsChart`, the day chart |
| What happened through the night? | Hypnogram: one row per stage, steps between | `Hypnogram` |
| How is time spread across zones? | Horizontal bars, hardest at the top | `ZoneBars` |
| How do two measures relate? (sleep vs next morning) | Scatter with the fitted line; only with 14+ points | Data, later |
| Now against usual (this week vs your normal) | Dumbbell: two dots joined | Data, later |

Not used: pie and donut (angles are hard to compare), radar (hard to read), 3-D anything, dual axes with different units (put them in two aligned charts instead, the Together view).

## Type and surfaces
- **Five sizes, far apart:** 12, 15, 19, 30, 60. One face, Geist; numbers use its tabular figures. No monospace voice.
- **Section titles:** sentence case at 19. No small tracked capitals anywhere.
- **No hairline dividers between rows:** structure comes from space and tone. Tables alternate a surface tone; tiles are a surface tone step with no border.
- **Status:** status words (Measured, Estimate) are plain coloured text, not outlined pills. Verdicts are a filled tone pill.
- **No middle-dot strings:** lists in text use commas.

## Colour: five families
Every hue is from the same desert-dusk palette, at similar lightness, so screens read as one set. Each family has a strong tone (lines, numbers) and its 10–18 % tint (bands, fills).

| Family | Means | Dark | Light |
|---|---|---|---|
| Sand | Reserve, the tank (and the brand) | #EBC594 full → #8E7F70 drained | #A9732F → #9A8B7C |
| Dusk | sleep, breathing | #96A3EC | #4E5DBE |
| Sage | HRV, overnight refill, better than usual | #86C9A6 | #2E8A63 |
| Rose | heart rate | #EC8C9C | #C44A63 |
| Ember | Load, activity, what was spent or disrupted (softer tone) | #E9906A / #D99A7C | #C25F33 / #B0694A |

Neutrals are warm: the icon's black and the brand cream. Red (#F2665A / #C9362B) is kept out of this table on purpose.

## Colour and words
- **Colour carries data:** each metric owns one hue. Better than usual uses `positive`; worse uses secondary text, not red. Red is only for real warnings (sensor fault, illness signal). Sand is the brand and Reserve: the tank is SAND.
- **Status words are a fixed set:** Measured, Estimate, Learning, Usual, Above usual, Below usual, Still updating.
- **Signed changes** use a real minus sign: "−8 vs usual".
- **Usual** is your median over the last 30 nights or days, once there are 3. Your **normal** is mean ± 0.5 SD, once there are 7 (smallest-worthwhile-change convention, Hopkins). Below those counts the screen says "Learning".

## Summary first, never hidden
- The Today screen is the glance across all Readings.
- Each panel on Today opens its Reading.
- The Body hub lists every metric with its value and verdict, and each row opens the full Reading.
