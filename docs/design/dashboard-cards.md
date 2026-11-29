# Dashboard cards and moving between days

Status: decided 2026-10-19 (owner: "every tab is a dashboard, you tap into the detail of that metric, none of it should feel like a list"). Code: `app/lib/design/sand_dashboard.dart`, `app/lib/design/sand_days.dart`, `NightChart` in `app/lib/design/sand_charts.dart`. Replaces `MetricCard`/`CardGrid` (`metric_cards.dart`) and `DayStepper`.

## Rules
1. **A tab is a grid of cards.** `DashGrid` lays them out in two columns. A `DashWide` card takes a row, and so does a half card left alone at the end of a run. No `SandRow` lists on a tab.
2. **One card per Reading, one way in.** Every card opens its own Reading. No hero, row or link opens a Reading that a card already opens.
3. **A card answers at a glance.** Each card has:
   - its name, with a dot in the metric's hue;
   - the number in plain text colour;
   - one picture in the hue;
   - one status line.
   Colour carries data: the picture is in the hue; the number is not.
4. **Status against your normal** (`DashStatus.of`):
   - inside the band: "Usual";
   - just outside it: "A little high" or "A little low", in quiet text;
   - more than one band width beyond it: "↑ Above usual" or "↓ Below usual". Sage when that is the better direction, ember when worse, plain text when neither direction is better.
   The tab's sentence ("Your body is at its normal") uses the same rule, so the two never disagree.
5. **Learning is a state, not a blank.** Until a normal exists, the card shows "2 of 7 nights" with progress ticks (`learning:`), never a lone "—".

## Pictures
| Picture | Shows | Used for |
|---|---|---|
| `TrendPicture` | Recent values as a soft area, your normal as a grey band, the latest point lit | HRV, resting HR, breathing, skin temperature, refill |
| `StageShares` | The night's make-up: one bar, then each stage's time and share | Last night (Asleep card) |
| `AsleepShares` | Asleep against awake, for nights without stages | Last night |
| `WindowsPicture` | Each night from falling asleep to waking on one clock, newest in full colour | Consistency |
| `StripPicture` | Stretches through a day on one track | Stress while still |
| `GaugePicture` | A level against a marked threshold | Night vs day heart rate (10 % dip) |
| `NeedParts` | Tonight's need in parts: usual, the seventh of the debt to repay, Load, less a nap | Tonight |
| `TonightLine` | Wind down, in bed, asleep, wake on one line | Sleep need |
| `TicksPicture` | Progress while learning | any card |

## The night in a Reading
Revised 2026-10-20 (owner: keep stages and heart rate apart). Last night shows:
- the stage timeline (`StageChart`), then each stage against the typical adult range (`StageRanges`), so it adds information rather than repeating the card's summary;
- heart rate overnight as a chart of its own (`AreaLine`), cropped to the night.

The earlier combined chart is removed.

## Tonight
One plan (`TonightPlan`, `data/tonight.dart`) gives every bedtime in the app:
- **Need:** your usual need, plus a seventh of the 7-night debt, plus the Reserve model's extra sleep for today's Load, less today's naps. A nap pays back only the extras.
- **Times:** asleep by = usual wake − need ÷ usual efficiency; in bed by = asleep by − your usual time to fall asleep; wind down 30 minutes before that.
- **Tomorrow:** the morning level the Reserve model expects if you follow the plan.

The Tonight card shows the parts; Sleep need shows the timeline, why this much, and tomorrow; Today's sentence and timeline use the same time.

## Days
`DaySwitcher` sits under a tab's title:
- **The strip:** the last seven days, with today at the right. Swipe for earlier weeks. Days with data carry a dot; days without it can't be tapped. "Latest" jumps back.
- **The calendar:** the month name opens `showDayCalendar`, a sheet with every month that has data, opened at the selected day.
- **Replaces:** `DayStepper` and Material's `showDatePicker` on Today and Sleep. Training dates in Programs keep the system picker for now, since they pick future dates.

## Preview data
`~/sand-data/sample/sand-sample.sqlite`: 21 synthetic nights (from `test/support.dart` `syntheticDay`), last wake 2026-10-19 07:00. Use `tools/preview.sh 2026-10-19T08:30 sample dark` to see cards with a full normal. It is synthetic, so it is not personal data, but it still stays out of git (too large).
