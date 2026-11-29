#!/usr/bin/env python3
"""Parity fixture for MotionCnn (spec 44, task 021). numpy only, random data only.

Writes test/fixtures/motion_cnn_parity.json: a small network of the
sand-motion-cnn/1 format with random weights (seed 44), 5 random windows
(seed 45) and the probabilities of an independent numpy forward pass.
Run from packages/metrics:  python3 tool/make_cnn_fixture.py
"""
import json
import os
import numpy as np

CLASSES = ["walking", "running", "cycling", "swimming", "lifting",
           "grappling", "badminton", "football", "gym_cardio", "other"]
LENGTH = 1000
FILTERS = [8, 8, 16, 16]


def f32(a):
    """Round to float32 so Dart (Float32List) sees exactly these values."""
    return np.asarray(a, dtype=np.float32).astype(np.float64)


def build(rng):
    layers, c_in = [], 4
    for c_out in FILTERS:
        k = 9
        w = f32(rng.normal(0, 1 / np.sqrt(c_in * k), (c_out, c_in, k)))
        layers.append({"type": "conv1d", "in": c_in, "out": c_out, "kernel": k,
                       "stride": 2, "padding": 4,
                       "weight": w.ravel().tolist(),
                       "bias": f32(rng.normal(0, 0.1, c_out)).tolist()})
        layers.append({"type": "relu"})
        layers.append({"type": "batchnorm", "channels": c_out,
                       "mean": f32(rng.normal(0, 0.3, c_out)).tolist(),
                       "var": f32(rng.uniform(0.5, 2.0, c_out)).tolist(),
                       "gamma": f32(rng.normal(1, 0.2, c_out)).tolist(),
                       "beta": f32(rng.normal(0, 0.2, c_out)).tolist(),
                       "eps": 1e-5})
        c_in = c_out
    layers.append({"type": "gap"})
    for n_out, last in ((16, False), (len(CLASSES), True)):
        w = f32(rng.normal(0, 1 / np.sqrt(c_in), (n_out, c_in)))
        layers.append({"type": "dense", "in": c_in, "out": n_out,
                       "weight": w.ravel().tolist(),
                       "bias": f32(rng.normal(0, 0.1, n_out)).tolist()})
        layers.append({"type": "softmax"} if last else {"type": "relu"})
        c_in = n_out
    return layers


def conv1d(x, l):
    out_c, in_c, k = l["out"], l["in"], l["kernel"]
    s, p = l["stride"], l["padding"]
    w = np.array(l["weight"]).reshape(out_c, in_c, k)
    xp = np.pad(x, ((0, 0), (p, p)))
    n = (x.shape[1] + 2 * p - k) // s + 1
    y = np.zeros((out_c, n))
    for t in range(n):
        seg = xp[:, t * s:t * s + k]
        y[:, t] = np.tensordot(w, seg, axes=([1, 2], [0, 1])) + np.array(l["bias"])
    return y


def forward(model, window):
    mean = np.array(model["input"]["mean"])[:, None]
    std = np.array(model["input"]["std"])[:, None]
    x = (np.array(window) - mean) / std
    for l in model["layers"]:
        t = l["type"]
        if t == "conv1d":
            x = conv1d(x, l)
        elif t == "relu":
            x = np.maximum(0, x)
        elif t == "batchnorm":
            m, v, g, b = (np.array(l[k])[:, None] for k in ("mean", "var", "gamma", "beta"))
            x = g * (x - m) / np.sqrt(v + l["eps"]) + b
        elif t == "gap":
            x = x.mean(axis=1)
        elif t == "dense":
            x = np.array(l["weight"]).reshape(l["out"], l["in"]) @ x + np.array(l["bias"])
        elif t == "softmax":
            e = np.exp(x - x.max())
            x = e / e.sum()
    return x


def main():
    rng = np.random.default_rng(44)
    model = {
        "format": "sand-motion-cnn/1",
        "created": "2026-10-19T00:00:00Z",
        "classes": CLASSES,
        "input": {"channels": 4, "length": LENGTH, "rate_hz": 100,
                  "mean": [1.0, 0.1, -0.2, 0.3], "std": [0.5, 0.8, 0.7, 0.9]},
        "layers": build(rng),
        "training": {"datasets": [], "windows": 0, "note": "random parity fixture"},
    }
    rng = np.random.default_rng(45)
    windows = [f32(rng.normal(0.2, 0.8, (4, LENGTH))) for _ in range(5)]
    doc = {"model": model,
           "windows": [w.tolist() for w in windows],
           "expected": [forward(model, w).tolist() for w in windows]}
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "test",
                       "fixtures", "motion_cnn_parity.json")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "w") as f:
        json.dump(doc, f, separators=(",", ":"))


if __name__ == "__main__":
    main()
