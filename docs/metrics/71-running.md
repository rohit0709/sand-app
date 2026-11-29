# Spec: runs, walks and rides (v1)

Status: built 2026-10-18; Apple Maps, routes, laps and audio cues added 2026-10-19 (`packages/metrics/lib/src/run.dart`, `route.dart`; app: `app/lib/screens/training/run_screen.dart`, `routes.dart`, `app/lib/design/sand_map.dart`, `app/ios/Runner/SandMap.swift`). Tests: `packages/metrics/test/run_test.dart`, `route_test.dart`, `packages/store/test/routes_test.dart`, `app/test/routes_test.dart`.

## Recording
Phone GPS through `geolocator` at best accuracy, fitness activity type, background updates on (so it records with the screen locked; iOS shows the blue location indicator), no automatic pausing by iOS. One fix a second is kept with time, position, altitude and accuracy.

## Cleaning
- Fixes worse than 25 m accuracy are dropped.
- Moves shorter than max(2 m, half the fix's accuracy) are jitter, not distance.
- Jumps faster than 12 m/s are dropped as GPS errors.
- **Auto-pause:** under 0.5 m/s for 10 s, the clock stops (moving time) and distance does not grow.

## Measures
| Measure | Definition |
|---|---|
| Distance, moving time, pace | over the cleaned track; pace = moving seconds per km |
| Splits | moving time for each kilometre, interpolated at the km mark; heart rate per split from the strap when synced |
| Best efforts | fastest moving time over 400 m, 1 km, 1 mile, 5 km, 10 km, half marathon anywhere in the run (two pointers, scaled to the exact distance); PR against earlier runs |
| Climb | GPS altitude, 5-point median, counted after a 3 m rise (hysteresis). Approximate; the barometer would be better |
| Cadence | phone pedometer steps over the run ÷ moving minutes (phone carried) |
| Aerobic decoupling | Friel's Pa:HR: speed ÷ heart rate, first half against second; under 5 % on a steady run means aerobic endurance is holding (runs of 20 minutes or more with strap heart rate) |
| Auto-lap | a phone and strap buzz each kilometre |
| Manual laps | the Lap button marks distance and moving time; the summary lists each lap (and the stretch after the last) with its pace |
| GPX | GPX 1.1 saved to Files › SAND, for Strava or any app |

## Maps
- **iPhone: Apple Maps.** A MapKit view inside Flutter (`SandMap`, a `UiKitView` backed by `ios/Runner/SandMap.swift`). No key, no setup, no tile server; Apple's attribution is on every map. Muted emphasis so the route stands out, points of interest limited to parks, beaches and stadiums, light or dark following SAND's theme. Apple's own blue dot shows you; following uses MapKit's follow mode, and panning drops it and shows a recentre button.
- **Why not a package:** `apple_maps_flutter` (BSD-2) was checked on 2026-10-19. Its last release is 1.4.0 from January 2025, it still declares Dart `<3.0.0`, and it builds only with CocoaPods, while this app builds with Swift Package Manager alone. A ~250-line MapKit view in the app is smaller than that risk.
- **Elsewhere:** OpenStreetMap standard tiles through `flutter_map` (no key, personal use under the OSM tile policy, credited), darkened in dark mode. Same widget API, so screens do not care which map they get.
- **Colour:** the track is ember (activity hue). The finished route is coloured from slower (dusk) to faster (ember) by the middle 80 % of the run's own paces, in eight shades; neighbouring segments of one shade share one line, so a long run is a few dozen overlays. Tap the summary map to pan and zoom it full screen.

## Routes
- **Plan:** tap the map at each turn; straight segments join the points. Undo, Loop (straight back to the start), Return (the same way back) and Clear. Distance is shown as you go. Save asks for a name.
- **Import GPX:** track points, else route points, else waypoints; the file's `<name>` or the file name. Simplified with Douglas–Peucker at 5 m, length measured on the full file.
- **Save a run as a route** from its summary.
- **Stored** in the `routes` table (schema v9): name, sport, points as JSON `[lat, lon]` pairs, metres, source (drawn or gpx).
- **Follow:** choose a route before Start. It is drawn faint under your track, with start and end dots. *Left* replaces average pace. Progress is the nearest point on the route, searched near where you were (going back over 30 m or jumping ahead over 300 m costs half a metre per metre), so loops and out-and-backs that reuse a street are not confused.
- **Off route:** more than 40 m from the route for 3 fixes in a row: a red banner with the distance, a phone buzz and three strap buzzes (`strapBuzz`), and "Off route" spoken. Back within 25 m: "Back on route". Fixes worse than 25 m accuracy are ignored for this.

## Audio cues
Spoken through the iPhone's speech synthesizer (`AVSpeechSynthesizer`, the system voice in the phone's language), ducking music while it talks; the `audio` background mode lets it speak with the screen locked. On by default, switched by the speaker button on the run screen (saved). Each kilometre: distance, moving time, that kilometre's pace (speed on a ride), and live strap heart rate when connected. Also at start, on each lap, and on leaving or rejoining a route.

## Not yet
Snapping planned routes to roads and paths (MapKit directions could do it, walking or cycling), turn-by-turn prompts, personal segments, same-route comparison, shoe mileage, pace at a fixed heart rate over weeks, upload to Strava's API, the barometer for climb, a Routes entry on the Activity tab (today they are reached from the run screen).
