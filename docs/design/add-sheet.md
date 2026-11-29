# The + sheet: adding anything, from anywhere

Design team, 2026-10-31. Status: **decided** (§9). App briefs: `docs/tasks/M06`–`M09`. Mockup:  (canvas "SAND You, Add and Motion"). Not built yet.

Replaces "The + button" in [app-structure.md](app-structure.md) and the + lines in [tabs.md](tabs.md) and [ux-flows.md](ux-flows.md). Follows the owner's logging preferences ([session-logging.md](session-logging.md), memory: no arithmetic, load then reps, plate taps, judge by taps). Motion is in [motion.md](motion.md).

Code today: `app/lib/screens/add_sheet.dart` (`showAddSheet`), opened by the + in Today's header (`today_screen.dart` about line 464; long-press starts the next planned session). The start flow is `showStartSheet` in `screens/training/start_flow.dart`.

---

## 1. What it is for

The strap records that you moved, slept and trained. The + is for **what the strap cannot know**: that you are about to start a session, what you weighed, what you ate, how the day felt, and something you did while the strap was off or flat.

Measure of success: **taps from wherever you are to done.** Each flow below states its count.

### What is wrong with it today (Simulator, 2026-10-31)
1. Only on Today, though the owner adds things from every tab.
2. A flat list of five rows, the same at 07:00 and 22:00. "A program" is second, though it is used once a month.
3. Nothing about now: the session planned at 18:00 is one more tap inside "Start a session".
4. Weight opens the keyboard: the owner types "76.4" every time.
5. No way to add a note (alcohol, sick, late coffee) or something done while the strap was flat.
6. The sheet covers the tab bar; [system.md](system.md) says sheets open above it.

---

## 2. Where the + lives

**Beside the tab bar, on every tab** (§9.1).

- A glass circle, 56 pt, to the right of the tab bar capsule, the same glass and height as the capsule. The + is drawn in `sand` (the only sand glyph on the bar). The capsule narrows by 64 pt to make room; five tabs at about 57 pt each still fit "Nutrition" at the tab label size.
- This is the iOS 26 pattern (a separate circle beside the tabs, as Music and Photos do for search), and it sits under the thumb.
- When the bar slims on scroll, the circle slims with it to 48 pt.
- It stays on pushed pages (Readings, You), since the tab bar does.
- **Hidden** inside a live session screen (lift, BJJ, run): those have their own + for exercises, and the session is the thing being added to.
- Today's header loses its +; the avatar stays alone on the right.
- **Long-press** the + starts the suggested session straight away (§4, rule 3), as long-press does today. A medium haptic, no sheet.

If the owner changes this after the mockup: the same + in every tab's `PeriodHeader` actions, top right. Everything else in this doc holds.

---

## 3. The sheet

```
                ───
Add
╭─────────────────────────────────────╮  ← the suggestion: one lit card,
│ ▶  Upper A · 18:00                   │     only when one applies (§4)
│    6 exercises · about 22 pts  Start │
╰─────────────────────────────────────╯
╭────────────────╮ ╭────────────────╮
│ ▶              │ │ ⚖              │   ← four tiles, always in
│ Session        │ │ Weight         │      the same place (§3.2)
│ Any sport      │ │ 76.4 kg · Tue  │
╰────────────────╯ ╰────────────────╯
╭────────────────╮ ╭────────────────╮
│ ✎              │ │ ↺              │
│ Note           │ │ Done earlier   │
│ How today went │ │ Strap off?     │
╰────────────────╯ ╰────────────────╯

Set up
A program  ·  A place  ·  An exercise     ← quiet text links
```

### 3.1 The frame
- Rises **above the tab bar**, which stays visible. The + turns 45° into × while the sheet is open; tapping × closes it.
- Corners 28, grabber, `surface` fill, page dimmed under it (black at 40 % dark, 20 % light).
- Height fits its content (about 440 pt), never full screen except Food.
- Always opens on this first page; it never remembers a sub-page.
- Closes by drag, by tapping the dimmed page, or by ×.

### 3.2 The four tiles: fixed places, live words
2 × 2 `DashCard`-sized tiles (each 84 pt tall), icon tile in the item's hue, title in Headline, one live line in Footnote.

| Place | Tile | Hue | Line |
|---|---|---|---|
| top left | **Session** | ember | "Any sport", or "Upper A planned" when one is |
| top right | **Weight** | sage | "76.4 kg · Tue"; "Not yet" when never logged |
| bottom left | **Note** | sand | "How today went"; "Alcohol, late coffee" when today has tags |
| bottom right | **Done earlier** | ember | "Strap off?"; on a gap day, the words of rule 5 (§4) |

**The tiles never move.** Earlier docs said "recently used options float to the top"; that is dropped, because moving targets break muscle memory and cost a look every time. The **suggestion** (§4) carries all the adapting.

**When food logging exists** (backlog 21), Food takes the top-right place (sage), Weight moves bottom left, Note bottom right, and "Done earlier" becomes the first link under Set up. Until then Food does not appear: no placeholders.

### 3.3 Set up
One line of three sand text links in Subhead: **A program · A place · An exercise.** "Your body" joins them only while the profile is incomplete. These are rare, so they are small.

---

## 4. The suggestion: how the sheet adapts

One lit card at the top, holding the single most likely thing **now**. At most one; often none. One function `addSuggestion(now, tank, plan, live, gaps, fromTab)` decides, taking the first rule that applies:

| # | When | Card | Action |
|---|---|---|---|
| 1 | A session is open | "Back to Upper A · 24 min" (ember rim) | **Open** |
| 2 | An auto-detected activity has ended and is not confirmed (the N15 state) | "Confirm a 45 min run · 18 pts" | **Confirm** (the activity's confirm sheet) |
| 3 | A planned session is due: from 2 h before its time, or an untimed one before wind-down, and not done | "Upper A · 18:00" / "6 exercises · about 22 pts" | **Start** |
| 4 | Within 3 h of waking, no weight today, and you weighed at least once in the last 14 days | "Morning weight" / "Last 76.4 kg on Tue" | **Log** |
| 5 | Today had a flat or off-wrist gap (`gapsBetween`) longer than 30 min with no session in it | "While your strap was flat" (confirmed), "…was off your wrist", or "While your strap wasn't recording" (flat, not confirmed) / "10:20–13:05. Add what you did." | **Add** |
| 6 | From wind-down − 90 min, no note today | "A note on today" / "Anything that might show tonight?" | **Add** |
| — | None of these | no card; the tiles move up | — |

**The tab it is opened from** goes first among the rules that apply (it never makes one up):
- Activity: rules 1, 2, 3, 5.
- Sleep: a note on **last night** before 12:00 ("Alcohol or a late coffee?"), else rule 6.
- Nutrition: rule 4, then Food when it exists.
- Today and Data: the order above.

Two plans in one day: rule 3 shows the next one; the other is first on the Session page.

---

## 5. Every step after a tap

In-sheet steps slide forward inside the sheet (content moves 24 pt and fades, the height follows; [motion.md](motion.md) §5.5). A ‹ at the top left steps back. Each flow ends by closing the sheet and confirming with a toast above the tab bar, with **Undo** for 5 s ([motion.md](motion.md) §5.10).

### 5.1 Start a planned session (from the suggestion): 2 taps, or 1 long-press
1. **Start** on the card: the sheet closes, a medium haptic, the session screen pushes on the current tab, ready with its exercises (lift), round plan (BJJ) or route (run).
2. Nothing else to answer.

### 5.2 Session tile: 3 taps
1. **Session** → the Session page: "Planned today" first (each with time and cost bar, the done one ticked), then **Any sport**: a 3 × 3 grid of sport tiles (Lifting, BJJ, Run, Walk, Ride, Swim, Football, Mobility, Other) in that fixed order, with icons.
2. A sport:
   - Lifting: an empty session screen, the exercise picker open, your usual exercises for this place and hour first;
   - BJJ: the round plan (`RoundPlanHero`), with your last plan filled in;
   - Run, Walk, Ride: the GPS screen, route picker one tap away;
   - Swim, Football, Mobility, Other: a plain timed session with Finish.
3. The session's own Start.

### 5.3 Weight: 3 taps, no typing
1. **Weight** → the Weight page:
   - the last weight in Display (64), "kg" beside it;
   - under it, a **ruler**: ticks every 0.1 kg, longer and labelled every 1 kg, the centre line in sage. Drag sideways to change; a selection haptic per 0.1 kg, a light one per whole kg;
   - **−** and **+** either side of the number, one tap = 0.1 kg, for a small change without dragging;
   - Footnote "Last 76.4 kg on Tue · 0.3 kg down on the month".
2. **Save** (primary, sage) → the number settles, a light success haptic, the sheet closes.
3. Toast "Saved 76.2 kg" · Undo.

A weight that is the same as last time is still saved (a weigh-in is data); that is the 3-tap case. Typing is offered only through VoiceOver's adjustable action and a long-press on the number, which opens the keypad, for a big change after a holiday.

### 5.4 Note: 2–4 taps
1. **Note** → the Note page:
   - **For:** Today | Last night (a `Segmented`; Last night before 12:00, Today after);
   - **Tags**, as chips that toggle and save at once: Sick · Injured · Alcohol · Late coffee · Late big meal · Travel · Stressed · Period (shown only when Body says female; owner question 2). A selected chip fills sand at 14 % with a tick;
   - **Anything else:** one text line; the keyboard opens only when it is tapped.
2. A chip or two.
3. **Done** → the sheet closes; toast "Noted for today" · Undo.

Where it shows: a "Note" row on that day's agenda on Today ("Alcohol, late coffee"), and a mark on the night in Sleep. Whether a tag keeps a day out of your normals is Science's call (request N2).

### 5.5 Done earlier: 3–5 taps
For something the strap missed or couldn't name: strap flat, off for a swim, a session from yesterday.
1. **Done earlier** → the sport grid (as 5.2).
2. A sport → **When**:
   - first, **unconfirmed activities the strap found** in the last 36 h, each a row "Yesterday 17:10–18:02 · 52 min · 21 pts"; one tap picks it (then step 4);
   - else **Started** (a time wheel, starting an hour ago rounded to 15 min) and **For** chips: 30 · 45 · 60 · 90 min · Other (a wheel).
3. If that time has no strap data (a gap): **How hard was it?** Effort chips 1–10, saved as the session's effort. It does not make a cost: a session without heart data reads "not measured" (Science S5).
4. **Add** → toast "Added BJJ · 17:00–18:00" · Undo; with a strap activity picked in step 2 it adds "· 21 pts". For Lifting and BJJ the toast also offers **Add sets** / **Add rounds**, which opens the session's summary to fill in, values prefilled from the plan or last time.

### 5.6 Set up links: 2 taps
The sheet closes, then the page pushes on the current tab: Programs, Places (add a place, map open), the exercise library (new exercise).

### 5.7 Food (when built): 2 taps for a repeat
**Food** → the sheet grows to full height: search at the top (keyboard closed), then "Same as yesterday" chips per meal and your recent foods. One tap on a recent food logs it at the meal set by the hour. Full design belongs to the food logging work (backlog 21); this only fixes its entry point.

---

## 6. Other ways in

- **In context:** Activity's Next card Start starts directly (5.1). Nutrition's own + (later) opens the sheet straight on Food.
- **Home Screen quick actions** (long-press the app icon): "Start Upper A" (the planned session, when there is one), "Weight", "Note". They open the same pages. (Platform request P-A2; later.)
- **Notifications:** N15 opens the confirm sheet (rule 2's target) directly.

---

## 7. States

- **A live session is open:** the + stays on other tabs and rule 1 leads. Inside the session screen the + is hidden.
- **Looking at a past day** (Today's period picker): the sheet adds to **today**, but "Done earlier" and "Note" start on the shown day ("Note for Thu 15 Oct").
- **No strap paired:** everything still works; "Done earlier" has no strap list and always asks how hard.
- **First run:** no weight ("Not yet"), no plan: no suggestion, the four tiles and Set up with "Your body".
- **Reduce Motion, both themes:** [motion.md](motion.md); tokens only.

---

## 8. Requests

**App:** rebuild `add_sheet.dart` as above, with the in-sheet pages; move the + from Today's header to the tab bar; `addSuggestion` in a new `app/lib/data/add_suggestion.dart`; toasts with Undo.

**Platform / Opus (schema):**
- W1. A **weight log** (time, kg), not just the profile's one value. The profile's weight becomes the latest entry.
- N1. **Day notes and tags** (day, night-or-day, tags, text). The existing `JournalAnswers` table (source, day, question, yes, notes) might hold them with source `sand`; Opus decides.
- A1. Not needed: `startSession` takes a start and end, and `TrainingSessions.rpe` already holds effort.
- P-A2. Home Screen quick actions (`UIApplicationShortcutItem`), updated with today's planned session. Later.

**Science:**
- N2. Which tags keep a day or night out of your normals (Sick, Travel, Alcohol?), and whether they explain a verdict ("Alcohol last night") on Today.
- S5, answered (gaps doc §6): a session with no heart data reads "not measured", so §5.5 asks effort for the record only.

**Design** (briefs M01, M02): `AddTile`, `SuggestionCard` (a `CompactRow` with a trailing action), `WeightRuler`, `TagChips`, `SandToast` and the tab bar's + circle into `app/lib/design`.

---

## 9. Decided

**Decided 2026-10-31 by the Lead** (the owner asked the Lead to decide): every recommendation accepted. The owner may change any of them after seeing the mockup.

1. **Where the + lives: decided, beside the tab bar on every tab.** It is under the thumb and the same on every screen.
2. **Note tags: decided, as listed:** Sick, Injured, Alcohol, Late coffee, Late big meal, Travel, Stressed, and Period (only when Body says female). More can be added later, but each new tag needs Science to say what it does.
3. **Weight: decided, the ruler with − / +,** no keyboard; most weigh-ins are within 1 kg of the last.
