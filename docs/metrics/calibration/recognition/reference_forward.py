"""Pure-numpy forward pass of a sand-motion-cnn/1 JSON file (docs/metrics/calibration/recognition/model-format.md).

Task 021's Dart inference is checked against this. forward(model, window) takes one window of shape
(4, 1000) in g (un-normalised) and returns the class probabilities.
"""
import json

import numpy as np


def load(path):
    with open(path) as f:
        return json.load(f)


def conv1d(x, w, b, stride, padding):
    out_c, in_c, k = w.shape
    x = np.pad(x, ((0, 0), (padding, padding)))
    n = (x.shape[1] - k) // stride + 1
    idx = np.arange(n)[:, None] * stride + np.arange(k)[None, :]          # (n, k)
    cols = x[:, idx]                                                      # (in, n, k)
    return np.einsum("oik,ink->on", w, cols) + b[:, None]


def forward(model, window):
    inp = model["input"]
    mean = np.array(inp["mean"], dtype=np.float64)[:, None]
    std = np.array(inp["std"], dtype=np.float64)[:, None]
    x = (np.asarray(window, dtype=np.float64) - mean) / std
    for L in model["layers"]:
        t = L["type"]
        if t == "conv1d":
            w = np.array(L["weight"], dtype=np.float64).reshape(L["out"], L["in"], L["kernel"])
            x = conv1d(x, w, np.array(L["bias"], dtype=np.float64), L["stride"], L["padding"])
        elif t == "relu":
            x = np.maximum(x, 0)
        elif t == "batchnorm":
            g, be, m, v = (np.array(L[k], dtype=np.float64)[:, None] for k in ("gamma", "beta", "mean", "var"))
            x = g * (x - m) / np.sqrt(v + L["eps"]) + be
        elif t == "gap":
            x = x.mean(axis=1)
        elif t == "dense":
            w = np.array(L["weight"], dtype=np.float64).reshape(L["out"], L["in"])
            x = w @ x + np.array(L["bias"], dtype=np.float64)
        elif t == "softmax":
            e = np.exp(x - x.max())
            x = e / e.sum()
        else:
            raise ValueError(f"unknown layer {t}")
    return x
