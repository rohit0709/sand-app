# Motion: one system for the whole app

Design team, 2026-10-31. Status: **decided** (§9). Briefs: `docs/tasks/M01`, `M10`, `M11`. Mockup: , whose motion lab plays every motion below side by side, with a Reduce Motion switch. Not built yet.

Replaces the Motion parts of [system.md](system.md) and [design-language.md](design-language.md). The opening (First light, Overnight refill) stays as decided in [system.md](system.md); this doc only puts it on the same tokens. The live strength screen's motions stay as agreed in [session-logging.md](session-logging.md) §7; they are mapped here, not changed.

Code today: `Motion` in `app/lib/design/signal.dart` (four durations and one curve), the shared motions in `app/lib/design/sand_motion.dart`, and about 150 hand-set durations, curves and haptics across the app (§8).

---

## 1. What is wrong today

An inventory of every animation in `app/lib` (grep of durations, curves, controllers, routes, sheets, haptics):

1. **Four kinds of easing for one idea.** `easeOutCubic`, `easeOutQuart`, `easeOutBack` (overshoot) and `elasticOut` (wobble) all play when something "arrives". [system.md](system.md) says "no bounce"; the tab icon wobbles (`SandPop`) and every press springs past its size (`SandPress`, `Pressable`).
2. **Eleven durations for drawing a chart:** 520, 600, 700 and 800 ms in four chart files; some draw every time, some once.
3. **Reduce Motion is honoured in some places only.** `trend_chart.dart`, `analytics.dart`, `components.dart` (`Pressable`, the number count) and the routes ignore it.
4. **Navigation is not designed.** Pushes are default `MaterialPageRoute`s; sheets are default `showModalBottomSheet`s (a Material curve, 250 ms, no velocity); feedback is the Material `SnackBar`, sliding up from the bottom edge under the glass tab bar.
5. **Tabs dim to 40 % and slide 0.8 %** on every switch: a visible flash of grey, too slow for a tab change.
6. **Numbers count from zero** every time they are first built, including when you scroll back to a card. Decimal values ("7 h 51 m", "35 ms") slide as a whole instead.
7. **Haptics on every tap,** including taps that only open a page (`SandPress` and `Pressable` call `selectionClick` on any tap). iOS keeps haptics for choices and outcomes.
8. **Pull to sync is the stock iOS spinner,** which holds the page down for the whole download (a backlog can take minutes).

---

## 2. The idea: sand settles

SAND's motion is **sand coming to rest**: quick to start, long and soft to stop, never past its place and never back. It is the same feel as the opening's pour and the brand's "settles like sand" ([design-language.md](design-language.md)).

**Rules**
1. **Motion explains, it doesn't decorate.** Each movement says where something came from, what changed, or that something worked. If it says none of these, it doesn't move.
2. **No overshoot, no bounce, no wobble** anywhere in the app's own UI. The one exception is physical objects in the session screens (plates landing on a bar), as agreed in [session-logging.md](session-logging.md).
3. **Leaving is faster than arriving:** out = ⅔ of in, and it accelerates away (ease-in) where arriving decelerates in.
4. **Short distances.** Content moves at most 12 pt to arrive. Only navigation crosses the screen, because that is a real change of place.
5. **Nothing loops unless it is live:** the heart dot at your heart rate, the set in hand breathing, a charging strap, a live round timer. A loading skeleton does not shimmer.
6. **Once is enough.** Charts draw and numbers count the first time they are seen in a session, and when their value changes; never again on scroll or on return to a tab.
7. **Interruptible.** A touch during any motion takes over from where it is: a drag catches a closing sheet, a tap during the opening ends it.
8. **Haptics mark choices and outcomes, never navigation.**

---

## 3. Tokens (`Motion` in `signal.dart`)

### 3.1 Durations
| Token | ms | For | Today's nearest |
|---|---|---|---|
| `Motion.tap` | 100 | press down, highlight | `fast` 160 on press |
| `Motion.quick` | 180 | small state: chip, switch, chevron, fades of small things, tab change | `fast` 160 |
| `Motion.base` | 280 | most changes: value roll, expand and collapse, day change, in-sheet steps, theme change | `base` 260 |
| `Motion.slow` | 400 | arrivals of whole blocks: card entrance, toast, success badge | `_run` 360 in `SandEntrance` |
| `Motion.draw` | 700 | charts drawing in, rings sweeping | 520–800 in four files |
| `Motion.count` | 800 | numbers counting | `count` 900 |
| `Motion.stagger` | 40 per item, at most 6 items (240) | siblings arriving | `_step` 40 |

`Motion.out(d)` returns ⅔ of `d` for the leaving half.

Longer, one-off motions (the opening's 950 ms reveal and 2.3 s refill, the success moment) keep their own named constants in their files, built from these curves.

### 3.2 Curves
| Token | Cubic | For |
|---|---|---|
| `Motion.settle` | (0.22, 1, 0.36, 1) | anything arriving or changing in place: the default |
| `Motion.leave` | (0.4, 0, 1, 1) | anything leaving |
| `Motion.move` | (0.65, 0, 0.35, 1) | something going from one place to another while staying on screen: the tab bar's selection, scroll-to, a marker moving |
| `Motion.drawCurve` | (0.25, 1, 0.5, 1) | charts and counts: fast start so the shape is readable early |
| `Motion.linear` | — | time itself only: rest timers, round timers, download progress |

`Motion.ease` stays as an alias of `settle` until every use is moved.

### 3.3 Springs (velocity-aware, for things the finger moves)
| Token | Response | Damping | For |
|---|---|---|---|
| `Motion.page` | 0.38 s | 1.0 (no overshoot) | push, pop, edge-swipe back, sheets, the + turning to × |
| `Motion.drag` | 0.28 s | 1.0 | a released drag: sheet detents, the weight ruler, day strip snapping, pull to sync springing back |

As `SpringDescription.withDampingRatio(mass: 1, stiffness: (2π / response)², ratio: 1)`; 0.38 s gives a stiffness of about 273.

### 3.4 Distances
`Motion.rise` = 8 pt (an arriving block), `Motion.shift` = 12 pt (a day change, an in-sheet step uses 24 pt because it is a step of place). `Motion.press` = 0.97 (cards 0.98).

### 3.5 Haptics (`Feel`, in the same file)
| Token | iOS | When |
|---|---|---|
| `Feel.choose` | selection | a tab, a segment, a chip, a day, a ruler tick, a scrub point |
| `Feel.commit` | light impact | saved: a set, a weight, a tag, Start pressed, a toggle |
| `Feel.start` | medium impact | a session starts; long-press actions |
| `Feel.done` | notification success | a session finished, an export done |
| `Feel.warn` | notification warning | a sync or save failed |
| `Feel.alert` | heavy impact | live session cues felt through a pocket: round start and end, rest over |

Opening a page, a sheet or a Reading has **no** haptic.

### 3.6 Reduce Motion
`Motion.still(context)` (from `MediaQuery.disableAnimationsOf`) is the only test, and every motion in the app goes through one of the shared parts below, so none can forget it. Under Reduce Motion:
- movement becomes a **cross-fade** of the same length, at most `base` (280);
- springs become a 200 ms fade;
- numbers and charts show their final state at once;
- live loops stand still (the heart dot shows, without beating);
- the opening is a 200 ms fade, as [system.md](system.md) already says;
- haptics stay: they are not motion.

---

## 4. Shared parts (`sand_motion.dart`)

The screens never set a duration or a curve themselves. They use these, which read the tokens and Reduce Motion:

| Part | Does | Replaces |
|---|---|---|
| `SandEntrance` | fade + 8 pt rise, `slow`, `settle`, staggered by `order` | same, re-tuned |
| `SandDrawIn` | left-to-right wipe, `draw`, `drawCurve`, once per session per chart id | same, plus the once rule |
| `SandDigits` (new) | rolls only the characters that changed, each 6 pt up and fading, `base`, `settle`, 30 ms apart from the right; for any formatted value ("7 h 51 m", "35 ms", "76.2") | `SandValueSwitch` for numbers |
| `SandCountText` | counts whole numbers from the old value, `count`, `drawCurve`; from zero only during the opening | same, minus counting from zero on every build |
| `SandArrive` | a day change: content shifts 12 pt **in the direction of time** (an earlier day comes from the left, a later from the right) and fades from 0, `base` | today's undirected fade from 25 % |
| `SandRoute` (new) | the push: iOS slide with parallax and edge-swipe back on `Motion.page`; a cross-fade under Reduce Motion; carries `SandShared` | `MaterialPageRoute` |
| `SandShared` (new) | a shared element between a card and its Reading (a `Hero` on the number, or the avatar ring) | — |
| `SandSheet` (new) | the sheet route: `Motion.page` spring, velocity-aware drag, dim to 40 % / 20 %, sits above the tab bar (so it is pushed on the tab's own Navigator, not the root one) | `showModalBottomSheet` |
| `SandStep` (new) | a step inside a sheet: content 24 pt sideways + fade, height follows, `base` | — |
| `SandToast` (new) | a glass capsule 12 pt above the tab bar: rises 12 pt and fades in (`slow`, `settle`), leaves down in `Motion.out(slow)`; 4 s, or 5 s with Undo; swipe down to dismiss | Material `SnackBar` |
| `SandPull` (new) | pull to sync (§5.9) | `CupertinoSliverRefreshControl` |
| `SandBreathe` (new) | the one loop: opacity 0.45 → 1 → 0.45 over 1.4 s, `easeInOut`; still under Reduce Motion | four hand-made loops (1100, 1400, 1600, 2400 ms) |
| `SandPress` | press: `tap` down to 0.97 with 75 % opacity, back on `base` `settle`; haptic only when given a `Feel` | `SandPress` and `Pressable` (two copies) |

---

## 5. Each moment

### 5.1 Tab switch
- The new tab's page **fades in from 60 % over `quick` (180), with no slide.** A tab is not a place you travel to; it is already there. (Today: from 40 % with a slide, over 260.)
- The tab bar: the selected tint moves to the new icon with `move` over `base`; the icon dips to 0.92 and returns on `settle` in `quick`. No wobble (`SandPop` goes).
- `Feel.choose`.
- A tab's cards play their entrance only on the first visit of the session.
- Tapping the current tab again pops to its first page with the page spring, then scrolls to top with `move`.

### 5.2 Push and back (a Reading, a page)
- The native iOS push on `Motion.page`: the new page slides from the right, the old one moves a third of the way left and dims 10 %. Edge swipe back follows the finger and finishes on the release velocity.
- Reduce Motion: a 200 ms cross-fade.
- No haptic.

### 5.3 Shared element: the card's number becomes the Reading's hero
When a dashboard card or the verdict number opens its Reading, **the number flies** from the card into the Reading's hero (position and size on `Motion.page`), while the rest of the Reading pushes in as 5.2. Back reverses it. The same for the avatar's battery ring into You's Strap card.
- Only the number, never the whole card: the point is to keep your eye on the value you tapped.
- Only where the number and unit are identical on both ends (same format).

### 5.4 Sheet
- **Up:** the sheet rises on `Motion.page` from the bottom edge to its height, above the tab bar; the page under it dims (black 40 % in dark, 20 % in light) over `base`. Its first four rows or tiles arrive with `SandEntrance` (rise 8, stagger 30) as the sheet lands.
- **Down:** by drag (release velocity decides; past a third of its height or a fast flick closes), tap on the dim, or ×. Closing uses the same spring; content does not animate on the way out.
- The + turns 45° into × with the sheet, on the same spring, and back.

### 5.5 Steps inside a sheet (the + sheet's pages)
`SandStep`: forward slides the old content 24 pt left as it fades and the new in from 24 pt right; back the reverse; the sheet's height follows on `base`, `settle`. The grabber and the ‹ stay still.

### 5.6 A number changes
| Value | How it moves |
|---|---|
| A whole number (Reserve, Load, kcal) | counts from the old value to the new, `count`, `drawCurve` (`SandCountText`) |
| A formatted value ("7 h 51 m", "35 ms", "15.0 /min", "76.2 kg") | only the changed characters roll up 6 pt and fade (`SandDigits`), `base`, from the right |
| A status word ("Usual" → "A little low") | cross-fade, `quick` |
| A bar or track (Reserve track, need bar) | its end moves with `settle`, `base` |

Counting from zero happens only in the opening (the hero) and the first time a number appears in the session. After a sync, numbers move from what was shown.

### 5.7 Charts draw in
- **Lines and areas:** a left-to-right wipe, `draw`, `drawCurve`; the end dot appears with a 4 pt halo that fades over `slow` at the end.
- **Columns** (`DayColumns`, the week chart): each grows from its baseline, 20 ms apart left to right (at most 300 in all), `draw`.
- **Rings and gauges:** sweep from the start angle, `draw`.
- **Stages** (`StageChart`): the whole night wipes as a line does.
- **Bands** (your usual range): fade in over `quick` first, so the line draws against them.
- **Gaps** (`GapBand`, `GapSlot` in the gaps doc) **do not draw in**: they fade in after the line, over `quick`. Missing data never looks like data arriving.
- **When the data changes** (a sync, another day): a line of the same length morphs point by point over `base`; otherwise the chart cross-fades. It never redraws from empty.
- **Scrubbing:** the marker follows the finger with no delay; `Feel.choose` on each data point.

### 5.8 The opening
Unchanged from [system.md](system.md) (First light about 1 s; Overnight refill about 2.3 s, once a morning; a dip of 0.2 s on returning). Only its parts move onto the tokens: the page's rise uses `SandEntrance` timing (50 ms apart, `settle`), the dip uses `Motion.leave`, the counts use `drawCurve`. The tab bar still comes last.

### 5.9 Pull to sync
1. **Pull:** the page follows the finger with rubber-band resistance. In the sky above the header, a small sand ring draws round as you pull.
2. **Past the threshold** (64 pt): the ring closes, `Feel.choose`.
3. **Release:** the page springs back on `Motion.drag` **at once**; it does not wait for the sync. The sync shows in the header's line 2 instead, which becomes "Syncing · 6 of 14 h", with a thin sand bar under the header filling linearly ("Syncing" and an indeterminate bar until the figure exists: you-page.md Y5). A sync can take minutes; the page stays usable.
4. **Done:** line 2 cross-fades to "Synced just now"; changed numbers count or roll (5.6), changed charts morph (5.7). A new night on Today triggers the Overnight refill as [system.md](system.md) says.
5. **Nothing new:** line 2 "Up to date · 08:31", nothing else moves.
6. **Failed** (5.11): line 2 turns ember with the reason, `Feel.warn`.

Under Reduce Motion the ring is shown without drawing, and line 2 cross-fades.

### 5.10 Success
Three sizes, so the big one stays special:
| Size | When | What |
|---|---|---|
| **Small** | a set logged, a tag, a weight, a toggle, a plan change | the control's own change (check pop on a set as agreed; a chip fills) + `Feel.commit`; a toast with Undo when it closed a sheet |
| **Medium** | an activity confirmed, an export done | a `SandToast` with a sage tick; `Feel.done` for an export |
| **Large** | a session finished | the summary page **rises** (from 24 pt below, fade, `slow`) instead of pushing sideways, because it is an ending, not a deeper page; its stats count in staggered; a record row glows sage once (one `SandBreathe` cycle) and stops; `Feel.done` |

No confetti, no full-screen celebrations.

### 5.11 Errors
- **A field that won't take a value** (weight out of range, a year): the field's line turns warning red, the message fades in under it, the field moves 4 pt left and right twice over 240 ms, `Feel.warn`. This is the only shake in the app.
- **A sync, download or export that failed:** the line that shows its state turns ember with the reason in plain words; no dialog, no shake; `Feel.warn`.
- **Something undone:** the toast leaves; the restored item arrives with `SandEntrance`.

### 5.12 Smaller moments
| Moment | Motion |
|---|---|
| Press on a card, row or button | `SandPress`: down in `tap` to 0.97 (cards 0.98) and 75 % opacity, back on `base` `settle` |
| Expand and collapse (`MethodDisclosure`, the period picker) | height on `base` `settle`, content fades in `quick` after the height starts; chevron turns 180° in `quick` |
| Switch, segment, chip | thumb or fill moves with `move` in `quick`; `Feel.choose` |
| The header's blur as content passes under it | fades in `quick` |
| Tab bar slimming on scroll | `move`, `base` |
| Loading → content | the skeleton is still; content replaces it with a `quick` fade, no rise (it is in the same place) |
| Theme change (You › Appearance) | the whole app cross-fades `base` |
| A toast | §4 `SandToast` |
| Live loops (heart dot, set in hand, charging, round timer) | `SandBreathe`, or the live value itself (heart dot at the heart rate) |

---

## 6. What stays as it is

- The live strength screen's motions (check badge pop, plate in 340 / out 170, set dots, rest panel): agreed with the owner in [session-logging.md](session-logging.md). Their literals move into named constants in `sand_lift.dart`; values unchanged. They already follow rule 3 (out = ½ to ⅔ of in).
- BJJ live parts (`sand_bjj.dart`): already on `Motion` and Reduce Motion; only renamed tokens.
- The opening's timings ([system.md](system.md)).

---

## 7. Mapping onto `Motion` in `signal.dart`

```dart
abstract final class Motion {
  // Durations
  static const tap = Duration(milliseconds: 100);
  static const quick = Duration(milliseconds: 180);
  static const base = Duration(milliseconds: 280);
  static const slow = Duration(milliseconds: 400);
  static const draw = Duration(milliseconds: 700);
  static const count = Duration(milliseconds: 800);
  static const stagger = Duration(milliseconds: 40);
  static const staggerMax = 6;
  static Duration out(Duration d) => d * 2 ~/ 3; // leaving is faster

  // Curves
  static const settle = Cubic(0.22, 1, 0.36, 1);
  static const leave = Cubic(0.4, 0, 1, 1);
  static const move = Cubic(0.65, 0, 0.35, 1);
  static const drawCurve = Cubic(0.25, 1, 0.5, 1);
  @Deprecated('Use settle') static const ease = settle;
  @Deprecated('Use quick') static const fast = quick;

  // Springs
  static final page = SpringDescription.withDampingRatio(mass: 1, stiffness: 273, ratio: 1); // 0.38 s
  static final drag = SpringDescription.withDampingRatio(mass: 1, stiffness: 504, ratio: 1); // 0.28 s

  // Distances
  static const rise = 8.0, shift = 12.0, step = 24.0, press = 0.97;

  // Reduce Motion
  static bool still(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  static Duration of(BuildContext context, Duration d) =>
      still(context) ? (d > base ? base : d) : d; // a cross-fade of at most 280 ms
}
```

`slow` changes meaning (520 → 400). Its six uses today are listed in §8 and each moves to `draw` or `base` in the same change, so nothing silently speeds up.

---

## 8. Every place that must change

Line numbers as of commit `74d2381`. Another Design session is editing `app/lib/design` now; App and Design should re-find each line with `grep -n` before editing.

### 8.1 Design (`app/lib/design`, this team)
| File:line | Today | Change |
|---|---|---|
| `signal.dart:37-43` | `fast 160, base 260, slow 520, count 900, ease easeOutCubic` | the `Motion` above, plus `Feel` |
| `sand_motion.dart` `SandEntrance` | 360 ms, 40 ms step, rise 10, `Motion.ease` | `slow`, `stagger`, `rise` 8, `settle` |
| `sand_motion.dart` `SandDrawIn` | `Motion.slow` (520), `easeOutQuart` | `draw`, `drawCurve`, once per session per chart key |
| `sand_motion.dart` `SandValueSwitch` | whole-text slide 15 % + fade, `base` | numbers move to `SandDigits`; text keeps a `quick` cross-fade without slide |
| `sand_motion.dart` `SandPop` | 340 ms to 1.18 then `elasticOut` | delete; tab icon dips to 0.92 on `settle` (`quick`) |
| `sand_motion.dart` `SandArrive` | fade from 25 %, 8 pt rise, `base` | directional 12 pt shift by day, fade from 0, `base`, `settle`; takes the direction |
| `sand_motion.dart` `SandCountText` | counts from 0 on every first build, 900 ms | from the last shown value (kept per key for the session), `count`, `drawCurve`; from 0 only in the opening |
| `sand_ui_controls.dart:104-127` `SandPress` | `selectionClick` on every tap; `easeOutBack` release; 0.975 | no haptic unless given a `Feel`; `tap` down, `base` `settle` up; `press` |
| `sand_ui_controls.dart:149-202` `SandTabBar` | `Motion.ease`; `SandPop`; colour tween with no curve | `move` for the selection and slimming, icon dip; room for the + circle (add-sheet.md §2) |
| `components.dart:150-170` `Pressable` | a second copy of `SandPress` with `easeOutBack` and haptics | make it call `SandPress` |
| `components.dart:205-215` count | `Motion.count`, `easeOutQuart`, no Reduce Motion | use `SandCountText` |
| `components.dart:489` | `Motion.fast` | `quick` |
| `components.dart:60`, `sand_ui.dart:170` | `CupertinoSliverRefreshControl` | `SandPull` (§5.9) |
| `sand_ui.dart:218` | `SandArrive(turn:)` | pass the day direction |
| `sand_ui.dart:248` | blur `Motion.fast` | `quick` |
| `sand_ui_header.dart:54-133` | period picker: `Motion.base`, `Motion.ease` | `base`, `settle`; chevron `quick` |
| `sand_days.dart:85` | page `animateToPage` `base` `ease` | `base`, `move` |
| `sand_days.dart:206, 251` | `fast` | `quick` |
| `sand_days.dart:294-300` | `easeOutBack` (overshoot) on the selected day | `settle` |
| `sand_days.dart:330` | `showModalBottomSheet` (calendar) | `SandSheet` |
| `sand_days.dart:97, 462` | `selectionClick` | `Feel.choose` (same) |
| `charts.dart:50-53` | `Motion.slow`, `Motion.ease`, no Reduce Motion | `SandDrawIn` rules (`draw`, `drawCurve`, once) |
| `charts.dart:315` | bars grow, `easeOutCubic`, 0.6 offset | 20 ms per column, `drawCurve`, cap 300 |
| `sand_charts.dart:104-107` | 700 ms `easeOutCubic` | `draw`, `drawCurve`, once |
| `sand_charts.dart:791-794` | 600 ms `easeOutCubic` | `draw`, `drawCurve`, once |
| `sand_charts.dart:77` | `selectionClick` on scrub | `Feel.choose` per data point |
| `trend_chart.dart:51, 102` | 800 ms controller, always plays, no Reduce Motion | `draw`, `drawCurve`, once, still under Reduce Motion |
| `trend_chart.dart:67` | `selectionClick` | `Feel.choose` |
| `analytics.dart:245` | `AnimatedSwitcher` `fast` | `quick` |
| `analytics.dart:410-413` | `slow`, `ease`, no Reduce Motion | `draw`, `drawCurve`, `Motion.of` |
| `analytics.dart:477-486` | `MethodDisclosure` `fast` / `base` `ease` | `quick` / `base` `settle` |
| `analytics.dart:140` `ReadingHero` | — | receives the `SandShared` number (§5.3) |
| `sand_dashboard.dart:186, 200` | `SandValueSwitch` on the card number | `SandDigits` / `SandCountText`, plus `SandShared` tag |
| `sand_dashboard.dart:206-208, 271` | `SandDrawIn`, `SandEntrance` | unchanged (they inherit the new rules) |
| `sand_parts.dart:113` | `SandValueSwitch` on the verdict number | `SandCountText` + `SandShared` |
| `sand_ui_blocks.dart:57` | `SandCountText` | unchanged |
| `reading_kit.dart:479` | `MaterialPageRoute` | `SandRoute` |
| `sand_opening.dart:28-40` | `easeOutCubic`, `easeOutQuart` | `settle`, `drawCurve`; timings kept |
| `sand_lift.dart:129, 431, 625` | breathing loops 1100, 1400, 1600 ms | `SandBreathe` (1.4 s) |
| `sand_lift.dart:336, 432, 549, 801, 802, 1009, 1010` | 550, 420, 420, 540, 900, 800, 320 ms literals | named constants in the file; values kept (§6) |
| `sand_lift.dart:157` | scroll `Motion.slow` | `base`, `move` |
| `sand_lift_equipment.dart:178-179` | plate in 340 / out 170 | named constants, values kept |
| `sand_lift_equipment.dart:484` | 300 ms bump | constant, kept |
| `sand_lift_equipment.dart:642, 815, 878` | scroll `base` `ease` | `base`, `move` |
| `sand_lift_equipment.dart:722, 741, 929` | `fast` | `quick` |
| `sand_bjj.dart:87, 140, 616, 1354, 1401` | `fast` | `quick` |
| `sand_bjj.dart:530, 958` | `base`, `ease` | `base`, `move` (wheel) / `settle` |
| `sand_bjj.dart:715` | 2400 ms glow loop | `SandBreathe` at 2.4 s (live: allowed) |
| `sand_bjj.dart:571` | `selectionClick` | `Feel.choose` |

### 8.2 App (`app/lib/screens`, `app/lib/app.dart`)
| File:line | Today | Change |
|---|---|---|
| `app.dart:121-124, 213-215` | tab change: fade from 0.4 + 0.8 % slide, `base` | fade from 0.6, `quick`, no slide |
| `app.dart:203` | `selectionClick` | `Feel.choose` |
| `app.dart:256` | `MaterialPageRoute` for each tab's root | `SandRoute` |
| `tab_common.dart:14` `openPage` | `MaterialPageRoute` | `SandRoute`; every push in the app goes through `openPage` |
| `tab_common.dart:88-93` | `SnackBar` (Skip · Undo) | `SandToast` |
| `today_screen.dart:198` `_open` | `MaterialPageRoute` | `openPage` |
| `today_screen.dart:460-470` | the + in the header | removed (add-sheet.md §2); avatar gets `SandShared` |
| `today_screen.dart:1342` | 1200 ms pulse loop | `SandBreathe` |
| `you_screen.dart:75, 87, 95` | `MaterialPageRoute` | `openPage` |
| `you_screen.dart:40, 44, 158` | `SnackBar` | `SandToast`; the export moves to its sheet (you-page.md §7) |
| `add_sheet.dart:18, 96` | `showModalBottomSheet` | `SandSheet` + `SandStep` (add-sheet.md) |
| `add_sheet.dart:146` | `selectionClick` on save | `Feel.commit` |
| `training/common.dart:208` `showSandSheet` | `showModalBottomSheet` | `SandSheet`; every sheet in the app goes through it |
| `training/common.dart:147` | `fast` | `quick` |
| `activity_sheet.dart:38` | `showModalBottomSheet` | `showSandSheet` |
| `activity_sheet.dart:65, 350` | `selectionClick` | `Feel.choose` / `Feel.commit` on confirm |
| `activity_sheet.dart:228` | `fast` | `quick` |
| `places_screen.dart:48` | `showModalBottomSheet` | `showSandSheet` |
| `places_screen.dart:64` | `selectionClick` | `Feel.commit` |
| `profile_screen.dart:77-81` | `selectionClick`, `fast` | `Feel.choose`, `quick`; error shake (§5.11) on a bad value |
| `explore_screen.dart:95-96` | `fast` | `quick` |
| `strap_screen.dart:262-286` | heartbeat at bpm, `easeOut`, no Reduce Motion check in the loop | keep the bpm; still under Reduce Motion |
| `strap_screen.dart:341` | `AnimatedSwitcher` `base` | `SandDigits` for the bpm |
| `battery_view.dart:29-37, 67` | pack 900/360, flow 2400 loop, `slow` fills, `ease` | flow → `SandBreathe` (charging is live); fills `base` `settle`; pack keeps its timing as a named constant |
| `opening.dart:170, 218` | `Motion.base` under Reduce Motion; dip 180 `easeIn` | `Motion.of`; dip `Motion.out(base)` `leave` |
| `opening.dart:307, 317` | grains `selectionClick`, land `lightImpact` | unchanged (`Feel.choose`, `Feel.commit`) |
| `data_tab.dart:161`, `training/run_screen.dart:816, 836`, `training/routes.dart:270`, `training/programs_screen.dart:118, 129` | `SnackBar` | `SandToast` |
| `training/session_screen.dart:760`, `training/bjj_screen.dart:165, 574`, `training/run_screen.dart:387` | `pushReplacement` to the summary | the finish rise (§5.10, large) |
| `training/session_screen.dart:426, 439` | heavy, medium | `Feel.alert`, `Feel.start` |
| `training/session_screen.dart:476, 538, 766` | `selectionClick` | `Feel.commit` (a set) / `Feel.choose` |
| `training/session_screen.dart:555` | 1700 ms flash | constant, kept (session-logging.md) |
| `training/session_screen.dart:831` | page `base` `ease` | `base`, `move` |
| `training/session_screen.dart:1305, 1476-1480` | switcher `base`; 300 ms `easeOutCubic` | `SandDigits`; `base` `settle` |
| `training/run_screen.dart:227, 270, 284, 288, 295, 303` | medium, heavy, heavy, light, selection, medium | `Feel.start`, `Feel.alert` ×2, `Feel.commit`, `Feel.choose`, `Feel.start` |
| `training/bjj_screen.dart:63, 534` | heavy, selection | `Feel.alert`, `Feel.choose` |
| Every other `Navigator.push(MaterialPageRoute(...))`: `sleep_measured_screen.dart:117`, `night_metric_screen.dart:207`, `calendar_screen.dart:112`, `training/training_section.dart:28, 97`, `training/library_screen.dart:124`, `training/routes.dart:348, 388`, `training/start_flow.dart:83, 88`, `training/programs_screen.dart:65, 72, 206, 285, 375, 390, 511`, `training/run_screen.dart:144, 724`, `training/session_screen.dart:660, 670, 1587`, `training/bjj_screen.dart:664` | default route | `openPage` (`SandRoute`) |

### 8.3 Order of work
1. **Design:** the tokens, `Feel`, and the shared parts (§4), keeping old names as deprecated aliases so nothing breaks. One commit with the parts list in CLAUDE.md.
2. **App:** routes, sheets and toasts through `openPage`, `showSandSheet` and `SandToast` (mostly mechanical).
3. **App:** the tab switch, pull to sync, shared numbers.
4. **Design:** remove the aliases once nothing uses them; `grep -rn "Duration(milliseconds" app/lib/screens` should list only the session screens' named constants.

Check: `tools/check.sh`, then the Simulator with Settings › Accessibility › Motion › Reduce Motion on and off.

---

## 9. Decided

**Decided 2026-10-31 by the Lead** (the owner asked the Lead to decide): every recommendation accepted. The owner may change any of them after seeing the mockup.

1. **Tab switch: decided, the quick 180 ms fade.** It hides the moment the new tab lays out, and it is short enough not to feel like waiting.
2. **Pull to sync: decided, the sand ring,** with the page springing back at once and the progress in the header line. A strap download can take minutes, and the spinner holds the page down the whole time.
3. **Card number into the Reading: decided, yes.** It is the one shared-element move in the app, and it keeps your eye on what you tapped.
