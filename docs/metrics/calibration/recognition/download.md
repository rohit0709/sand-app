# Getting the data and running the pipeline

Everything lives outside git, under `~/sand-data/` (datasets, windows, models). Run from `docs/metrics/calibration/recognition/`.

## 1. Python environment
```bash
/opt/homebrew/bin/python3.11 -m venv .venv      # Python 3.9+ also works; .venv is git-ignored
.venv/bin/pip install -r requirements.txt
```

## 2. Datasets (all CC BY 4.0, no form needed)
Each goes in `~/sand-data/datasets/<name>/`. The UCI and Oxford servers do not support resume, so a dropped connection means starting that file again (check with `unzip -tq`).

| Folder | Download | Unpack |
|---|---|---|
| `pamap2/` | https://archive.ics.uci.edu/static/public/231/pamap2+physical+activity+monitoring.zip (656 MB) | `unzip pamap2.zip`, then `unzip PAMAP2_Dataset.zip`; files end up under `PAMAP2_Dataset/Protocol/subject10X.dat` |
| `wisdm2019/` | https://archive.ics.uci.edu/static/public/507/wisdm+smartphone+and+smartwatch+activity+and+biometrics+dataset.zip (296 MB) | `unzip` twice (the zip holds `wisdm-dataset.zip`); the code reads `wisdm-dataset/raw/watch/accel/` |
| `capture24/` | https://ora.ox.ac.uk/objects/uuid:99d7c092-d865-4a19-b096-cc16440cd001/files/rpr76f381b (6.4 GB, stored not compressed) | `unzip`; the code reads `P*.csv.gz` anywhere below the folder |
| `recgym/` | https://archive.ics.uci.edu/static/public/1128/recgym:+gym+workouts+recognition+dataset+with+imu+and+capacitive+sensor-7.zip (103 MB) | **Skipped:** on 2026-10-19 the file the server returned was corrupt (the first ~60 MB are zeros, `unzip -t` fails; the same bytes came twice). `harmonise.py` already has the loader. Retry later; if it unpacks to `recgym/RecGym.csv`, run `python harmonise.py recgym`, and check the column names and units first (see recognition-datasets.md) |

Datasets not downloaded, and why, are in `docs/metrics/recognition-datasets.md`.

## 3. Run
```bash
.venv/bin/python harmonise.py      # ~/sand-data/datasets/windows/*.npz
.venv/bin/python train.py          # results.md, ~/sand-data/models/motion-cnn-public-v1.pt
.venv/bin/python export.py         # ~/sand-data/models/motion-cnn-public-v1.json + numpy self-check
```
`harmonise.py` takes dataset names to do just those (`python harmonise.py wisdm2019`). `train.py --epochs N --seed S` changes the schedule and the subject split.
