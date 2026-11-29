# Sleep tab

Status: wireframe for review, 2026-10-19. Follows `ux-plan.md`: one job ("How did I sleep, and what should I do tonight?"), three levels, one home per number.

## What the best sleep apps teach
| App | Borrow | Avoid |
|---|---|---|
| **WHOOP** (2025 Sleep Performance: hours vs needed, consistency, efficiency, sleep stress) | Sleep measured against tonight's *need*, which rises after hard training or short nights. Consistency counted as part of good sleep. | Users ask for a more compact Sleep tab: daily and weekly "hours vs needed" sit in separate cards. |
| **Oura** | Every number against your own normal. Summary, then contributors, then detail. | Seven contributors plus four top metrics plus a score with bands is a lot to read before coffee. The hypnogram is buried a level down. |
| **Apple** (watchOS 26 Sleep Score) | Three plain parts only: duration, bedtime, interruptions. | A 0–100 score with grades invites "orthosomnia" (worry over the number). |
| **Rise** | Sleep debt as the one number that matters over a week; tonight's bedtime and wind-down as an action. | Thin on what happened in the night itself. |
| **Eight Sleep** (2025 redesign) | Screens change with the time of day: the morning shows last night. | |
| **Bevel** (user requests) | The most-wanted feature is a bedtime suggestion from wake time plus debt, and tonight's bedtime on the watch and in widgets. | |

## The design
The tab has two states and switches at about 6 pm. The other state is always one row away.

### Morning: last night leads
1. **Answer:**
   - One sentence: "A full night. You got what you needed and your body is at its normal."
   - Asleep time as the hero, beside tonight's need.
2. **The night as one band:**
   - asleep from bedtime to wake, with wake-ups cut out of it;
   - a faint heart-rate line on top;
   - time labels at the ends and the middle.
   - Stages appear inside this band only after the new stager passes its benchmark.
3. **Three facts under it:** efficiency, wake-ups, and what the night gave Reserve.
4. **Why, "Your body overnight":**
   - HRV, resting heart rate, breathing, skin temperature (and HR dip in the Reading).
   - Each is a row: value, plus a dot on a small track whose grey band is your normal.
   - Colour only when a row is outside its normal, with one line saying how much it matters.
5. **Tonight**, one row: the suggested bedtime.
6. **Detail links:** Every night, Naps, Patterns.

### Evening: tonight leads
1. **Answer:**
   - One sentence explaining tonight's need ("Today's sparring was hard…").
   - The time to be in bed as the hero, with the sleep it gives before your usual wake.
2. **Why this much:** one stacked bar of your base need, plus training, plus debt.
3. **The last 7 nights:**
   - each night as a bar on a clock axis, so late nights stand out by position;
   - regularity, 7-day debt and average underneath;
   - one line naming the late nights.
4. **Last night**, one row: the morning state, collapsed.
5. **Actions:** wind-down reminder, alarm.

### What moves out
- **Stress while awake:** to Today.
- **Sleep need, debt and consistency as separate cards:** merged into the evening state.
- **Stages card:** hidden until validated, then inside the night band.

## Visual rules
- Theme: Dune light (`design-language.md`). Sky, grain and the lit horizon are in the header only; the rim light is on the Tonight row.
- Charts follow `analytics-language.md` exactly:
  - the night is an asleep band (wake-ups as gaps; stages here once validated) over a heart-rate band with your normal shaded and the lowest point annotated;
  - overnight body metrics are tiles with a 14-night line, your normal as a band, and a status word.
- Colour is data only: sleep is dusk, heart is rose, HRV is sage. Ember appears only when a metric is off normal; sand only for Reserve and the brand.
- Geist with tabular figures. Hero number 60; sentence above it at 15.
- No score out of 100 and no grades. The answer is a sentence, plus hours against need.

## To check before building
- Sleep need already has a base plus adjustments (`docs/metrics`). Confirm it can split into base, training and debt for the "why this much" bar.
- The morning sentence needs a small set of rules for writing it (enough, short, broken, late, body off normal).
- The switch time: fixed at 6 pm, or relative to your usual bedtime (for example 5 hours before).

## Sources
- WHOOP Sleep Performance update: https://gadgetsandwearables.com/2025/05/05/whoop-new-sleep-score-metric/
- WHOOP community, compact Sleep tab request: https://www.community.whoop.com/t/improvements-to-sleep-tab/2556
- Oura Sleep Score: https://ouraring.com/blog/sleep-score/ and https://support.ouraring.com/hc/en-us/articles/360025445574
- Apple Sleep Score: https://www.macrumors.com/2025/09/10/watchos-26-sleep-score and https://appleinsider.com/articles/25/09/12/how-sleep-score-works-on-apple-watch-with-watchos-26
- Rise reviews: https://www.tapsmart.com/apps/review-rise/ and https://sleepopolis.com/sleep-accessories/rise-sleep-and-energy-app-review/
- Eight Sleep 2025 release: https://www.eightsleep.com/blog/discover-the-2025-spring-release/ and https://www.eightsleep.com/blog/introducing-sleepos/
- Bevel requests: https://feedback.bevel.health/feature-requests/p/recommend-bedtime
