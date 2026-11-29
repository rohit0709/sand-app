"""Train the spec-44 motion CNN on the harmonised windows and write results.md.

Usage: python train.py [--epochs 20] [--seed 0]
Reads ~/sand-data/datasets/windows/*.npz, writes ~/sand-data/models/motion-cnn-public-v1.pt
(weights, normalisation, split) and results.md next to this file.
"""
import argparse
import glob
import os
import time

import numpy as np
import torch
import torch.nn as nn

from harmonise import CLASSES, OUT

MODELS = os.path.expanduser("~/sand-data/models")
HERE = os.path.dirname(os.path.abspath(__file__))


class Net(nn.Module):
    """The "spec-44 network" block of model-format.md. Dropout is training-only."""

    def __init__(self, n_classes=len(CLASSES)):
        super().__init__()
        layers, c = [], 4
        for out in (32, 32, 64, 64):
            layers += [nn.Conv1d(c, out, 9, stride=2, padding=4), nn.ReLU(), nn.BatchNorm1d(out, eps=1e-5)]
            c = out
        self.features = nn.Sequential(*layers)
        self.fc1 = nn.Linear(64, 64)
        self.drop = nn.Dropout(0.3)
        self.fc2 = nn.Linear(64, n_classes)

    def forward(self, x):  # returns logits; softmax is applied outside
        x = self.features(x).mean(dim=2)
        return self.fc2(self.drop(torch.relu(self.fc1(x))))


def load():
    X, y, s, src = [], [], [], []
    for f in sorted(glob.glob(f"{OUT}/*.npz")):
        d = np.load(f)
        X.append(d["X"]); y.append(d["y"]); s.append(d["subject"])
        src += [os.path.basename(f)[:-4]] * len(d["y"])
    return np.concatenate(X), np.concatenate(y).astype(np.int64), np.concatenate(s), sorted(set(src))


def split_subjects(subjects, seed, frac=0.2):
    """Hold out whole subjects, about `frac` of each dataset's subjects."""
    rng = np.random.default_rng(seed)
    held = set()
    for ds in sorted({x.split(":")[0] for x in subjects}):
        ids = sorted({x for x in subjects if x.startswith(ds + ":")})
        n = max(1, round(len(ids) * frac))
        held |= set(rng.choice(ids, n, replace=False))
    return np.array([x in held for x in subjects]), sorted(held)


def random_rotations(n, rng):
    """n uniform random 3-D rotation matrices (from random unit quaternions), shape (n, 3, 3)."""
    q = rng.normal(size=(n, 4))
    q /= np.linalg.norm(q, axis=1, keepdims=True)
    w, x, y, z = q.T
    return np.stack([
        1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w),
        2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w),
        2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)], axis=1).reshape(n, 3, 3)


def rotate_windows(xb, rng):
    """Rotate the x/y/z channels (1..3) of float windows (n, 4, L); channel 0 (magnitude) is unchanged."""
    xb = xb.copy()
    xb[:, 1:4] = np.einsum("nij,njl->nil", random_rotations(len(xb), rng), xb[:, 1:4])
    return xb


def batches(X, y, mean, std, bs, shuffle, rng=None, rotate=False):
    idx = rng.permutation(len(y)) if shuffle else np.arange(len(y))
    for i in range(0, len(idx), bs):
        b = np.sort(idx[i:i + bs])
        xb = X[b].astype(np.float32)
        if rotate:
            xb = rotate_windows(xb, rng)
        xb = (xb - mean[None, :, None]) / std[None, :, None]
        yield torch.from_numpy(xb), torch.from_numpy(y[b])


def predict(model, X, mean, std, rotate_seed=None):
    """Class probabilities; with rotate_seed every window is also randomly rotated (robustness check)."""
    model.eval()
    out = []
    rng = np.random.default_rng(rotate_seed) if rotate_seed is not None else None
    with torch.no_grad():
        for xb, _ in batches(X, np.zeros(len(X), np.int64), mean, std, 512, False, rng, rotate_seed is not None):
            out.append(torch.softmax(model(xb), 1).numpy())
    return np.concatenate(out)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--epochs", type=int, default=20)
    ap.add_argument("--seed", type=int, default=0)
    ap.add_argument("--rotate", action=argparse.BooleanOptionalAction, default=True,
                    help="random 3-D rotation augmentation of x/y/z each epoch (v2); --no-rotate reproduces v1")
    a = ap.parse_args()
    torch.manual_seed(a.seed)
    rng = np.random.default_rng(a.seed)

    X, y, subj, datasets = load()
    held, held_ids = split_subjects(subj, a.seed)
    tr, te = ~held, held
    mean = X[tr].astype(np.float32).mean(axis=(0, 2))
    std = X[tr].astype(np.float32).std(axis=(0, 2))
    if a.rotate:  # x/y/z must be normalised identically, or the normalisation itself encodes the axes
        mean[1:4], std[1:4] = mean[1:4].mean(), np.sqrt((std[1:4] ** 2 + mean[1:4] ** 2).mean() - mean[1:4].mean() ** 2)
    n = len(CLASSES)
    counts = np.bincount(y[tr], minlength=n)
    w = np.where(counts > 0, counts.sum() / (n * np.maximum(counts, 1)), 0.0).astype(np.float32)
    print("train", tr.sum(), "test", te.sum(), "class counts (train)", dict(zip(CLASSES, counts)))

    model = Net()
    opt = torch.optim.Adam(model.parameters(), lr=1e-3)
    loss_fn = nn.CrossEntropyLoss(weight=torch.from_numpy(w))
    Xtr, ytr = X[tr], y[tr]
    for ep in range(a.epochs):
        model.train()
        t0, tot = time.time(), 0.0
        for xb, yb in batches(Xtr, ytr, mean, std, 128, True, rng, a.rotate):
            opt.zero_grad()
            loss = loss_fn(model(xb), yb)
            loss.backward()
            opt.step()
            tot += loss.item() * len(yb)
        print(f"epoch {ep + 1}/{a.epochs} loss {tot / len(ytr):.4f} ({time.time() - t0:.0f}s)", flush=True)

    p = predict(model, X[te], mean, std)
    pred, true = p.argmax(1), y[te]
    cm = np.zeros((n, n), int)
    np.add.at(cm, (true, pred), 1)
    pr = predict(model, X[te], mean, std, rotate_seed=1234)
    rot_acc = float((pr.argmax(1) == true).mean())
    if a.rotate:
        write_v2_results(cm, rot_acc, X[te], true, mean, std, a)
    else:
        write_results(cm, y, subj, tr, te, held_ids, datasets, a)

    os.makedirs(MODELS, exist_ok=True)
    tag = "v2" if a.rotate else "v1"
    torch.save({"state": model.state_dict(), "mean": mean, "std": std, "classes": CLASSES,
                "datasets": datasets, "windows": int(tr.sum()), "test_idx": np.flatnonzero(te)[:200],
                "seed": a.seed, "epochs": a.epochs}, f"{MODELS}/motion-cnn-public-{tag}.pt")
    # held-out windows kept (outside git) so export.py can self-check against them
    np.savez_compressed(f"{MODELS}/heldout-windows{'-v2' if a.rotate else ''}.npz", X=X[te][:200], y=y[te][:200])


V2_MARK = "\n## Version 2: random 3-D rotation augmentation (task 022)\n"


def write_v2_results(cm, rot_acc, Xte, true, mean, std, a):
    """Append (or replace) the v2 section of results.md, with the v1 comparison and the desk check."""
    n = len(CLASSES)
    acc = cm.trace() / cm.sum()
    v1_rot = "n/a"
    v1_path = f"{MODELS}/motion-cnn-public-v1.pt"
    if os.path.exists(v1_path):
        ck = torch.load(v1_path, weights_only=False)
        m1 = Net()
        m1.load_state_dict(ck["state"])
        p1 = predict(m1, Xte, ck["mean"], ck["std"])
        p1r = predict(m1, Xte, ck["mean"], ck["std"], rotate_seed=1234)
        v1_plain, v1_rot = (p1.argmax(1) == true).mean(), (p1r.argmax(1) == true).mean()
        v1_rot = f"{v1_rot:.3f}"
        v1_plain = f"{v1_plain:.3f}"
    else:
        v1_plain = "n/a"
    L = [V2_MARK, f"Same split and seed as v1 ({a.seed}), {a.epochs} epochs, same network. Every training window's x/y/z is rotated by a fresh uniform random 3-D rotation each epoch (magnitude unchanged). x/y/z share one normalisation (mean {mean[1]:.3f} g, std {std[1]:.3f} g), so the normalisation does not encode an axis either.", "",
         "| Held-out accuracy | v1 | v2 |", "|---|---|---|",
         f"| plain test windows | {v1_plain} | {acc:.3f} |",
         f"| each test window randomly rotated | {v1_rot} | {rot_acc:.3f} |", "",
         "v2 per-class precision and recall (plain test windows):", "",
         "| Class | Test windows | Precision | Recall |", "|---|---|---|---|"]
    for i, c in enumerate(CLASSES):
        if cm[i].sum():
            L.append(f"| {c} | {cm[i].sum()} | {cm[i, i] / max(cm[:, i].sum(), 1):.3f} | {cm[i, i] / cm[i].sum():.3f} |")
    L += ["", "v2 confusion table (rows true, columns predicted):", "",
          "| true \\ pred | " + " | ".join(CLASSES) + " |", "|---|" + "---|" * n]
    for i, c in enumerate(CLASSES):
        L.append(f"| {c} | " + " | ".join(str(v) for v in cm[i]) + " |")
    L.append("")
    path = os.path.join(HERE, "results.md")
    old = open(path).read().split(V2_MARK)[0].rstrip("\n") + "\n"
    open(path, "w").write(old + "\n".join(L))
    print("\n".join(L[:9]))


def write_results(cm, y, subj, tr, te, held_ids, datasets, a):
    n = len(CLASSES)
    acc = cm.trace() / max(cm.sum(), 1)
    L = ["# Results: motion model on public data (task 020)", "",
         f"Datasets: {', '.join(datasets)}. Seed {a.seed}, {a.epochs} epochs, Adam lr 1e-3, class-weighted cross-entropy.",
         f"Evaluation is leave-subjects-out: {len(held_ids)} held-out subjects ({tr.sum()} training windows, {te.sum()} test windows).",
         f"**Held-out accuracy: {acc:.3f}** (windows). Balanced accuracy over classes with test data: "
         f"{np.mean([cm[i, i] / cm[i].sum() for i in range(n) if cm[i].sum()]):.3f}.", "",
         "| Class | Windows (all) | Subjects (all) | Train windows | Test windows | Precision | Recall |", "|---|---|---|---|---|---|---|"]
    for i, c in enumerate(CLASSES):
        m = y == i
        pr = cm[:, i].sum()
        prec = f"{cm[i, i] / pr:.3f}" if pr else "n/a"
        rec = f"{cm[i, i] / cm[i].sum():.3f}" if cm[i].sum() else "n/a"
        L.append(f"| {c} | {m.sum()} | {len(set(subj[m]))} | {(m & tr).sum()} | {(m & te).sum()} | {prec} | {rec} |")
    L += ["", "Classes with no windows have no public data; they come from the owner's sessions (see docs/metrics/recognition-datasets.md).",
          "", "Confusion table (rows true, columns predicted; test windows):", "",
          "| true \\ pred | " + " | ".join(CLASSES) + " |", "|---|" + "---|" * n]
    for i, c in enumerate(CLASSES):
        L.append(f"| {c} | " + " | ".join(str(v) for v in cm[i]) + " |")
    L += ["", "Held-out subjects: " + ", ".join(held_ids), ""]
    open(os.path.join(HERE, "results.md"), "w").write("\n".join(L))
    print("\n".join(L[:6]))


if __name__ == "__main__":
    main()
