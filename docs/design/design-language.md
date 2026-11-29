# Design language: "Signal" (proposal v1)

Status: proposal, 2026-10-17. Awaiting decision. Mockups shown in chat.

## What we learned from the best in the category

| Source | Lesson we take |
|---|---|
| **Oura redesign** (5 tabs → Today / Vitals / My Health) | Today works like a news front page: timely things first, changing through the day. Every metric shown against **your personal baseline**. Depth by progressive disclosure: summary → contributors → full detail. |
| **WHOOP** (visualisation system by Bureau Oberhaeuser) | Three tiers on separate screens (overview, trends, deep dive). One question per screen. Huge primary number, small labels. Dark canvas so coloured data stands out. Smooth transitions keep your place in the hierarchy. |
| **Gentler Streak** (Apple Design Award 2024) | Translate numbers into plain language, keep raw numbers one tap away. Compare you only with your own history. Supportive but not fake-hyped copy. Let life happen (sick, injured, break) without punishment. |
| **Linear** (2024 and later refresh) | Not every element carries equal weight. Warmer, less saturated greys look premium; too warm looks muddy. Colours defined in a perceptually uniform space (LCH) so hues of equal lightness look equally light. |
| **Material 3 Expressive** (Google, 46 studies, 18k participants) | Size, colour and placement of the one key element made people find it up to 4× faster. Emphasis works, if spent on one thing. |
| **Nothing OS** | A brand becomes recognisable through one signature element used deliberately (dot-matrix), not by decorating everything. |
| **Information design** (Cleveland & McGill 1984; Tufte) | Position on a common scale is read most accurately; colour hue is poor for magnitude. Remove ink that carries no data. |
| **Aesthetic-usability effect** (Kurosu & Kashimura 1995) | People judge attractive interfaces as easier to use. Looking premium is functional, not vanity. |
| **Colour and emotion** (Elliot et al. 2007; Baron et al. 2017 on "orthosomnia") | Red in achievement contexts triggers avoidance; scores can create anxiety. Use state colours, not grades; red only for true warnings. |

## Why the earlier options missed
They differed only in palette. Premium and distinctive come from a **signature idea** plus restraint, not colour alone.

## The signature: the day line
Every competitor's hero is a ring. Ours is a **line through your day**: Reserve from waking to now (solid), then the forecast to bedtime (dotted), with planned sessions marked on it. It answers the real morning question, "what can today hold?", and shows cause and effect: you see a session take its bite out of tomorrow before you do it. It also matches the Reserve definition (a forecast that the next morning checks).

## Principles
1. **One hero per screen.** One big number with one sentence of guidance; everything else quieter.
2. **Sentence first, number second.** "Room for a hard session" above "72".
3. **Always against your normal.** Every metric shows its personal baseline band and the change from it (+6), never a population grade.
4. **Three depths.** Glance (home), Detail (one tap: baseline, contributors, method), Explore (any metric, any range, compare).
5. **Every number is accountable.** Detail screens end with the method, citation, confidence and algorithm version.
6. **Colour = data only.** Interface chrome is neutral graphite. Each metric owns one hue everywhere. Red is reserved for real warnings. The accent is ink (the text colour): the active tab, a selected choice, text selection. The brand is a material, silver sand (grain, light and settling motion), not a colour ([brand.md](brand.md), 2026-11-01).
7. **Calm by default, loud when it matters.** Ordinary days are quiet; anomalies get colour, position and a notification.
8. **Forgiving.** Streaks tolerate misses; sick/injured/break modes pause expectations.

## Visual system
- **Superseded 2026-11-01 by palette A, Graphite ([palette.md](palette.md)); the values below are history.** **Canvas (SAND, 2026-10-18):** taken from the brand artwork. Dark: the icon's black `#0A0907`, surfaces `#141210` / `#1C1915`, hairlines `#26221D`, text `#F1EADF`. Light: cream `#FAF6EF`, surfaces `#FFFDF9` / `#F1EBE1`, text `#1A1714`. Sand `#DBBC9B` (dark) / `#9C7A55` (light, for contrast on cream). Metric hues softened to sit with sand; Reserve's warm end is the brand sand.
- **Brand:** the orb is the only image. The wordmark is set live in Geist (400, letter spacing 0.4 em) with the tagline "SLEEP · ACTIVITY · NUTRITION · DATA" (Geist 450, 0.18 em). The user chose Geist over seven alternatives (2026-10-18).
- **Text:** primary `#EDEDEF`, secondary `#8B8D94`, tertiary `#5E6168`.
- **Metric hues** (to be tuned in OKLCH to equal lightness): Recovery mint `#4FD1A5`, Sleep periwinkle `#8EA2FF`, Strain coral `#FF8A65`, Load lilac `#C9A7FF`.
- **Reserve** uses a temperature scale, cool indigo (low) to warm amber (high). Full-colour "ambient" treatment only in widgets, Live Activities and the lock screen; in the app it colours only the day line and the number.
- **Type:** Geist for text, Geist Mono with tabular figures for every number (open source, SIL OFL). Big numbers at −2 % tracking; units small and grey.
- **Shape:** rows with hairline dividers instead of card grids for lists (denser, calmer); cards only for distinct objects. Radius 12–16.
- **Charts:** line on a common scale, shaded personal-normal band, dotted forecast, labels in mono, no gridlines unless reading values.
- **Motion:** numbers count from yesterday's value; tiers slide so you keep your place; nothing loops.

## Theme: Dune light (chosen 2026-10-19)
The theme comes from the orb: sand lit from one edge, a dune curve dividing light from shadow, fine grain. It is **atmosphere only**. Charts never take the theme; they follow `analytics-language.md` exactly, so the theme can never bend a number.

**Atmosphere** (where the theme lives):
- **Sky:** each tab's header has one soft light source in the top corner, as on the orb, with fine grain in the sky only.
  - The light follows the time of day: warm sand at dawn and through the day, dusk blue after sunset.
  - Hero text sits in this light.
- **Horizon:** the header ends in a lit dune curve, a thin rim of light along the crest. It is the only decorative curve. Each tab has its own fixed curve; it is never a chart.
- **Rim light:** the one actionable object on a screen (Start, Tonight) gets a thin sand highlight on its top edge instead of a border. Nothing else glows.
- **Motion:** when a number updates it settles like sand, a short ease-out with no bounce. Off under Reduce Motion.
- **Empty and learning states:** a still dune and one sentence, never a blank card.

**Instruments** (where it does not):
- Plots, axes, bands, tiles and tables carry no grain, no gradient and no glow.
- Fills stay flat at 8–12 %. Colour stays data (the five families).

**Type:** Geist only, numbers in tabular figures; sizes 12, 15, 19, 30, 60 (from `analytics-language.md`). No monospace and no small tracked capitals.

**Light mode:** the same idea on cream: the sky is a warm wash, the horizon rim is a darker sand line, and grain is lighter.

## Widgets (decided: ambient)
Lock screen and home screen widgets use the ambient idea: the whole widget takes the Reserve temperature colour, so state is readable from across the room.

## Critique rounds (2026-10-17)

**As a user, of Signal v1:**
- Reserve 72 and Recovery 68 side by side: which one do I trust? Two similar numbers compete.
- At 7 am the line is almost all forecast; the solid part is a dot.
- "Strain 9.4 → 14" means nothing without explanation.
- It is a training app, but today's session is not on the home screen.
- Dark graphite plus rows still resembles other apps unless the signature element dominates.

**As a designer, of Signal v1:**
- Number placed above the sentence breaks our own "sentence first" rule.
- Two hues (amber, then periwinkle) for one metric's past and forecast reads as two metrics.
- The signature chart is too small to be the signature.
- Dark only; no light mode considered.

**Fixes applied in all three finals:** one hero (Reserve starts at the morning Recovery, so they are one story, not two numbers); sentence first; one hue per metric (forecast is the same hue, dotted); today's session on the home screen; light and dark both planned.

## Final three
1. **Day line** (time-centred): the day as one line from wake to bedtime, with the plan's cost marked. Best at "what can today hold?". Risk: less useful when nothing is planned.
2. **Ledger** (cause-centred): Reserve as a balance, a waterfall of what added (sleep, naps) and what spent it (training, stress, commute) plus the plan's expected cost. Best at "why do I feel like this?". Risk: needs well-validated contributions, or it shows false precision.
3. **Briefing** (language-centred): a written front page each morning, numbers in a supporting strip, today's sessions and one "worth knowing" item. Best at being read in 10 seconds. Risk: lives or dies on the quality of the generated sentences.

These are complementary: whichever leads the home screen, the other two become the Reserve detail screen (Ledger) and the morning notification (Briefing).

## Sources
- Oura: https://ouraring.com/blog/new-oura-app-experience/
- WHOOP breakdown: https://www.925studios.co/blog/whoop-design-breakdown
- Gentler Streak: https://www.sketch.com/blog/gentler-streak/ and https://developer.apple.com/news/?id=3m0ht22s
- Linear: https://linear.app/now/behind-the-latest-design-refresh and https://linear.app/now/how-we-redesigned-the-linear-ui
- Material 3 Expressive: https://www.androidauthority.com/google-material-3-expressive-details-3554486/
- Nothing OS: https://nothing.community/d/61774-nothing-os-evolution
- Apple, designing with charts (WWDC22): https://developer.apple.com/videos/play/wwdc2022-110342
