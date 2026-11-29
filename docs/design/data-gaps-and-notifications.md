# Data gaps and notifications

Design team, 2026-10-31. Status: **decided** (owner's answers of 2026-10-31 are written into the sections; summary in §7). The parts (§5), the gaps record and the notification engine (§6) are built; the screens are next.

Why now: the owner's WHOOP 4.0 ran flat on Mon 26 Oct at 08:24 and stayed flat until Sat 31 Oct. When it came back, about 840 records downloaded in minutes, yet Today still read "Last synced 25 Oct". SAND has no idea of "the strap was flat" or "nothing for five days", and apart from two keep-alive reminders it has no notifications. This doc decides both, as one system.

Holds where it touches them: [redesign-2026-10.md](redesign-2026-10.md) (wins on layout), [ux-flows.md](ux-flows.md) "Notifications" (this doc replaces that list), [dashboard-cards.md](dashboard-cards.md).

---

## 1. Two facts the app keeps mixing up

Every gap screen in SAND answers two different questions. Today's header answers neither well because it blends them.

| Fact | Question | Where it is shown |
|---|---|---|
| **Contact** | When did this phone last hear from the strap, and in what state (charging, on the wrist, battery)? | Header line 2 on Today; the Strap page |
| **Coverage** | Which hours, nights and days have measured data? | The sentence, the cards, the charts, `DaySwitcher` |

Rules:
- **The header says contact. The sentence says coverage.** "Last synced" never again shows a wake time.
- **A gap is never drawn as zero and never bridged.** Missing is its own state, with its own look and its own words.
- **A cause is named only when SAND knows it.** While the strap is away SAND only knows "not heard since"; after it returns, the downloaded history says what happened (§2.2). Until then the words stay honest: "not seen", not "flat".

---

## 2. The kinds of gap

### 2.1 Names

| Gap | Plain name in the UI | What happened | Data lost? |
|---|---|---|---|
| **Flat** | "strap flat" | The battery ran out. The strap records nothing until charged. | Yes, for the whole span |
| **Off wrist** | "strap off your wrist" | Strap alive but not worn (shower, charging off-wrist, left on the desk). It stores no records off the wrist (P7), only the moment it came off and the moment it went back on. | Yes, for the whole span |
| **Not synced** | "not downloaded yet" | Strap worn and recording, but the phone has not collected it: out of Bluetooth range, SAND swiped closed, Bluetooth off. | No, it is waiting on the strap (until the strap's memory fills, §6 Requests) |
| **Night cut short** | "night cut short" | Part of a night is missing (flat or off-wrist during it, or a long dropout). | Part of the night |
| **Days missing** | "N days not measured" | Any of the above lasting past one or more whole days. | Those days |

"Not synced" is the only gap that heals itself. It must look like "still coming", never like "missing".

### 2.2 How SAND tells them apart

**While the strap is away**, SAND knows: when it last heard a frame, the battery % then, the time-left estimate (`BatteryLife`), whether it was worn and charging.
- If the estimate says the battery would have reached 0 % before now: **probably flat**.
- Otherwise: **not seen** (cause unknown).

**After the strap returns**, the history decides. Neither strap records off the wrist (P7), so a flat span and an off-wrist span both have no records. What tells them apart is the strap's own wrist events, kept in `StrapWrist`:

| What the download shows for a minute | Gap |
|---|---|
| No records, inside a stretch from WRIST_OFF to the next WRIST_ON (or to the next worn minute, if that comes first) | **off wrist** |
| No records, outside any such stretch | **flat** |
| Records without a pulse (the few seconds at the edges of taking it off) | **off wrist** |
| Worn records from a time the phone heard nothing | **not synced**, now healed: the data is in |

- **WRIST_OFF with no WRIST_ON and no worn minute after it** (taken off, then it ran down on the desk): off wrist up to where the phone stopped hearing it with signs of a flat battery, flat from there. Without those signs it stays off wrist to the end of the download.
- **Flat is an inference from silence.** It is **confirmed** (`StrapGap.confirmed`) when the strap's own signs agree: a low battery before the silence, or it came back charging, or with its clock reset. Confirmed and unconfirmed look the same; the words differ:

| | Label on charts and in Gaps | In a sentence |
|---|---|---|
| Confirmed | "strap flat" | "the strap ran flat", "It was flat from…" |
| Not confirmed | "probably flat" | "the strap probably ran flat", "It was probably flat from…" |

Every "flat" wording in §3 is the confirmed form; an unconfirmed gap takes the second row. Off wrist is never hedged: the strap said so.

Built by Platform (`packages/store/lib/src/gaps.dart`, P1–P3 and P7).

### 2.3 Size thresholds

A gap is shown only when it is long enough to matter. Shorter dropouts are noise and stay invisible.

| Where | Shown as a gap from |
|---|---|
| A night | 10 min missing inside the sleep window |
| Daytime strip | 30 min missing |
| A day | marked **partial** when more than 3 h of the waking day is missing; **not measured** when, on top of that, less than 2 h of it has data |
| A night | **cut short** when anything past 10 min is missing; **not measured** when under 2 h of sleep was recorded |

Whether a partial night is still scored is Science's call (§6, S2); the look is the same either way.

Science, 2026-10-31 (`app/lib/data/gaps.dart`): the thresholds stand, with two readings. The waking day is that morning's wake to that evening's sleep (07:00–23:00 until known), and today only as far as now; "not measured" needs more than 3 h missing as well, so an hour of data in the first hour of the day is measured. A night is cut short by a flat or off-wrist gap of 10 min or more inside its window; a flat gap starting within 10 min after the stored wake counts too (a flat battery ends the night where it died), an off-wrist one there does not (taking the strap off after waking). **S2:** a night with 2–3 h asleep is shown but gives no Reserve; from 3 h a cut-short night is scored, marked Estimate.

---

## 3. Each screen

### 3.1 Today: header line 2 (`_headerLine`)

Replaces the current rules. First match wins.

| # | State | Line 2 | Colour |
|---|---|---|---|
| 1 | A live session is open | "Live from your strap" (unchanged) | strain |
| 2 | Downloading a backlog | "Downloading from your strap · 6 of 14 h" (no figure until [you-page.md](you-page.md) Y5, the one progress figure) | secondary |
| 3 | Connected, charging | "Strap charging · 64 %" | secondary |
| 4 | Connected, off the wrist for 10 min or more | "Strap off your wrist · 64 %" | secondary |
| 5 | Connected, battery under 15 % | "Strap at 12 %, put the battery pack on" | ember |
| 6 | Connected | "Synced 3 min ago · strap 64 %" (today's wording) | secondary |
| 7 | Not connected, heard within 6 h | "Strap last seen 14:10 · 64 %" | secondary |
| 8 | Not connected, probably flat (§2.2) | "Strap probably flat since 08:24 Monday" | ember |
| 9 | Not connected, not heard for 6 h or more | "Strap not seen since 14:10 yesterday" | ember |
| 10 | No strap paired | no line | – |

- Times read like the rest of the app: "14:10" today, "14:10 yesterday", "08:24 Monday" within the week, "26 Oct" beyond.
- Ember only for 5, 8 and 9: the three states where the owner should do something. Everything else stays quiet (design-language rule 7, "Calm by default").
- Tapping line 2 opens the Strap page. Line 1 still opens the day picker.
- The **"no night yet" fact leaves the header** and lives only in the sentence (§3.2). That is the bug of 31 Oct: the strap had synced minutes earlier, but the header was really describing the missing night.

### 3.2 Today: the sentence and the tank

New rows for the "Today's sentence by state" table in redesign §3. Coverage is said once, in the sentence; the cards under it never repeat it.

| State | Sentence | Below the sentence |
|---|---|---|
| No night yet, strap last seen after bedtime | "Last night hasn't come in yet. Keep the strap near your phone and it arrives in about a minute." (unchanged) | Sync now; "Expected this morning" hatched range (unchanged) |
| No night yet, strap not seen since before bedtime | "Last night hasn't come in yet. If you wore your strap, the night is on it; open SAND near it to download." | Sync now |
| No night, strap probably flat | "Your strap probably ran flat before last night, so there is no night to read. Charge it and wear it tonight." | nothing: no Sync now, no Expected range (there is nothing to expect) |
| No night, strap was off the wrist (known after download) | "Your strap was off your wrist last night, so there is no night to read." | nothing |
| Night cut short | the normal sentence, then "Measured until 05:10, when the strap ran flat." | the normal tank, with the number marked Estimate when Science says so |
| Several days missing, strap now back | "Your strap is back after 5 days. Wear it tonight and Reserve returns in the morning." | the Back card (§3.3) |

**The tank (Reserve):**
- **No stale numbers.** Reserve is never carried forward from an old morning. Without tonight's refill there is no Reserve now; the track is hidden and the number is not shown.
- What stays: the Next card, Tonight in the evening, and today's Load from whatever was measured.
- **Load while the strap was flat or off:** unknown, not zero. Today's Load card reads "42 pts so far" with a footnote "Strap off 09:10 to 12:40, not counted". A logged session in that gap shows "cost not measured" (or an Estimate from the plan, if Science agrees: §6, S5).
- **First morning back:** Reserve returns as soon as the night is scored, if the normals still hold (§3.8). The sentence adds nothing about the gap; the Back card already said it.

**Today is never just a sentence and a bedtime.** On 31 Oct, with the strap flat since the 26th, Today showed only "Last night hasn't come in yet…" and "in bed by 17:17, 14 h 12 m of sleep". That breaks redesign rule 6 ("what is known plus what to do"). In any no-night state these stay, in this order, each under its own condition:

| Card | Shows when | What it says in a gap |
|---|---|---|
| **Strap** (plain `SandCard`, above Next) | strap probably flat or not seen for 6 h or more | the Strap page's Last seen lead (§3.7) in two lines, with "Open Strap" |
| **Next** (the lit card) | a planned session today is not done | unchanged; Start works without the strap, cost reads "not measured" |
| **So far today** (Load, stress, steps) | always on a today page | Load from what was measured, with the "not counted" footnote; "Not measured today: strap flat" when nothing was; steps from the phone always |
| **Activity** (today's sessions and detected bouts, then the week so far) | anything logged or detected today, or this week | logged sessions with their cost "not measured" |
| **Yesterday** / last measured day | no night yet | the last measured day's summary, titled by its date ("Saturday 24 Oct") when it is not yesterday |
| **Tonight** | the evening, and only with a plausible bedtime (below) | unchanged |

**A bedtime must be plausible before it is shown:**
- never in the past and never within the next hour (tank.dart already applies this to its own bedtime); when the plan's in-bed time is that close or past, the Tonight card reads "Sleep as soon as you can" with the need, no clock time;
- the need behind it must pass Science's cap and minimum-nights rule (§6, S8). Until it does, the Tonight card uses the default 8 h and says "Using 8 h until SAND learns your need".

### 3.3 The Back card ("what we say when the strap comes back")

A plain `SandCard` (not lit: the lit card stays Next/Tonight), placed directly under the status block on Today. Shown once per gap of 6 h or more, from the moment the strap reconnects until the owner taps it or the next morning, whichever comes first.

**While the backlog downloads:**
> **Your strap is back**
> Downloading what it stored. Pull down to check on it.
> *[thin progress line, indeterminate if the total is unknown]*

**Then, one of:**

| Cause | Body |
|---|---|
| Flat | "It was flat from 08:24 Monday to 14:10 today, so those 5 days have no data. Your normals leave them out." |
| Off wrist | "It was off your wrist from 22:40 to 06:15, so last night has no data." |
| Not synced | "Caught up: 3 days downloaded. Everything is in." |
| Mixed | the longest cause, then "and 2 h off your wrist" |

- One link: "See the gap" → opens the Strap page's Gaps section (§3.7).
- No celebration, no apology. The owner did nothing wrong by charging a strap.
- No notification goes with it (§4, N12): the owner is already looking at the phone.

### 3.4 Sleep

- **Header line 1 names the night actually shown.** If the latest measured night is not last night, line 1 reads "Night of 24 Oct" instead of "Last night", and line 2 turns ember with the reason: "No night since · strap flat".
- **Status:** the sentence follows the same states as Today (shared `verdict.dart`), Sleep wording: "No night to read since Saturday: your strap was flat."
- **The night card, cut short:** `StageChart` draws up to the last measured minute, then a hatched band to the usual wake time, labelled "strap flat" (or "off wrist"). Stage shares say "of the 5 h 10 m measured".
- **Your body overnight:** each card is computed from that night only and says nothing extra; a card that cannot be computed from a partial night is hidden (redesign rule 6), never "–".
- **When you sleep (`WindowsPicture`):** a missing night is a dashed outline row with the cause in small text, not a gap that shifts the rows up.
- **Tonight card:** unchanged; `TonightPlan.of` keeps working from the nights it has. Sleep debt counts only measured nights and says so: "Sleep debt, from 4 of the last 7 nights". A missing night is never counted as zero sleep (§6, S3).

### 3.5 Activity

- **Week chart:** a day not measured is a dashed empty column with its label in tertiary; a partial day is drawn as measured with a hatched cap above it (the unknown part).
- **Status:** "142 pts so far, 2 days not measured" in place of the plain "pts so far".
- **By sport / the plan:** logged sessions still count (sessions, hours, km come from the log, not the strap). Their cost shows "not measured" or an Estimate.
- The Recent list is unchanged; an activity recorded during a gap simply has no heart-rate strip, and says "No heart data: strap flat".

### 3.6 Trends and normals (Data, Readings, dashboard cards)

- **Lines break at gaps longer than one day.** `TrendPicture`, `AreaLine`: no line drawn across missing days; a single day between gaps is a dot.
- **Strips break at 30 min:** `TimeStrip` and `StripPicture` draw a hatched band with the cause label when it fits ("strap flat"), nothing when it does not. Never interpolate.
- **`DayColumns`, `BulletStrip`:** missing day = dashed empty slot, as on Activity.
- **Averages say what they are made of** when any day is missing: "Average of 4 measured days" in the card footnote. A weekly average from fewer than 4 days is not shown.
- **Normal band:** drawn unchanged; the Reading's method note adds "Built from 38 nights in the last 60 days."

**One hatch everywhere.** All of the above use one new part, `GapBand` (§5), so a gap looks the same in every chart and theme.

### 3.7 The Strap page (`strap_screen.dart`)

When connected, unchanged except one row. When not connected, the page leads with contact, because that is why the owner opened it.

**Not connected, top of the page:**
> **Last seen 08:24 Monday**
> At 3 %, on your wrist, not charging.
> *Probably flat. Put the battery pack on; it reconnects by itself.* (or, when not flat: *Bring your phone near it. If SAND was closed, it reconnects now that it is open.*)

Then the existing "Last known battery" and Connect now.

**New "Gaps" section** under History, the last 14 days only, one `MetricRow` per gap:
- "Mon 26 Oct 08:24 → Sat 31 Oct 14:10 · strap flat · 5 d 6 h"
- "Thu 22 Oct 22:40 → 06:15 · off wrist · 7 h 35 m"
- Empty state: "No gaps in the last 14 days."

**Battery block, not charging:** add "Flat by about 02:00" when the time-left estimate puts empty before the usual wake; ember when it does.

### 3.8 How baselines treat missing days

Design rules; Science confirms the numbers (§6, S1). The re-learning rule is the owner's decision (accuracy is non-negotiable):
- **Missing days are empty, not skipped.** The 7-day trend uses the last 7 calendar days (needs 3 measured nights within them), not the last 7 nights. After a 5-day gap the trend therefore pauses rather than reaching back two weeks.
- **The normal range** uses the last 60 calendar days, needs 14 measured nights. A gap of a week does not remove it.
- **After a long absence** (fewer than 14 measured nights in 60 days), Reserve goes back to Learning, with the existing "Reserve starts in N nights" ticks. The wording says "Re-learning your normal" instead of "Learning".
- **Load carry-over** (yesterday's Load into this morning) is unknown after a gap; Science decides whether the first morning back assumes none or is marked Estimate.

Science, 2026-10-31 (S1, S4): confirmed as written. Baselines take one value per calendar day with empty days (`SleepPicture.byDay`, `TankToday.morningsByDay`); the morning level compares against nights of the last 60 days only, and with older history and fewer than 14 measured nights in those 60 days it is "re-learning" (`TankToday.relearnNightsToGo`). Carry-over: the first morning back assumes none (yesterday's day with more than 3 h missing adds nothing to the refill line). It is not marked Estimate, because the morning level itself is measured and does not use yesterday's Load.

### 3.9 `DaySwitcher` and the calendar

Today the strip shows a dot for days with data and nothing otherwise. That cannot tell "no data" from "not downloaded yet".

| Day | Dot |
|---|---|
| Measured | filled dot (as now) |
| Partial day or night (owner: yes) | half-filled dot. Real example: the night of 25–26 Oct, cut short when the strap ran flat |
| Not measured, cause known | no dot, and the day number in tertiary |
| Not downloaded yet (strap away, still within its memory) | hollow ring |
| Future | nothing (as now) |

`showDayCalendar` uses the same marks. **Picking a not-measured day** shows a real page, not a blank: the header names the day; the sentence reads "Nothing was measured on Tuesday 27 October: your strap was flat from 08:24 Monday to 14:10 Saturday." Logged sessions and meals for that day still show below.

---

## 4. Notifications

### 4.1 Principles

1. **A notification must change what the owner does in the next few hours.** Information they would only read goes in the app.
2. **Battery first.** The 26 Oct gap would have been prevented by one notification the evening before. Losing a night is the most expensive thing that can happen to SAND's numbers.
3. **At most three a day** from §4.2, battery (N1–N3) and closed-app (N5) alerts excepted; activity notifications (N15–N17) count. A fourth is dropped, not delayed.
4. **Sleep-aware quiet hours:** from tonight's in-bed time (`TonightPlan.inBedBy`, or 22:30 until it is learned) to the usual wake (or 07:00 until it is learned). No fixed-times setting. A notification due inside them is held to the wake time if it is still true then, else dropped. iOS Focus is always respected on top.
5. **Same wording rules as the app:** plain words, units with a space, Load/Reserve/Overnight refill. Titles carry the fact; bodies say what to do.
6. **Each one opens the screen it is about,** never just the app.
7. **Every notification is withdrawn when it stops being true** (charged, strap back, session started), so the lock screen never shows something stale.

### 4.2 The list

"Mechanism" refers to §4.3.

| # | Name | Trigger | Wording (title / body) | Timing and quiet hours | Default | Mechanism | Opens |
|---|---|---|---|---|---|---|---|
| N1 | **Charge before bed** | At wind-down − 60 min, the time-left estimate is shorter than the hours until usual wake + 2 h, and the strap is not charging | "Charge your strap before bed" / "About 4 h of battery left, not enough for tonight. Put the battery pack on now." | Once an evening, before quiet hours by design | **On** | A (rescheduled on each battery reading; content set then) | Strap page |
| N2 | **Strap battery low** | Battery reaches 15 %, not charging; once per discharge | "Strap battery at 12 %" / "About 3 h left. Put the battery pack on." | Held through quiet hours; skipped if N1 fired in the last 12 h | **On** | B, plus A at the projected 15 % time | Strap page |
| N3 | **Strap probably flat** | Not heard since the time-left estimate reached 0 %, plus 30 min | "Your strap has probably run flat" / "Last seen at 3 % at 08:24. Charge it so tonight is measured." | Held through quiet hours; once per gap | **On** | A (dead-man, pushed back on every battery reading) | Strap page |
| N4 | **Strap not seen** | Not heard for 6 h during waking hours, battery not projected flat | "Strap not seen since 14:10" / "It keeps recording while it's on your wrist. Bring your phone near it, or open SAND if it was closed." | Once per gap; quiet hours hold | **On**, 6 h | A (dead-man, pushed back while frames arrive) | Strap page |
| N5 | **SAND was closed** | SAND quit while a strap is paired (exists today) | "SAND was closed" / "Your strap stops syncing until you open it again. Tap to reopen." | 3 s after quitting, any hour (it is the cause of most gaps) | **On** | C (exists) | Today |
| N6 | **Strap memory filling** | Not downloaded for longer than about 70 % of what the strap can hold (needs P4) | "Open SAND to download your strap" / "It has held 2 days of data. It keeps about 3, then the oldest is overwritten." | Once a day at the usual wake + 1 h | **On** | A | Today |
| N7 | **Strap off at bedtime** | Connected at in-bed + 30 min, the live link says off the wrist (`Whoop4Link.wearing`), not charging | "Your strap is off your wrist" / "Put it on so tonight is measured." | Once a night; the only one allowed to fire at the start of quiet hours | Off | B | Strap page |
| N8 | **Download stalled** | A backlog download makes no progress for 10 min while connected, or fails 3 times in a row; app not on screen | "Download from your strap stalled" / "SAND will keep trying. If it stays stuck, open the Strap page." | At most once a day; quiet hours hold | Off | B | Strap page |
| N9 | **Morning Reserve** | The night is scored after waking, the app is not on screen, before 12:00 | "Reserve 72 · Usual" / Today's sentence, e.g. "Slept 7 h 40 m and your HRV is up. Room for a hard day: about 30 pts." While learning: "Slept 7 h 12 m · 93 % of time in bed" / "Learning your normal: 4 of 7 nights." | Once a morning; never inside quiet hours (it is triggered by waking); passive, no sound | **On** | B (needs P6) | Today |
| N10 | **Wind down** | `TonightPlan.windDown` (in bed by − 30 min) | "Wind down" / "In bed by 23:00 puts tomorrow back near your usual. 7 h 50 m of sleep needed." | At wind-down; skipped if a session is open or the strap says asleep; once an evening | **On** | A (rescheduled whenever the plan changes) | Sleep, Tonight card |
| N11 | **Session reminder** | A planned session with a time: 60 min before. Without a time: off | "Upper A at 18:00" / "6 exercises, about 50 min. Tap to start." | Quiet hours hold | Off (a learned usual time per sport is later) | A | the session, ready to start |
| N12 | **Strap back** | Reconnected after a gap of 6 h or more while the app is not on screen | "Your strap is back" / "3 days downloaded. Everything is in." (or "It was flat for 5 days; those days have no data.") | Quiet hours hold | Off (the Back card does this in the app) | B | Today |
| N13 | **Illness watch** | Science spec (skin temperature, resting heart rate and HRV all off together) | "Your body may be fighting something" / "Resting heart rate, HRV and skin temperature are all off your normal. Keep today easy." | Morning, with N9 (replaces it that day) | Off until Science validates it | B | Today |
| N14 | **Evening check** (leftovers only) | Detected bouts still unconfirmed in the evening whose N15 was dropped by the daily limit or quiet hours, or swiped away | "2 things to check" / "A 40 min walk and a possible lift. Tap to confirm." | Wind-down − 90 min, once; not sent when nothing is left | Off | A | Activity, Recent |
| N15 | **Activity detected** | An auto-detected bout has ended, plus 15 min so the end is certain (S7, `endCertainAt`), and it is not yet confirmed | "Looks like a 45 min run · 18 pts of Load" / "Tap to confirm or change it." | Quiet hours hold (held bouts go to N14); several bouts ending close together are one notification ("2 activities to confirm"); passive, no sound | **On** | B (detection runs after a background download) | that activity's confirm sheet |
| N16 | **Session start prompt** | While a bout is in progress, the detector says lift or BJJ with enough confidence, early enough to matter (S7), and no session is open | "Looks like you started a lift" / "Start the session to log your sets." (BJJ: "…started BJJ" / "Start the session to time your rounds.") | Once per bout; quiet hours hold; active | Off | B | the session, ready to start |
| N17 | **Today's room used** | Today's Load reaches today's room (the morning's "about N pts of room") | "You've used today's room: 30 pts" / "Anything more today digs into tomorrow's Reserve." | Once a day; quiet hours hold; passive | Off | B | Today |

N15 is withdrawn as soon as the bout is confirmed or changed in the app; N16 as soon as a session is started; N17 once the owner opens Today.

Out of scope here: the live session's own alerts and lock screen (Live Activity, `docs/tasks/B03-bjj-lock-screen.md`), rest timers, and a weekly or monthly report (`tabs.md` question 2; later).

**Later (owner, 2026-10-31):** session reminders at a learned usual time per sport, for planned sessions without a time.

**Retired (owner, 2026-10-31):** today's "SAND is not syncing" after 15 min of silence (`devices/sync_reminders.dart`) becomes N4 at 6 h. A worn strap keeps recording, so 15 minutes out of range costs nothing; it fired every time the owner walked away from the phone. A live session keeps its own short alert.

### 4.3 How each is delivered on iOS

| Mechanism | How | Works when SAND is… | Limits |
|---|---|---|---|
| **A. Scheduled local notification** | `UNUserNotificationCenter` with a time trigger, set while SAND runs (foreground or a background wake). A dead-man notification is scheduled ahead and pushed back each time the condition is still fine (the pattern `SyncReminders` already uses). | running, suspended, killed by the system, or swiped closed (it is already scheduled) | Text is fixed when scheduled, so it must be written to stay true. iOS keeps at most 64 pending per app: SAND needs under 15. |
| **B. Posted from a background wake** | SAND is woken by a Bluetooth event (`bluetooth-central` background mode and state restoration, both in place) and posts a notification immediately. | suspended or killed by the system | Not after a swipe-close (iOS never relaunches then). A Bluetooth wake gives about 10 s, extendable to about 30 s with a background task: scoring a night must fit (P6). |
| **C. On quit** | `applicationWillTerminate` schedules a notification a few seconds out (exists). | being swiped closed while running | iOS does not always call it for a suspended app. |

Not used, and why:
- **Background app refresh (`BGAppRefreshTask`):** iOS decides when, often a few times a day and not at all for apps rarely opened. Fine for tidying, useless for anything with a time. Could re-check N1/N10 schedules as a backstop.
- **Push from a server:** SAND computes on the phone and has no server. Not needed.
- **Critical alerts:** need an Apple entitlement for medical or safety apps; not justified.

**Permission and delivery levels:**
- **Ask with the real system prompt at a moment that explains itself:** the first scored night, or the first time N1 would fire (whichever comes first), or when the owner turns one on. Not 8 s after pairing, as now.
- **Not provisional** (owner, 2026-10-31): provisional delivery is silent and would bury the battery alerts, which are the point.
- **Interruption levels (iOS 15+):** N9, N12, N14, N15, N17 passive (no sound, no screen wake); N1–N4, N10, N16 active; none time-sensitive. Time-sensitive breaks through Focus and needs a capability on the signing team; nothing here justifies it.
- **Grouping:** strap notifications share a thread ("Strap"), so a lock screen never shows three battery cards.
- **Actions:** N1/N2 "Remind me in 30 min"; N10 "Snooze 15 min"; N11 "Start". Actions run without opening the app.

### 4.4 Settings: You › Notifications

A settings page, so rows are right here (the "cards, never rows" rule is for tabs). `SandGroup` of `SandRow`s with switches:
- **Strap:** Charge before bed, Battery low, Probably flat, Not seen, Memory filling, Off at bedtime, Download stalled, Strap back.
- **Your day:** Morning Reserve, Wind down, Session reminders.
- **Activity:** Activity detected, Session start prompt, Today's room used, Evening check.
- **Quiet hours:** one line, not a setting: "From your bedtime to your usual wake."
- A footnote: "SAND was closed" is always on while a strap is paired, because without it the strap stops syncing silently.

Each row's subtitle is the trigger in one line ("When the battery will not last the night").

---

## 5. Parts Design will build (after the owner's answers)

Into `app/lib/design`, added to CLAUDE.md's parts list in the same commit:

| Part | What | Used by |
|---|---|---|
| `GapBand` | The one hatch for missing time: diagonal hairlines in `textTertiary` at low opacity, optional cause label, both themes. A painter plus a widget. | `TimeStrip`, `StripPicture`, `StageChart`, `AreaLine`, `TrendPicture` |
| `GapSlot` | Dashed empty slot for a missing day or night | `DayColumns`, `BulletStrip`, `WindowsPicture`, week chart |
| `DayMark` | The four `DaySwitcher` marks (§3.9) | `DaySwitcher`, `showDayCalendar` |
| `BackCard` | The §3.3 card, with downloading and done states | Today |
| `LastSeen` | The Strap page's not-connected lead block (§3.7) | Strap page |

The chart parts gain a `gaps` input (list of start, end, cause); App passes it, the parts draw it.

---

## 6. Requests

**Platform** (`app/lib/devices`, iOS native, database):
- **P1. Last contact, kept across restarts:** time of the last frame, battery % and charging/worn then. Today `lastSyncAt` is in memory and is set when a download ends, not when the strap was last heard.
- **P2. A gaps record:** spans with start, end and cause (flat / off wrist / not synced), worked out after each download (§2.2), kept per person. Schema change, so Opus.
- **P3. Coverage per hour** (minutes with worn data), so screens can tell measured, partial and not measured without scanning raw samples.
- **P4. Strap memory:** measure how many days a WHOOP 4.0 and 5.0 hold before overwriting. N6 depends on it; drop N6 if it is more than about two weeks.
- **P5. A general notification channel** replacing `sand/keepalive`: schedule, replace, cancel by id, with title, body, thread, interruption level, actions and the opening route. `SyncReminders` moves onto it.
- **P6. Measure** whether a night can be scored inside a Bluetooth background wake (about 30 s). If not, N9 waits until the app is opened and becomes pointless.
- **P7. Done, the answer was no:** neither strap stores records between WRIST_OFF and WRIST_ON (WHOOP 5.0, 19 min; WHOOP 4.0, 86 s and 27 s), apart from a few seconds without a pulse at the edges. Off-wrist gaps come from the wrist events (`StrapWrist`); §2.1 and §2.2 are reworded to match.
- **P8. Reword N4's body** in `devices/notify/engine.dart:448` to §4.2's new text: "Your strap keeps recording" is untrue when it is off the wrist, and SAND cannot know that while the strap is away. Also the comment on `GapCause.offWrist` in `packages/store/lib/src/gaps.dart`, which still says the strap recorded.

**Science** (`packages/metrics`, `app/lib/data` numbers):
- **S1. Baselines over calendar days** with missing days as empty (§3.8). `baselineOf` already takes nulls; the callers pass recent nights by count (`watchRecentNights(limit: 60)`), which skips the gaps.
- **S2. Partial nights:** the least sleep that still gives a score, and whether it is marked Estimate.
- **S3. Sleep debt and need** over missing nights: never counted as zero sleep.
- **S4. First morning after a gap:** Load carry-over and when Reserve re-learns.
- **S5. Cost of a session logged without heart data:** an Estimate from the plan (`plan_cost.dart`) or "not measured".
- **S6. Probably-flat rule:** how far the time-left estimate can be trusted once the strap is out of sight.
- **S7. Detection latency:** how many minutes into a lift or BJJ bout the detector can name the sport with confidence, and how often it is wrong that early. N16 stays off (and may be dropped) until this is known. N15 also needs the "end is certain" wait confirmed (15 min, answered below).
- **S8. A plausible sleep need before it drives a bedtime.** On 31 Oct Today said "14 h 12 m of sleep, in bed by 17:17". The need comes from `sleepNeed` in `packages/metrics/lib/src/sleep_details.dart`: with only 3 free nights (5.8, 6.9 and 10.4 h), the 75th percentile picks the 10.4 h recovery night, and the 7-night debt against it adds 3.9 h. Needed: a minimum number of free nights before the learned need replaces the 8 h default, and a plausible cap on need (and on debt repaid in one night). `TonightPlan` should also never give a bedtime in the past or within the hour, as tank.dart already does for its own.

**Science's answers (2026-10-31).** Recorded in the specs named; numbers only, no design change.
- **S1** calendar-day baselines and re-learning: §3.8 above; spec 30 §1.
- **S2** partial nights: §2.3 above.
- **S3** debt over missing nights: debt counts the nights that woke in the last 7 calendar days; a missing night is neither shortfall nor surplus, and a cut-short night (`NightSummary.partial`) is left out of need and debt. Spec 21.
- **S4** first morning back: §3.8 above.
- **S5** a session logged without heart data: **"not measured"**. The plan's usual cost (`usualCost`, spec 80 §2) is the median of past sessions, a fair guess for planning but not this session's Load; showing it as the cost would count unmeasured minutes into Load and Reserve. The Next card keeps showing "~6" before the session; afterwards the cost reads "not measured".
- **S6** probably flat: from the last contact, the time-left estimate plus 30 min, the same time as N3 (`probablyFlatAt`, `kFlatMargin`). Out of sight the strap streams nothing and drains more slowly than the rate measured while connected, so the plain estimate errs early. Unvalidated: to check against each confirmed flat gap (P2) once a few exist.
- **S7** detection latency: not measurable yet. It needs labelled lift and BJJ bouts replayed with their data cut at 5, 10, 15 and 20 min; there are too few labelled bouts on the phones today. **N16 stays off.** The "end is certain" wait for N15 is **15 min**, not 10 (`LoadBout.endCertainAt`): active minutes join across pauses of 6 min and neighbouring pieces of an outing across 15 min (spec 41, steps 3 and 6), so a bout can still grow until then.
- **S8** plausible need and bedtime: 7 free nights before your own need, 6–10 h, at most 1 h of debt a night, never over 10 h, in bed by never within the hour (`TonightPlan.late`). Spec 21, "Plausible need".

**App** (`app/lib/screens`), once Design's parts exist: the header table (§3.1), the sentence rows (§3.2, through `verdict.dart`), the no-night cards on Today and the plausible-bedtime rule (§3.2), the Back card, Sleep/Activity gap states, the Strap page changes, You › Notifications.

**Lead:** update [ux-flows.md](ux-flows.md) "Notifications" and backlog 20 to point here once the owner has answered.

---

## 7. Owner's decisions (2026-10-31)

Written into the sections above; kept here as the record.

1. N4 Strap not seen: on, after 6 h.
2. The 15-minute "SAND is not syncing" reminder is retired.
3. N9 Morning Reserve: passive, no sound.
4. Permission: the real prompt at the first scored night or the first N1, never provisional, so battery alerts are heard.
5. Quiet hours follow tonight's plan, with 22:30–07:00 until it is learned.
6. `DaySwitcher` gets a half dot for partial days and nights.
7. Below 14 measured nights in 60 days, Reserve goes back to "Re-learning your normal".
8. N11 Session reminders stay off; a learned usual time per sport is later.
9. Three a day, battery and closed-app alerts excepted.
10. N12 Strap back: off.

Added on the owner's request: activity notifications N15–N17 (§4.2), the cards Today keeps with no night and the plausible-bedtime rule (§3.2), Science requests S7 and S8.

No questions are open. Science's answers to S1–S8 may change numbers (thresholds, the wait after a bout), not the design.
