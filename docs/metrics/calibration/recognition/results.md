# Results: motion model on public data (task 020)

Datasets: capture24, pamap2, wisdm2019. Seed 0, 10 epochs, Adam lr 1e-3, class-weighted cross-entropy.
Evaluation is leave-subjects-out: 42 held-out subjects (142942 training windows, 37734 test windows).
**Held-out accuracy: 0.840** (windows). Balanced accuracy over classes with test data: 0.835.

| Class | Windows (all) | Subjects (all) | Train windows | Test windows | Precision | Recall |
|---|---|---|---|---|---|---|
| walking | 114177 | 210 | 92349 | 21828 | 0.898 | 0.850 |
| running | 3671 | 62 | 2883 | 788 | 0.767 | 0.826 |
| cycling | 17789 | 49 | 11414 | 6375 | 0.920 | 0.864 |
| swimming | 0 | 0 | 0 | 0 | n/a | n/a |
| lifting | 0 | 0 | 0 | 0 | n/a | n/a |
| grappling | 0 | 0 | 0 | 0 | n/a | n/a |
| badminton | 0 | 0 | 0 | 0 | n/a | n/a |
| football | 0 | 0 | 0 | 0 | n/a | n/a |
| gym_cardio | 0 | 0 | 0 | 0 | n/a | n/a |
| other | 45039 | 211 | 36296 | 8743 | 0.683 | 0.800 |

Classes with no windows have no public data; they come from the owner's sessions (see docs/metrics/recognition-datasets.md).

Confusion table (rows true, columns predicted; test windows):

| true \ pred | walking | running | cycling | swimming | lifting | grappling | badminton | football | gym_cardio | other |
|---|---|---|---|---|---|---|---|---|---|---|
| walking | 18545 | 172 | 379 | 0 | 0 | 0 | 0 | 0 | 0 | 2732 |
| running | 61 | 651 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 76 |
| cycling | 424 | 1 | 5509 | 0 | 0 | 0 | 0 | 0 | 0 | 441 |
| swimming | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| lifting | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| grappling | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| badminton | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| football | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| gym_cardio | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| other | 1623 | 25 | 101 | 0 | 0 | 0 | 0 | 0 | 0 | 6994 |

Held-out subjects: capture24:P001, capture24:P003, capture24:P006, capture24:P010, capture24:P023, capture24:P034, capture24:P039, capture24:P040, capture24:P058, capture24:P064, capture24:P068, capture24:P076, capture24:P079, capture24:P082, capture24:P083, capture24:P086, capture24:P088, capture24:P097, capture24:P100, capture24:P104, capture24:P107, capture24:P111, capture24:P115, capture24:P117, capture24:P122, capture24:P127, capture24:P132, capture24:P133, capture24:P140, capture24:P149, pamap2:106, pamap2:108, wisdm2019:1606, wisdm2019:1615, wisdm2019:1616, wisdm2019:1618, wisdm2019:1625, wisdm2019:1626, wisdm2019:1629, wisdm2019:1633, wisdm2019:1638, wisdm2019:1640

## Version 2: random 3-D rotation augmentation (task 022)

Same split and seed as v1 (0), 10 epochs, same network. Every training window's x/y/z is rotated by a fresh uniform random 3-D rotation each epoch (magnitude unchanged). x/y/z share one normalisation (mean -0.094 g, std 0.636 g), so the normalisation does not encode an axis either.

| Held-out accuracy | v1 | v2 |
|---|---|---|
| plain test windows | 0.840 | 0.819 |
| each test window randomly rotated | 0.780 | 0.815 |

v2 per-class precision and recall (plain test windows):

| Class | Test windows | Precision | Recall |
|---|---|---|---|
| walking | 21828 | 0.902 | 0.799 |
| running | 788 | 0.859 | 0.753 |
| cycling | 6375 | 0.879 | 0.913 |
| other | 8743 | 0.634 | 0.804 |

v2 confusion table (rows true, columns predicted):

| true \ pred | walking | running | cycling | swimming | lifting | grappling | badminton | football | gym_cardio | other |
|---|---|---|---|---|---|---|---|---|---|---|
| walking | 17442 | 91 | 629 | 0 | 0 | 0 | 0 | 0 | 0 | 3666 |
| running | 36 | 593 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 159 |
| cycling | 323 | 1 | 5823 | 0 | 0 | 0 | 0 | 0 | 0 | 228 |
| swimming | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| lifting | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| grappling | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| badminton | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| football | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| gym_cardio | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| other | 1534 | 5 | 172 | 0 | 0 | 0 | 0 | 0 | 0 | 7032 |

### Desk check on the owner's strap (`axis_check.py`)

30 minutes of sitting at a desk with a short spell of moving about (1800 strap seconds, 359 ten-second windows, 50 % overlap). Windows with magnitude std below 0.02 g are dropped as still: 69.1 % dropped, 111 kept. Mean acceleration vector over all samples (strap axes): x 0.295 g, y 0.335 g, z 0.636 g (length 0.78 g).

| Predicted class (non-still windows) | v1 | v2 |
|---|---|---|
| other | 92.8 % (103) | 93.7 % (104) |
| walking | 7.2 % (8) | 6.3 % (7) |
| running, cycling | 0 % | 0 % |

Both models call the desk recording `other`, with no running or cycling. The recording is too sedentary to tell the two apart, so it is a sanity check, not evidence that v1 was safe on the strap's axes; the rotated-test row above is the stronger evidence for v2.
