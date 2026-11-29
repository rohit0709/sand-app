# You

Design team, 2026-10-31. Status: **decided** (§10). App briefs: `docs/tasks/M03`–`M05`. Mockup:  (canvas "SAND You, Add and Motion", owner's account). Not built yet.

Replaces the You section of [app-structure.md](app-structure.md). Holds with [system.md](system.md) (type, colour, spacing), [redesign-2026-10.md](redesign-2026-10.md) (shared parts) and [data-gaps-and-notifications.md](data-gaps-and-notifications.md) (the strap's words, §3.7, and the notification list, §4). Motion is in [motion.md](motion.md).

Code today: `app/lib/screens/you_screen.dart` (347 lines), opened from `_StrapAvatar` in `today_screen.dart` (about line 471).

---

## 1. What You is for

You is where SAND learns about you and where you check the strap. It is not a tab and is visited rarely:
- **most often** because the avatar ring on Today looks wrong (low battery, grey ring: strap not seen);
- once at setup (pair the strap, add your body);
- to change a setting (notifications, light or dark);
- to export your data.

So You **opens on the strap**, and everything else is a quiet list below it. It answers one question first: *is my strap fine?*

### What is wrong with it today (seen on the Simulator, 2026-10-31)
1. It is built on the old `SignalPage` with hairlines between rows; [system.md](system.md) says no hairlines and the tabs moved to `SandPage` long ago. It looks like a different app.
2. The strap is one row among many ("Connect, see live heart rate and check the link."), though it is why most visits happen.
3. Rows carry two-line explanations ("Gym, academy, pool and more. They tell SAND what each activity was.") instead of their value ("Gym, academy and 2 more").
4. A placeholder row ("Sync with your cloud … come in a later section") breaks the rule that nothing is a placeholder.
5. "Self-check: Metrics test RMSSD 22.55 ms (expected 22.5). Protocol CRC-8 0x2b." is an engineer's line on the owner's page.
6. Notifications, the eating goal and the strap's own state have no home.

---

## 2. Getting there and back

- **From:** the avatar on Today's header (its ring is the strap battery). Notifications about the strap (N1–N8) open the **Strap page** directly, never You.
- **How it opens:** a push on Today's stack. The avatar's battery ring travels into the strap card's ring (a shared element, [motion.md](motion.md) §5.3), so the eye follows the one thing it came for.
- **Back:** the back link "Today", or the edge swipe.
- **Deep link:** `sand://you`, and `sand://you/notifications` (used by the permission prompt's "Change in You" line).

---

## 3. The page, top to bottom

Built on `SandPage` (tone `today`, the sand sky, quieter: the sky stops at 25 % of the first screen instead of 40 %). Margins 20, groups 24 apart, sections 32 apart.

```
‹ Today
You                                    ← Large title, the only one outside a tab

╭─────────────────────────────────────╮
│ ◯64%   WHOOP 4.0                  › │  ← Strap card (§4)
│        On your wrist · synced 08:29 │
│        About 2 d 6 h left           │
╰─────────────────────────────────────╯

About you
╭─────────────────────────────────────╮
│ Body        34 · 178 cm · 76.4 kg › │
│ Eating goal              Maintain › │
│ Places      Gym, academy and 2 more › │
╰─────────────────────────────────────╯

Notifications
╭─────────────────────────────────────╮
│ Notifications       7 on · quiet 22:30 › │
╰─────────────────────────────────────╯

Appearance
[  System  |  Light  |  Dark  ]

Your data
╭─────────────────────────────────────╮
│ On this phone              140 MB › │
│   Nothing leaves it unless you export │
│ Export everything                  › │
│ Your WHOOP export           Add     │
╰─────────────────────────────────────╯

╭─────────────────────────────────────╮
│ SAND 0.1 · open source             › │
╰─────────────────────────────────────╯

              ( orb )
               S A N D
   SLEEP · ACTIVITY · NUTRITION · DATA
```

### Rows
- `SandGroup` of `SandRow`s. A settings page may use rows (the "cards, never rows" rule is for tabs, [data-gaps-and-notifications.md](data-gaps-and-notifications.md) §4.4).
- **No hairlines.** Rows sit 16 pt apart inside the group, as [system.md](system.md) says.
- **Title on the left in Body, the value on the right in Body secondary, a chevron when it opens something.** A second line appears only when it says something the value cannot (a warning or a missing value), in Footnote.
- No leading icons: the titles are short and the values carry the meaning. Icons return only on the Strap card.
- Section titles are Headline ("About you"), as on the tabs.

---

## 4. The Strap card

The lead block. A `SandCard` with a 64 pt battery ring on the left (the avatar's ring, larger, the percentage inside in Headline tabular), the model as the title, and two lines of state. The whole card opens the Strap page.

It carries the **rim** only when it asks for an action (pair, charge, probably flat). Otherwise it is a plain surface card, because a fine strap is not an action.

| State | Ring | Line 1 | Line 2 | Rim and button |
|---|---|---|---|---|
| Not paired | empty, dashed | "No strap yet" | "SAND reads a WHOOP 4.0 or 5.0 directly." | rim; button **Pair your strap** |
| Searching | empty, a slow sweep (live, [motion.md](motion.md) §4) | "Looking for your strap" | "Keep it close and awake: tap it twice." | none |
| Connected, worn | sand, to the % | "On your wrist · synced 08:29" | "About 2 d 6 h left" | none |
| Connected, off wrist | sand | "Off your wrist · synced 08:29" | "About 2 d 6 h left" | none |
| Charging | sand, filling, a bolt in the ring | "Charging · 64 %" | "Full by about 09:40" (left out until Y6) | none |
| Downloading | sand | "Downloading · 6 of 14 h" ("Downloading" until Y5) | a thin progress bar under the line, indeterminate until Y5 | none |
| Battery low (< 15 %, not charging) | warning red | "12 % · about 3 h left" | "Charge it before bed." | none (the notification already asked) |
| Not seen (≥ 6 h) | grey, last % | "Last seen 14:10" | "It keeps recording while it's on your wrist. Bring your phone near it." | none |
| Probably flat | grey, empty | "Last seen at 3 % · 08:24 Monday" | "Probably flat. Put the battery pack on; it reconnects by itself." | rim (ember) |
| Web or desktop build | none | "Strap" | "Connect from the phone app." | none |

Words match the Strap page ([data-gaps-and-notifications.md](data-gaps-and-notifications.md) §3.7) and Today's header line, so the three places never disagree. "Synced" always means **last contact**, never a wake time (§1 there).

---

## 5. The rows

### About you
| Row | Value | Opens | Empty state |
|---|---|---|---|
| **Body** | "34 · 178 cm · 76.4 kg" (age, height, latest weight) | `ProfileScreen` (restyled to `SandPage`; one new optional field, Initial, §10.1) | value "Add" in sand; line 2 "Needed for calories and Load." |
| **Eating goal** | "Maintain" / "Lose fat" / "Build muscle" (the names Nutrition already uses, `NutritionGoal.title`) | a small sheet with three choices, each with one line ("Targets match what you burn") | "Maintain" (the default) |
| **Places** | "Gym, academy and 2 more", or "Gym" | `PlacesScreen` | value "Add"; line 2 "They tell SAND what each activity was." |

### Notifications
One row: "Notifications", value **"7 on · quiet 22:30"** (count of switches on, and tonight's quiet start).
- Not asked yet: value "Not asked yet"; line 2 "SAND asks after your first measured night."
- Refused in iOS: value "Off" in warning; line 2 "Turned off in iPhone Settings."

It opens the Notifications page (§6).

### Appearance
`Segmented` with System, Light, Dark, as now. Changing it cross-fades the whole app between themes over 280 ms ([motion.md](motion.md) §5.12) instead of cutting.

### Your data
| Row | Value | Line 2 | Opens |
|---|---|---|---|
| **On this phone** | "140 MB" | "Nothing leaves it unless you export it." Or, when days were lost: "9 days never reached your Mac." in ember | the Storage sheet (exists; restyled) |
| **Export everything** | "Last 19 Oct" once done | — | the Export sheet (§7) |
| **Your WHOOP export** | "Add" or "Update" (sand text button); "21 days" when added | "For checking SAND's numbers. Never shown as yours." | the file picker (exists) |

**Removed:** "Sync with your cloud" (placeholder) and "On this device" (now the line under "On this phone").

### About
One row: **"SAND 0.1 · open source"**, opening the About sheet:
- "SAND 0.1.0 (build 214)";
- "Open source, AGPL-3.0" with **Licences** (Flutter's licence page);
- "Not a medical device.";
- **Self-check:** "Passed. SAND's numbers match the reference test." On failure, in warning: "Failed. Export your data and send it to the developer." The RMSSD and CRC values move into a "Details" disclosure (`MethodDisclosure`).

### The footer
The orb, the wordmark and the tagline, as now: You is one of the orb's three homes ([system.md](system.md), the opening).

---

## 6. You › Notifications

The list and its rules are decided in [data-gaps-and-notifications.md](data-gaps-and-notifications.md) §4. This is how the page looks.

**Top, only when needed:**
- Not asked yet: a card "SAND will ask to send notifications after your first measured night, so the battery alerts reach you." with **Ask now**.
- Refused: a card with the rim, "Notifications are off for SAND in iPhone Settings. Battery alerts can't reach you." with **Open Settings**.

**Then three groups of switches.** Title in Body, the trigger in one Footnote line, a switch on the right.

| Group | Row | Line 2 | Default |
|---|---|---|---|
| **Strap** | Charge before bed | When the battery won't last the night | On |
| | Battery low | At 15 %, once per charge | On |
| | Probably flat | When the strap has most likely run out | On |
| | Not seen | After 6 h without hearing from it | On |
| | Memory filling | Before it starts overwriting old data | On |
| | Off at bedtime | When it's off your wrist 30 min after bedtime | Off |
| | Download stalled | When a download stops moving | Off |
| | Strap back | When it reconnects after a long gap | Off |
| **Your day** | Morning Reserve | When your night is scored. Silent. | On |
| | Wind down | At your wind-down time | On |
| | Session reminders | An hour before a planned session with a time | Off |
| **Activity** | Activity detected | When there's an activity to confirm. Silent. | On |
| | Today's room used | When today's Load reaches your room | Off |
| | Evening check | Activities still to confirm, before wind-down | Off |

- **Hidden until Science clears them:** Session start prompt (N16, needs S7) and Illness watch (N13). They appear in their group when ready, off.
- **Under the groups, two Footnote lines, not settings:**
  - "Quiet from your bedtime to your usual wake: tonight 22:30 to 07:00. At most three a day; battery alerts always come through."
  - "If SAND is closed while your strap is paired, it always tells you, because the strap stops syncing."
- Turning a switch on while permission is not granted asks for it there and then.

---

## 7. Export everything (sheet)

Title "Export everything". Body: "One file with all your nights, days, sessions and settings. Open it on your Mac with SAND's tools, or keep it as a backup." Then a `KeyValueTable`: "Nights 214", "Sessions 96", "Size 140 MB before packing" (nothing estimates the packed size).

**Steps:**
1. **Export** (primary, sand). The button fills left to right as it packs, its label "Packing · 40 %". The sheet stays open; dragging it down cancels.
2. Done: the iOS share sheet opens on the file (AirDrop to the Mac, Files, Mail). The file also stays in Files › SAND › exports.
3. Back on You, the row reads "Last 31 Oct".

**Failure:** the button returns, and a warning line under it says why: "Not enough free space: needs 60 MB." No dialog.

---

## 8. Loading, empty and first run

- **Loading:** everything on You is local and shows at once. Only the storage size is measured: its value shows "…" and counts in when known.
- **First run** (no strap, no body): the Strap card is the lit "Pair your strap" card; Body says "Add". Nothing else changes, so the page looks the same on day one as on day 100.
- **Both themes:** tokens only. The ring uses `sand`, `warning` and `textTertiary`.

---

## 9. Requests

**App** (`app/lib/screens`): rebuild `you_screen.dart` on `SandPage` with the rows above; restyle `profile_screen.dart`; new `notifications_screen.dart`; the Export and About sheets; `sand://you` routes.

**Platform:**
- Y1. Not needed: App counts `NotifySettings.on` and asks `QuietHours` for tonight's start.
- Y2. Not needed: `SandNotifications.instance.permission()` exists; "Open Settings" is `url_launcher` on `app-settings:`.
- Y3. Export to the share sheet (`share_plus` or a small channel), keeping the file in Files › SAND › exports. Export also needs a progress callback and a way to cancel: `exportDatabase` has neither today.
- Y4. Latest weight from the weight log once it exists ([add-sheet.md](add-sheet.md) W1).
- Y5. How far a download has got ("6 of 14 h"): `Whoop4Link` has only `syncing` today. You's Strap card, the header line ([data-gaps-and-notifications.md](data-gaps-and-notifications.md) §3.1, row 2) and pull to sync ([motion.md](motion.md) §5.9) all show this one figure.
- Y6. A time-to-full estimate while charging: `batteryHoursLeft` is null then, and nothing estimates charging.

**Design** (brief M02): `StrapCard` (the ring, two lines, optional rim and button) into `app/lib/design`, reused on the Strap page's top block. `SandPage` gains a back link and the quieter sky (§3), and `SandGroup` a form without hairlines (§3, Rows): it draws them between rows today.

---

## 10. Decided

**Decided 2026-10-31 by the Lead** (the owner asked the Lead to decide): every recommendation accepted. The owner may change any of them after seeing the mockup.

1. **The avatar on Today: decided, your initial.** One optional letter, set in Body, inside the battery ring; it makes the avatar yours without needing an account. With no letter set the person icon stays, and while charging the bolt shows, as today.
2. **Export: decided, the share sheet straight away.** AirDrop to the Mac is the usual reason to export. The file also stays in Files › SAND › exports.
3. **Your WHOOP export: decided, it stays on You,** last in Your data. It is a file you give SAND, like a setting.
