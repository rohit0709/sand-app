"""Harmonise public wrist-accelerometer datasets into 10-s, 100 Hz, 4-channel windows.

Output: ~/sand-data/datasets/windows/<dataset>.npz with
  X        float16 (n, 4, 1000)  channels magnitude, x, y, z in g
  y        int8    (n,)          index into CLASSES
  subject  str     (n,)          "<dataset>:<id>"
Usage: python harmonise.py [pamap2] [wisdm2019] [capture24] [recgym]   (default: every dataset present)
See download.md for where the raw data lives, and docs/metrics/recognition-datasets.md for the label maps.
"""
import glob
import gzip
import os
import sys

import numpy as np
import pandas as pd
from scipy.signal import resample_poly

CLASSES = ["walking", "running", "cycling", "swimming", "lifting", "grappling",
           "badminton", "football", "gym_cardio", "other"]
CI = {c: i for i, c in enumerate(CLASSES)}
RATE = 100
WIN = 1000          # 10 s
HOP = 500           # 50 % overlap
MIN_STD_G = 0.02    # spec 44 §3: still-wrist level
ROOT = os.path.expanduser("~/sand-data/datasets")
OUT = os.path.join(ROOT, "windows")
G = 9.80665
DROP = None         # label value meaning "do not use this segment"

# Subjects whose recorded wrist is the LEFT one; their x axis is mirrored (spec 44 §4).
# Filled only where the dataset says so (see recognition-datasets.md); the other datasets do not give handedness.
LEFT_WRIST = {"pamap2:108"}   # PAMAP2 subject 108 is left-handed and the unit is on the dominant wrist

# "other" is by far the biggest class in daily-life data, so keep only a share of its windows.
OTHER_KEEP = {"pamap2": 1.0, "wisdm2019": 1.0, "capture24": 0.04, "recgym": 1.0}
rng = np.random.default_rng(0)


def resample(x, rate):
    """x: (n, 3) at `rate` Hz -> (m, 3) at 100 Hz."""
    if rate == RATE:
        return x
    from math import gcd
    g = gcd(RATE, int(rate))
    return resample_poly(x, RATE // g, int(rate) // g, axis=0)


def windows_from_segment(x, label, subject, ds, out):
    """x: (n, 3) in g at 100 Hz, one constant label."""
    if label is DROP or len(x) < WIN:
        return
    if f"{ds}:{subject}" in LEFT_WRIST:
        x = x * np.array([-1.0, 1.0, 1.0])
    keep_p = OTHER_KEEP[ds] if label == CI["other"] else 1.0
    for s in range(0, len(x) - WIN + 1, HOP):
        w = x[s:s + WIN]
        mag = np.linalg.norm(w, axis=1)
        if mag.std() < MIN_STD_G:
            continue
        if keep_p < 1.0 and rng.random() > keep_p:
            continue
        out["X"].append(np.vstack([mag[None], w.T]).astype(np.float16))
        out["y"].append(label)
        out["subject"].append(f"{ds}:{subject}")


def run_segments(values, labels):
    """Yield (start, end, label) for runs of equal label."""
    labels = np.asarray(labels)
    change = np.flatnonzero(labels[1:] != labels[:-1]) + 1
    starts = np.r_[0, change]
    ends = np.r_[change, len(labels)]
    for s, e in zip(starts, ends):
        yield s, e, labels[s]


def new_out():
    return {"X": [], "y": [], "subject": []}


def save(ds, out):
    if not out["X"]:
        print(f"{ds}: no windows")
        return
    os.makedirs(OUT, exist_ok=True)
    np.savez_compressed(os.path.join(OUT, f"{ds}.npz"), X=np.stack(out["X"]),
                        y=np.array(out["y"], dtype=np.int8), subject=np.array(out["subject"]))
    counts = np.bincount(out["y"], minlength=len(CLASSES))
    print(ds, len(out["y"]), "windows", {CLASSES[i]: int(n) for i, n in enumerate(counts) if n})


# ---------------------------------------------------------------- PAMAP2
# Protocol/subject10X.dat, space separated; col 1 activityID; hand IMU: col 4 temp, 5-7 acc (+-16 g, m/s^2).
PAMAP2_MAP = {
    1: "other", 2: "other", 3: "other",            # lying, sitting, standing
    4: "walking", 7: "walking",                    # walking, Nordic walking
    5: "running", 6: "cycling",
    9: "other", 10: "other", 11: "other",          # TV, computer work, car driving
    16: "other", 17: "other", 18: "other", 19: "other",   # chores
    20: "football", 24: "other",                   # playing soccer; rope jumping (not one of our classes)
    # 12, 13 stairs and 0 transient: dropped
}


def pamap2():
    out = new_out()
    files = sorted(glob.glob(f"{ROOT}/pamap2/**/subject*.dat", recursive=True))
    files = [f for f in files if "Protocol" in f] or files
    for f in files:
        sid = os.path.basename(f)[7:10]
        a = pd.read_csv(f, sep=r"\s+", header=None, usecols=[0, 1, 4, 5, 6]).values
        act = a[:, 1].astype(int)
        for s, e, lab in run_segments(a, act):
            if lab not in PAMAP2_MAP:
                continue
            seg = pd.DataFrame(a[s:e, 2:5]).interpolate(limit_direction="both").values / G
            if np.isnan(seg).any():
                continue
            windows_from_segment(seg, CI[PAMAP2_MAP[lab]], sid, "pamap2", out)
    save("pamap2", out)


# ---------------------------------------------------------------- WISDM 2019 (smartwatch, 20 Hz, m/s^2)
WISDM_MAP = {"A": "walking", "B": "running", "D": "other", "E": "other", "F": "other", "G": "other",
             "H": "other", "I": "other", "J": "other", "K": "other", "L": "other", "Q": "other",
             "R": "other", "S": "other", "O": "other"}   # C stairs, M kicking, P dribbling dropped


def wisdm2019():
    out = new_out()
    for f in sorted(glob.glob(f"{ROOT}/wisdm2019/wisdm-dataset/raw/watch/accel/*.txt")):
        df = pd.read_csv(f, header=None, names=["sub", "act", "t", "x", "y", "z"])
        df["z"] = df["z"].astype(str).str.rstrip(";").astype(float)
        sid = str(df["sub"].iloc[0])
        df = df.sort_values("t")
        for s, e, lab in run_segments(None, df["act"].values):
            if lab not in WISDM_MAP:
                continue
            seg = resample(df[["x", "y", "z"]].values[s:e] / G, 20)
            windows_from_segment(seg, CI[WISDM_MAP[lab]], sid, "wisdm2019", out)
    save("wisdm2019", out)


# ---------------------------------------------------------------- RecGym (wrist unit, 20 Hz)
RECGYM_MAP = {"Walking": "walking", "Running": "running", "Riding": "cycling", "StairsClimber": "gym_cardio",
              "Adductor": "lifting", "ArmCurl": "lifting", "BenchPress": "lifting", "LegCurl": "lifting",
              "LegPress": "lifting", "Squat": "lifting", "Null": "other", "RopeSkipping": "other"}


def recgym():
    f = f"{ROOT}/recgym/RecGym.csv"
    df = pd.read_csv(f)
    cols = {c.lower(): c for c in df.columns}
    out = new_out()
    pos = cols.get("position") or cols.get("sensor position")
    df = df[df[pos].astype(str).str.lower().str.contains("wrist")]
    sub, wk = cols["subject"], cols.get("workout") or cols.get("activity")
    for (sid, sess), g in df.groupby([sub, cols.get("session", sub)]):
        for s, e, lab in run_segments(None, g[wk].values):
            if lab not in RECGYM_MAP:
                continue
            xyz = g[[cols["a_x"], cols["a_y"], cols["a_z"]]].values[s:e]
            seg = resample(xyz, 20)   # units are checked in recognition-datasets.md
            windows_from_segment(seg, CI[RECGYM_MAP[lab]], str(sid), "recgym", out)
    save("recgym", out)


# ---------------------------------------------------------------- Capture-24 (Axivity AX3, 100 Hz, g)
# Annotation text is Compendium-based, e.g. "7030 sleeping;MET 0.95". The dataset's own dictionary
# (annotation-label-dictionary.csv) maps each text to a group; we use the WillettsSpecific2018 group:
#   walking -> walking, bicycling -> cycling, the one "12150 running" text -> running,
#   sleep, generic sports/gym and mixed-activity -> dropped (sleep has its own pipeline; the others are unnamed or ambiguous),
#   everything else (sitting, standing, vehicle, chores, manual work ...) -> other.
CAPTURE_GROUP = {"walking": "walking", "bicycling": "cycling"}
CAPTURE_DROP = {"sleep", "sports", "gym", "mixed-activity"}


def capture_label_map(dictionary_csv):
    m = {}
    d = pd.read_csv(dictionary_csv)
    for text, grp in zip(d["annotation"], d["label:WillettsSpecific2018"]):
        if "12150 running" in text:
            m[text] = CI["running"]
        elif grp in CAPTURE_DROP:
            m[text] = DROP
        else:
            m[text] = CI[CAPTURE_GROUP.get(grp, "other")]
    return m


def capture24():
    out = new_out()
    base = os.path.dirname(sorted(glob.glob(f"{ROOT}/capture24/**/P001.csv.gz", recursive=True))[0])
    lmap = capture_label_map(f"{base}/annotation-label-dictionary.csv")
    for f in sorted(glob.glob(f"{base}/P*.csv.gz")):
        sid = os.path.basename(f).split(".")[0]
        df = pd.read_csv(f, usecols=["x", "y", "z", "annotation"], dtype={"annotation": "string"})
        xyz = df[["x", "y", "z"]].values
        ann = df["annotation"].fillna("").values
        for s, e, text in run_segments(None, ann):
            if text not in lmap:       # unlabelled stretch
                continue
            windows_from_segment(xyz[s:e], lmap[text], sid, "capture24", out)
    save("capture24", out)


if __name__ == "__main__":
    todo = sys.argv[1:] or [d for d in ("pamap2", "wisdm2019", "recgym", "capture24")
                            if os.path.isdir(f"{ROOT}/{d}")]
    for d in todo:
        globals()[d]()
