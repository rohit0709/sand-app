# Palette: a cooler, cleaner SAND (proposal, 2026-11-01)

**Status:** proposal. The owner picks a direction; nothing in `signal.dart` changes until then.
**Mockup:**  (Now, A, B and C side by side, dark and light, with a colour-vision switch and the checks table).

The owner, 1 Nov: "it definitely looks a bit warm. i just feel like with all this metrics it should look clean and not mixed up and warm. and light and dark mode should both look amazing."

## 1. Audit: what each token does today

Counts are uses in `app/lib` (`grep` on `c.<token>`), rounded.

| Token | Uses | What it actually means in the app |
|---|---|---|
| `canvas`, `surface`, `surfaceRaised` | 50, 56, 33 | page, card, inset or chip |
| `hairline`, `hairlineStrong` | 49, 49 | rules, tracks, empty bars |
| `text`, `textSecondary`, `textTertiary` | 277, 273, 196 | text |
| `sand` | 160 in 37 files | the accent: buttons, switches, selected rows, active tab, Today and Data skies, **and REM in the stage chart** (`sandStageColor`) |
| `strain` | 180 in 37 files | **Load and effort**: Activity tab tone, training, run, BJJ, the session summary's "Load" |
| `load` | 25 | **also Load** (Today's Load row), plus "costs you" and "worse than usual": `DashStatus` bad, `FindingTone.attention`, `Effect.lowers`, `AgendaChip.cost`, short-sleep notes |
| `recovery` | 67 | refill, HRV, Nutrition tab tone |
| `positive` | 34 | better than usual (same value as `recovery`) |
| `heart` | 36 | heart rate, protein bars |
| `sleep` | 55 | sleep, deep stage, evening |
| `reserveLow/Mid/High` | via `c.reserve(v)`, 5 | the Reserve number, track and calendar |
| `warning` | 23 | illness signal, sensor fault |

Hard-coded colours outside `signal.dart`:
- `sand_ui.dart:90–94`: the light-mode skies (gold, lavender, peach, mint, soft gold).
- `sand_ui_controls.dart:150`: the dark glass behind the tab bar, `#24201A`.
- `sand_lift_equipment.dart:38–68`: plate, band and iron colours. These are real objects, so they keep their own colours; only the iron greys lose their brown cast.

What is wrong, beyond warmth:
- **Six warm hues sit within ~60° of each other** (`load`, `strain`, `heart`, `reserveMid`, `sand`, `warning`). Under deuteranopia, `load` and `reserveMid` are 0.3 apart (OKLab × 100): the same colour. Even with typical vision, `load` and `strain` are 3.4 apart.
- **Load has two colours.** Today paints it with `load`, the session summary with `strain`.
- **REM is the brand colour.** Sand is meant to be identity, never data.
- **Light mode:** card and page are 1.20 : 1 apart, but both are cream, so cards don't read as lifted; the metric hues turn rust and brown at text contrast.

## 2. What every direction shares

- **Six data hues, spread round the wheel**, tuned in OKLCH so each theme's set has one lightness:

  | Role | Tokens | Hue | Dark | Light |
  |---|---|---|---|---|
  | Sleep | `sleep` | indigo, 284° | L 0.72 | L 0.50 |
  | REM (new) | `rem` | lilac, 315° | L 0.85 | L 0.64 |
  | Reserve | `reserveHigh` (ramp below) | cyan, 222–225° | L 0.84 | L 0.56 |
  | Load | `strain` and `load` | orange, 50° | L 0.78 | L 0.565 |
  | Heart | `heart` | magenta, 352–356° | L 0.69 | L 0.58 |
  | Better than usual, refill | `positive`, `recovery` | green, 162–166° | L 0.78 | L 0.50 |
  | Warning | `warning` | red, 25° | L 0.64, most saturated | L 0.51 |

- **Load is one hue.** `strain` and `load` take the same value. "Costs you" and "worse than usual" are Load's colour, which is what they already meant ("ember, softer").
- **Reserve is one hue that fills up:** `reserveLow` grey-cyan, `reserveMid` half, `reserveHigh` full cyan. All three pass 4.5 : 1 as text, so `c.reserve(v)` is safe for numbers at any value.
- **One new token, `rem`**, so the stage chart stops borrowing the brand colour. Stages: deep `sleep`, light `sleep` toward canvas (unchanged), REM `rem`, awake `textTertiary`.
- **Neutrals carry no warmth.** Light mode is a white card on a grey page (1.23 : 1, plus a 0.5 px hairline and a 1 px shadow), the way iOS grouped lists lift.
- Contrast: every metric hue is ≥ 4.5 : 1 on a card in both themes; footnotes (`textTertiary`) ≥ 4.8 : 1. On the bare light page the hues are 3.7–4 : 1, enough for chart marks (3 : 1); metric-coloured text belongs on cards.

## 3. The three directions

Only the neutrals and the accent (`sand`) differ.

**A · Graphite (recommended).** Neutral greys with the faintest cool bias (hue 260, chroma 0.004). The accent is ink: `sand` = `text`, so buttons are white on black in dark and black on white in light, and the active tab is simply bright. Colour means data and nothing else.

**B · Slate.** Blue-grey neutrals (hue 248, chroma 0.016) and Reserve cyan as the accent. More character, but buttons share Reserve's colour, and with sleep indigo it leans all-blue.

**C · Graphite + Sand.** A's greys, with the brand sand kept for the accent only (active tab, selection, Start). Keeps a trace of the brand; in light mode the accent is still the brown the owner disliked.

### Values

| Token | Now dark | Now light | A dark | A light | B dark | B light | C dark | C light |
|---|---|---|---|---|---|---|---|---|
| `canvas` | #0A0907 | #EFE8DC | #08090A | #E6E8EA | #060A0E | #E1E9F1 | #090908 | #E9E8E6 |
| `surface` | #15130F | #FFFDF9 | #151618 | #FFFFFF | #11171C | #FFFFFF | #171615 | #FFFFFF |
| `surfaceRaised` | #1E1B16 | #E9E1D3 | #1F2022 | #EFF0F2 | #1B2128 | #EAF1F9 | #21201F | #F1F0EE |
| `hairline` | #2A2620 | #DED5C6 | #28292B | #DCDEE1 | #232A31 | #D6DFE8 | #2A2927 | #DFDEDC |
| `hairlineStrong` | #37322A | #CABFAE | #37383A | #C9CACD | #323940 | #C3CCD5 | #393836 | #CBCAC8 |
| `text` | #F1EADF | #17140F | #F1F2F2 | #17181A | #EFF2F5 | #14191E | #F2F2F1 | #191817 |
| `textSecondary` | #A39A8C | #5A5349 | #A9ABAD | #545557 | #A5ACB3 | #50565C | #ABABA9 | #565554 |
| `textTertiary` | #6E665A | #7D7467 | #838587 | #6B6C6E | #7F868C | #666D73 | #858483 | #6C6C6A |
| `sand` (accent) | #E3C49F | #7E6040 | #F1F2F2 | #17181A | #77D9FF | #036884 | #E3C49F | #7E6040 |
| `recovery` | #86C9A6 | #196C49 | #33D5A1 | #077556 | #4ED2A3 | #077556 | #58D1A5 | #037555 |
| `positive` | #86C9A6 | #196C49 | #33D5A1 | #077556 | #4ED2A3 | #077556 | #58D1A5 | #037555 |
| `sleep` | #96A3EC | #3E4DB0 | #9A96FE | #5C4BC4 | #9B98F6 | #5C50BA | #9B99F1 | #5C51B6 |
| `rem` (new) | (sand) | (sand) | #E3BDF4 | #AA72C2 | #E1BFF1 | #A775BD | #E0C0EF | #A577BA |
| `strain` | #E9906A | #9C431C | #FF9A5F | #B85604 | #FF9A5F | #B85604 | #FC9C64 | #B85501 |
| `load` | #D99A7C | #8E4E31 | #FF9A5F | #B85604 | #FF9A5F | #B85604 | #FC9C64 | #B85501 |
| `heart` | #EC8C9C | #AD3550 | #EA689F | #D12B7E | #E36F9E | #CA3A7E | #E0729E | #C6407E |
| `reserveLow` | #8E7F70 | #857667 | #83969D | #5A696F | #85959C | #5C686E | #86959C | #5C686D |
| `reserveMid` | #C9A57D | #7E6040 | #80B7CE | #477384 | #85B6CB | #4C7282 | #88B6C9 | #4E7280 |
| `reserveHigh` | #EBC594 | #8E5D1F | #77D9FF | #1880A0 | #77D9FF | #2B7F9C | #7BD9FD | #327F9A |
| `warning` | #F2665A | #B8291F | #F14445 | #BE1022 | #F14445 | #BE1022 | #F14445 | #BE1022 |

## 4. Checks

Closest pair among Sleep, Load, Reserve, heart, positive, warning, as OKLab distance × 100 after simulating each colour-vision type (Machado 2009, full severity). Under 5 is hard to tell apart in a chart.

| | Typical | Deuteranopia | Protanopia | Tritanopia |
|---|---|---|---|---|
| Now, dark (with `load`, `reserveMid`) | 3.4 Load/load | 0.3 load/reserveMid | 2.0 load/reserveMid | 1.4 Load/heart |
| Now, light | 3.4 Load/load | 0.6 Reserve/warning | 1.2 positive/reserveMid | 3.4 Reserve/load |
| A, dark | 11.5 heart/warning | 8.4 heart/positive | 11.2 Load/positive | 5.2 Reserve/positive |
| A, light | 10.7 Load/warning | 5.6 Load/warning | 7.4 Load/positive | 5.7 Load/warning |
| B, dark | 11.7 heart/warning | 8.4 heart/positive | 10.9 Load/positive | 5.9 Reserve/positive |
| B, light | 10.7 Load/warning | 5.6 Load/warning | 7.4 Load/positive | 4.3 Load/heart |
| C, dark | 12.0 heart/warning | 8.4 heart/positive | 10.5 Load/positive | 6.0 Reserve/positive |
| C, light | 10.5 Load/warning | 5.4 Load/warning | 7.3 Load/positive | 3.5 Load/heart |

A has no pair under 5 in either theme. B and C's light modes dip under 5 for Load/heart under tritanopia (about 1 in 10,000 people), because their heart hue is a little less saturated. A's weakest pair is Load and warning in light mode under deuteranopia (5.6). It is acceptable because a warning is never colour alone: it always has the triangle and a sentence. `DashStatus` good and bad (positive vs Load) is 8–9 under red-green colour blindness, and every status also has its word.

## 5. Recommendation

**A · Graphite.** It is the direct answer to "clean, not mixed up, not warm": the chrome has no hue at all, so each metric's colour is the only colour on the screen, and light mode becomes white cards on grey instead of cream on cream. SAND's identity then comes from the sky glow (Today's sky in Reserve cyan, Sleep's in indigo), the Geist type and the motion, which is where `design-language.md` already says premium comes from. The brand sand stays on the icon, the wordmark and the splash.

## 6. Phase 2, once the owner picks

All inside `app/lib/design` (Design's folder):
1. `signal.dart`: the chosen values; add `rem` to `SignalColors` (constructor, both themes, `lerp`); rewrite the header comment and the "Neutrals are warm" note.
2. `sand_charts.dart` `sandStageColor`: REM → `c.rem`.
3. `sand_ui.dart` `tone()`: Today → `reserveHigh`; Data → `textSecondary` (A) or `sand` (B, C). `skyLight` light-mode tints: computed from the tone hue (`Color.lerp(hue, white, 0.6)`) instead of the five hard-coded warm tints.
4. `sand_ui_controls.dart` `sandGlass`: dark glass from `surfaceRaised` at 0.9 instead of `#24201A`.
5. `sand_lift_equipment.dart`: iron greys and shadow (`ironHi`, `ironLo`, `ironEdge`, `token`, `shadow`) neutralised; plates and bands unchanged.
6. Under A, anything that puts `canvas`-coloured text on a `sand` fill still works (ink on paper). Under B/C, check the same.
7. `tools/check.sh`, then Today, Sleep, Activity and Data in light and dark on the Simulator.

**Request for App (not Design's files):** none needed for the palette itself. Separately, `today_screen.dart:753` uses `c.load` for Load and `session_screen.dart:1540` uses `c.strain`; once both tokens hold the same value this stops mattering, but a later clean-up could retire one name.

Docs to update in Phase 2: `design-language.md` rule 6 and the Canvas and Metric hues paragraphs, `system.md` colour section, and the parts list in CLAUDE.md if `rem` is added.

## Brand
The brand pass for Graphite is in [brand.md](brand.md) (proposal, 2026-11-01).
