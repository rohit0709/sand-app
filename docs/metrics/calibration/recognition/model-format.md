# Motion model file format (spec 44, step 5)

One JSON file holds a trained motion classifier. The Python pipeline (task 020) writes it; the Dart inference (task 021) reads it. Both must follow this page exactly; change it only through an Opus task.

## Input
- **One window:** 4 channels × 1000 samples, in order magnitude, x, y, z.
- **Units:** g, at 100 Hz (10 s).
- **Normalisation:** `(value − mean[c]) / std[c]` per channel, using the file's `input.mean` and `input.std`.

## File
```json
{
  "format": "sand-motion-cnn/1",
  "created": "2026-10-19T18:00:00Z",
  "classes": ["walking", "running", "cycling", "swimming", "lifting", "grappling", "badminton", "football", "gym_cardio", "other"],
  "input": {"channels": 4, "length": 1000, "rate_hz": 100, "mean": [0, 0, 0, 0], "std": [1, 1, 1, 1]},
  "layers": [
    {"type": "conv1d", "in": 4, "out": 32, "kernel": 9, "stride": 2, "padding": 4, "weight": [], "bias": []},
    {"type": "relu"},
    {"type": "batchnorm", "channels": 32, "mean": [], "var": [], "gamma": [], "beta": [], "eps": 1e-5},
    {"type": "gap"},
    {"type": "dense", "in": 64, "out": 64, "weight": [], "bias": []},
    {"type": "softmax"}
  ],
  "training": {"datasets": [], "windows": 0, "note": ""}
}
```

## Layers
Layers run in list order.

| type | Meaning |
|---|---|
| `conv1d` | `weight` is flat, row-major `[out][in][kernel]`; `bias` is `[out]`. Zero padding of `padding` samples on each side. Output length = `floor((L + 2·padding − kernel) / stride) + 1`. Cross-correlation, as in PyTorch `Conv1d`. |
| `relu` | max(0, x), elementwise. |
| `batchnorm` | Inference form: `gamma · (x − mean) / sqrt(var + eps) + beta`, per channel. |
| `gap` | Global average pooling over time: `[C][L]` becomes `[C]`. |
| `dense` | `weight` is flat, row-major `[out][in]`; `bias` is `[out]`. y = W·x + b. |
| `softmax` | Numerically stable: subtract the max first. |

Dropout is training-only and never appears in the file.

## The spec-44 network
```
conv1d 4→32 (k 9, s 2, p 4), relu, batchnorm
conv1d 32→32, relu, batchnorm
conv1d 32→64, relu, batchnorm
conv1d 64→64, relu, batchnorm
gap
dense 64→64, relu
dense 64→10, softmax
```
