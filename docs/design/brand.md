# Brand on Graphite (proposal, 2026-11-01)

**Status:** picked by the owner 2026-11-01 ("Silver sand"); built on `claude/design-palette-df5bd5`. The proposal text below is kept as written. The owner picked palette A, Graphite ([palette.md](palette.md)) and asked how the whole brand fits it: "logo, animations everything". Nothing in code changes until the owner picks.
**Mockup:** . It shows the icon at real sizes, the launch screen and the Overnight refill playing, then Today, an empty state and a sync in dark and light. The warm accent (C) is shown beside it for comparison.

## Recommendation: keep the name, make the sand silver

The brand moves from a colour to a material. Sand stays as **grain, light and settling motion**; the amber goes.

- **Name: keep SAND.** It already names the motion (sand settles, [motion.md](motion.md) §2), the opening (the pour) and the Reserve refill. None of these depends on a colour: sand under moonlight is grey, and an hourglass's sand is white. Renaming would throw away the one idea the brand has, for a palette change.
- **Mark: same orb and dune, relit.** The circle split by the dune curve, which reads as an S, is kept. It is lit in white light on a graphite tile, with fine neutral grain and a thin white rim along the dune. There is no amber in the mark. At 29 pt and below, the grain and glow drop out and the orb becomes two flat tones, so it stays crisp in Settings and Spotlight.
- **Wordmark:** unchanged (Geist, wide tracking, `SignalType.wordmark`), set in `text`.
- **One colour moment:** Reserve cyan appears in the brand only in the **Overnight refill**, because what pours there *is* this morning's Reserve. The grains fall white (graphite in light mode) and settle as a cyan level at the Reserve value. The number counts in cyan and lifts into Today's hero in the same cyan. The icon and wordmark stay colourless.
- **Launch screen:** unchanged as an idea. It is the plain canvas with no logo, so iOS hands over without a flash; only the colour becomes graphite (`#08090A` dark, `#E6E8EA` light). The brand arrives in the first second (First light), not on the launch screen.
- **Skies:** each tab's light takes its tone hue, faint, top-left, with neutral grain. Today is Reserve cyan, Sleep indigo, Activity Load orange, Nutrition green, and Data plain white light. Light mode uses a pale tint of the same hue; the grain is black at 5 % instead of brown.
- **Sync:** the thin sync bar is a hairline with one soft highlight gliding steadily across it while the sync runs (owner, 1 Nov: 70 drifting grains read as random and too much). When it lands, they settle and fall away, line 2 reads "Synced just now", and changed numbers roll ([motion.md](motion.md) §5.9, unchanged).
- **Empty and first-run states:** the orb as a line drawing in `textTertiary` (the mono variant from the brand sheet), above one sentence and one button.
- **Rim light:** white at 35 % on the top edge of Start and Tonight in dark; none in light, where the card shadow already lifts it.
- **Tab bar glass:** `surfaceRaised` at 0.9 in dark, white at 0.86 in light, with a 0.5 pt edge.
- **Reserve track:** the grey-cyan to cyan ramp from palette A. Grain never goes inside a chart (unchanged rule).
- **Motion:** no change to `Motion` tokens or durations. "Sand settles" fits graphite as it is; M10 and M11 can proceed on the existing motion.md once this is picked.

**Against the warm accent (C):** C keeps the amber orb, the sand pour and a sand active tab on graphite greys. It is warmer and more recognisably "sand", but it brings back the mixed warm-and-cool look the owner asked to remove, and its light-mode accent is still brown. Graphite with silver sand is the cleaner answer to the brief.

## What changes in code (Phase 2, after the pick)

Design (`app/lib/design`, `app/assets/brand`, docs):
1. **Icon and orb art:** new `app/assets/brand/sand-icon-1024.png`, `sand-orb.png` and `sand-orb-adaptive.png`, rendered from the mockup's SVG at full size (white-lit orb, graphite tile, grain), plus a flat variant for small sizes. Regenerate the iOS `AppIcon` set (including iOS 18 dark and tinted variants) from it. Replace `docs/brand/sand-icon-source.webp`, and redraw the brand sheet.
2. **`SandOrb`** (`components.dart`): the PNG for the full orb, and a new `line: true` option that draws the mono line orb in a colour, for empty states. Add it to the parts list in CLAUDE.md.
3. **`SkyPainter`** (`sand_ui.dart`): the grain dot colour becomes white (dark) or black (light) instead of `#FFF0DC` and `#5A4630`. `skyLight` and `tone()` follow [palette.md](palette.md) §6: the light-mode tints are computed from the hue, and Today uses `reserveHigh`.
4. **`SandSyncBar`** (`sand_motion_nav.dart`): drifting grains instead of the bar, settling on done; still one part, so screens don't change. Under Reduce Motion it stays a plain thin bar.
5. **`sandGlass`** and rim: as in palette.md §6. The rim colour becomes a token-derived value (`text` at 35 % in dark, none in light).
6. **Launch screen:** the background colour in `app/ios/Runner/Base.lproj/LaunchScreen.storyboard` (and its colour asset) becomes the graphite canvas. This is a Platform-owned iOS file, so it goes to Platform as a one-line request.
7. **Docs:** `system.md` "The theme: Dune light" (warm by day becomes the tab's hue; grain neutral; rim white), "The opening" (refill colours), and `design-language.md` (sand is a material, not a colour).

**Request for App (`screens/opening.dart`):** `_PourPainter` hard-codes the sand colours (`_top`, `_deep`, `_grain`, `_rim`). Under Graphite, falling grains use `text` and the level uses `reserveHigh`, fading from 55 % at the surface to 8 % at the bottom (dark; 50 % to 10 % in light). The cleanest route is for Design to move the painter's colours behind a `RefillColors.of(SignalColors)` in `sand_opening.dart`, and for App to read from it. Either way it is a few lines, and the motion and timing are unchanged.

## Open for the owner
- Graphite with silver sand (recommended), or the warm accent (C).
- Whether the app icon also ships iOS's dark and tinted variants. Recommended: yes, since they come free from the same art.

## Requests

**App: `screens/opening.dart`, `_PourPainter` (lines ~470–473).** Replace the four hard-coded sand colours with `RefillColors.of(context.signal)` from `design/sand_opening.dart` (pass it into the painter instead of `dark`): `_grain` → `grain`, `_rim` → `rim`, `_top` → `top`, `_deep` → `deep`. Motion and timing unchanged. Until then the refill still pours amber sand.

**App: `screens/activity_cards.dart:409`.** The route start dot is `Color(0xFFF1EADF)` (old warm text). Use `c.text`.

**App: `screens/training/session_screen.dart:1290`.** `dark ? Color(0xFF100E0B) : Color(0xFFF6F0E6)` is the old warm canvas. Use `c.canvas` (or `c.surface` if it should lift).

**Platform: launch screen and app icon (`app/ios`).**
- `Runner/Base.lproj/LaunchScreen.storyboard` (and its colour asset): background `#08090A` in dark, `#E6E8EA` in light.
- `Runner/Assets.xcassets/AppIcon.appiconset`: install the new icons. Run `flutter test tool/render_brand_art.dart` in `app/` to (re)render them: `assets/brand/sand-icon-1024.png` (any appearance), `sand-icon-dark-1024.png` (iOS 18 dark, transparent ground) and `sand-icon-tinted-1024.png` (iOS 18 tinted). The small sizes it writes to `build/brand/icon-<px>.png` are drawn flat below 80 px. The 1024 icon has an alpha channel, though it is fully opaque; strip it for the App Store (`sips` round-trip through JPEG, or `flutter_launcher_icons` with `remove_alpha_ios: true`).

## Result (Phase 2, 2026-11-01)

Branch `claude/design-palette-df5bd5`, merged with `main` at 224d9cc first. Not merged to main.

**Changed, item by item against palette.md and this doc:**
- [x] palette.md §2/§3, palette A values for both themes: `signal.dart` `SignalColors.dark`/`.light`; header comment and field docs rewritten.
- [x] Load is one hue: `strain` and `load` hold the same value in both themes.
- [x] Reserve ramp: `reserveLow/Mid/High` are one cyan, grey-cyan to bright; all pass 4.5 : 1 as text.
- [x] `rem` token (constructor, both themes, `lerp`), and `sandStageColor` draws REM with `c.rem` (`sand_charts.dart`).
- [x] Accent is ink: `sand` = `text` in both themes.
- [x] Light mode, white cards on a grey page with hairline and shadow: `SignalColors.cardShadows({rim})` (0.5 pt hairline and a 1 pt shadow in light; rim unchanged), used by `SandCard`, `SandGroup`, both `_Surface`s (`sand_day.dart`, `sand_parts.dart`) and the card-like boxes in `reading_kit.dart`, `components.dart`, `sand_days.dart` and `sand_bjj.dart`.
- [x] palette.md §6.3, skies: `tone()` unchanged (Today and Data stay ink for controls); new `_skyHue`: Today Reserve cyan, Data plain white light. `skyLight` computes the light-mode tint from the hue (`lerp` to white 0.78) instead of the five hard-coded warm tints (`sand_ui.dart:90–94` removed).
- [x] Sky grain neutral: `SkyPainter` dots white (dark) or black (light), not `#FFF0DC`/`#5A4630`.
- [x] Fixed in passing: the sky was clipped by its `Stack` on a short page (empty Today showed a hard edge); the `Stack` is now `Clip.none`.
- [x] §6.4, tab bar glass: `sandGlass` uses `surfaceRaised` at 0.9 instead of `#24201A` (`sand_ui_controls.dart`).
- [x] Rim: Next's sand rim is white in dark and none in light (`sand_day_next.dart`). Hue rims (Tonight, Live) are unchanged.
- [x] §6.5, lift equipment: iron, metal, end caps, tokens, shadow and number greys made neutral (`sand_lift_equipment.dart`). Plates, bands and kettlebell faces keep their colours.
- [x] Brand step 1, art: `design/sand_orb_art.dart` (`OrbArtPainter`, `OrbLinePainter`); `app/tool/render_brand_art.dart` renders `assets/brand/sand-icon-1024.png`, `sand-icon-dark-1024.png`, `sand-icon-tinted-1024.png`, `sand-orb.png` and `sand-orb-adaptive.png`, plus iOS sizes in `build/brand/` (flat below 80 px).
- [x] Brand step 2: `SandOrb(line: true, color:)`; parts list in CLAUDE.md updated (brand line, `SandSyncBar`, colours line).
- [x] Brand step 4: `SandSyncBar` is one highlight gliding along a hairline (`_SyncSweep`), a plain fill with a figure; the plain bar stays under Reduce Motion. (First built as drifting grains; the owner found them random and too much, so the Lead replaced them, 1 Nov.)
- [x] Brand step 5: glass and rim (above).
- [x] `RefillColors.of(SignalColors)` in `sand_opening.dart`.
- [x] Brand step 7, docs: `system.md` (Colour, the sky, the rim, the refill, light mode), `design-language.md` (rule 6; old canvas marked superseded), this doc's status.
- [ ] Brand step 3, the grains settling when a sync lands: not done. `SandSyncBar` is removed the moment the sync ends (`SandPullBar`), so there is no frame to settle in; it needs an exit owned by `SandPull`. Left for M10/M11.
- [ ] Launch screen colour, AppIcon set, refill painter and two warm literals in screens: Requests above (App, Platform).

**Warm-hue sweep of `app/lib`** (`grep` for `Color(0x…)` with red above blue): only `sand_lift_equipment.dart` plates and bands remain in Design's folders (deliberate). Outside: `screens/opening.dart:470–473`, `screens/activity_cards.dart:409`, `screens/training/session_screen.dart:1290`, all under Requests.

**check.sh:** `check: OK (analyze, app, metrics, store, strap)` on the final commit. Three earlier runs of the same code failed in `app-tests` with no failing test in the visible tail; every group passes alone, in parallel, and in an identical copy of the script. Looks like a flake under load (see Unsure).

**Screenshots sent** (Simulator, `tools/preview.sh 2026-10-19T08:30`, `sample`; the empty state from `empty`): Today, Sleep, Activity and Data in dark and light; empty Today in dark and light; the graphite launch screen (dark); the refill (light, still amber until App's request lands); Today after the opening (dark). Not committed.

**Unsure:**
- `check.sh` `app-tests` failed 3 times out of 6 runs on unchanged code and passed otherwise. The script deletes its logs and shows only the last 40 lines, which were from a passing process. Worth a Platform look at whether `screens_test.dart`'s two heavy tests time out under full load.
- The 1024 icon PNG has an alpha channel (fully opaque); Platform should strip it when installing (noted in the request).
- Today's tab-bar item and controls stay ink; only its sky is cyan. The hero number on Today stays `text` (App's choice), so Reserve cyan shows on Today in the track and sky, not the number.
