# Page audit, 10 Nov 2026

The owner: "not all pages have been updated to our new app theme… some things are redundant and shown multiple times for no reason… go to every last page." This lists every page still on the old kit, and every place one thing is shown twice. Work it top down; tick a line when its page is on the Sand kit and checked on the Simulator in both themes.

**The Sand kit** (what "the new theme" means): `SandPage` (pushed pages too: `leading: BackLink`, `quietSky: true`) or `ReadingPage`; `SandCard`, `SandGroup` + `SandRow`, `SandSectionTitle`, `SandButton`, `SandType`, `Gap`, `SandIcon`. **The old kit**: `SignalPage` used directly, `SignalType`, `SectionLabel`, `MetricRow`, `Panel`, `Space`/`Radii`, Material `TextButton`/`IconButton`/`Slider`/`TextField`, bare `Scaffold`, `CircularProgressIndicator`, hand-drawn buttons and lists, `Colors.white`.

## Pages on the old kit, worst first

- [x] **Strap** (`strap_screen.dart`). Now `SandPage` under You, led by the same `StrapCard` as You (`strap_lead.dart`, one source for both), every section a `SandGroup`. The second battery bar (`BatteryBar`) is gone: the ring already shows it. 10 Nov.
- [x] **Programs** and its editors (`training/programs_screen.dart`): grouped Sand rows, outlined chips, Sand steppers and toggles, Duplicate and Delete at the foot; the Add an item sheet owns its field (fixes a crash on close). 11 Nov.
- [x] **Live sessions without the shell**: `SessionScreen`, `BjjScreen` (bare `Scaffold`, Material `TextButton`, `Slider`), `RunScreen`, `RoutesScreen` (bare `Scaffold`, `Colors.white`). Done 10 Nov: `SandLivePage`, `SandLiveBar`, `SandField` (`design/sand_live.dart`); the effort slider is `EffortRow(from: 0)`; Edit and Delete are a `SandGroup` (`sessionActions`); Routes is a `SandPage`.
- [x] **Places** and its name sheet (`places_screen.dart`): Material buttons and `TextField`. Done 10 Nov.
- [x] **Activity sheet** (`activity_sheet.dart`): Material buttons, `TimelineIcons`. Done 10 Nov.
- [x] **Body** (`profile_screen.dart`): a pushed page on the tab shell without the back link and quiet sky; `SignalType`. Done 10 Nov.

**Unsure:** SAND has no text field of its own, so Places (`PlaceNameField`) and Body keep a `TextField` styled with `SandType` and `context.signal`. Done 11 Nov: Places, Library search, the Programs sheet field and `training/common.dart`'s `Field` are `SandField`s (it gained `icon`, `onChanged`, `keyboard`, `words`). Body's numbers and the Programs notes stay inline, unboxed fields inside their rows.
- [x] **Library / Exercise, Explore, Calendar, Accuracy**. Library is a `SandPage` with results as one `SandGroup` of `SandRow`s and Add in the header; Exercise and Accuracy stay Readings with `SandSectionTitle`; Explore's metric pills are drawn from Sand tokens; Calendar's month arrows are `SandHeaderButton`s. Library's search keeps a chrome-free `TextField` until `SandField` (Live sessions branch) merges. Simulator check left to the Lead after merge. 11 Nov.
- [x] **Reading bodies**: Reserve, Overnight refill, Load (`detail_screens.dart`), NightMetric, MeasuredSleep, Consistency, SleepNeed, Stress now use `SandSectionTitle`, `SandType`, `Gap`; Reserve's "Where it went" is a `SandGroup` of `SandRow`s. Measured sleep lost a doubled title ("This night in detail" under "Last night: every detail", "Time asleep" over the chart of that name) and its spinner. 10 Nov.
- [x] `training/common.dart`'s shared parts: `LinkRow` is a `SandCard` with a `SandIconDot`, `NumStepper` and `Choice` use `SandPress`, `SandType`, `Gap`, `PrimaryButton` is a `SandButton`. Same names and arguments, so every training screen picked them up. 11 Nov.
- [x] **The BJJ page** body: `SandSectionTitle`s, `SandType`, `Gap`; the hardest sessions are a `SandGroup` of `SandRow`s, Promoted? is a text `SandButton`, the journal search a `SandField`. 11 Nov.
- [ ] Small: ~~the inline "Personal records" `SignalPage` has no back link~~ (a `SandPage` with `BackLink('Data')`, 10 Nov); two widgets are both called `StrapCard`; "Recovery" in UI text where it should say Overnight refill; ~~Nutrition's full-width "Add your body" button and placeholder card~~ (10 Nov).

## Shown twice (or more) for no reason

| What | Where it appears | Keep |
|---|---|---|
| Programs | three entries on Activity, one on the + sheet | done 10 Nov: the header button on Activity, the + sheet; the "Build a program" card and the plan's Edit link are gone |
| Explore | twice on Data | done 10 Nov: the header's Compare; the "Explore any metric" row is gone |
| Load page | several entries | done 10 Nov: Today's Load card and Activity's week verdict; Today's Active card and the activity sheet's details link no longer open it |
| Export | Data and You | done 10 Nov: You only; Data's last group is now "More" (Calendar, Accuracy) |
| Body | four places | done 10 Nov: You; Data's Weight card and Nutrition's card (a `SandCard` now, the old button and the "Food logging is next" placeholder gone) link only when the body is missing; the + sheet already did |
| Per-sport pages | Activity and Data | done 10 Nov: Data; Activity's By sport cards show the week and open nothing |
| Sleep need | Tonight card and Sleep debt both open it | done 10 Nov: Tonight |
| "When you sleep" | section title and card title on Sleep | done 10 Nov: the card stays, at the foot of Your body overnight |
| Strap page | five entries on Today | done 10 Nov: the avatar, Pair strap, the flat / not-seen card; the header line and the Back card's "See the gap" no longer open it |
| `TrainingSection` | dead code | deleted 10 Nov (`startPlanned` and `sessionPage` stay in its file) |
| Today's summary card (Asleep, HRV, Resting HR) | repeated Sleep's numbers | removed 10 Nov |
| Strap page: battery bar under the ring, "Strap" as page and card title | | removed 10 Nov |

## Unsure

- Reading bodies: the shared parts they are built from (`StatGrid`, `KeyValueTable`, `DataTableView`, `ChartFrame`, `DetailLink`, `Findings`, `DriverRow`, `ActionLine` in `design/analytics.dart` and `reading_kit.dart`) still draw with `SignalType` inside. Moving them to `SandType` is a design-system change (Opus).
- "recovery" is left where it is ordinary English or names WHOOP's own score: "as your body moved into recovery" (measured sleep), "too little recovery" (resting HR finding), "vs WHOOP recovery" (Overnight refill method note). The class is still `RecoveryScreen`; no UI text says Recovery.
- The Sand kit has no loading mark; measured sleep now holds an empty 200 pt while the night's minutes load.
