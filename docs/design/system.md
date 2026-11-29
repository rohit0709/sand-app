# SAND design system

Status: draft for review, 2026-10-19. This is the one source for how every screen looks. It sits under `ux-plan.md` (what goes where) and above the screen specs (`sleep-tab.md` and the rest). Where it disagrees with `design-language.md` or the "Type and surfaces" part of `analytics-language.md`, this file wins. The chart grammar in `analytics-language.md` stays as it is.

## What was wrong with the mockups so far
Checked against Apple's typography guidance, *Refactoring UI*, Linear's redesign notes and Instrument's Oura case study:

1. **Text far too small.** Body text was 11–13 pt. iOS reads at 17 pt by default, and 11 pt is the floor for the smallest caption. Small text everywhere reads as cramped, not refined.
2. **Too much on one screen.** One Sleep screen had a hero, two charts, four tiles, a card and a link row. Premium apps show fewer things, larger, with more space between them.
3. **Improvised spacing.** The mockups used 6, 8, 10, 12, 14, 16, 22 and 62. With no scale, nothing lines up, and the eye notices even when the mind does not.
4. **Four kinds of container on one screen:** tiles, a card, rows and bare content. Pick one way to group things.
5. **Atmosphere fighting content.** Grain, gradient and a dune curve together look muddy, and the horizon cost 60 pt of the first screen.
6. **Too many hues at once.** Dusk, rose, sage, ember and sand on one screen. Calm screens lead with one hue.
7. **Charts too small to read.** 30 pt sparklines are decoration, not information.

## Principles
1. **Native first.** It should feel like the best iPhone app on the phone: system text sizes, Dynamic Type, a floating glass tab bar (iOS 26), sheets and haptics as iOS does them. Our identity sits on top, not instead.
2. **Fewer, larger, further apart.** A screen has one hero, at most one big chart, and at most three sections. Everything else is one tap away.
3. **Hierarchy from size and tone, never from boxes.** Primary text is large *or* bright, not both plus bold.
4. **Grey first, colour last.** Each screen works in greyscale. Then one hue leads: the tab's own.
5. **Every value comes from a scale.** Spacing, type, radius and colour each come from a short fixed list. Nothing is eyeballed.

## Foundations

### Grid and spacing
- **4 pt base.** Spacing scale: **4, 8, 12, 16, 24, 32, 48, 64**. No other values.
- **Screen margins:** 20 pt left and right.
- **Within a group:** 8 between related lines, 12 between items, 16 inside containers.
- **Between sections:** 48. Between the hero and the first section: 32.
- **Touch targets:** at least 44 × 44 pt. List rows are at least 56 pt tall.

### Type
Geist throughout, tabular figures for every number. Sizes map to iOS text styles so Dynamic Type scales them.

| Role | Size / line height | Weight | Used for |
|---|---|---|---|
| Display | 64 / 64 | 500, −3 % tracking | The hero number, once per screen |
| Large title | 34 / 41 | 500, −1.5 % | Tab title |
| Title | 22 / 28 | 500, −1 % | Hero sentence, sheet titles |
| Headline | 17 / 22 | 500 | Section titles, row titles that need weight |
| Body | 17 / 24 | 400 | Rows, sentences |
| Subhead | 15 / 20 | 400 | Secondary lines, values in charts |
| Footnote | 13 / 18 | 400 | Captions, axis labels, units |

- Two weights only: 400 and 500.
- At most the Display size plus three others on a screen.
- Units sit after the number in Footnote and secondary tone ("68 ms").
- Every unit, percent included, takes a space: "68 ms", "94 %", "3.2 pts". Load and Reserve are points out of the same tank; a Load number always says "pts" or sits next to a word that does.

### Colour
Palette A, Graphite (owner, 2026-11-01). Values and checks: [palette.md](palette.md); the brand on it: [brand.md](brand.md).
- **Neutrals** (graphite, no warmth). Dark mode:
  - canvas `#08090A`;
  - grouped surface `#151618`;
  - raised `#1F2022` (sheets, pressed);
  - separator `#28292B`.
  - Light mode: canvas `#E6E8EA`, grouped surface `#FFFFFF` (white cards on a grey page), raised `#EFF0F2`.
- **Text:** primary `#F1F2F2`; secondary `#A9ABAD`; tertiary `#838587`, for footnotes only. Never colour body text.
- **Accent (`sand`):** ink, the text colour. Buttons, selection, the active Today and Data tabs. Never data.
- **Each tab's lead hue:**
  - Today: Reserve cyan `#77D9FF` (its sky); its controls are ink;
  - Sleep: indigo `#9A96FE`;
  - Activity: Load orange `#FF9A5F`;
  - Nutrition: green `#33D5A1`;
  - Data: neutral, and each chart carries its metric's hue.
- **Other hues** appear only inside charts, for their own metric (heart rate rose, HRV sage).
- **Status:**
  - Usual is secondary text.
  - Off-normal is the tab hue with a word ("Above usual").
  - Only true warnings use red `#F14445`.
- **Contrast:** primary and secondary text meet 4.5:1 on every surface; tertiary is only for text that is not needed to understand the screen.

### Shape and depth
- **Corners:** 24 for grouped sections and sheets; 14 for inner items such as buttons and chips. Use iOS continuous corners (squircle), not circular arcs.
- **No borders and no hairlines between rows.** Groups are a surface one step lighter than the canvas. Rows in a group are separated by 16 pt of space; a separator inset to the text column is allowed only in long lists.
- **One elevation:** sheets and the tab bar. Content never has a shadow.

### Icons
- SF Symbols in brushed silver, through `SandIcon` and `SandIcons`.
- 20 pt in rows, 24 pt standalone.
- Secondary tone, unless the icon is the action.

### Motion
- **Easing:** standard iOS spring (response 0.35, no bounce) for navigation; 250 ms ease-out for value changes.
- **Numbers** count from their previous value. Charts draw left to right once, on first appearance only.
- **Haptics:** light on toggles and set completion; success on finishing a session.
- **Reduce Motion:** off means cross-fades only.

## The theme: Dune light
The orb's light, used once per screen and kept out of the data.
- **The sky:**
  - a soft light in the top-left of each tab, behind the title and hero, fading to canvas by about 40 % of the first screen;
  - the tab's hue (Today Reserve cyan, Data plain white light); in light mode a pale tint of it;
  - neutral grain (white in dark, black in light) at about 5–7 %, felt more than seen. Silver sand, never brown.
- **The rim:** the one actionable object on a screen (Start, Tonight) gets a 1 pt highlight along its top edge: white in dark; none in light, where the card's shadow lifts it. Nothing else glows.
- **The horizon:** no separate dune band. The orb's curve appears in exactly two places:
  - the app icon;
  - empty and learning states, as a still illustration.
- **Never in charts:** no grain, gradient or glow inside a plot.

### Everywhere, in both themes
- **Shared tokens:** Readings, training screens, You and sheets use the same tokens (`signal.dart`), so they follow this system without their own styles.
- **Readings:** a Reading's sky takes its hero's colour.
- **Icons:** one set, Apple's SF Symbols in the orb's brushed silver (`c.metal`, `design/sand_symbols.dart`), through `SandIcon` and `SandIcons`, named for what they mean, so one change there changes them everywhere. Text colours and the data hues become silver, brighter or dimmer with the colour; warnings, the heart and ink on a filled button keep their colour. iOS draws the symbols once into a sheet at launch and keeps it in Caches; Phosphor (MIT, `assets/fonts`) is the fallback. Weight is a bathroom scale drawn in `AppDelegate.swift`, because Apple has none. An icon must show the thing itself: a person running for Run, a football for Football.
- **Tab bar:** a lens glides to the selected tab, and the page fades out under the bar. Its marks (`design/sand_tab_icons.dart`) are the orb for Today and a symbol for each other tab: dim silver at rest, lit when selected, in the tab's colour (Data stays silver).
- **Sheets:** they open above the tab bar, with one drag handle and 28 pt top corners.
- **The opening** (`screens/opening.dart`, `design/sand_opening.dart`): the app arrives as itself rather than as a separate film, and it ends on Today.
  - **Launch screen:** the plain canvas, light or dark with the phone. No logo, so there's no flash at the hand-over.
  - **First light** (about 1 s, on a cold start or a long return): the sky's light comes up from the top-left and its grain drifts into place. The page then rises 50 ms apart from the top, numbers count up, and the tab bar comes in last.
  - **Overnight refill** (about 2.3 s, once a morning, when this morning's Reserve is first there to see): silver grains pour in and settle as a Reserve-cyan level at this morning's Reserve (`RefillColors`) while the number counts with it. The number then lifts into Today's hero, and the sand settles into the canvas as First light brings the page in. Fine haptic grains while it pours, and one light tap when the number lands.
    - It plays at the opening if the Reserve is already calculated, or as it is calculated if Today is on screen. Otherwise it plays on your next return to the app, which brings Today forward, or your next visit to Today, whichever comes first.
  - **Back from the background** after 30 minutes or more, on the first screen of a tab: First light again. The app stays open overnight to sync the strap, so most opens are returns rather than cold starts. On a return the page dips out over 0.2 s first, because iOS shows a still of the app as it was left.
  - **Back after a quick switch:** nothing plays.
  - A touch ends either opening at once. Under Reduce Motion, both are a short fade.
  - The orb and wordmark stay in the app icon, the empty states and You.
- **Light mode** is designed, not inverted: white cards on a grey canvas, pale skies, darker hues for contrast. The choice in You is saved.

## Components
Every screen is built from these. A new screen needing a new component is a design decision, recorded here first.

1. **Tab header:**
   - large title on the left;
   - on the right, at most two 44 pt controls (a date stepper, or Today's strap chip and +);
   - the title collapses into the glass navigation bar on scroll.
2. **Hero:**
   - a Title-size sentence (secondary tone, primary for the key words);
   - then the Display number;
   - then one Subhead line of context.
   - It sits in the sky.
3. **Chart block:**
   - full width, 180–220 pt tall, on canvas with no container;
   - label row above (Headline name, Subhead callout on the right), baseline and time labels below;
   - follows `analytics-language.md`.
4. **Section:**
   - a Headline title (with an optional "See all" in the tab hue on the right);
   - then a grouped surface holding rows.
5. **Row:**
   - 56 pt minimum;
   - optional leading icon in a 32 pt tinted circle;
   - title in Body;
   - optional second line in Footnote secondary;
   - trailing value in Body tabular, then a chevron when it opens something.
6. **Metric row:**
   - a row whose trailing side is the value, plus a status word in Footnote under it;
   - optionally a 64 × 24 pt range strip: your normal as a band, today as a dot.
7. **Action card:**
   - the rim-lit grouped surface holding a Headline line, one Subhead line, and a button or chevron;
   - one per screen.
8. **Buttons:**
   - primary is filled in the tab hue with dark text, 52 pt tall, one per screen;
   - secondary is a tinted fill at 14 %;
   - tertiary is text in the tab hue.
9. **Sheet:** iOS medium and large detents, grabber, Title heading, the same sections inside.
10. **Map** (`sand_map.dart`):
    - Apple Maps on iPhone, OpenStreetMap elsewhere, one API;
    - muted base map; lines in the activity hue (ember), a planned route as a wider faint line under the track;
    - start dot sage, end dot primary text, both ringed; Apple's blue dot for you;
    - overlays on the map are capsules on the surface at 94 %, Subhead text; a real warning (off route) fills red;
    - in a scroll view it is a still picture with 24 pt corners that opens full screen on tap.
11. **Tab bar:**
    - a floating glass capsule with five icons and labels;
    - the active tab in its lead hue;
    - it shrinks while scrolling down.
12. **Shared status parts** (`design/sand_parts.dart`; spec: [redesign-2026-10.md](redesign-2026-10.md) §5):
    - `VerdictBlock`: a Title sentence, a Display number with unit, a label and status word beside it, and a bar or track below;
    - `LevelTrack`: a 0–100 rail with the fill to now, the used part pale, your usual band, a dashed bedtime mark and labels;
    - `WhyRow`: up to three tappable columns (label, value, arrow note) on a surface card;
    - `CompactRow`: a one-line card with a tinted icon tile, two lines and a chevron, optional rim;
    - `WeekChart`: seven Load columns, done solid, planned dashed, a usual-day band and weekday letters;
    - `SportCard`: sport icon, value against plan, a bar or session segments, one line.

## Screen template
Every tab follows the same order, leaving out what does not apply:
1. Header (sky behind).
2. Hero: the answer (sky behind).
3. One chart block: the picture.
4. Up to three sections: the why.
5. A detail link row: "Every night", "All activities", and so on.

Readings (detail screens) use the same parts: hero, chart, sections, then method and sources at the end.

## Sources
- Apple HIG, Typography (iOS sizes and weights): https://developer.apple.com/design/human-interface-guidelines/typography
- Liquid Glass, controls float above content (WWDC25): https://developer.apple.com/videos/play/wwdc2025/323 and https://www.strv.com/blog/how-to-apply-liquid-glass-to-your-app
- *Refactoring UI* (Wathan and Schoger), summarised: https://cdn.jsdelivr.net/npm/claude-code-skills@0.5.0/data/skills/ux-ui-design-system/references/refactoring-ui.md
- Linear redesign: https://linear.app/now/how-we-redesigned-the-linear-ui
- Oura redesign by Instrument: https://www.instrument.com/work/oura-app and https://9to5google.com/2025/10/20/oura-app-redesign/
