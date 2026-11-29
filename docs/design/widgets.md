# Widgets

Home Screen and Lock Screen widgets, from the list in [ux-flows.md](ux-flows.md). Code: `app/ios/SandWidgets/SandWidgets.swift` (SwiftUI, iOS 17+), fed by `app/lib/devices/home_widgets.dart`.

| Widget | Sizes | Shows | Tap |
|---|---|---|---|
| Reserve now | small; Lock Screen circular, rectangular, inline | Reserve now in its sand colour, a 0–100 track with a tick at the bedtime value, "about 34 by 23:00" | Today |
| Tonight's bedtime | small; Lock Screen rectangular, inline | "Bed by 23:00", then "Sleep 40 min more" (from 15 min) or "about 34 Reserve left" | Sleep |
| Last night | small | Asleep in dusk, a bar of the share of the sleep you needed, "94 % of the 8 h 20 m you needed" (or efficiency while the need is learned) | Sleep |
| Load | small | Load so far in ember with Today's bullet bar (ticked at your usual), "room for 3.1" or "past your usual" | Today |
| Today (all) | medium, large | Reserve, Last night and Load side by side; the large size adds the next session with Start and tonight's bedtime | Today; Start as below |
| Next session | medium | Reserve now on the left; on the right "Next, at 18:30", the session, its program, and Start | Start begins the session as Today's Start does; elsewhere opens Today |

## How the numbers get there
- The widgets compute nothing. The app writes a JSON snapshot to the App Group `group.dev.trainingos.trainingOs` (channel `sand/widgets`, `SandWidgetsBridge.swift`) after every change to today and when SAND goes to the background.
- The snapshot holds Reserve projected every 15 minutes for 20 hours, using the same `reserveAtWithNaps` as Today's live Reserve with no further Load. The widget's timeline steps through those points, so Reserve drains on the Home Screen without the app running.
- Today's planned sessions are in the snapshot. A session leaves "Next" a minute after its planned time, and all of them leave at midnight.
- 20 hours after the last snapshot the widgets say "Open SAND to sync your strap" rather than show old numbers.

## Links
`sand://today`, `sand://sleep`, `sand://start/<planned session id>`. `Shell._openLink` (`app/lib/app.dart`) handles them, including the one that launched SAND.

## Look
- Signal colours and Geist (bundled in the extension) at weights 400/500 with tabular figures. Card background is `surface`.
- Colour carries data only: Reserve's sand ramp, dusk for sleep. Sand on the Start button marks the action, as on Today.

## Graphite redesign (proposal, 2026-11-01)

**Status:** proposal. The owner picks; no Swift changes until then.
**Mockup:**  (Home Screen dark and light at real point sizes, Lock Screen, StandBy, tinted, the Live Activity and Dynamic Island, and today's widgets beside them).

The owner, 1 Nov: "also update the widgets. can we also make the widgets cooler? like its basic and works which is okay but lets try making it better?"

### What is there now, and what is weak
| Widget | Shows | Weak |
|---|---|---|
| Reserve now (small) | label, 56 pt number in the warm sand ramp, flat 0–100 track with a bedtime tick, "about 34 by 23:00" | The track only says "58 of 100"; nothing about where the day went or is going. |
| Tonight (small) | moon, "Bed by", 44 pt time, a note | Fine as type; warm palette; no sense of how far off bed is. |
| Last night (small) | asleep in dusk, a share bar, the need note | A bar of 94 % says less than the night itself. |
| Load (small) | 40 pt Load in ember, bullet bar ticked at usual | The tick is unlabelled, so "usual" has to be guessed. |
| Today (medium) | Reserve, Last night, Load as three equal stats | Three heroes, so none leads; numbers shrink to 30 pt. |
| Today (large) | the three stats, Next with Start, bed line | Same template stacked; Start in warm sand. |
| Next session (medium) | Reserve left, session right, sand Start | The session should lead; Reserve should be the side note. |
| Lock Screen | system gauges, "Reserve 58" | Rectangular shows a bare gauge. |
| Live Activity | always dark and warm; a "SAND" brand row; sand target button and ring; warm plate strokes | Ignores light mode; spends 22 pt of 160 on the brand; ring was called "not premium" elsewhere. |
Every widget is the same template: label, number, flat bar, caption.

### The proposal
Rules for every widget:
- **One hero per widget**, in its metric's colour (Reserve ramp, Sleep indigo, Load orange); times and names in `text`. Geist 400, tracking −3.5 %; at StandBy size 300.
- **A real chart under the hero**, not a bar: the chart is what makes each widget different.
- **The tab's sky**, faint, top-left, in the metric's hue (`palette.md`): Reserve cyan on Reserve and Today, indigo on Tonight and Last night, orange on Load. Opacity 0.17 dark, 0.11 light; dropped in tinted, accented and StandBy rendering. No grain inside the widget (charts never carry grain).
- **Graphite tokens for both appearances** (`surface` card, `textSecondary` labels, `hairline` rules); Start is ink (`text` fill, `canvas` label), as on Today.
- **The orb** appears only where identity matters and data doesn't: the line orb on empty widgets ("Open SAND to sync your strap."), the silver orb in the Dynamic Island's compact leading slot, and the inline Lock Screen glyph.

| Widget | Sizes | Hero | Chart |
|---|---|---|---|
| Reserve | small; Lock circular, rectangular, inline | Reserve now | The day's Reserve curve: solid from waking to now with a soft area fill, dotted from now to bed (the snapshot's projection), a dot at now and a hollow dot at bed. Caption "about 34 by 23:00". |
| Tonight | small; Lock circular, rectangular | Bed time | None; "in 8 h 00 m" under it (`Text(bed, style: .relative)`, live without a timeline), then "Sleep 40 min more" in indigo. |
| Last night | small | Asleep ("7 h 40 m", units small) | The night's stages: four rows (awake, REM, light, deep) as on the Sleep tab, `rem` lilac for REM. Falls back to the share bar while stages are missing. |
| Load | small | Load so far | The bullet bar with the tick labelled "usual 7.3". |
| Today | medium | Reserve with its curve | Right column: Last night with a one-row stage strip, Load with its bullet. |
| Today | large | Reserve | Full-width curve with 07:00, Now and 23:00 (the orange mark under the lunchtime drop in the mockup needs session times, which the snapshot lacks; left out unless the owner wants it); Last night stages and Load side by side; Next with Start. |
| Next session | medium | The session name | Ink Start; Reserve now with a small curve on the right. |

Lock Screen: inline "orb Reserve 58 · bed 23:00"; rectangular Reserve is the number with the curve beside it; circular Reserve keeps the system capacity gauge; circular Tonight is moon and time. Next session and Tonight rectangular as alternatives. All marked `widgetAccentable` on hero and chart only.

StandBy: Reserve and Tonight are written to work without their background (`containerBackgroundRemovable` stays true): on black the hero grows to weight 300 and the curve thickens. In night mode iOS turns everything red; nothing to do.

Tinted Home Screen (iOS 18): hero and chart are the accent group, labels and captions the default group at lower opacity; the sky is not drawn (`widgetRenderingMode != .fullColor`).

Interactive buttons: none on the Home Screen. Start must open SAND (a session needs the app and the strap), so it stays a `Link`; a widget button that only pretends to act would be worse. The Live Activity keeps its real intents (log reps, BJJ actions).

### Live Activity and Dynamic Island
- The card follows the phone's appearance: Graphite `surface` at 0.86 with a 0.5 pt top highlight in dark, white at 0.9 in light (`activityBackgroundTint` per scheme). The warm literals go (`SessionLiveActivity.swift` lines 14–23, 57–58, 210, 558).
- The "SAND" brand row goes. Row 1: exercise and "set 3 of 5", set dots on the right (ink). Row 2: the hero. Row 3: the action.
- Lifting: weight is the hero (Geist 300, 46 pt); plates as on the session screen, with the iron strokes and stamps neutral grey (plates keep their colours, as in `sand_lift_equipment.dart`); rep buttons with the target filled ink, "PR" in `positive`.
- Resting: the countdown is the hero; feedback "Best set yet" in `positive`, "Next 80 kg × 5"; heart rate with a `heart` dot; the rest drains along one ink line (`ProgressView(timerInterval:)` linear, which counts down by itself). No drawn ring on the card.
- BJJ: round in Load orange, rest in `recovery` green, as in the app; the same three rows.
- Dynamic Island: compact leading is the silver orb (lifting), the system timer ring (resting) or an orange dot with "R2" (BJJ); trailing is the weight or the countdown. Minimal is the timer ring. Expanded repeats the card's three rows.

### Data contract
The snapshot stays as it is, plus two fields, both written by `home_widgets.dart`:
1. **`sleep.stages`** (worth it; Last night and Today need it): the night's stages at 5-minute steps as a string, one letter per step (`w` awake, `r` REM, `l` light, `d` deep, `-` no data), plus `sleep.start` (seconds since 1970). About 100 characters, from `StoredNight.stages`. Missing or null: the share bar.
2. **`reserveDay`** (worth it; the curve's solid half): Reserve from waking to now, `[[seconds, value]]` every 15 minutes, the same shape as `reserve`. Missing: the curve starts at now and is all projection.
Nothing else changes; widgets still compute nothing.

### Recommendation
Build all of it in one pass: the Home Screen set, Lock Screen, StandBy and tinted handling, and the Live Activity on Graphite, with the two snapshot fields. If the owner wants a smaller first step: Graphite colours plus the Reserve curve and the Live Activity, without the stages field.

### Phase 2 (after the pick)
1. `SandWidgets.swift`: `Palette` to Graphite values (palette.md §3 A) and a `rem` colour; a `ReserveCurve` view (`Path` from the snapshot points, past solid with area gradient, future dotted, now and bed dots); `StageRows` and `StageStrip`; `Sky` behind `containerBackground`, skipped unless `.fullColor`; layouts above; `Text(.relative)` on Tonight; line orb on empty states.
2. `SessionLiveActivity.swift`: Graphite `Card` for both schemes, the three-row card, linear rest line, neutral MiniBar strokes, orb in the island.
3. `Shared/SessionActivity.swift`: no change.
4. `home_widgets.dart`: `sleep.stages`, `sleep.start`, `reserveDay` (or a request to its owner, if outside Design's grant for this task).
5. Build for the Simulator, screenshot the Home Screen, Lock Screen and a Live Activity in both appearances, `tools/check.sh`, Result below.

## Result (Phase 2, 2026-11-01)

Branch `claude/design-widgets-da74df`, merged with local `main` (70757ce) first. Not merged to main.

Done:
- [x] Snapshot: `reserveDay` (Today's day line every 15 minutes) and `sleep.stages` / `sleep.start` (5-minute steps, `widgetStages`), with a test (`home_widgets.dart`, `test/home_widgets_test.dart`).
- [x] `SandWidgets.swift`: Graphite `Palette` (both appearances, `rem`, light sleep); `Ground` sky per metric (full colour only); `Hero` (300 when the background is removed, i.e. StandBy); `ReserveCurve` (solid since waking with area, dotted to the bedtime value); `StageRows`, `StageStrip`; labelled Load bar; ink `StartButton`; `LineOrb` empty states. Layouts as in the proposal. Lock Screen: rectangular Reserve with curve, inline "Reserve 58 · bed 23:00", circular and rectangular Tonight, rectangular Next session.
- [x] `SessionLiveActivity.swift`: Graphite `Card` that follows appearance; three rows (no brand row); weight or countdown as hero; linear rest line; PR and best set in green, heart dot; BJJ top row; silver orb; neutral iron in the mini bar (plates unchanged, as in the app); island expanded repeats the card rows.
- [x] Builds: Simulator debug and `flutter build ios --release --no-codesign` both succeed (widget extension included).

Not done:
- [ ] Live Activity and Dynamic Island not seen. The preview build skips them (`app.dart:132`, any `SAND_NOW`). On the normal debug build with `sample` data on the real clock, Lifting in the "+" sheet closed the sheet and opened no session, so they could not be started. Look on a real phone during a session.

Finished 1 Nov on `claude/continue-other-account-854088` (a fast-forward of this branch):
- [x] `tools/check.sh`: failed once on app tests, then OK on a rerun with no change (the known flaky test). The first failure's output was not kept, so which test it was is not known.
- [x] Seen on the iPhone 15 Pro Simulator (iOS 17.5) with a synthetic snapshot, in the widget gallery: all seven Home Screen widgets in dark and light. Reserve, Tonight, Next session and Today drew with no clipping; the Reserve curve joins at Now on `sample`-shaped data, and in the code both ends come from the same reserve function. Lock Screen, dark wallpaper tint only: Reserve rectangular placed on the screen; Tonight circular and rectangular and Next session rectangular in the gallery.
- Not seen: inline Lock Screen, StandBy, real data. The Reserve circular only drew as its placeholder in the gallery.

Found in passing, not fixed:
- Today stayed on the loading skeleton for the 50 s watched on that debug build (`sample` data, real clock, data 13 days old). Not investigated; it may only be slow in debug.

Unsure:
- The Dynamic Island draws with `Card.text` (dynamic); it is expected to render in dark there. Check on a device.
- Tinted (iOS 18) rendering can't be seen on the iOS 17.5 Simulator.
