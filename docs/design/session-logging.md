# Session logging: the live strength screen

Status: agreed with the owner on 2026-10-21 (mock rounds 1–6). Feature: docs/features/visual-set-logging.md. Mock: claude.ai artifact "SAND set logging mock" (owner's account). Its `Main.dc.html` is the reference for every number below.

**Aim: look, tap, lift, tap, next.** The owner never does arithmetic and never hunts for the next set. A normal set is one tap; changing the weight costs one or two more.

## 1. Screen

The screen runs full height inside the tab's Navigator. It uses `context.signal` colours and `SignalType`. Coordinates are in points on a 393 × 852 screen.

| Zone | Height | Content |
|---|---|---|
| Top bar | 44 | Session title (label, 15/500) and "24 min · ● 128 bpm" (caption, `textSecondary`; the dot is `heart` and breathes). `Finish` on the right, in sand. |
| Exercise strip | 44 | A horizontal scroll of chips, one per exercise: short name, then "done/planned" in caption. The current chip has a `sand` border and a `sandSoft` fill. When an exercise is complete its count turns `recovery`. The last chip is `+` (add an exercise). |
| Session line | 8 | Every set of the session as a segment, flex 1, 2 pt gap, 6 pt extra gap between exercises: done = `sand`, the set in hand = sand at 55 % (6 pt tall, breathing), to come = `hairline`. |
| Exercise card | rest of the screen | See §2. Swipe sideways between cards. |

Gaps between zones are 10 pt; the side gutter is 16 pt.

## 2. Exercise card

`surface`, radius 24, overflow clipped. A soft light source sits behind the top right: a 340 × 300 radial, `sand` at 20 % (dark) or 30 % (light) fading to clear, as on the tab headers. The card has two parts.

**Top part** (padding 18 20 0, gap 10):
1. Exercise name (22/500) and "Last time 75 kg × 8 · 8 · 8 · 7" (caption, `textTertiary`). On the right, ‹ and › chevrons (36 × 44) move to the previous and next card.
2. **Set dots** (§5) and, on the right, "Set 2 of 4", "Extra set", or "Fixing set 1" in sand with Cancel.
3. **Hero:** the load in `heroNumber` (64/500, tabular), unit 17 `textSecondary` ("kg", "kg each" for dumbbells, "s to hold" or "reps" for bodyweight). A 52 pt check badge pops in on the right for 2 s after each logged set (§7).
4. **Two chips** (28 pt, radius 14, caption 13/500):
   - Target chip:
     - "✓ On target" (`recovery` on recovery at 12 %);
     - "+5 kg over target" (sand on `sandSoft`);
     - "Load target 80 kg" (outlined, `textSecondary`). Tapping it loads exactly the target: plates via `platesPerSide`.
   - Last-time chip, comparing with this set last time:
     - "+5 kg on last time" (`recovery` on recovery at 12 %);
     - "Same weight as last time";
     - "2.5 kg under last time" (`textTertiary`);
     - "First time".

**Bottom part:** an "instrument" area 16 pt below the chips. Fill: `#100E0B` dark, `#F6F0E6` light. Padding 14 20 18, a flat top edge (no wave, no line). It holds:
- the load picture (§3), which takes the free height and is centred vertically;
- the rep row (§4), the hold timer (§6), or the rest panel (§7), pinned to the bottom.

## 3. Load picture

The equipment comes from `Exercise.equipment` (free-exercise-db values):

| equipment | Picture |
|---|---|
| `barbell`, `e-z curl bar` (bar 10 kg) | §3.1 bar + plate rack |
| `dumbbell` | §3.2 dumbbell + hex picker (weight per hand) |
| `kettlebells` | §3.2 kettlebell + bell picker |
| `machine`, `cable` | §3.3 pin stack |
| `body only`, `none`, other | "Nothing to load" (dashed `hairline` box) |

**Equipment colours.** These are fixed, not theme colours: they are the objects' own colours. This is the one place shading is allowed, an agreed exception to "flat instruments" in `design-language.md`.

| Name | Stops |
|---|---|
| metal (vertical) | #B9B1A4 0, #7C756A .35, #46413A .7, #2A2621 1 |
| metal face (diagonal) | #9E978B → #4A453D |
| plate band (vertical) | #E6CBA6 0, #C8A57A .25, #8E6C47 .75, #5E452B 1 |
| plate face (radial, centre .3/.25, r 1) | #F6E3C8 0, #E3C49F .6, #C6A276 1; edge 1 pt rgba(94,69,43,.5); groove at 86 % rgba(94,69,43,.3) 1.2 pt; hub r 16 #3A2C1C |
| iron (rack, radial) | dark #4A443B → #26221D, edge #554E44; light #6B645A → #3A352E, edge #7C756A; number #E3D8C8 (dark) |
| knurl | 45° lines every 3 pt, rgba(0,0,0,.35) 0.8 pt |
| shadow | ellipse under the object, blur 5, black at 60 % (dark) or rgba(60,45,25,.22) (light) |

### 3.1 Bar (CustomPainter)
- **Perspective:** every round part is a cylinder along x, seen from the right with k = 0.62. Its side is a path: top edge, then a front arc (rx = r·k, ry = r) down, bottom edge back, then a back arc up. Its face is an ellipse at x1, rx = r·k.
  - Path: `M x0,cy−r L x1,cy−r A r·k,r 0 0 1 x1,cy+r L x0,cy+r A r·k,r 0 0 1 x0,cy−r Z`.
- **Canvas:** 361 × 188 (full card width), cy = 100.
  - Shaft: x −10…112, r 7, knurled from 0 to 100.
  - Collar: x 112…124, r 23, with a face.
  - Sleeve: x 124…342, r 13.
  - Plates: start at x 128 and stack outward, 1 pt apart.
  - Sleeve tip: drawn after the plates, from the outer plate's face to 342, plus an end cap ellipse (#B9B1A4). It reads as passing through the hubs.

  | Plate kg | 25 | 20 | 15 | 10 | 5 | 2.5 | 1.25 |
  |---|---|---|---|---|---|---|---|
  | Radius | 70 | 66 | 57 | 48 | 36 | 28 | 23 |
  | Thickness | 24 | 21 | 18 | 15 | 11 | 9 | 7 |

- **Weight stamp:** text scaled (k, 1), Geist 600, fill rgba(110,82,54,.6), 1 pt stroke rgba(255,240,215,.5) painted under the fill.
  - Outer plate: at cy − 0.56·r, size min(20, 0.32·r) × 1.4.
  - Inner plate with a smaller next plate (next r < 0.82·r): in the visible ring, at cy − (next + 0.48·(r − next)), size min(15, 0.5·(r − next)) × 1.4.
  - Plate hidden behind one of the same size: the weight runs up its band (rotated −90°, 11 pt, rgba(78,58,36,.75)), only if the band is ≥ 11 pt thick.
- **Load line:** "25 + 5 each side" (or "Empty bar"), caption `textSecondary`, bottom right. "Bar 20 kg" is drawn in `textTertiary` under the shaft.
- **Taps:**
  - Tapping the shaft cycles the bar 20 → 15 → 10 kg (kept for the session).
  - One tap anywhere on the loaded plates (from x 96 to the outer face + 8, height 148) takes off the **outer** pair.
- **Motion:**
  - A new plate slides in from +60 pt with a slight overshoot (340 ms, ease-out-cubic).
  - A removed plate slides out to +60 pt and fades (170 ms), then the stack closes up.
  - The hero number bumps (8 pt up, 300 ms) whenever the load changes.
- **Plate rack** (below the bar): a horizontal scroll of face-on iron plates in 80 × 88 tap targets, 2 pt apart, snapping to the start, in the order 25 20 15 10 5 2.5 1.25.
  - Radii: 38, 36, 33, 30, 26, 23, 21.
  - Each plate: an inner ring at 80 % (rgba(0,0,0,.45)), the number (20/16/13 pt, 700) at −0.22·r, the hole (r·0.11) at +0.18·r, "KG" (9 pt, 600, tracking 1) at +0.5·r.
  - Tapping a plate adds a **pair** (one per side). At most 5 plates per side.

### 3.2 Dumbbell and kettlebell
- **Dumbbell** (361 × 168, cy 84, same cylinder rules and colours):
  - heads r = 30 + 0.75·kg and thickness 28 + 0.5·kg, either side of a 7 pt knurled handle 84 pt long;
  - the weight stamped on the right face at size 0.5·r (scaled k).
- **Kettlebell:**
  - body: circle r = 28 + 0.6·kg with the plate-face fill, flat base ellipse #5E452B;
  - handle: a cubic arc of width 0.2·r in the band gradient, from (±0.6r, −0.55r) through control points (±0.75r, −1.75r);
  - the weight stamped on the body.
- **Picker:** a horizontal scroll of 48 pt tokens in 50 × 56 targets, centred on the weight in hand when the card opens. Dumbbell tokens are hexagons; kettlebell tokens are bell-shaped (radius 46 % 46 % 38 % 38 %).
  - Picked: `sand` fill with dark number. Others: dark #2A2620 / light #E1D8C9.
  - Dumbbells run from 2.5 to 50 kg in 2.5 steps; kettlebells are 4 6 8 10 12 14 16 18 20 22 24 26 28 32 36 40 48.
  - The big drawing bumps when the weight changes.

### 3.3 Pin stack (machine, cable)
- A vertical scroll, 200 pt tall, of plates in 34 pt rows (4 pt gap) behind two metal guide rods. It snaps to centre and opens centred on the pin.
- Plates at or above the pin are lifted: sand fill, dark number. Others are iron with an iron number.
- The pin is a 30 × 12 sand capsule that slides out of the plate it's in.
- Values run from the step (5 kg) to the max (default 150), with "Tap where the pin goes" under them.

## 4. Rep row

- Caption row: "Reps done" on the left; on the right a 12 × 3 bar marked "last time".
- A horizontal scroll of 52 × 66 buttons, 6 pt apart, radius 14, 24/500, snapping to centre. It runs 1–30, centred on the target when the card opens and after each set.
  - The target button is `sand` with a dark number and a 1 pt top highlight, and gently pulses twice when the row appears.
  - The others are `surfaceRaised`.
  - "PR" (9 pt, 600, tracking .6, sand) sits at the top of every number that would beat the best estimated max: Epley, kg·(1 + reps/30), over all earlier sets of this exercise and today's.
  - A 14 × 3 bar sits at the bottom of the number done on this set last time.
- **One tap logs the set** at the load shown, starts rest and shows §7. There is no confirm.
- Scrolling these rows never swipes the card. Gestures that start inside a scrolling row belong to that row.

## 5. Set dots and fixing a set

- **Dots:** 10 pt in 26 × 24 targets, one per planned set, plus one per extra set.
  - Done: `recovery` fill.
  - In hand: sand ring.
  - To come: `hairlineStrong` ring.
  - Being fixed: sand fill.
- Tapping a done dot enters "Fixing set n". The next rep tap rewrites that set at the current load, starts no rest, and returns.
- **Undo:** for 6 s after a set, Undo sits beside the feedback line (§7). It removes the set and cancels rest.

## 6. Holds (timed items)

- Hero: the target, for example "45 s to hold".
- A 176 pt ring (10 pt stroke, `hairline` track, `sand` progress) with a clock in 44/500 and "of 0:45". Beside it: "Last time 40 s · best 45 s" and "Strap buzzes at the target".
- A full-width 66 pt Start button (sand, rim light):
  - Start → a 3-2-1 lead-in (the number bumps each second);
  - then counting, with the button reading "Stop · log 32 s";
  - at the target the ring turns `recovery`, bursts once, says "target hit · keep going", and the strap buzzes once;
  - Stop logs the seconds held.
- "Other number" opens the seconds grid (5–150 in 5 s steps).

## 7. After a set: feedback and rest

On a rep tap, all of this happens within 0.5 s:
- the set's dot pulses (2.2×, 550 ms);
- its segment on the session line pops;
- the check badge pops (scale 0.4 → 1.12 → 1);
- the card's light flares to sand at 45 % and fades over 1.6 s.
- A new best adds a sand ring burst and 8 sand sparks from the rest ring.

The rep row is replaced by the **rest panel**, which rises in (16 pt, 380 ms, in three staggered steps):
- **Ring:** 112 pt, 7 pt stroke, sand on `hairline`, with the clock 28/500 and "rest". Tapping it skips rest.
- **Feedback title** (17/500):
  - "New best" (sand);
  - "Better than last time" (`recovery`);
  - "Matched last time" (`text`);
  - otherwise "Set n done".

  The sub line is "Est. max 96 kg" for a new best, otherwise "Set 2 · 80 kg × 8". Undo sits on the right of the sub line.
- **Heart rate:** a 76 × 24 sparkline of the strap's heart rate since the set (`heart`), with "128 bpm · settling".
- **Buttons:** "+30 s" (`textSecondary`) and "Skip" (sand).
- **Under the panel:** "Next · set 3 · 80 kg × 8", or "All sets done · swipe on, or log an extra".
- **When rest ends:** the strap buzzes twice and the device gives a heavy haptic (both exist today). The rep row rises back in.
- Rest length comes from the plan item, as today (`_restFor`, default 120 s).

## 8. Moving between exercises

- **Swipe:** the card follows the finger horizontally, fading to 65 % at most. Past 70 pt it moves to the next or previous card, which slides in from that side (70 pt, 260 ms, ease-out-cubic). Below that it springs back.
- Edges resist (30 % travel).
- Tapping a chip or a chevron gives the same slide.
- **Order:** whatever card you log on is the exercise you are doing; sets get their time when logged. There is no reorder control.
- **Skip:** an exercise with no done set at Finish shows "Skipped" in the summary. Its planned rows stay `done = false`, which is today's meaning of "not done".
- **Add:** the last card, "+", lists three same-muscle suggestions (64 pt rows) and "Search the library" (opens `LibraryScreen`). Picking one appends a card and slides to it.
- Swap and Remove stay in the card's ⋯ menu (today's `_swap`, `_remove`).

## 9. Lock screen and Dynamic Island (Live Activity)

**Height limit:** iOS gives a lock-screen Live Activity at most **160 pt** of height. The card is packed to about 158 pt:

| Part | Height |
|---|---|
| Padding (12 top, 12 bottom) | 24 |
| Brand row: orb 14, "SAND", set dots | 14 |
| Gap | 8 |
| Load row: "Back squat · set 2 of 4" (13) over the weight (40/300), mini bar 128 × 60 on the right | 60 |
| Gap | 8 |
| Rest row (44 pt ring, feedback, next and bpm on one line) or rep row (three 44 pt buttons, target filled sand) | 44 |

This replaces the taller layout described below, which was over the limit (corrected 2026-10-22, checked on the Simulator).

Reference artboards are LockScreen and LockLog.

- **Card:** 12 pt side margins, radius 28, rgba(20,17,13,.78) with blur, a 1 pt top highlight, and a sand radial glow behind the top right.
- **Row 1:** the SAND orb (20 pt) and "SAND" (11 pt, tracking 4.4) on the left; "Set 2 of 4" and set dots on the right.
- **Row 2:** "Back squat" (15) over the load in 56/300 tabular with "kg" (17) on the left. On the right, the loaded bar from §3.1 at half scale, with no labels and stamps on.
- **Row 3, during rest:**
  - a 58 pt ring with the clock;
  - the feedback title (`recovery`, `sand` or text);
  - "Next · set 2 · 80 kg × 8";
  - "● 128 bpm · settling".
- **Row 3, during a set:**
  - "How many did you do?";
  - three 54 pt buttons, target − 1 · **target** · target + 1, the target in sand, with PR on any that would be a new best;
  - a tap logs that number through the app.
- **Dynamic Island:**
  - Compact during rest: ring and clock.
  - Compact during a set: orb and "80 kg".
  - Minimal: the ring.
  - Expanded: row 2 and row 3.
- If the app isn't running, the buttons open SAND at the card instead of failing.

## 10. Accessibility and safety
- Every tappable thing is at least 44 × 44, except the dots (26 × 24, secondary).
- Every picture has a label, for example "Bar 20 kg with 25 + 5 each side".
- Reduce Motion turns off slides, bursts, sparks and pulses; state changes stay.
- Numbers use tabular figures.
- Mis-tap guards:
  - removing a plate only takes the outer pair;
  - every logged set has Undo and can be fixed from its dot;
  - scrolling rows never log.

## 11. What stays from today
- Prefill from plan and last time (`targetToday`, `lastTime`).
- `liveSession.update` publishing for Today.
- `strapBuzz`, `_finish` (session RPE sheet), `SessionSummaryScreen`, the plate maths `platesPerSide`/`warmups`.
- Logging afterwards (an ended session) uses the same card, without rest and without the lock screen.
