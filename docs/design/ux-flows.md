# How SAND behaves: states, flows and interactions

Status: decided 2026-10-19, before building the tabs in `tabs.md` and `sleep-tab.md`. The layouts say what is on screen. This file says how it behaves over a real day, when data is missing, and when you touch things.

## App-wide

### Every number is honest about how fresh it is
- **Live** (a sand dot) shows only while the strap is connected and has sent data in the last 2 minutes.
- Otherwise the avatar ring turns grey and the hero's context line ends with "Synced 40 min ago". Numbers never pretend to be live.
- **Pull to refresh on any tab** syncs the strap now: a light haptic, then the values count up to their new levels.
- **Strap off or not seen for 6 hours:** one quiet line under the hero, "Strap not seen since 09:12", with Reconnect. It is never a modal.

### Learning, the first days
Until there are 7 nights, numbers that need your normal say **Learning**. The hero sentence says what is coming: "4 more nights and SAND knows your normal." Tiles and rows still show values; only verdicts wait.

### Any day, not just today
- **Today and Sleep:** tap the title to open a month calendar sheet. Days with data are marked; the selected day replaces today.
- **On a past day:**
  - the title becomes the date, with a "Back to today" pill;
  - Today shows that day's timeline with no Now, no Next and no live dot;
  - Sleep shows that night in its morning state.
- **Swipe left and right on the hero** to step a day back or forward.

### A session in progress
- **A mini bar sits above the tab bar on every tab:** sport icon, elapsed time, heart rate, and Pause or Next set.
- Tapping it returns to the live session.
- The lock screen shows the same as a Live Activity.

### Readings (detail screens)
- Every tap on a number opens its Reading: the same hero, chart, sections, method layout.
- **Back:** swipe from the edge.
- **Charts:** scrub with one finger; the readout line above the chart shows the values under your finger, and the hero does not change while scrubbing.
- **VoiceOver:** each chart has a one-sentence summary ("Heart rate fell to 49 at 04:10, within your normal").

### Notifications (each one off by default except the first two)
1. Morning briefing after waking and syncing: the Today sentence and the hero number.
2. Bedtime: 30 minutes before tonight's suggested time.
3. Session reminder, an hour before a planned session.
4. Illness watch, when skin temperature, resting heart rate and HRV all move the wrong way.
5. Unsure detections, gathered into one notification in the evening.

### Widgets
- Reserve now (small, ambient).
- Tonight's bedtime (small).
- Next session with Start (medium).

### Accessibility
- **Dynamic Type:** at the larger sizes the three tiles on Today stack into rows, and hero numbers cap at 1.4×.
- **Colour never carries meaning alone:** each status also has a word.
- **Touch targets:** 44 pt minimum.
- **Reduce Motion:** turns count-ups and chart drawing into cross-fades.

## Today
**The sentence changes with the day:**
- Morning: what today can hold ("Room for a hard session").
- Midday: how it is going ("On track; your run cost less than usual").
- Evening: tonight ("Wind down from 22:30 to be in bed by 23:00").

**Timeline:**
- **Past moments, one line each.**
  - Tapping one opens its Reading: the session summary, the night, or the stress stretch.
  - Walks and commutes are grey. Three or more in a row fold into "3 walks, 42 min", which taps open.
  - Meals appear as small sage lines with calories, so the day reads as one story.
- **Unsure detections** ask "Was this football?":
  - Confirm keeps the label;
  - a tap on the row opens the one-tap correction sheet (sport, or "not exercise").
  - Answering here also clears the banner on Activity.
- **Now:**
  - It always sits on screen when you open the tab.
  - The list scrolls so Now is just above the fold on first open each hour.
- **Next:**
  - the next planned session, with Start;
  - long-press Start for "Move to tomorrow" or "Skip";
  - later planned items follow as dashed lines.
  - With nothing planned the card is not shown; a rest day says so in the sentence.
- **Bedtime** ends the timeline and opens Tonight on the Sleep tab.

**Tiles:**
- Each opens its Reading: Load (today and the week), Stress (the day band, the calm and stressed stretches), Movement (steps, active minutes, heart rate all day).
- **Long-press +** starts the planned session directly.
- **The + sheet:** Start, Log and Create, with recently used items first.

## Sleep
**State switch:** the evening state starts 4 hours before your usual bedtime, and the morning state after waking is detected. A small "Last night" or "Tonight" switch at the top lets you flip by hand; it resets at the next change.

**Morning, when the night is not final yet:**
- The hero says "Still syncing last night".
- The values that exist show "Still updating".

**No night recorded:**
- "No night recorded. Wore the strap? Sync now."
- It never shows zero hours.

**Naps** are part of the night card when they happened ("plus a 25 min nap"), and in Every night.

**Stages:**
- The new stager has passed the lab benchmark (κ 0.43, Apple Watch data). It still has to be checked against WHOOP nights.
- Until then stages stay off. Once switched on they show inside the night chart, marked Estimate.

**The Tonight card** opens a planner:
- your wake time for tomorrow (from your usual, or the calendar);
- the suggested bedtime, and what it is made of;
- the wind-down reminder on or off;
- an alarm through the iOS Clock (AlarmKit).

**Overnight body rows** open each metric's Reading: 30 nights, your normal and what moved it.

## Activity
**Week chart:**
- Tapping a day filters Recent to that day; tapping again clears it.
- The current day is bright and other days are normal.

**Program checklist:**
- **Swipe a row:** Skip, or Move to another day.
- **A missed session** shows the next day as "Missed Friday: do it today?", with Move.
- **Several programs** are merged by day, each row naming its program.
- **No program:** the section becomes "Build a program", with Import and Start from a template.

**Start:**
- The pill opens the start sheet: planned sessions first, then Run, Walk, Ride (GPS), Lift, BJJ, then any sport.
- Choosing one opens the live session.

**Confirm banner:**
- Yes keeps the guess.
- Edit opens the correction sheet.
- After a correction, the detector learns from it (`docs/metrics/41`).

**Recent:**
- One card per activity: logged and detected merged, with no duplicates.
- A detected bout that overlaps a logged session joins it.

## Nutrition
**Targets:**
- Set once from a goal (cut, maintain, gain) in a first-run card on this tab; changeable in You.
- The daily target comes from your measured expenditure. Once there are 2–3 weeks of weight and intake, it adapts the way MacroFactor's does.
- **Calories burned are shown, not eaten back.** Today's "burned so far" is information; the target already includes your usual activity. This avoids double counting, which is the most common way calorie apps go wrong.

**Logging is fast:**
- The + opens search with recents and favourites before any typing.
- Barcode is one tap away; quick-add takes calories and protein only.
- The meal is set from the time of day; a long-press on a meal copies it to today.

**Nothing logged yet:** the hero says "Nothing logged yet" and the chart is replaced by "Add breakfast". Bars never show empty targets as failure.

**Supplements:** a tap ticks one off; a long-press opens its evidence and dose.

## Data
- **The range picker applies to every chart in Data:** 4 weeks, 3 months, 1 year, all.
- **Sports rows** list only the sports you have done. Each opens its section in `app-structure.md`.
- **The featured trend** is the metric that moved most against its normal this month, with real change (beyond the smallest worthwhile change). If nothing moved, it says "A steady month" and shows HRV.
- **Search** finds any metric or exercise by name and opens its Reading.
