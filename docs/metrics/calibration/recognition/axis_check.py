"""Run an exported motion model over the owner's desk recording and print aggregate numbers only.

Usage: python axis_check.py [model.json ...]   (default: v1 and v2 in ~/sand-data/models)
Reads ~/sand-data/phone/motion/desk.bin: records of [u64 receive-ms LE][u32 length LE][frame bytes].
Keeps R10 frames (byte 1 == 0x0A): strap second u32 LE at offset 7; x, y, z are 100 x int16 LE each at
offsets 85, 285, 485; 4096 counts per g. Repeated seconds are dropped. Windows are 10 s with 50 % overlap,
channels (|a|, x, y, z) in g, and windows whose magnitude std is below 0.02 g are dropped as still,
exactly as harmonise.py does. Nothing from the recording is written anywhere.
"""
import os
import struct
import sys

import numpy as np

from harmonise import HOP, MIN_STD_G, WIN
from reference_forward import forward, load

DESK = os.path.expanduser("~/sand-data/phone/motion/desk.bin")
MODELS = os.path.expanduser("~/sand-data/models")
COUNTS_PER_G = 4096.0


def read_seconds(path=DESK):
    """Return {strap second: (100, 3) array in g} for the first R10 frame of each second."""
    data = open(path, "rb").read()
    out, pos = {}, 0
    while pos + 12 <= len(data):
        _, n = struct.unpack_from("<QI", data, pos)
        frame = data[pos + 12:pos + 12 + n]
        pos += 12 + n
        if len(frame) < 685 or frame[1] != 0x0A:
            continue
        sec = struct.unpack_from("<I", frame, 7)[0]
        if sec in out:
            continue
        xyz = [np.frombuffer(frame, "<i2", 100, o) for o in (85, 285, 485)]
        out[sec] = np.stack(xyz, axis=1) / COUNTS_PER_G
    return out


def windows(seconds):
    """10-s windows (n, 4, 1000) over runs of consecutive strap seconds, plus a count of gaps."""
    secs = sorted(seconds)
    runs, cur = [], [secs[0]]
    for s in secs[1:]:
        if s == cur[-1] + 1:
            cur.append(s)
        else:
            runs.append(cur)
            cur = [s]
    runs.append(cur)
    out = []
    for r in runs:
        x = np.concatenate([seconds[s] for s in r])
        for st in range(0, len(x) - WIN + 1, HOP):
            out.append(x[st:st + WIN])
    return np.array(out), len(runs)


def main():
    paths = sys.argv[1:] or [f"{MODELS}/motion-cnn-public-v1.json", f"{MODELS}/motion-cnn-public-v2.json"]
    seconds = read_seconds()
    xyz, n_runs = windows(seconds)
    mag_std = np.linalg.norm(xyz, axis=2).std(axis=1)
    moving = mag_std >= MIN_STD_G
    print(f"{len(seconds)} unique strap seconds in {n_runs} unbroken run(s); {len(xyz)} windows; "
          f"{(~moving).mean():.1%} dropped as still; {moving.sum()} kept")
    print("mean gravity vector over all samples (g): x %.3f  y %.3f  z %.3f" % tuple(np.concatenate(list(seconds.values())).mean(axis=0)))
    kept = xyz[moving]
    mean_kept = kept.reshape(-1, 3).mean(axis=0) if len(kept) else np.zeros(3)
    print("mean vector over kept (moving) windows (g): x %.3f  y %.3f  z %.3f" % tuple(mean_kept))
    X = np.concatenate([np.linalg.norm(kept, axis=2)[:, None, :], kept.transpose(0, 2, 1)], axis=1)
    for p in paths:
        if not os.path.exists(p):
            print(f"\n{os.path.basename(p)}: missing")
            continue
        m = load(p)
        pred = np.array([forward(m, w).argmax() for w in X])
        print(f"\n{os.path.basename(p)}: share of {len(X)} non-still windows per predicted class")
        for i, c in enumerate(m["classes"]):
            if (pred == i).any():
                print(f"  {c:10s} {(pred == i).mean():6.1%}  ({(pred == i).sum()})")
        ok = np.isin(pred, [m["classes"].index("other"), m["classes"].index("walking")]).mean()
        print(f"  other or walking: {ok:.1%}")


if __name__ == "__main__":
    main()
