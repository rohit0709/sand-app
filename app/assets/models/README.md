# Models bundled into your build

`motion-cnn.json` (format `sand-motion-cnn/1`, see `docs/metrics/calibration/recognition/model-format.md`) goes here. It is the wrist-motion classifier trained in tasks 020/022 and kept in `~/sand-data/models/`; copy the newest `motion-cnn-public-v*.json` here as `motion-cnn.json`. It is not committed. Its licence follows the licences of the public datasets it was trained on.

Without the file, SAND works as before and shows no wrist-motion guess.
