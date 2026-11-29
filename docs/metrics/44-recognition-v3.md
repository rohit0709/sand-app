# Spec: activity recognition v3, WHOOP's pipeline on SAND (proposal)

Status: proposal, 2026-10-19. It replaces the naming half of `42-activity-recognition.md` (rules, written priors, nearest neighbours). Detection timing and Load stay as in `41-activity-detection.md` until stage 1 below replaces them.

## Goal
Every activity is found **and named** without the owner doing anything, so the training record builds by itself:
- lifting, BJJ, badminton, football, swimming, running, cycling, walking, gym cardio.

**Motion decides.** Place, plan and routine only adjust the motion model's probabilities. No sport is named by a hand-written rule. When the model is unsure, the session is still saved as "Exercise", with its Load, heart rate and duration.

## Source
This follows WHOOP's published method, patent **US10912495B2 "Activity recognition"** (Whoop, Inc., priority 2017-04-24), read in full on 2026-10-19. SAND is for private, non-commercial use. The patent is active, so check before distributing SAND to others.

The patent gives the structure but not most of the numbers. Every number below is marked:
- **(P)** where the patent gives it;
- **(ours)** where it doesn't, with the source of our value.

## The pipeline
| # | Step | Patent | SAND |
|---|---|---|---|
| 0 | Sensors | multi-axis accelerometer (and gyroscope), optical heart rate; no rate given | 3-axis accelerometer at **100 Hz** (the strap's R10 record: 100 samples per axis per second) plus heart rate. WHOOP 5 gyroscope later. |
| 1 | Detect | accelerometer and heart rate transformed and combined into one roughly normal variable; workout probability from fitted workout and non-workout distributions; endpoints by a threshold (P) | the same, on the strap's 1 Hz history (always available) and on live data (to trigger capture) |
| 2 | Confirm | linear discriminant (LDA), workout or not (P) | the same, fitted on SAND's own days |
| 3 | Chunk | K-minute chunks; the example is 5 min (P); drop low-movement chunks and data gaps (P) | **5-min chunks (P)**, each made of 10-s windows (ours) |
| 4 | Body location | model of wrist, ankle, forearm, bicep per segment; most likely location wins (P) | known setting: wrist or bicep, plus which wrist (ours; one user, so a setting is exact) |
| 5 | Classify | deep CNN: 4 blocks of convolution, non-linearity and normalisation, then average pooling, dense layers and dropout; output is per-chunk class probabilities (P) | the same structure; sizes below (ours) |
| 6 | Decide | chunk scores averaged into a posterior per activity; label B if P(B > A) > T for every A, else unknown (P; T not given) | the same; T = 0.8 to start (ours), tuned on validation |
| 7 | Personalise | weight the user's own data; learn usual start times and types; be careful with rarely seen types; retrain from corrections (P) | priors from routine, place and plan multiply the posterior; the last layer is retrained on the owner's sessions |
| — | Where it runs | detection always on the wearable; the CNN only during a workout; training on a server (P) | detection on the phone from strap data; the CNN on the phone during and after an activity; training on the Mac at first, fine-tuning on the phone later |

### 0. Getting 100 Hz motion
By default the strap stores only one record per second; the 100 Hz motion is streamed live. Two routes, to be proven in step zero:
- **A. Live stream.** While the phone is connected:
  - WHOOP 4.0: `SEND_R10_R11_REALTIME` (0x3F) on, then off;
  - WHOOP 5.0: `START_RAW_DATA` (0x51), always revision 2 with a bounded duration, then `STOP_RAW_DATA` (0x52).
- **B. On-strap recording.** `SAVE_IMU_DATA` (0x69) and `TOGGLE_IMU_MODE` (0x6A) make the strap write motion records to its memory, which come back in the next sync as `HISTORICAL_IMU_STREAM` (0x34). This needs the phone only before (to start it) and after (to sync).
  - Never send the persistent variants (0x9A for motion, 0x99 for optical): OpenStrap marks them as leaving the strap recording and draining across reboots.

**Trigger:** capture starts when the live combined variable (step 1) crosses the workout threshold for 2 minutes. It stops after 5 minutes back below it. Outside activities nothing fast is recorded.

**Storage:**
- raw windows during activities: 100 Hz × 3 axes × 2 bytes = 600 B/s, about 2.2 MB per hour stored (decoded accelerometer only; the stream itself is about 13.8 MB/h, two frames a second);
- raw kept for 90 days (needed for retraining); chunk probabilities kept forever;
- this is a schema change in `packages/store`, so an Opus task.

### 1–2. Detect and confirm
- **Variable:**
  - **z = a·log(motion) + b·HR′**, where:
    - motion is the standard deviation of acceleration magnitude per minute;
    - HR′ is heart rate as a fraction of reserve, counted from daytime resting (as in spec 41);
  - a and b are the LDA direction fitted on workout and non-workout minutes. The patent uses log because acceleration is roughly log-normal.
- **Start values:** until 20 sessions have been confirmed, workout minutes are those that pass the current spec-41 rules (≥ 40 % of reserve, or phone walking or running), and non-workout minutes are everything else while awake. These seed the fit.
- **Endpoints:** a session runs while P(workout | z) > 0.5 (ours), with gaps of up to 6 min bridged (spec 41) and a minimum of 15 min (spec 41, as WHOOP's own help describes).
- **Confirm:** the LDA accepts or rejects the whole session from its mean z, duration and peak heart rate. This replaces spec 41's noise floor once fitted.

### 3. Chunks and windows
- Each 5-min chunk is split into 10-s windows with 50 % overlap (ours: 2–10 s windows are standard for wrist activity recognition).
- With route A sampling every minute, a chunk has fewer windows; that is fine, since chunk scores are averages.
- A window is dropped when the standard deviation of its acceleration magnitude is under the still-wrist level (ours: 0.02 g to start, set from resting minutes). A chunk with no windows left is "rest", not a class.

### 4. Body location and wrist
- A setting in You › Strap: worn on the wrist or the bicep, left or right.
- Left-wrist data is mirrored on the x axis so one model serves both (the patent notes handedness changes the readout).
- The strap's own `SELECT_WRIST` (0x7B) is set to match.

### 5. The network
Input per window:
- **4 channels:** magnitude, x, y, z (P: magnitude plus x, y, z);
- **1000 samples** each;
- normalised per channel with training statistics.

Layers (ours; sized so inference runs in pure Dart on the phone):

| Block | Layer |
|---|---|
| 1–4 | Conv1D (32, 32, 64, 64 filters; kernel 9; stride 2) → ReLU → BatchNorm (P: 4 blocks of conv, non-linearity, normalisation) |
| 5 | Global average pooling (P) |
| 6 | Dense 64 → ReLU → Dropout 0.3 → Dense to classes → softmax (P: dense, non-linearity, dropout) |

- About 60 k weights. It is trained in Python (PyTorch) on the Mac and exported as JSON weights.
- Inference is written in Dart in `packages/metrics` and checked against the Python outputs on 100 fixed windows (differences under 1e-4).

**Classes:**
- walking, running, cycling, swimming;
- lifting, grappling (BJJ), badminton, football;
- gym cardio (row, elliptical, stairs);
- other.

Commuting is not a class: the phone's vehicle signal and the stored detection already handle it, and it is never training.

### 6. Decision
1. Average the window probabilities per chunk, then the chunk probabilities over the session or part, giving a posterior per class.
2. Compute P(B > A) by bootstrap over the chunks (1000 resamples, ours).
3. Name the session B if P(B > A) > T for every other class A; else "Exercise".
4. Store the posterior either way.

**Mixed sessions:** where the top class of consecutive chunks changes and stays changed for 2 or more chunks (10 min), the session splits into parts, each decided on its own. An example is lifting then treadmill.

### 7. Personalisation (supporting factors)
- **Posterior form:** the final posterior is proportional to motion posterior × routine^w₁ × place^w₂ × plan^w₃, with weights w ≤ 1 (tempered).
- **Routine:** the owner's sport frequencies by weekday and 3-hour slot, weighted toward recent weeks.
- **Place:** the frequencies of sports at that place, learned from what was actually done there (never a fixed "gym = lifting").
- **Plan:** a planned session overlapping in time.
- **Start state:** every factor starts flat (w = 0), so motion alone decides at first. Weights are fitted on the owner's validated sessions to maximise held-out accuracy.
- **Rare classes:** a class with fewer than 3 of the owner's sessions keeps its prior flat (P: "careful with rarely seen types").
- **Learning from the owner:** every session the owner leaves unchanged, or corrects, becomes labelled windows. The last dense layer is retrained on them, starting on the Mac after each export and moving on-phone later. A one-tap correction is optional; nothing waits on it.

## Training data
WHOOP trained on thousands of users; SAND has two. The plan has three parts.
1. **Public wrist-accelerometer datasets** for the classes they cover. Candidates, each to be checked for licence, wrist placement and sampling rate before use:
   - PAMAP2: walking, running, cycling, rope jumping; 100 Hz, wrist;
   - MM-Fit and RecGym: gym exercises with wrist IMU;
   - WISDM 2019: smartwatch, daily and sport activities;
   - published swimming-stroke datasets from wrist IMUs.

   Data is resampled to 100 Hz and checked for the axis convention.
2. **Classes with no public data** (very likely BJJ, football and badminton) come from the owner's own sessions. These are captured by the live trigger, named by the plan or by a one-tap correction, and added to training.
3. **Tester B's sessions** are kept per person and used only to pre-train shared layers, never as her labels for the owner.

Until a class has 5 of the owner's sessions, its probabilities are capped at the decision threshold. Such a session saves as "Exercise", or as "Lifting?" with the guess visible, and never as a silent wrong name.

## Step zero: prove the strap can do it (Opus, with the owner present)
- **E1. Live stream:** on each strap, run 30 min each of desk, lifting and BJJ or a walk. Record:
  - the samples received per second and any gaps;
  - whether iOS keeps receiving with the phone locked in a bag;
  - phone battery per hour;
  - strap battery per hour, from its battery reports against a no-stream baseline.
- **E2. On-strap recording:** a 5-minute bounded test at a desk.
  - The strap must answer the start command, and 0x34 records must come back in the next sync.
  - Measure the bytes per minute, and estimate the memory left from how the strap reports its sync progress.
  - The stop command must end it: a second sync shows no new 0x34 records.
  - **Abort:** stop and sync if the strap's battery drops more than 2 % in 5 min, or if it stops answering. Recovery: `EXIT_HIGH_FREQ_SYNC` (0x61), then a reboot through the normal strap menu.
- **Decision rule:**
  - use route B if it works and costs ≤ 5 % strap battery per hour of activity;
  - otherwise route A where the phone is nearby;
  - otherwise reduce to 10 s per minute.

  The result is written into this spec.

### Results
| Run | Strap | Duration | Samples/s | Gaps | Strap %/h (stream) | Strap %/h (normal) | Phone %/h | Notes |
|---|---|---|---|---|---|---|---|---|
| E1 desk, 2026-10-19 16:46 | WHOOP 4.0 | 30.1 min | 103.8 (log count, includes duplicates; R10 gives 100 Hz) | 5 | 1.4 (79.6 → 78.9 %) | 1.06 (82.0 → 79.6 % over 14:30–16:45, not charging) | not measurable (phone charging, 25 → 65 %) | Extra cost about 0.3 %/h, but the strap reports in 0.1 % steps, so ±0.2 %/h. R10 covered 1799 of 1800 s with no missing seconds (73 duplicate timestamps); magnitude mean 0.996 g at 1/4096 g per unit; 100 Hz confirmed. No reconnects during the run. |

## Validation
- **Ground truth:** sessions the owner logged (the training section), sessions the plan named and the owner didn't change, and explicit corrections.
- **Reported per class:**
  - accuracy;
  - the confusion table;
  - the share named;
  - **named and wrong** (target < 5 %, as in spec 42);
  - start and end agreement for detection (mean absolute difference, in minutes).
- **Replay:** every model or weight change re-runs on all stored sessions (`tool/check_activities.dart`, extended) and must not lower named-and-wrong.

## Build order
| Stage | What | Who |
|---|---|---|
| 0 | E1 and E2 strap experiments; result written here | Opus |
| 1 | Schema: motion windows (90-day raw), chunk posteriors, wrist setting | Opus. **Built 2026-10-19:** schema 10, `motion_seconds` (one row per strap second, int16 planar x/y/z, deduplicated) and `motion_captures`; chunk posteriors and the wrist setting still to do |
| 2 | Capture: live trigger and route A/B on both straps, storage | Opus (strap commands). **Built 2026-10-19:** route A on both generations. `CaptureTrigger` (packages/metrics): 30 % of reserve from daytime resting, held 2 min to start, 5 min below to stop, 3 h cap. `MotionCapture` (app/lib/devices) saves each second, prunes after 90 days, and has a switch in You › Strap. WHOOP 5.0 untested on hardware |
| 3 | Dart CNN inference plus a parity test against Python weights | Sonnet task |
| 4 | Python training pipeline: datasets, training, export (`docs/metrics/calibration/recognition/`) | Opus specs, Sonnet builds |
| 5 | Detection variable and LDA (replaces the spec-41 floors once fitted) | Sonnet task with a written formula |
| 6 | Decision, splitting into parts, and supporting-factor priors | Sonnet task |
| 7 | UI: sessions named without asking, "Exercise" for unknown, optional one-tap correction, the posterior in the activity detail | Sonnet task |
| 8 | Validation table and replay | Sonnet task |

The current rules (specs 41 and 42) keep running until stage 6 ships and beats them on the replay.
