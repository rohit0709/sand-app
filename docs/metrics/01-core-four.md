# The core four: Recovery, Sleep, Strain, Reserve (design draft 1)

Status: superseded 2026-10-18 by `30-sleep-load-reserve.md` (one tank: Sleep refills, Load drains, Reserve is the level; no separate Recovery or Strain). Kept for the reasoning.

## How the four fit together

```
 night ──▶ SLEEP (did I get what I needed?)
             │
             ▼
 morning ─▶ RECOVERY (how well did my body bounce back?)
             │
             ▼
           RESERVE starts the day here
             │   drained by: STRAIN (training), time awake, stress
             │   refilled by: calm rest, naps
             ▼
 evening ─▶ RESERVE left (or owed) ──▶ tonight's SLEEP NEED
```

Recovery is a snapshot (once a day). Reserve is a running balance (all day). Sleep and Strain feed both.

---

## 1. Recovery

- **Question:** how well has my body recovered from recent stress, compared with my own normal?
- **Science:** nocturnal HRV (ln RMSSD) compared with a rolling personal baseline is the best-supported single marker of training adaptation and fatigue (Plews 2013; Buchheit 2014); using a weekly rolling average beats single days. Resting HR drift, respiratory rate and skin temperature add evidence; changes only count when larger than the smallest worthwhile change (Hopkins). Recovery is always relative to the stress that preceded it (Kellmann 2018 consensus).
- **Starting point:** OpenStrap's `readinessComposite` (weighted HRV > RHR > respiratory rate > temperature, SWC-gated) and `readinessLnRmssd`.
- **Our additions:** temperature can only lower the score (Oura-style asymmetry); recent load from *all* sports (including session-RPE load for lifting and BJJ) enters as context.
- **Scale:** 0–100, mapped to your WHOOP recovery distribution using 889 days of history, so 60 means what 60 meant before.
- **Validation:** rank agreement with WHOOP on overlap days; does a low score follow hard days / short nights / illness?

## 2. Sleep

- **Question:** did I sleep what my body needed, and how well?
- **Science:** sleep pressure builds while awake and dissipates during sleep (Borbély's two-process model, 1982). Chronic short sleep accumulates real deficits even when you feel fine (Van Dongen 2003), which is the basis for sleep debt. Sleep detection from wrist data is reliable; stage estimates are not clinical grade.
- **Starting point:** OpenStrap sleep segmentation, staging (labelled as estimates), Sleep Regularity Index, `sleepNeed`, `sleepDebt`.
- **Sleep need tonight =** your baseline need + extra for today's strain + part of accumulated debt (+ any negative Reserve, see below).
- **Your baseline need:** estimated from your own data (e.g. sleep length on nights without an alarm), not a population default.
- **Validation:** sleep times against WHOOP on overlap nights; does meeting your need predict better next-morning recovery?

## 3. Strain

- **Question:** how much load did my body take today?
- **Science:** heart-rate-based load (Banister TRIMP) measures cardiovascular load well but undercounts lifting and grappling, where effort is high and heart rate lags; session RPE × minutes (Foster 2001) is validated across exercise types including resistance training.
- **Starting point:** OpenStrap's strain: TRIMP above your personal quiet-waking level, mapped to 0–21.
- **Open research question:** how to combine HR-based load and session-RPE load into one strain without double counting. Options: (a) take the larger of the two per session; (b) blend by activity type; (c) keep two numbers (cardio strain, muscular strain). Needs data to decide.
- **Daily-life activities** (commute, chores) count in daily strain but not in training load.

## 4. Reserve

- **Question:** how much do I have left today, and what does today's choice cost me tomorrow?
- **The problem:** "energy" has no direct measurement, so Reserve needs a definition that can be checked.
- **Proposed definition:** *Reserve = the recovery you are on track to wake up with tomorrow, if you slept your normal amount from now on.*
  - Morning: Reserve starts at today's Recovery.
  - Through the day it falls with strain, time awake and stress, and rises a little with calm rest and naps.
  - **0** = you are on track to wake up in the red.
  - **Below 0 (negative reserve)** = a deficit you carry into the night: it raises tonight's sleep need, and if not repaid, tomorrow starts lower.
  - This makes Reserve **testable**: every evening's Reserve is a prediction, and the next morning's measured Recovery is the answer. The model is tuned until the predictions are good on your own data.
- **Parts and their science:**
  - Training cost: from Strain (above), larger for hard sessions.
  - Awake cost: sleep pressure rising with time awake (Borbély Process S).
  - Stress cost: periods of raised heart rate and low HRV while not moving (HRV-based stress, the principle behind Firstbeat's stress/recovery analysis); OpenStrap has a Baevsky stress index.
  - Refill: calm periods and naps (sleep dissipates sleep pressure).
  - Overall load concept: allostatic load (McEwen 1998), the cumulative cost of adapting to stress.
- **What is ours vs published:** the parts are published; the way they combine into one number is our model, fitted to your data and labelled as an estimate.
- **Validation:** evening Reserve vs next-morning Recovery (error and rank agreement), with and without the stress and awake terms, to keep only parts that improve the prediction.

---

## Research questions to answer first

1. Best way to combine HR-based and RPE-based load into Strain.
2. How strongly a day's strain predicts next-morning HRV/Recovery in published studies, and over what time scale (one night vs several days).
3. How to estimate personal baseline sleep need from wearable data.
4. Whether daytime HRV-based stress measured by a wrist strap adds predictive value (Firstbeat literature, validation studies of wrist HRV during the day).
5. How sleep debt is best modelled (how fast it decays, how much one recovery night repays).
