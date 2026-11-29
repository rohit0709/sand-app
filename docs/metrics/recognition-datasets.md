# Public datasets for the motion model (task 020)

Checked 2026-10-19 for spec 44 ("Training data", part 1). A dataset is used only if its licence allows research or personal use **and** it has a wrist accelerometer. Pipeline and download steps: `docs/metrics/calibration/recognition/download.md`. Results: `docs/metrics/calibration/recognition/results.md`.

| Name | Link | Licence | Sensor and placement | Rate | Classes we can use, mapped to ours | Subjects, hours | Use? |
|---|---|---|---|---|---|---|---|
| PAMAP2 | [UCI 231](https://archive.ics.uci.edu/dataset/231/pamap2+physical+activity+monitoring) | CC BY 4.0 | Colibri IMU on the **dominant wrist** (also chest, ankle); accelerometer ±16 g | 100 Hz | walking, Nordic walking → walking; running → running; cycling → cycling; lying, sitting, standing, TV, computer, driving, chores → other. Stairs and transient (label 0) dropped. Rope jumping → other (not one of our classes). Soccer exists only in the optional protocol, which has no usable windows here | 9 subjects (1 left-handed: mirrored on x), about 3 h as windows (2 690 windows after the still filter) | **Yes** |
| Capture-24 | [Oxford ORA](https://ora.ox.ac.uk/objects/uuid:99d7c092-d865-4a19-b096-cc16440cd001) (DOI 10.5287/bodleian:NGx0JOMP5) | CC BY 4.0 | Axivity AX3 on the **wrist** (side not stated), in g | 100 Hz | Through the dataset's own Willetts group: walking → walking; bicycling → cycling; the "12150 running" label → running; sitting, standing, vehicle, chores, manual work → other. Sleep, generic "sports/gym" and mixed-activity dropped. Only 4 % of `other` windows kept (it is the bulk of free-living data) | 151 subjects, about 2 500 h labelled (about 24 h each) | **Yes** |
| WISDM 2019 (smartwatch) | [UCI 507](https://archive.ics.uci.edu/dataset/507/wisdm+smartphone+and+smartwatch+activity+and+biometrics+dataset) | CC BY 4.0 | LG G Watch on the **dominant hand** (phone data not used), m/s² | 20 Hz, resampled up to 100 Hz | walking → walking; jogging → running; sitting, standing, typing, teeth, eating (soup, chips, pasta, drinking, sandwich), writing, clapping, folding, catch → other. Stairs, kicking, dribbling dropped (kicking is a drill, not a football match) | 51 subjects, 18 activities × 3 min = about 46 h (watch accelerometer) | **Yes** (low rate: 20 Hz has no content above 10 Hz) |
| RecGym | [UCI 1128](https://archive.ics.uci.edu/dataset/1128/recgym:+gym+workouts+recognition+dataset+with+imu+and+capacitive+sensor-7) | CC BY 4.0 | IMU on the **wrist** (also pocket, calf); wrist side not stated | 20 Hz | Would give lifting (arm curl, bench press, leg press, leg curl, squat, adductor), gym_cardio (stairs climber), riding → cycling, running, walking, null → other | 10 subjects × 5 sessions × about 1 h | **Yes in principle, not in v1.** The zip the UCI server returned on 2026-10-19 was corrupt (about 60 MB of zeros, same bytes twice). Retry later (`download.md`); the loader is written but untested, so check column names and units first. This is the only public source for **lifting** and **gym cardio** |
| MM-Fit | [mmfit.github.io](https://mmfit.github.io/) | **None stated** ("Copyright © 2020") | Two TicWatch Pro on wrists (side not stated), plus phone and earbud | watch 100 Hz | gym exercises (squats, push-ups, presses, lunges, rows, sit-ups, curls and others) would map to lifting | not stated, about 800 min | **No.** No licence is given, so we cannot assume use is allowed. Ask the authors (Strömbäck, Huang, Radu) if lifting data is needed |
| Swimming-stroke wrist IMU (Brunner et al., ISWC 2019, [GitHub](https://github.com/brunnergino/swimming-recognition-lap-counting)) | link left | **None stated** in the repo | Smartwatch, wrist side not stated | 30 Hz (resampled by the authors) | freestyle, breaststroke, backstroke, butterfly, turns → swimming | 40 swimmers | **No.** No licence, only the authors' pre-processed training windows, and no raw data yet |
| Other swimming sets found | thesis (Shperkin 2025, Univ. of South Carolina); JHSE 2022 front-crawl study | none / "not yet available" | left wrist IMU | n/a | swimming | 11 and 10 swimmers | **No.** Data not released |
| BadminSense (CHI 2026) badminton smartwatch strokes | not located | not confirmed | smartwatch | n/a | badminton | 12 players, 848 strokes | **No.** The paper says the data is public, but no download page or licence could be found; and it holds strokes only, not rallies. Revisit when a link appears |
| PPG-Sport (2026) | not located | not confirmed | wrist PPG plus IMU; includes badminton | n/a | badminton | 30 participants | **No.** Could not find a record, so licence and format are unknown |
| Football IMU/VICON (Wilmes 2020, [Zenodo 3732988](https://zenodo.org/records/3732988)) | Zenodo | CC BY 4.0 | IMU placement not stated; the study uses trunk-worn units against motion capture | not stated | football-type movements | not stated | **No.** No wrist placement can be confirmed |
| Hang-Time HAR (basketball, [Zenodo 7920485](https://zenodo.org/record/7920485)) | Zenodo | CC BY 4.0 | **Wrist** inertial sensor | not stated | basketball only: could serve as `other`/ball-sport pre-training, not a SAND class | 24 players | **No** for v1 (no matching class); possible later as extra `other` data |
| Judo, wrestling, BJJ wrist data | searched | n/a | n/a | n/a | grappling | n/a | **None found.** |

## Spec-44 classes with no usable public data
These come from the owner's own sessions (spec 44, "Training data", parts 2 and 3).

| Class | Status after v1 |
|---|---|
| swimming | no public data |
| grappling | no public data |
| badminton | no public data |
| football | no public data (PAMAP2's soccer is in its optional protocol only, and has no windows after harmonising) |
| lifting | none in v1; RecGym would give it once its download works |
| gym_cardio | none in v1; RecGym (stairs climber) would give a little of it; row and elliptical have no source |

## Harmonising choices
- **Rate and units:** every set is resampled to 100 Hz with `scipy.signal.resample_poly`, then converted to g (WISDM m/s² ÷ 9.80665; PAMAP2 uses the ±16 g channel).
- **Windows:** 10 s, 50 % overlap, cut inside a single constant-label stretch; windows whose magnitude standard deviation is under 0.02 g are dropped.
- **Mirroring:** PAMAP2 subject 108 (left-handed, unit on the dominant wrist) is mirrored on x. WISDM, Capture-24 and RecGym do not say which wrist, so they are left as they are.
- **Unmapped labels** are dropped (listed in the table above), not set to `other`, wherever they could be a named class in disguise (stairs, kicking, dribbling, generic sports, mixed activity); plain everyday activity is `other`.
- **Axis convention:** the datasets' sensor axes are not guaranteed to match the WHOOP strap's. Check against the owner's own sessions before trusting the model on the strap (see "Unsure" in task 020).
- **Low-rate sets** (WISDM and RecGym, 20 Hz) are upsampled; the model never sees detail above 10 Hz in those windows, unlike the 100 Hz strap.
