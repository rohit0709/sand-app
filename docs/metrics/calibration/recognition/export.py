"""Export the trained PyTorch model to the sand-motion-cnn/1 JSON and self-check it.

Usage: python export.py [v1|v2]   (default v1; v2 = trained with random rotation augmentation)
Writes ~/sand-data/models/motion-cnn-public-<version>.json (kept out of git: derived from third-party data).
The self-check runs reference_forward.py on 20 held-out windows and compares with PyTorch (limit 1e-4).
"""
import json
import os
import sys
from datetime import datetime, timezone

import numpy as np
import torch

from reference_forward import forward
from train import MODELS, Net

NOTE = ("Trained on public wrist-accelerometer data only (see docs/metrics/recognition-datasets.md). "
        "Classes without public data have no training windows. Licence follows the datasets (CC BY 4.0), attribution required.")


def flat(t):
    return t.detach().numpy().astype(np.float64).reshape(-1).tolist()


def export(ver="v1"):
    ck = torch.load(f"{MODELS}/motion-cnn-public-{ver}.pt", weights_only=False)
    net = Net()
    net.load_state_dict(ck["state"])
    net.eval()
    layers = []
    for m in net.features:
        if isinstance(m, torch.nn.Conv1d):
            layers.append({"type": "conv1d", "in": m.in_channels, "out": m.out_channels, "kernel": m.kernel_size[0],
                           "stride": m.stride[0], "padding": m.padding[0], "weight": flat(m.weight), "bias": flat(m.bias)})
        elif isinstance(m, torch.nn.ReLU):
            layers.append({"type": "relu"})
        else:
            layers.append({"type": "batchnorm", "channels": m.num_features, "mean": flat(m.running_mean),
                           "var": flat(m.running_var), "gamma": flat(m.weight), "beta": flat(m.bias), "eps": m.eps})
    layers.append({"type": "gap"})
    for fc, relu in ((net.fc1, True), (net.fc2, False)):
        layers.append({"type": "dense", "in": fc.in_features, "out": fc.out_features,
                       "weight": flat(fc.weight), "bias": flat(fc.bias)})
        layers.append({"type": "relu"} if relu else {"type": "softmax"})
    model = {
        "format": "sand-motion-cnn/1",
        "created": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "classes": ck["classes"],
        "input": {"channels": 4, "length": 1000, "rate_hz": 100,
                  "mean": [float(v) for v in ck["mean"]], "std": [float(v) for v in ck["std"]]},
        "layers": layers,
        "training": {"datasets": ck["datasets"], "windows": ck["windows"],
                     "note": "random 3-D rotation augmentation" if ver == "v2" else NOTE},
    }
    path = f"{MODELS}/motion-cnn-public-{ver}.json"
    with open(path, "w") as f:
        json.dump(model, f)
    return net, model, path


def self_check(net, model, n=20, ver="v1"):
    d = np.load(f"{MODELS}/heldout-windows{'-v2' if ver == 'v2' else ''}.npz")
    X = d["X"][:n].astype(np.float32)
    mean = np.array(model["input"]["mean"], np.float32)[None, :, None]
    std = np.array(model["input"]["std"], np.float32)[None, :, None]
    with torch.no_grad():
        ref = torch.softmax(net(torch.from_numpy((X - mean) / std)), 1).numpy()
    mine = np.stack([forward(model, w) for w in X])
    return float(np.abs(ref - mine).max())


if __name__ == "__main__":
    ver = sys.argv[1] if len(sys.argv) > 1 else "v1"
    net, model, path = export(ver)
    diff = self_check(net, model, ver=ver)
    print(f"wrote {path} ({os.path.getsize(path) // 1024} KB); max |numpy - torch| over 20 held-out windows: {diff:.2e}")
    if diff >= 1e-4:
        sys.exit("self-check FAILED (limit 1e-4)")
    print("self-check passed")
