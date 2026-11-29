# UX plan: one job per tab, one home per number

Status: draft for review, 2026-10-19. This revisits `app-structure.md`, which decided which tabs exist and what sits in them, but not how each screen reads. The result was tabs full of equal-weight metric cards. Nothing is built from this until each tab's wireframe is agreed.

## What is wrong today
- **Lists of what we compute, not answers.** Sleep is four grids of eleven cards. Nothing says what matters this morning.
- **No hierarchy.** Every card has the same weight, so the eye has nowhere to land.
- **Numbers in two places.** Load, steps and calories sit on both Today and Activity. Stress sits on Sleep. Activity shows logged sessions and detected bouts as two lists, so one workout can appear twice.
- **Internal language.** "−3.4", "Room for 1.5 more Load", "Stages, estimate".

The cause is the old principle "every tab is a dashboard of cards". It is replaced below.

## Principles (replacing 1, 2 and 7 of `app-structure.md`)
1. **One job per tab.** Each tab answers one question, and the first screen answers it without scrolling.
2. **Three levels on every screen:**
   - **Answer:** seen in three seconds. One number, sentence or action.
   - **Why:** the few things behind the answer, in plain words.
   - **Detail:** everything else, one tap away in a Reading. Never a wall of cards on the tab itself.
3. **One home per number.** A number lives on exactly one tab. Elsewhere it may appear only as a link to that home, never as a second card.
4. **Answers in words, not codes.** "Your run cost 8 of today's Reserve", not "−8.2".
5. **Tabs change with the day where it helps.** Sleep shows last night in the morning and tonight in the evening; Today updates live.

## The jobs
| Tab | Its question |
|---|---|
| **Today** | How am I, what should I do today, and how is the day going, live? |
| **Sleep** | How did I sleep, and what should I do tonight? |
| **Activity** | What am I doing, and what have I done this week? |
| **Nutrition** | Am I eating for my goal today? |
| **Data** | How am I trending, and why? |

## Every number's home
Level: **A** answer, **W** why, **D** detail (a Reading, one tap away). Everything over weeks or months lives in Data, whatever its daily home.

### Today: how am I, and what should I do, live
| What | Level | Notes |
|---|---|---|
| Reserve now, live | A | The one number of the app |
| Headline: what to do today | A | Train hard, train easy, rest, go to bed early |
| Next planned session, with Start | A | Only when one is due |
| The day as a live timeline | W | Waking, activities, stress stretches, meals, Now, projected bedtime |
| Reserve at bedtime and tomorrow's range | W | |
| Load today | W | Moves here from Activity |
| Stress and calm today | W | Moves here from Sleep: it is how you are now, not how you slept |
| Steps, active minutes, heart rate all day | D | One "Movement" Reading, not three cards |
| Alerts: illness watch, skin temperature flag, strap battery | A when present | Only when something is wrong |

### Sleep: how did I sleep, and what should I do tonight
| What | Level | Notes |
|---|---|---|
| Last night: asleep, in bed, woke at, efficiency | A (morning) | One picture of the night, not four cards |
| Overnight refill | A (morning) | What the night gave Reserve |
| Bedtime tonight and sleep need | A (evening) | Leads from about 6 pm |
| Sleep debt, 7 days | W | |
| What the night says about your body: HRV, resting HR, breathing, HR dip, skin temperature | W | One "Overnight body" block, each line against your normal; flags only what is off |
| Consistency (Sleep Regularity Index) | W | |
| Stages | D | Hidden until the new stager passes its benchmark |
| Naps, every night list | D | |

### Activity: what am I doing, and what have I done this week
| What | Level | Notes |
|---|---|---|
| Planned today with Start, or Start something | A | A live session replaces this while it runs |
| This week: Load per day against usual, planned against done | W | One strip |
| Activities: one feed, logged and detected merged, by day | W | Detected-but-unsure items ask "Was this…?" |
| Each activity's Reading: HR and zones, Load, sport summary | D | |
| Programs and Library | D | Icons in the header, not rows |
| Zones today | D | Inside each activity, not on the tab |

### Nutrition: am I eating for my goal today
| What | Level | Notes |
|---|---|---|
| Calories and protein left today | A | Against the goal (cut, maintain, gain) |
| Meals today | W | |
| Energy balance: in against burned | W | Calories burned live here only |
| Weight, two-week trend | W | |
| Supplements checklist | W | |
| Water, caffeine, alcohol | D | |

### Data: how am I trending, and why
Unchanged from `app-structure.md`: Training, Lifting, Running, BJJ, Swimming, Football, Records, Fitness (VO₂max, long-term resting HR, max HR, HR recovery), Body (sleep, HRV, stress, weight over months), What moves your numbers, Explore, Reports, Export and methods.

## Moves from today's build
- Stress: Sleep → Today.
- Load today, steps, active minutes, HR all day: Activity → Today (Load) and one Movement Reading (the rest).
- Calories burned: Today and Activity → Nutrition only.
- Zones today: Activity tab → inside each activity.
- Activity's two lists → one feed.
- Today's body dashboard (Recovery, Activity, Fitness cards) → gone; each card's number already has a home above.

## How each tab gets designed
1. **Study the best screen for that job.** Sleep: WHOOP, Oura, Eight Sleep, Rise. Activity: Strava, Apple Fitness, Hevy. Today: Bevel, Athlytic, WHOOP. Nutrition: MacroFactor. Note what to borrow and what to avoid.
2. **Low-fidelity wireframe** of the first screen and its Readings, showing answer, why and detail.
3. **Critique and revise** until agreed.
4. **Visual polish** in the Signal design language (`design-language.md`).
5. **Build**, then check it on the phone with real data.

Order: Sleep, Activity, Today, Nutrition, Data.

## Open questions
1. Should Sleep switch automatically between morning (last night) and evening (tonight), or always show both?
2. Does stress belong on Today, as proposed, or does it deserve its own place?
3. Is there one daily "score", or only Reserve? Today Reserve is the single number.
