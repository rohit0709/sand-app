# Your day: the tide (build spec, 2026-11-02)

**Status:** the owner's chosen direction ("now thats what im talking about"; "tide is great"), decided in detail by Design. Nothing in `app/` has changed.
**Prototype:**  (private to the account that published it). Made-up data; the sun and moon are real for Bengaluru on 22 October 2026. It runs inside a stand-in Today with a real scrolling page and eleven kinds of day.
**Replaces:** the land in your-day-surface.md and rounds 4 and 5. What they settled about how a hero fits Today (one sentence, real cards below, catch-up, honest gaps) carries over and is restated here.

## Decision, 10 Nov: the window in a card (read this first)

The owner, 10 Nov, said three things:
- Today "looks completely different than the rest of the app" and is "too much";
- the program card on top goes: "im not even following it";
- after a plain version was tried: "keep the new design just keep it in a card".

**What changed:**
- **The window is a card.** The beach and the verdict on it (`_WindowCard`, `today_screen.dart`) sit on a plain `SandPage` under the normal header, with the shape and shadow of every other card.
  - The scene keeps `Tide`'s geometry. It is shifted so the card starts 96 pt into it and ends at `Tide.windowBottom`.
  - The scene is drawn at the card's width.
  - `TideScene.at(sandTo:)` keeps the sand solid to the card's edge, so no page shows through.
  - The sun, the moon, sliding the day, `ReserveScale` and the horizon that follows the verdict all work as before.
- **One card order all day:**
  1. the window card;
  2. Your day (the moments row);
  3. So far today;
  4. This week;
  5. Tonight.
- **What still changes:**
  - in the evening the window's hero is the bedtime, and the Tonight row drops;
  - an open session puts `LiveSessionCard` first and has no window.
- **What Today no longer shows:**
  - planned sessions and programs: the Next card (also in the no-night state), the missed card, "Tomorrow: …", planned rows in the ledger and on the slide, and planned cost in the sentence. They live on Activity, and Today still feeds their reminders;
  - the after-session Done card and the dinner row.
- **Reserve and Your day, phone B (owner picked it from `today-card-brainstorm.md`, 10 Nov):**
  - Reserve's scale sits on glass across the card's foot (`ReserveGlass`, `sand_parts.dart`): woke, usual band, now dot, a dashed run to bed, and page colours on a frosted strip. Its dot follows the slide. The slim `ReserveScale` is gone from Today.
  - Beside the number the status word is replaced by how it moved since you last looked ("−6 since 08:10", or "−7 since waking"). The sentence already says how it is. Last seen is stored on the phone (`today.seen.*`) and rolled each time Today is opened or the app comes back.
  - Your day is one row of moments (`DayMoments`/`DayStop` in `sand_day_agenda.dart`) inside the `DayAgenda` card: waking, bouts, naps, now, wind down. Tapping a moment slides the window there, and Now returns. A bout to name opens it. The line chart and the vertical ledger are gone from Today; sharing still sends every moment.
  - The why row (Asleep, HRV, Resting HR) is off Today: Sleep shows them, and the sentence says why.
  - Not built: the catch-up animation, where the tide goes out from where you last looked.

## Decision, 3 Nov: one quiet window (superseded in part by 10 Nov)

The owner tried three versions:
- the full-screen beach;
- a stylised "graphite" redraw;
- the scene spread across every tab (camera tilt, last night's sky on Sleep, sand on Activity, frosted lit cards).

They kept the photoreal beach but said the spread "is moving away from being subtle minimal and premium". They approved the quiet window ("yes this is okay"), then asked for it to look prettier, not cheap, and to use the space properly.

**Prototype:**  (version 2). Where this section and the rest of the spec disagree, this section wins.

**Today**
- **The beach is one window behind the top of Today.** Sky, sun, sea and one tide line, fading into the page under the sand.
  - Horizon at 330 pt.
  - Tide line at `342 + Reserve/100 × 98` pt.
  - The fade starts 16 pt below the waterline (clamped to 392–456 pt) and runs 64 pt with an eased curve, so only a short strip of sand shows.
  - The sun's arc is 64 pt high.
- **Toned down:**
  - waves at half height, in sets every 11 s;
  - foam only at the edge, with no lace;
  - the sun 8.5 pt across with a feathered edge and a small bloom;
  - a soft column of light under the sun, with no sparkle;
  - colour at 86 % saturation;
  - exposure 0.74 in dark mode and 0.97 in light.
- **Removed:**
  - sunrise and sunset labels;
  - tide marks;
  - numbers on the sand;
  - the high-tide mark;
  - the hint.
- **Hero:** the same as Sleep, a 72 pt light number with "Reserve" and one line in Reserve cyan beside it ("Your usual, −4 since 14:10"). In the evening it shows "22:00" in the Sleep hue with "in bed by · 7 h 30 m of sleep".
- **Cards:** the standard solid `DashCard`s start at 470 pt, right under the window: Next, today (compact); Load so far | Last night; Tonight; Your body.
- **Sliding the day** is the one gesture. While sliding, the cards dim to 15 % and the session timeline shows at 448 pt.

**Other tabs** keep their current design. Their corner light (`SkyPainter`) takes 35 % of the window's current light, mixed into the tab's hue, so it is warmer at golden hour and cooler at night. There is no tilt, no frosted or lit cards, and no orb tint.

The owner, 2 Nov: the sun moving and the day sliding are "very unique" and stay. The land "looks cool but its not clean its very irregular which makes it not premium looking". Reserve "has to be like so intuitive and so engaging that i open my phone every time to check".

## Built, 3 Nov: the window and sharing your day (in the app)

The owner asked for it to work for real, Today included. What is in the app now:
- **`app/shaders/tide.frag` and `design/sand_tide.dart`.**
  - `TideBeach` draws the window, `TideScene.at` works out the moment, and `TideInk` gives words on the sky ink that follows the scene.
  - Sun and moon come from the phone's last location fix, refreshed once a day when location is already allowed. Without a fix, the time zone stands in.
  - Uniforms are packed in vec4s, because the iOS Simulator binds at most 14.
- **Changed from the decision above:**
  - The sun's arc is 44 pt, not 64 pt, so the sun stays under the words beside the number.
  - The sun's halo is softer.
  - Content starts at 452 pt, not 470 pt.
  - The Reserve line is white on a mid-blue day sky, where cyan is lost.
- **`SandPage(window:, onWindow:)`.** The window replaces the corner sky. The header and the first `onWindow` children sit on it.
- **Today.**
  - The verdict sits on the window, with no level track, because the tide line is the track.
  - Tapping the beach opens Reserve.
  - Your day (the list of activities) stays directly under the window.
- **Sharing your day (`design/sand_day_share.dart`).**
  - A share mark on Your day opens a sheet with the picture: the window at that moment, the date, the number, and every row of the day. Questions show as plain rows.
  - Share hands a PNG to the iOS share sheet.
- **Not done yet:**
  - sliding the day, the ruler and catch-up;
  - mist for gaps;
  - the morning refill on the beach;
  - other tabs' corner light from the window;
  - Gate 0, the fps and battery test on the owner's iPhone.

## 1. The idea

**Your Reserve is the tide.** The top of Today is a beach under the real sky.
- The tide is high when you wake.
- It goes out through the day as Load spends it.
- Overnight, under the moon, it comes back in. This is SAND's one-tank model, and it is what the moon really does to the sea.

You read it in half a second, the way you read a battery. Every time you open the app, the tide goes out from where you last saw it to now. That moment is the reason to open it.

**Why it looks premium:** the geometry is regular.
- One straight horizon that never moves.
- One arc for the sun.
- One tide line.
- Light and colour do the rest.

## 2. The screen

Today, top to bottom, on an iPhone 15 Pro (393 × 852 pt). Every height below is in points from the top of the page, and all of it scrolls together.

| Part | Where | What |
|---|---|---|
| Sky | 0 to 400 | Real colours for the sun's altitude. The status bar, header and verdict sit on it |
| Header | 60 | Date with day picker, sync line, avatar. Unchanged, inked for the sky |
| Sentence | 128 | `SandType.title`, two lines reserved |
| Number | 202 | Reserve, 84 pt light, with three short lines beside it (§5) |
| Horizon | 400 | Fixed. The sun and moon rise from it and set into it |
| Sea | 400 to tide line | Reflects the sky, glitter path under the sun or moon |
| Tide line | 420 to 664 | `420 + Reserve / 100 × 244`. High Reserve brings the water close |
| Sand | tide line to 676 | Wet sand behind each wave, damp sand up to the high-tide mark, dry sand below |
| Fade | 676 to 752 | Sand fades into the page colour. No edge |
| Cards | from 740 | The first card peeks above the tab bar; everything below is unchanged |

The first screen is the beach. The cards are a scroll away, and the peek says so.

**The beach scrolls with the page.** It is not a fixed background, so cards never cover the sea. Pull to sync shows more sky above.

On smaller phones the horizon stays at 47 % of the screen height and the tide range scales with it. This is computed, not yet seen.

## 3. What is drawn

**Sky**
- A two-colour gradient chosen by the sun's altitude, with keys at −18°, −10°, −5°, −1.5°, 2°, 7°, 16°, 35° and 80° (night, deep blue hour, blue hour, sunset, golden, warm, day, high day).
- A haze band along the horizon.
- A three-part glow around the sun, stretched sideways near the horizon.
- A soft darkening behind the text, so white type reads on a bright day.
- At night, a few faint stars far from the horizon only.

**Sun**
- A bright disc, 11 pt, with a slight limb.
- Its x comes from its real hour angle: rise at the left, noon in the middle, set at the right.
- Its y comes from its real altitude, at most 104 pt above the horizon, so it never sits behind the number.
- It sinks behind the horizon at the real sunset minute.

**Moon**
- The real phase and tilt (the existing moon renderer), 10 pt.
- Pale at a third of its strength in daylight.
- Hidden when it would sit on the sun.

**Sea**
- A perspective plane with five wave trains, each faded out where it would shimmer (anti-aliased by distance).
- It reflects the sky, disturbed by the waves; reflection is strongest near the horizon (Fresnel).
- A glitter path sits under the sun: narrow far away, wide near you, sparkling on the wave slopes. The moon gets a fainter one at night.
- Shallow water near the shore shows sand through it.

**Shore**
- The waterline runs up and back every few seconds by 6 pt (10 pt during a session), with a foam edge and two faint lines of lace behind it.
- The wet sand it leaves is darker and mirrors the sky.

**High-tide mark**
- A soft dark line on the sand where the tide stood when you woke.
- The sand between it and the water is damp and darker, the way a real beach looks at falling tide.
- This is how you see how far you have come today without a single label.

**Sand**
- Warm in daylight, grey-violet at night (moonlit sand stays clearly lighter than the night sea, so the tide reads at 2 am).
- Fine grain and faint ripples that get smaller toward the horizon.

**Colour, light and dark mode**
- The beach keeps its real colours in both themes, because the sky is the clock. Dark mode lowers the exposure to 84 %.
- The only theme difference is the page colour the sand fades into (`#E6E8EA` light, `#08090A` dark).
- A night beach fading into a light page was checked and reads like a photograph's edge.
- Ink on the beach follows the beach, not the theme: white on deep skies, near-black on bright ones, with a soft shadow. The sleep hue on the sky is the dark-theme lilac on night skies.

Everything is drawn by one fragment shader, plus the moon sprite. There are no images.

### Refinements (owner asked to refine the look first, 2 Nov)

These are in the prototype:
- **Waves come in sets.** A swash cycle runs every 7.5 s.
  - A thin breaking crest, with a darker trough behind it, rolls toward the beach.
  - The water runs up the sand, varying from wave to wave.
  - It slides back, leaving patchy foam.
  - The waterline's shape comes from noise, not sine waves, so it never looks drawn.
- **Shallows** turn turquoise by day within about 80 pt of the shore, with sand showing through right at the edge. At night they stay the sea's colour.
- **Foam** is a ragged band of varying width with a bubble texture, not a line.
- **Wet sand** catches a streak of the sun's reflection under the sun.
- **The high-tide mark** is the soft edge where damp sand meets dry, with a few fine specks along it. The earlier drawn line read as a seam.
- **Sand** has broad, gentle changes of tone, smaller ripples toward the horizon and a faint warm sheen beneath the sun.
- **The moon** shows only after sunset. A grey disc in a daylight sky read as a smudge.
- **Afterglow:** for about an hour after sunset and before sunrise, a warm band glows low on the horizon where the sun went down or will come up, and the sea reflects it.
- **The prototype's phone chrome** (status bar, tab glyphs with the orb for Today) is closer to the real app, so the beach is judged in context. The real app keeps its own `SandTabBar`.

### Full screen, brand and info (owner, 2 Nov: "utilize all the space… beautiful/soothing/energizing… give me info")

These are in the prototype (version 3) and replace the matching numbers above:
- **The beach fills the first screen.**
  - Horizon at 360 pt.
  - Tide line at `376 + Reserve/100 × 192` pt.
  - The sand runs down behind the tab bar.
  - The fade into the page starts at 872 pt, so the cards begin just below the fold.
  - The sun's arc is 86 pt high.
- **Brand.**
  - The sand is silver-white, a neutral grain from `#E9E5DD` at midday to `#BFAE9F` at sunrise; it is the material from `brand.md`, not a tan.
  - The shallows lean toward Reserve cyan, so Reserve is the one colour on the beach.
- **The hero** is 88 pt and has three lines beside it: what it is ("Reserve now"), the status word, and the change in Reserve cyan ("−6 since 14:10").
  - Cyan is `#0B6F94` on bright skies and `#8FE3FF` on dark ones.
  - Strap off reads "About" with "Strap was off 10:00 to 13:00".
  - Not synced reads "Pull down to sync".
  - While sliding, the line shows the difference from now ("−5 from now").
- **Sun times** sit at the two ends of the horizon: "Sunrise 06:11", "Sunset 17:57".
  - They use the horizon's ink.
  - Each one hides while the sun is passing behind it.
- **Tide marks** sit on the left edge at their real heights:
  - "84 at waking", the high-tide mark;
  - "about 39 by bed" by day, or "about 80 by morning" after bed.
  - A mark takes the sea's ink above the waterline and the sand's ink below it.
  - A mark hides when it is within 16–18 pt of the waterline, and in the first week and on past days.
- **Today's numbers are written on the sand**: three columns of a small label, a 21 pt value and a sub-line, pressed into the sand with a 1 px highlight.
  - Day: Load so far · Last night · Next session (or In bed by 22:00).
  - Evening: Load · Wind down 21:30 · In bed by.
  - Late: Load · Last night · Sleep now.
  - First week: Load · Last night · Night 3.
  - Past day: Load · Last night · Sessions.
  - The numbers fade out while sliding, and the ruler takes their place.

## 4. Touch

| Gesture | Where | Result |
|---|---|---|
| Drag up or down | Anywhere | Scrolls. Always |
| Pull down at the top | Anywhere | Syncs (`SandPull`), as today |
| Drag sideways, or press 0.26 s | Sea or sand | Slide through time |
| Tap | Sea or sand | The day in order (§7) |
| Tap | Number | The Reserve Reading (evening: Tonight) |
| Tap | During a catch-up | Skips it to now |

**Sliding**
- It is relative, not absolute: 1 pt of finger is 2.1 minutes. At midday that moves the sun exactly with your finger.
- It reaches back to last night's bedtime (watch the tide come in) and forward to tomorrow's waking.
- A flick carries on gently, about 75 minutes at most.
- Let go and it waits 1.1 s, so you can read it, then glides back to now in 0.5 to 1.4 s.
- While sliding:
  - the sentence becomes the moment ("Run, 07:15 to 07:52. 9 pts.", "Sunset, 17:57.", "Asleep. The tide comes back in.");
  - the number follows the tide;
  - the label reads "Reserve at 12:20", and "forecast" ahead of now;
  - a small time tag rides above the sun or moon;
  - the high-tide mark gets its label ("84 at 06:50");
  - a ruler appears on the sand at 694: sleep bands at each end, a capsule for each session with its name, planned ones hollow, a tick at now, a dot at the moment.
- Everything that changes is at the top of the screen or on the sand below the thumb, never under it.
- Haptics: `Feel.choose` at the start and end of each session, at now, and at sunrise and sunset. Not in the prototype.

**Discovery:** "Slide along the water to move through your day" sits on the sand at 712 until the first slide, then never again.

## 5. The words beside the number

| State | Line 1 | Line 2 |
|---|---|---|
| Ordinary, after a catch-up | Reserve now | −6 since 14:10 |
| Nothing changed since last look | Reserve now | Your usual (the status word) |
| First open of the morning | Reserve now | +43 overnight |
| Strap off earlier | Reserve now | about, strap was off |
| Not synced | Reserve at 10:40 | Not synced yet |
| Past day | Reserve at day end | Your usual |
| Sliding | Reserve at 12:20 | forecast, about, or nothing |
| Evening | in bed by (number is 22:00 in sleep hue) | 7 h 30 m of sleep |

Line 2 stays empty while a catch-up runs, and the delta appears when it lands. The delta is measured from what you last saw, not from the last sync.

## 6. Motion

**Catch-up**
- The tide goes out, and the sun moves, from the last minute you saw to now.
- Length: `clamp(0.7 + gap / 600 × 0.9, 0.7, 1.6)` s, eased in and out, with the number counting.
- Plays on: opening Today; a sync that brings data; a return after 30 minutes or more.
- Skipped: under 10 minutes of change, and under Reduce Motion.

**The morning open is the Overnight refill.** The first open after waking plays last night: the moon crosses, the tide comes in from bedtime's level, the sun rises, and the number counts up. It lasts 2.6 s and ends on "+43 overnight". It replaces the separate refill screen in `screens/opening.dart` with the same story told on this beach, so there is one ceremony, not two (§11).

**Sync:** when an unsynced stretch arrives, the mist over the sea lifts and the tide goes out to now.

**Idle**
- Waves, foam and glitter move slowly while the beach is on screen.
- They stop when it scrolls away, the app is in the background, Low Power Mode is on, or Reduce Motion is on (then the sea is still and every change is instant).
- This is the one deliberate loop on Today, and §10 has its cost gate.

**Durations** come from new `Motion` tokens (`tideCatchUp`, `tideRefill`, `tideReturn`); screens set none.

## 7. The day in order

Tap the beach.
- A sheet rises over Today (`showSandSheetRoute`). Its header is the date and the day's story ("Run, then Walk so far.").
- Its rows are the existing Chapters rows, each with the tide it moved:
  - Up +43 (lilac);
  - Run −9, Walk −2 (Reserve cyan);
  - Sunset, quietly;
  - Now with the Reserve;
  - BJJ −14, Wind down and In bed, dimmed as planned.
- Strap off and Not synced yet are rows of their own.
- Rows open their Readings as today.

The rotating turn in the surface spec is dropped: a beach does not turn on its side, and a sheet is the app's own pattern.

## 8. Every kind of day

All of these are in the prototype.

| Day | Sky and sea | Hero |
|---|---|---|
| Ordinary | Real sky, tide at Reserve | Sentence, number, delta |
| Morning, first open | Night to sunrise, tide coming in | Counts up, "+43 overnight" |
| Busy | Tide far out, wide beach | "Low for you", −19 since 15:30 |
| Quiet | Tide barely moved | Status word |
| Strap off | Mist over the sea only while sliding through the gap | "about, strap was off" |
| Not synced | Mist over the whole sea; tide held at the last known level | "Reserve at 10:40, Not synced yet" |
| First week | Tide fixed mid-beach, no high-tide mark, no number | Sentence, "Reserve starts in 4 nights", seven dots |
| In a session | Bigger swash; glass session card on the sky in place of the verdict | Reserve in the card |
| Evening | Dusk or moon | 22:00 in sleep hue |
| Up late | Moon, low tide | Sentence only; `TonightCard.late` below |
| Past day | That day's night, tide at day end | "Reserve at day end" |

**Gaps:**
- The tide is never drawn at zero for a gap and never moved by a guess.
- Uncertainty is mist over the sea, which reads as "can't see clearly" without a word.
- A day with no data at all shows the beach with no tide line or number, with `SandOrb(line: true)` on the sand. Not in the prototype.

## 9. Fit with the rest of SAND

- **Cards:** stay exactly as they are below the beach ("a tab is cards" holds). The Next card peeks above the tab bar.
- **Tab bar:** glass over the sand, unchanged.
- **Reserve colour:** stays cyan everywhere else. The tide never shows that colour; it shows the sea.
- **Wording:** "tide" never appears in the interface. Names stay Load, Reserve and Overnight refill. The metaphor is only drawn.
- **Other tabs:** keep their own skies. Today's `SandPage` sky is replaced by the beach.

## 10. How to build it

**One painter.**
- `TideBeach` in `design/sand_tide.dart`: one `CustomPainter` with `tide.frag`, inside a `RepaintBoundary`, as the first child in Today's list.
- It is 1060 pt tall, starting 240 pt above the top, so pull to sync shows sky.
- The moon sprite is drawn once per phase into a `Picture` and reused.

**Uniforms only.** Horizon, tide line, high-tide mark, sun and moon positions, palette (five colours), mist, swash, wave energy, exposure, page colour, time.
- No textures and no data upload, which is simpler than the land, which needed packed height images.
- Astronomy comes from `metrics sky.dart` (`SkyAlmanac`).

**Data.**
- Reserve at any minute: `reserveAtTime` and `ReservePoint` history, plus `forecastLine` ahead.
- The overnight curve comes from the night's refill points.
- Last-seen minute: one stored value per day.
- No schema change.

**Reuse:** `VerdictBlock` (with the beach inks), `SandPull`, `PeriodHeader`, `TonightCard.late`, `ChapterRow`, `showSandSheetRoute`, `Feel`, `Motion.still`, `SandCountText`, the moon renderer.

**Replace:** `SkyDayCard`, `sky.frag`, `land.frag` and the refill screen's visual in `opening.dart` (its logic stays).

**Performance is the risk.** It is a full-width shader animating while visible.
- **Gate 0, before anything else:** `tide.frag` in `spikes/your-day-sky` on the owner's iPhone 14 Pro, release build. It must hold 60 fps idle and while sliding for 60 s, cost under 5 % battery in 10 minutes on screen, and show no thermal drop.
- If it fails:
  - first, render at 0.75 scale;
  - then idle at 30 fps;
  - last, freeze the waves at rest and animate only when touched or catching up.

**Build order.**
- Each step leaves the app working.
- Steps 0 and 1 and the Motion tokens are Opus or Design work, because they change the design system.
- The owner holds a build after steps 1 and 3.

| Step | Owner | Work |
|---|---|---|
| 0 | Opus | The gate above |
| 1 | Design | `TideBeach` static, both themes, every row of §8, in the design preview with `sample` |
| 2 | App | Today layout: beach in, `SkyDayCard` out, inks, cards unchanged |
| 3 | App + Design | Sliding, ruler, words, haptics |
| 4 | App | Catch-up, last-seen minute, sync mist |
| 5 | App + Design | Morning refill on the beach |
| 6 | App | Day sheet, gaps, access, then a walk on the phone |

## 11. Earlier decisions this changes

| Was | Now | Why |
|---|---|---|
| Land of dunes for sessions | A tide for Reserve; sessions on the ruler and in the day sheet | The owner: irregular, not premium |
| Turn into Chapters | A sheet | A beach does not turn; the sheet is the app's own pattern |
| Overnight refill is its own screen | It plays on the beach | One morning ceremony |
| No idle animation on Today | Slow sea while visible | A still sea looks dead; gated by §10 |
| Light mode never shows a dark page | The beach shows the real sky in both themes; only the page below follows the theme | The sky is the clock |
| No stars | A few, at night only | They are far from the type |
| 0 to 100 track under the number | Still gone | The tide is the track |

## 12. Accessibility

- **VoiceOver:** the beach reads "Reserve 59, down 6 since 14:10. Your usual." It is one adjustable element; swiping up or down steps through the day's events, reading each moment. Double tap opens the day sheet.
- **Reduce Motion:** still sea, instant catch-up and return, no refill play.
- **Increase Contrast:** a stronger text darkening on the sky and a solid tide line.
- **Large text:** the sentence may take three lines; the horizon moves down to keep 24 pt clear below the number.

## 13. Not checked

- **Nothing has run on a phone.** Frame rate, battery and heat are unknown, which is why gate 0 comes first. The prototype ran smoothly in a desktop browser, which says little.
- **Touch** was tested with synthetic pointer events and one mouse drag. A real slide, flick and press were not felt, and haptics are not in the prototype.
- **Seen in the prototype, dark and light:** ordinary, morning (mid-refill and end), busy, strap off, not synced and its sync, first week, live, evening, late, past, the day sheet, scrolled cards, sliding with ruler and labels. Quiet was not looked at closely, and not every state was seen in both themes.
- **Not built:** no-data day, haptics, VoiceOver, Increase Contrast, large text, small phones.
- **The moon at the edge of the sun** is hidden by a distance rule; a real eclipse-like overlap was not checked over a whole month.
- **Contrast** of text over the brightest skies was judged by eye with the darkening on, not measured.
- **The published page** was not opened, because it needs a claude.ai sign-in here; the same build was checked locally.

## 14. Built on Today (Lead, 3 Nov)

Merged from `claude/your-day-window-design-d662bc` with the Today polish (`claude/today-tab-polish-436cca`). Changes against the plan above:
- **Sun and moon keep off the words.** `TideScene.at(avoid:)` fades the sun's and the moon's disc (glow stays) within 26 pt above to 44 pt below whatever sits under the verdict: the scale's bar, or the bottom of a button. Today measures it after each frame.
- **The horizon follows the verdict** (`TideScene.at(horizon:)`, 330–372 pt): a three-line sentence never puts the scale on the sea.
- **The day picker folds the verdict away** while the week is open, so the week sits on the sky.
- **Late evening:** the hero is Reserve with its scale (no bedtime marker); the Tonight card and Reserve strip are dropped, since the sentence already says sleep now.
- **The window shows from the first frame;** the skeleton is drawn in the sky's ink.
- **Buttons on the window** (Sync now, Pair your strap) are filled in the sky's ink, so they read on a bright morning.
- Scale labels are full ink with a soft halo on light skies.

Not checked: Increase Contrast and large text on the window; small phones (only the 393 × 852 pt Simulator); a real phone's frame rate.
