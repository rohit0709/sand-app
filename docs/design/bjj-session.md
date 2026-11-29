# BJJ session: the live screen, the lock screen and the recap

Status: agreed with the owner on 2026-10-22 (mock rounds 1–4). Feature: docs/features/bjj-live-session.md. Mock: claude.ai artifact "SAND BJJ live mock" . Its artboards are the reference for every number below. The mock is drawn dark only; light uses the same tokens from `context.signal`.

**Aim: exact rounds, logged while fresh.**
- Rounds come only from SAND's own round timer, which the owner matches to the gym's buzzer.
- Each round is logged in the rest that follows it.
- After class you only fill gaps.

## 1. Flow

| Phase | What shows | Where |
|---|---|---|
| Before rounds | Mat time and heart rate; the setup (§3) | app |
| Round | Countdown, round n of N, heart rate, End round early (§4) | app + lock screen (§6) |
| Rest | Rest ring, "Log round n" (§5), Sit out next, +1 round, Start now | app + lock screen (§6) |
| Rounds ended | The recap (§7), then what you drilled (§8), then tweaks and class effort (§9) | app |
| Done | The summary (§10) | app |

- Starting BJJ opens "Before rounds" at once. Mat time counts from then.
- Round 1 starts only on "Start round 1".
- A class with no drilling starts round 1 straight away.

## 2. Colours

| Use | Token |
|---|---|
| Rounds: blocks, the round ring, Start | `strain` (ember) |
| Rest: the ring, rest gaps in the timeline | `recovery` (sage) |
| Selected, and subs you got | `sand` on `sand` at 18 % |
| Subs you got caught in | `strain` on `strain` at 16 % |
| Heart rate | `heart` |
| "No subs" / "Nothing hurts" selected, ✓ logged | `recovery` on `recovery` at 14 % |
| Sat-out round | hatched `hairlineStrong`, 45°, 2 pt on, 4 pt off |

Cards are `surface` at radius 24. Rows inside cards use `surfaceRaised`. The light source is the usual radial top right: sand on the setup and the recap, sage during rest.

## 3. Before rounds: the setup

The page is full height (393 × 852 reference) with a 16 pt gutter. From the top:

1. **Top line** (44): "BJJ · 32 min on the mat · ● 124 bpm" (caption, `textSecondary`; the dot breathes), and `Finish` in sand on the right.
2. **Plan hero**, centred, 14 pt below:
   - "ROUNDS" (11, tracking 2.6, `textTertiary`);
   - "6 × 5:00" in 76/200 tabular, with the "×" at 34/200 `textTertiary`;
   - "1:00 rest · 41 min of rounds" (15, `textSecondary`).
   - Open count shows "∞ × 5:00" and "until you stop".
3. **Timeline** (22 pt tall, 16 pt below):
   - one ember block per round with flex = round seconds, radius 6;
   - between rounds, a 6 pt sage bar with flex = rest seconds (at least 3 pt wide);
   - in open mode, blocks after the 4th are ember at 25 %;
   - under it: "Start on the buzzer" on the left, "done about 19:17" on the right (12, tabular).
4. **Wheels card** (`surface`, radius 28, 18 pt below):
   - three `ListWheelScrollView` columns of equal width: ROUNDS (1–10, 12, ∞), EACH (2:00, 3:00 … 8:00, 10:00), REST (0:15, 0:30, 0:45, 1:00, 1:30, 2:00, 3:00);
   - item extent 40; the centre item is 56 tall and 30/400 `text`; neighbours are 20/300 `textTertiary`; outer items are 17/300 `hairlineStrong`;
   - one highlight band behind the centre row across all three columns: `surfaceRaised`, radius 16, 1 pt `hairline` inset;
   - snap to items, with a selection haptic on each step.
5. **Presets row** (56 tall, 12 pt below): three tiles, each with a name and "6 × 5:00 · 1:00".
   - Sources: the last class, the owner's most used plan, and the plan from today's program when there is one.
   - The tile matching the wheels has an ember border and an ember tint.
6. **Goal line** (12 pt below): a 1 pt `hairline` outline, radius 20. It reads "To beat today" (12, `textTertiary`) over the goal text (15), with `Change` on the right.
   - Change cycles through: drop in the minute after, average heart rate on the same rounds, rounds rolled.
   - The default is the last goal used.
7. **Start round 1**, pinned 30 pt from the bottom:
   - 64 pt tall, radius 32, ember fill, `canvas` text 18/600;
   - a slow glow (2.4 s);
   - under it: "The strap buzzes at every start and end".

## 4. Round (in the app)

Same frame as §5. The ring is ember and counts down "1:48 · left". The log card is replaced by:
- live heart rate, large;
- a 40 s heart-rate line;
- `End round early`, an outlined button 52 tall.

## 5. Rest (in the app)

From the top:

1. **Top line** as in §3.
2. **Round segments** (8 pt): one flex segment per planned round.
   - done: `sand`;
   - next: sand at 45 %;
   - to come: `hairline`;
   - sat out: hatched.
3. **Rest card:**
   - a 104 pt sage ring (7 pt stroke) showing "0:41" (30/500) and "rest left";
   - beside it:
     - "Round 3 done" in sage;
     - "5:00 · peak 184";
     - "↓ 24 so far · beat 27", with the goal part in sand;
     - "Next: round 4 of 6", or "you sit out round 4, then round 5".
4. **"Log round 3" card:**
   - The title (17/500) has on its right "left: subs, top or bottom, effort", or "✓ logged" in sage.
   - **Subs:**
     - "No subs" chip on the right of the label;
     - "You got": a 4-column grid of 48 pt tiles with your four most used subs you got;
     - "Caught in": the same grid with your four most-caught subs, in ember.
     - Tapping a tile adds that sub. A second tap shows "×2". A third tap clears it.
     - "No subs" clears both grids.
   - **Where you spent it:** `Segmented` with Mostly top · Even · Mostly bottom, 44 tall.
   - **How hard:** three 52 pt buttons, Easy (4) · Hard (7) · All out (9). The selected one is tinted in its own colour: text, sand, ember.
5. **Actions row:**
   - Sit out next (toggles; shows "Sitting out" when on);
   - +1 round;
   - Start now (ember tint) ends rest early.
6. **Quiet row:** Clock −5 s · Clock +5 s · End rounds (13, `textTertiary`).

"Usual subs" are the four with the most taps in your last 20 classes, separately for got and caught. With no history, use Armbar, Triangle, Rear naked, Kimura for got and Rear naked, Guillotine, Armbar, Kimura for caught. A full list sits behind "All subs…" in the recap only.

## 6. Lock screen and Dynamic Island (Live Activity)

The card frame matches lifting (`docs/design/session-logging.md` §9):
- 12 pt margins, radius 28;
- `rgba(20,17,13,.78)` with a 1 pt top highlight;
- the SAND orb and "SAND" on the left of row 1.

**iOS limits the lock-screen view to about 160 pt tall,** so each state has at most one row of buttons.

| State | Row 1 right | Row 2 | Row 3 |
|---|---|---|---|
| Round | "BJJ · 49 min" + round dots | "Round 4 of 6 · left" (ember) over the countdown 56/300; heart rate and a 40 s line on the right | progress bar (5 pt, ember); `End round early` |
| Rest · step 1 | "1 of 3" | "Any subs in round 3?" (17/500); the rest countdown on the right | No subs · I got one · Got caught (54 tall) |
| Rest · step 1b | "1 of 3" | "Which sub did you get?" (or "What caught you?") | the four usual subs, 2 × 2, 54 tall. After a tap: "Another?" with Yes / No. |
| Rest · step 2 | "2 of 3" | "Where did you spend it?" | Mostly top · Even · Mostly bottom |
| Rest · step 3 | "3 of 3" | "How hard?" | Easy · Hard · All out |
| Rest · logged | "✓ logged" | "Next: round 4 of 6" and "↓ 24 · beat 27" | `Sit out next` |

- Step 1 also carries a small `Sit out next` when it fits. Otherwise it waits for the logged state.
- A step the owner already answered in the app is skipped.
- When rest runs out, the steps not taken stay open in the app and the recap.
- **Dynamic Island:**
  - Compact in a round: an ember dot, "R4" and the countdown.
  - Compact in rest: a sage dot, "R3 done" and the rest countdown.
  - Minimal: the ring.
  - Expanded: rows 2 and 3.
- Countdowns use `Text(timerInterval:)` so they run without updates.
- If the app isn't running, a button opens SAND at the rest card instead of failing (as in lifting).

## 7. Recap

- **Strip:** one block per round, drawn to scale over the rounds' time, with ember fill:
  - selected: solid sand, `canvas` number;
  - logged: sand at 40 %;
  - not logged: sand at 16 %;
  - sat out: hatched, with no number.
- Under the strip: the clock times at both ends, and "Sat out one · times from your timer".
- **Card per round,** with ‹ and Next at the bottom ("Rounds done" on the last):
  - "Round 3", then "5:00 · full round" or "2:22 · ended early";
  - "178 avg · peak 184" and "↓ 24 in the minute after";
  - Full roll | Positional (`Segmented`); Positional opens "Started from" chips (Mount bottom, Side bottom, Back defence, Closed guard, Half guard, Standing);
  - effort row 4–10 (seven 52 pt buttons; 9–10 selected in ember, others in sand);
  - subs as removable chips ("Got · Triangle ×"), with "+ I got one" / "+ Got caught" opening the four usual subs and "All subs…";
  - Where you spent it;
  - Partner: two `Segmented` rows (Bigger · Similar · Smaller; Higher · Same · Lower belt), defaulting to Similar / Same.
- What rest logged is already filled in. A round with nothing logged shows "none · nothing to tap" for subs.

## 8. What you drilled

- "What did you drill?" (28/500), with "32 min before rounds · pick as many as you did".
- **Today row:** chips of every move picked, across positions; × removes one. "Nothing picked yet" when empty.
- **Position grid:** 4 columns, 48 tall. Guard, Half guard, Mount, Side, Back, Turtle, Standing, Legs.
  - selected: sand border and tint;
  - with picks: sand text.
- **Moves card:** your moves for that position. Each row is 58 tall, with a check box and "drilled 4 times" / "last on 14 Oct". `+ New move` (dashed) is the only place to type.

## 9. Tweaks and class effort

- "Anything hurt?": a full-width **Nothing hurts** tile (sage when chosen), then a 2-column grid of 64 pt tiles. Each tile shows a name and its side.
- The parts are: Fingers, Neck, Shoulder, Elbow, Ribs, Lower back, Knee, Ankle.
  - Sided parts cycle on each tap: Right → Left → Both → off.
  - Chosen tiles are ember.
  - **No body drawing** (owner, 2026-10-21).
- "How hard was the class?" uses a 4–10 row, defaulting to the class-effort default (B01), with "from your rounds: 7".
- `Save class` closes the session (`finishSession` with that RPE).

## 10. Summary

- **Hero:** "1:10 h on the mat" and "6 rounds rolled · 1 sat out · 2 subs · caught once".
- **Time bar:** before rounds (`textSecondary`) | rounds (ember), with "Before rounds 32 min · Rounds 38 min · 6 × 5:00, 1:00 rest".
- **2 × 2 tiles:**
  - today's goal, with "✓ Beat 27" in sage or "27 to beat" in `textTertiary`;
  - where you spent it, as a stacked bar: top in sand, even in `textTertiary`, bottom in ember;
  - subs;
  - the hardest round.
- **List:** drilled, tweaks.
- **Footer:** "Effort 7 · cost to Reserve" with the `sessionCost` chip.

## 11. Motion and haptics

- The wheels snap with `HapticFeedback.selectionClick` per item.
- At round start and end: `strapBuzz` (1 at start, 2 at end), plus `HapticFeedback.heavyImpact` when the app is in front.
- At rest end: `strapBuzz(times: 1)`, 3 s before round start (the gym buzzer is the real start).
- The Start glow is 2.4 s ease-in-out and stops once rounds start.
- A logged tile pops (scale 1 → 1.06 → 1, 160 ms). "✓ logged" fades in.
- Rest steps on the lock screen swap with a cross-fade.

## 12. Accessibility

- Every button is at least 44 pt. Lock screen buttons are 54 pt.
- The wheels are adjustable for VoiceOver: increment and decrement, with the value read as "6 rounds" or "5 minutes".
- Text contrast follows `design-language.md`; caught and got are never told apart by colour alone ("Got ·" / "Caught ·" prefixes, separate rows).
