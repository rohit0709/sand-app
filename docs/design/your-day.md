# Your day: directions (proposal, 2026-11-01)

**Status:** Built on 1 Nov, then replaced on Today by [your-day-tide.md](your-day-tide.md). The sky card (`SkyDayCard`) and Chapters code were removed on 11 Nov as unused; the sun and moon (`metrics` `sky.dart`) remain. Kept as the record of how the window was chosen.
**Prototype (round 3):** . A working card with the real sun, moon and stars: pick a day, place and date, drag across the card. It has seven hard days, Chapters and the card on Today.
**Mockup (rounds 1 and 2):** . Page "Round 2: the story" has D, E and F in dark and light at 08:30, 15:00 and 21:10, and E on the full Today page. Page "Round 1" has today's card, A, B and C. All data is made up. Both links are private to the account that published them until shared.

The owner, 1 Nov: "i want to improve the your day thing also i feel it can also be improved can you run a design session for it".

## Round 3: the real sky (recommended)

The owner on E · Dunes: "i actually like where this is going but we need to do this right. can you make it so that the orb shows the actual sun/moon position according to time and location. and it turns into the sun and moon accordingly. like we can do so much with this idea."

**The idea: the sky is real, the land is yours.** The card is a window. Everything above the land is true for this place and this minute. Everything on the land is the person's day. The two share one axis and never mix: the sky says nothing about health, and a bad day does not get a gloomy sky.

### The axis
The hard problem is that the card's left-to-right axis is time, while a real sky is positions. They are the same thing if the axis is read as **hour angle**: how far a body is from the meridian. The sky turns at a fixed rate, so left is east, the middle is where the sun crosses the meridian, right is west, and clock time runs across it.
- The sky keeps one wide window, about 05:00 to 23:00, stretched only to hold the day or the sun. The person's day sits inside it, from waking to bed, and the land outside that is dim. A window of waking to bed was tried first and failed: a full moon rises east of the waking edge, so it slid in from the side instead of rising.
- The sun always stands exactly over Now. Its height is its true altitude, on a fixed scale of 1.85 pt per degree.
- The moon and stars sit at their own hour angle, so they are not tied to Now. A first-quarter moon is mid-card at sunset, and a full moon is at the left edge as it rises. That is where they really are.
- By day the orb is Now, as in round 2. At night Now is a small point on the crest.
- Time still runs left to right in the southern hemisphere, where the real sun moves the other way. The moon is mirrored to match, so its lit side faces the card's sun.

### What is drawn
- **Sun:** white and small overhead, warm and larger near the horizon. It goes behind the far ridge at the true sunset minute, and behind a dune if one is in the way.
- **Sun's path:** today's real altitude curve, dotted. Its height is the season: about 15° in London in December, 62° in June. It fades out at dusk so it never competes with the stars.
- **Moon:** real position, phase and tilt, with the maria turned to match and faint earthshine on a crescent's dark side. By day it is pale and only its lit part is drawn. When it is below the horizon it is not drawn at all.
- **Stars:** the 54 brightest, at true positions, appearing through nautical twilight and washed out by a bright moon. They do not twinkle: `SandBreathe` is the one loop.
- **Sky:** set only by the sun's altitude, through civil, nautical and astronomical twilight. By day it stays almost Graphite, so colour is earned at dawn and dusk. A blue daytime sky was tried and looked like a weather app. A warm glow sits at the sun's real place on the horizon, and a faint pink band sits opposite it around sunset (the Earth's shadow rising).
- **Land:** shaded by the real light. It is lit from the east in the morning, from above at noon and from the west in the evening, and cast shadows lengthen as the sun drops. After dark a full moon lights the dune faces and a new moon leaves them almost black.
- **Dunes grow when the session happens,** not before. A planned session is a faint ghost of its dune, with no line, so the sun's path is the only dotted line on the card. Gaps stay hatched at full strength, and the sky carries on above them.
- **Words:** the line under the headline gains one sky fact: "2 h 50 m of daylight left", "Full moon, 100 % lit", "Sunrise at 06:13". Before sunrise the headline becomes "Up at 06:50, before the sun."

### What it opens up
1. **Drag the day back:** touch the dunes and the sky rewinds; the sentence follows, with a soft tick at each event. In the prototype now, without the ticks.
2. **A sunrise on the first open of the day:** the sky runs quickly from waking to now, once, under `SandDrawIn` rules. Reduce Motion skips it. Not in the prototype.
3. **One sky across SAND:** Sleep's last night card uses the same moon and stars, with the stages as the land.
4. **Widgets and the Lock Screen:** a small widget can show the sun's place on today's arc.
5. **Past days and travel:** yesterday keeps yesterday's moon, and a trip shows as a different sky.

### Rules
- It shows where the sun is, not the weather. With no network the sky is always clear, and it never claims to know about clouds. WeatherKit could be added later, but it would need the network.
- The horizon is flat. Hills and buildings are not modelled, so a real sunset can look earlier than the card's.
- No health claim is attached to the sky. Sunlight timing advice would need Science first.

### Location
No new permission is needed. `PhonePlaces.current()` (`devices/phone_places.dart`) already gives one fix, under the permission the app holds for Places.
- Round the fix to 0.1° (about 11 km), which moves sunrise by under a minute. Refresh when the phone's time zone changes or a visit ends. Keep it on the phone; it needs no new table.
- With no location permission, use the time zone's main city from a small built-in table. Times will be a few minutes out, which is enough for this card. Asking for location just for a picture would be wrong, so it never prompts.
- The `NSLocationWhenInUseUsageDescription` text talks only about gyms and places, so it needs a line about the sky.

### Checked
The astronomy in the prototype was compared with PyEphem, at sea level with no atmosphere model:
- 280 positions over five places and seven dates in 2026–27: sun altitude within 0.01°, moon altitude within 0.17°, moon lit fraction within 0.15 %.
- 28 sunrises within 0.02 min. The 2026-08-12 solar eclipse puts the sun and moon 0.83° apart, and the 2026-03-03 lunar eclipse gives 100 % lit. The next full and new moons match the published dates (24 and 9 Nov).
- The moon's bright limb faces the sun in 80 of 80 cases.
- Formulas: sun from NOAA/Meeus, moon from the Astronomical Almanac's low-precision series.
- The page ran in the app's browser: drag, slider, Play, no sideways scroll at 375 and 320 pt, about 10 ms to draw a frame at 2x on this Mac.

### Not checked
- **Nothing has run on a phone.** The prototype is JavaScript in a browser. Flutter would need a fragment shader for the land, and its frame time on an iPhone is unknown.
- The star positions were typed from memory of the catalogue and not compared with a reference. They look right, but must be checked against a catalogue before shipping. The maria are placed by eye.
- Moonrise and moonset times were not compared directly, only moon altitude.
- The midnight sun was not looked at. Polar night was, at Tromsø.
- The drag, sun and moon were only seen on a Mac screen. Light mode in daylight, on a real phone, is the case to judge.

### Requests
- **Science / Opus:** a pure Dart sun and moon module with tests against reference tables. It is a new method, though not a health metric, so it needs an Opus session. The star table needs checking at the same time.
- **App:** the location rounding and time-zone fallback above, and the usage text.
- **Platform:** how widgets draw this. WidgetKit cannot run Flutter's painter, so it means pre-rendered images or a separate SwiftUI drawing.

### Decisions for the owner
1. **Is this the card?** Yes: the owner said "plan the build". F · Chapters goes behind it.
2. **Night in light mode.** Recommended: the card goes dark at night in both themes, because it is a window. The alternative is a pale night sky, which loses the moon's glow. This is a dark card on a light page after sunset.
3. **Colour in the sky.** Graphite keeps colour for meaning; a real sky is blue and orange. Recommended: allow it, as an exception for this one window, alongside round 2's exception to "charts never take the theme" and "the horizon is never a chart".
4. **Location.** Recommended: use the existing location permission where it is granted, and the time zone otherwise.
5. **The question.** Recommended: one slim bar under the sky, Yes or Other, shown only while something is unanswered. This settles decision 4 of round 2.

## Stress test

The owner, 1 Nov: "think about all the gaps we have an idea but we need to execute this perfectly for it to feel amazing. and most importantly does it look polished and premium and clean".

The prototype was rebuilt so that dunes, words and labels come from an event list, then pushed through seven days: Ordinary, Too much (8 events, 37 pts), Back to back, Nothing, Strap off (7 h 40 m), Late night (bed 02:10) and Night shift.

| Question | What happened | Answer now |
|---|---|---|
| Too many things in a day? | Stacked dunes grew out of the sky | Dunes join by a soft maximum and height saturates, so four sessions form one clean ridge |
| Readable with many activities? | Labels collided, and Lift lost its name beside BJJ | At most three names, biggest first, nudged apart. The rest go to Chapters |
| Orange on grey land? | Hard to read by day | The land fades to a quiet base where words sit. Load is 9.2:1 dark, about 4.5:1 light |
| Text over the sky? | 2.4:1 in light mode at twilight | Ink is chosen from the real sky colour with a 4.5:1 floor |
| Long sentences? | 2,724 combinations checked, one overflow, one false claim ("before the sun" at 15:30) | Fixed. The headline and line always fit on one line at standard text size |
| Sun rising and setting? | It vanished about 6 minutes early behind an uneven ridge | The far ridge sits on the horizon line, the sun flattens and deepens, and the crests catch its light |
| Moon rising? | It slid in from the left edge | Wide sky window. It now rises from the ridge, except far north in winter (see gaps) |
| Too cluttered? | Three dotted lines crossed | One dotted line. The planned dune became a ghost |
| Too heavy on Today? | The question made the card 460 pt tall | A one-row bar, 52 pt. The rest of the card is 352 pt |
| Large text? | A wrapped line reached the sun near the zenith | The sky grows with the text and never shares space with it |

**Is it premium and clean?** On screen in a browser: dark day, dusk and night, yes. The neutral sky is what got it there. Heavy days and empty days both look intentional. Three things are not proven:
- **Light mode in daylight is the weakest state.** On a quiet day the land nearly dissolves into the sky. It is clean, but it has little presence.
- **Motion has not been felt.** Frames were judged in strips; a phone in the hand is a different test. See the build plan's first gate.
- **Nothing has been seen on an iPhone**, next to the real tab bar and glass.

### What goes where
| On the card | In Chapters |
|---|---|
| One sentence: the kind of day | Every event in order, with its time |
| One line: the next thing and one sky fact | Duration and points for each session |
| The shape of the day as dunes | The biggest session opened up, with its heart rate (F, not yet in the prototype) |
| Up to three names | Small things merged: "2 walks and a nap" |
| Now, waking and bed times | Sunrise and sunset as quiet markers in the list |
| One unanswered question | Every other unanswered question |
| Strap off as a hatched stretch | Strap off with its length, "not counted" |
| No points and no durations | The Load total |

Test for any new idea: if it needs a number or a second line, it goes in Chapters.

### Gaps, as closed
- **Land not synced yet:** past the strap's last minute (over 30 min ago) the land stays in shape, hatched inside its crest, labelled "Not synced yet". Now stays a point at the true time. Chapters has the same row.
- **When the card turns over:** it stays on the day in progress until a new waking, so 01:00 is still today, and the sky stays live. The first-open run is keyed to that day, not the calendar.
- **No bed yet:** before the plan has a real bedtime (it can only say "an hour from now" early on) the card and Chapters leave the bed out rather than guess.
- **No night recorded:** the card shows with a bare land and "No night recorded." It opens nothing, because there is no day to tell. Land from first data stays open: `DayToday` has the data, but no `SkyBout`s are built from it yet.
- **A session in progress:** the dune grows and the headline says "Lift is under way." The live session card still comes first, so here Your day sits below it.
- **A planned session that never happens:** its ghost goes when its time passes (the Next card already handles a missed session). Chapters keeps it after now, marked "later", until bed.
- **Past days:** open at bedtime with that day's sky, and dragging works.
- **Travel:** the card uses the zone the phone is in now, and events convert to it.
- **Two skies on Today:** kept. The header sky is faint and sits above the words; the card is the only sky you read.
- **Moon far north in winter** (accepted): in London a full moon can rise just past the left edge and enter about 45 minutes later. Widening the window further costs ever more squash at the edges.
- **Load height:** Science should still confirm the saturating curve. The card never shows a value, and Chapters has the numbers.
- **Accessibility:** VoiceOver reads the sentence and the sky line, and says the card opens the day. Reduce Motion gets no run and no spring. Increase Contrast drops every faded word. Text in the card stops growing at 1.35 times; past 1.25 the card grows to 392 pt.
- **Battery:** a scene is worked out only when the day or the minute changes. No timer runs. Frame rate on the phone is not measured: the real app has no meter.

## Build plan

The sun moves about 0.3 pt a minute, so nobody watches it move live. The sky is only seen moving on the first open of the day and under a finger, which makes those two moments the product.

Each phase ends in a gate. Nothing merges to main except through the Lead. Screens stay as they are until phase 5.

| # | Phase | Team | Depends on | Gate |
|---|---|---|---|---|
| 0 | **Spike on a phone.** The land and sky as a fragment shader in a separate spike app, with drag, from fixed data. SAND has no shaders yet, so phase 4 adds them to `pubspec.yaml` | Design (Opus) | none | 60 fps while dragging on the owner's iPhone, and the owner says it feels right in the hand. If the shader fails, fall back to a cached image per change |
| 1 | **Sky module.** Pure Dart sun, moon, stars and rise and set events, plus the Load height curve | Science (Opus) | none | Tests against PyEphem tables; star table checked against a catalogue |
| 2 | **Place.** Rounded location, refresh rule, time-zone table, usage text | App | none | Works with permission denied, offline and after a time-zone change |
| 3 | **The day's story.** A pure model from `TankToday`: events, headline grammar, sky line, up to three labels, ghost, gaps, turnover | App (Opus for the rules) | 1 | Tests for all seven days and every gap marked phase 3 |
| 4 | **The card.** `design/sand_sky_card.dart`, tokens, both themes, large text, the gallery | Design (Opus) | 0, 1 | Simulator walk at each sky state; light daytime reworked until the owner accepts it |
| 5 | **Today and Chapters.** Replace `_YourDay`, add the question bar, Chapters page, past days, live session | App | 3, 4 | The `sample` dataset in the Simulator; no regressions in `tools/check.sh` |
| 6 | **Motion.** First-open sunrise, drag with haptic ticks, words changing, Reduce Motion, all through `Motion` and `Feel` | Design | 4, 5 | Owner review on a phone in dark, light and at dusk |
| 7 | **Install and live with it.** One release build, a few real days on both phones | Lead | 6 | Owner sign-off after real days, including one heavy day and one sunset |

Phases 0, 1 and 2 can run at the same time. Later work, outside this plan: Sleep's night card, widgets, Lock Screen.

### Phase 0 spike

Built as `spikes/your-day-sky` (removed 1 Nov once the card was in the app; it is in git history), a separate app called Sand Sky with its own bundle id (`dev.trainingos.sandSky`), not in `main_preview`: `main_preview` shares SAND's bundle id, so putting it on a phone would replace the real app. Sand Sky has no strap, no database and no personal data, and it is on the owner's iPhone 14 Pro beside SAND.

- **How it is built:** `sky.frag`, `land.frag` and `moon.frag`, plus Canvas for stars, the sun, crests, marks and labels. Dart works out heights and shadows at 722 samples and sends them as a one-row texture. The painter draws a scene only with that scene's own texture, so the land, crests and sun cannot be a frame apart.
- **Learned:** `FlutterFragCoord` gives card-local coordinates here, so the card does not need to know where it sits on screen; that was seen at one position on the Simulator and must be checked again inside a scrolling tab in phase 4.
- **Checked on the Simulator (iPhone 16 Pro, debug):** dark and light, day, dusk and night, the busiest day, strap off, the drag and its return. The Dart astronomy matches `astro.js` to four decimals at four test moments. Scene work in Dart takes 0.3 to 0.9 ms. Simulator timings say nothing about a phone.
- **The gate is still open:** the release build is installed on the phone, but the timed sweep has not run there and nobody has held it. Frame rate, Replay and the haptic ticks are unmeasured on hardware.
- **Seen and left for phase 4 or 6:** the ghost dune has a hard left edge at now, the sub line jumps when the headline changes from two lines to one, and a low sun is hidden behind a tall dune at now.

### Built into SAND

On this branch, not on main: the owner asked to test the whole feature at once, so phases 1 to 6 went in together. After the spike the owner found the sun and moon unnatural and the sun hard to recognise in dark mode, and proposed the moving land. This replaces the axis in round 3.

- **Sky:** centred on solar noon. X is hour angle, so every body rises and sets symmetrically and the whole sky turns as one. The sun no longer stands over now.
- **Slide:** now is fixed at the middle of the card, at 0.5 pt a minute, and the land slides under it. Dragging pulls the land under the finger; letting go returns to now. Sessions from early in the day slide off by evening; the headline still counts them.
- **Sun:** always warm, with a wider glow. Day in dark mode is a deep blue, so day and night differ at a glance.
- **On Today:** the card comes straight after the hero and is 312 pt tall, so it and the question bar show above the tab bar on a 393×852 phone. By day, Asleep, HRV and Resting HR and then Next move under it; in the evening, the Reserve strip stays above it. After a session and during one, that session's card stays first, so Your day sits lower.
- **Land:** warm sand, and always a swell, so a quiet morning is still dunes.
- **Words:** while the sky runs to now the words already say now. Under the finger they change at once, with no fade.
- **Where the code is:** `metrics` `sky.dart` (with tests against PyEphem), `data/your_day.dart`, `data/day_chapters.dart`, `design/sand_sky_card.dart`, `design/sand_chapters.dart`, `screens/day_chapters.dart`, `app/shaders/`.
- **Defaults taken for the open decisions:** night in light mode goes dark; colour is allowed in the sky; rough location from what SAND may already read, never a new prompt, with the time zone as the fallback; the question is a slim bar under the land.
- **Checked:** all 54 stars match the Hipparcos catalogue in PyEphem by position and brightness. Planned dunes use the session's usual cost when SAND knows it.
- **Not done:** frame rate on the phone; land from first data on a day with no night.

### Chapters

Tap the card. One page, one thread of ink from waking to the orb at now, dotted after it.

- **Top:** the card's headline and the date, so the page continues the card's sentence.
- **Feature panel:** the day's biggest session: its name, its time, its points, its heart rate. If SAND is unsure of it, the question sits in the panel and the thread leaves it out.
- **The thread:** every moment in order with its time. Sessions carry weight, a load-coloured dot and a thick thread; a question is an open ring with Yes and Other.
- **Small things:** runs of two or more merge into one quiet line ("A 25 min nap, then a short walk", "2 walks and a nap"). A tap opens them out.
- **Markers:** sunrise and sunset are quiet, a half sun on the thread. Strap off and Not synced yet hatch the thread and give the length.
- **Now:** the orb, with the Load so far. On a past day the same row closes the day.
- **After now:** planned sessions, Wind down and In bed, faded, on a dotted thread. Unset times read "later".
- **Tapping:** Up opens the night, a session opens its Reading, a planned one starts it, and Wind down and In bed go to Sleep.


## Round 2: the story of the day

The owner rejected round 1 ("im not satisfied with the ones youve generatyed so far"). Asked why, they chose: **they don't feel premium**, and the card's job is **the story of the day**, a record of what happened, in order. So §1 to §5 below stand as the critique, but A, B and C are out, and so is their recommendation. The §3 rules still apply.

What changes: the card stops being an instrument. Round 1 drew data on a card; round 2 tells the day in a sentence or a picture with material, depth and light, in the brand's own world (the orb, the dune, the sky).

### E · Dunes (recommended)
The day is a landscape you've crossed. A headline tells it ("A walk, a run and a short nap."), one line below says what's next, and under that the land:
- Silver dunes rise where the day cost something: height is Load, position is the time. The crest has a thin rim of light, and turns Load orange with a soft glow on training.
- The orb crosses a dotted sun path from waking (left) to bed (right), so its place says the time of day before any label is read.
- Behind the orb the land is lit; ahead it's a dotted horizon, with the planned session as a dashed dune.
- A strap-off stretch breaks the land with the hatch and "Strap off". Never a valley.
- The sky glow moves through the day: cyan at dawn, neutral at noon, indigo in the evening.
- A quiet day is a low plain with the orb over it, which still looks like something, where a chart looks broken.

*For:* the most distinctive; the brand's dune and orb become the data; reads at a glance; needs no Reserve. *Against:* it breaks `design-language.md` ("charts never take the theme", "the horizon is never a chart"), so it needs the owner's exception; dunes are for shape, not reading values; a 15-minute walk is a ripple; light mode is the weaker theme and must be judged on a phone; it's the most work to build well, including how the dunes rise in motion.

### F · Chapters
A vertical story on one ink thread that ends at the orb (now). Small things merge into one quiet line ("A 25 min nap, then a short walk"). **One moment a day**, the biggest, gets a feature panel: large name, a heart-rate picture of the session, the question inside it if there is one.

*For:* the most complete story; the session picture is the richest thing on the card; the question sits where it belongs. *Against:* the tallest; still vertical, so it can feel like a smarter version of today's list; needs a rule for what counts as "the" moment.

### D · Written
The day as prose at 24 pt, in Today's voice. Ink stops at now, marked by a small silver orb in the line of text; what's still to come fades. Run and Lift take their hue. A hairline under it shows how far through the day you are.

*For:* the most literal story, and the calmest; pure type; no chart at all. *Against:* four to six lines of reading on a tab meant for glancing; it sits under the hero's own sentence, so two sentences compete; the app must write good sentences for every kind of day, and a clumsy one shows at once.

### Recommendation
**E on the card, F behind it.** Tap a dune or the card, and the Reading tells the day in chapters. The card gives the feeling of the day in a second; the chapters give the full story.

### Decisions for the owner
1. **Direction:** E (with F behind it), F or D?
2. **E only:** allow the exception that lets a chart wear the dune? Without it, E can't exist.
3. **Headline:** a written line on the card, as drawn, or the picture alone?
4. **The question:** inside this card, or its own card under the hero?

The rest of this file is round 1.

## Round 1

**Code today:** `_YourDay` in `app/lib/screens/today_screen.dart:895`, parts in `app/lib/design/sand_day_agenda.dart` (`AgendaRow`, `NowRow`, `AgendaQuestion`, `AgendaMore`, `DayAgenda`). `app/lib/design/day_timeline.dart` holds an older `DayTimeline`.

## 1. What the card is for

Today's other blocks give totals and decisions: the sentence and Reserve (how am I), Next (what to do), So far today (how much), Tonight (when to stop). **Your day is the only block that can show _when_.** Its job is one question: what has my day been, and how much of it is left?

| When | What a person wants here | What the card gives now |
|---|---|---|
| Morning | The shape of the day ahead, how long it is | Woke up, Now, the session Next already showed, the wind down Tonight already shows |
| Midday | What has happened; was that detection right? | A list; the question sits among the rows |
| After a session | What it cost against the rest of the day | A row with a chip; the Done card already said it |
| Evening | How the day went; how long until I stop | Two costliest rows, a fold, and a wind down the Tonight card above it repeats |
| Past day | What that day looked like | The same list, with no end to the day |

## 2. Critique, from the Simulator and the code

**Time, the one thing it owns, is not drawn.**
- Every row is the same height: a 5-minute walk, a 54-minute lift and fifteen empty hours between them all take one step. In the sample at 22:10, Woke up (07:00) and Now (22:10) sit 40 pt apart.
- Nothing shows how much day is left.

**Hierarchy.**
- The heaviest object is the Now capsule, which says the least: a filled pill, on a card where the phone's clock already gives the time.
- Five things per row (time, tile, title, detail, chip) on every row, so nothing leads.
- `Your day` is a section title over a card, but every other block on the tab is a named card. CLAUDE.md says a tab is cards, never a list of rows; this is the last list on Today.

**Meaning.**
- The chips don't add up. A person wakes on 78, sees −0.8 and −3.4 and +41, and is on 57 by the afternoon. Most of a normal day's drain is being awake (`docs/metrics/30` §4), which never appears, so the list implies the wrong cause.
- The two kinds of chip mean different things: +41 is the Overnight refill, −3.4 a cost, both unlabelled.
- Tiny chips for tiny costs make a short walk look like an event.

**Repetition.** The whole lower half repeats a neighbour:
- the planned session is already in Next, directly above;
- wind down is already in Tonight; in evening mode it appears twice on one screen;
- "4.7 pts so far" is the Load card directly below.

**The note.**
- "nothing yet" sits beside a Woke up row, at 17:30 in the sample, with "1.8 pts" of Load on the card below it. "a quiet day" has the same problem. Both describe detection, not the day.
- It isn't right-aligned: `DayAgenda` pairs `Expanded` with `Flexible`, so each takes half the row and the note starts mid-card (`sand_day_agenda.dart:326`).

**Empty states.** A morning card is three rows that hold one fact: you woke up.

**The question, the one thing that needs an answer, is treated as a row.**
- `_keep` folds everything but the two costliest moments, so a cheap question can fold away unanswered (`today_screen.dart:1029`).
- A past day keeps asking, however old.
- "Something else" barely fits its button.

**Gaps don't exist here.** `_YourDay` takes no gaps. Strap off for an hour reads as an hour when nothing happened, which breaks "never draw a gap as zero" in spirit.

**The card disappears when it's needed.** With no night yet, Today hides the whole block, even when the strap has measured the day.

**Smaller:**
- naps read "141 min", not hours and minutes, and carry no refill;
- a note is pinned to the wake time, whenever it was written;
- the fold label reads "Walk, Nap: 4 more";
- dashed icon tiles look like empty form fields.

## 3. What every direction does

1. It stops repeating Next and Tonight as rows, and drops "pts so far".
2. The question leaves the fold: always visible, never hidden by cost, today only. Older days keep the moment, unanswered.
3. Gaps are drawn with the `GapBand` hatch and counted in words ("1 h 10 m not counted").
4. No icon tiles, so this work doesn't touch the `SandIcons` change.
5. "nothing yet" and "a quiet day" go.
6. Wording: Overnight refill, Load, Reserve; a space before every unit.

## 4. The three directions

### A · Day strip (recommended)
One wide card shaped like the others: name, one number, one picture, one status line.
- **The number is time left:** "6 h 50 m to wind down". Nothing else on Today says it. A session turns it into "27 min in session"; a past day into "15 h 30 m awake".
- **The picture is the waking day to scale, woke to in bed, as a fine waveform.** Each column is a few minutes; height is effort, from the per-minute heart rate and Load the app already holds (`DayActivity.minutes`). Rest is a thin line of grain. Training is Load orange, other movement grey, naps indigo. The future is dotted, with the planned session as a faint ghost at its time and the wind-down stretch in indigo. Now is one ink hairline, not a capsule.
- **Moments are named on the picture**, only those that matter ("Run", "Lift"). Touching the strip dims the rest, snaps to a moment with a tick, and turns the number and status into that moment; a tap opens it.
- **The status line** says the thing a total can't: "Most of today's Load came at 12:40", "Lift took 7.2 of 12.5 pts. 1 h 10 m not counted."
- **The list moves behind the card**, as a "Your day" Reading, built like C. One card, one Reading (`dashboard-cards.md` rule 2).

*For:* the same height morning and night, so no fold; every day looks different because it draws what was measured; it needs no Reserve, so it works in the first week and with no night; it's the "day strip" the Today brief already names; it's the app's one distinctive picture that isn't a ring. *Against:* exact numbers need a touch; the question makes the card taller; the Stress card's strip is a cousin, so the two must stay visibly different (waveform against stretches).

### B · Day line
The card is Reserve across the day: solid from waking to now, dotted to bed, the planned session a step in the dots, moments as marks in a lane underneath. It is the "day line" from `design-language.md` and the curve on the widget the owner picked.
- The status line finally explains the drain: "Being awake took 16, activity took 5."
- The gap breaks the line and hatches the band.

*For:* the strongest link to the hero; the only direction whose picture answers "why has Reserve fallen?"; matches the widget. *Against:* on an ordinary day Load barely moves the tank (`docs/metrics/30`: a quiet day costs 1 to 2 points), so **most days are the same gentle slope**: a mock-up flatters it, and a 0.8 walk is invisible. It shows a modelled number where A shows measured ones. It starts with the hero's own number again, it's empty until Reserve exists, and `tabs.md` moved Reserve's chart to the Reserve Reading on purpose.

### C · Statement
Stays a list, rebuilt as a bank statement. No tiles, no chips: time, a thin rail where activities are thick, the moment with its detail inline, and on the right **the running Reserve level** (78, 71, 60, 59, **57**, ~33). Now is a ruled line with the only large number. A foot line covers being awake ("about 2 pts an hour").

*For:* every number readable with no touch; the column adds up; the smallest build; the quietest. *Against:* it's still a list on a tab of cards, so it needs an exception to the rule; it still doesn't draw time; it grows with the day, so it still folds; it's a tidier version of what's there, and the least distinctive.

## 5. Recommendation

**A on the card, C behind it.** The card owns time, so it should draw time, and the waveform is the one option that changes with the day rather than with the model. The statement isn't lost: it's the Reading, where its numbers are welcome. B's explanation ("being awake took 16") belongs in that Reading's foot line and in the Reserve Reading.

Open risk: at real density a 15-minute walk is 5 pt wide. That reads as a mark, not a label, which is why walks go unnamed; a day of many short things must be judged on real data before this is final.

## 6. Decisions for the owner

1. **Direction:** A (with C behind it), B or C?
2. **The number on A:** time to wind down, or no number and a larger strip?
3. **Evening:** keep the same card under the Tonight card, or swap the number to the day's total Load from wind down − 60 min, since Tonight already gives the time?
4. **The question:** inside this card (as drawn), or its own card directly under the hero, since it's the one thing on Today that needs an answer?
5. **How long a question stays:** today only (proposed), or a few days?
6. **The ghost session:** show it on the strip even though Next is directly above? It gives the day its shape; proposed yes.

## 7. Once the owner picks

**Design** (`app/lib/design`, this team): the strip and its parts; `DayAgenda`'s note fix if the old card stays a while; the parts list in CLAUDE.md; `docs/design/redesign-2026-10.md` §5 and `tabs.md`.

**Requests for App:** `_YourDay` to take gaps and bucket `DayActivity.minutes` into columns; show the block when no night exists; the new Reading; question rules; check whether past days carry `minutes`.

**Science:** none for A. B and C's "being awake took N" is wake level − level now − Load; confirm that's a fair sentence given naps and the refill.

**Not checked:** the app's own busy-day card at a live time: the real dataset's newest day has no night, so the card was absent. A past real day was checked instead, and no screenshot of it is kept. Both rounds were rendered in Chrome from the artboards' markup; the live canvas needs a claude.ai sign-in here and has not been opened. No mock-up has been on a phone.
