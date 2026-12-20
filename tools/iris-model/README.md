# Iris model

`App/Sources/Iris/IrisLandmark.mlpackage` is MediaPipe's iris landmark model,
converted from TensorFlow Lite to Core ML. These scripts rebuild it. You only
need them to change or re-check the model; the app builds without them.

The source model is `iris_landmark.tflite` from MediaPipe (Apache License 2.0,
Copyright Google LLC):

```
https://storage.googleapis.com/mediapipe-assets/modules/iris_landmark/iris_landmark.tflite?generation=1782183567532581
sha256 d1744d2a09c25f501d39eba4faff47e53ecca8852c5ce19bce8eeac39357521f
```

## Rebuild

Needs [uv](https://docs.astral.sh/uv/). coremltools 9 supports Python up to 3.12.

```sh
uv venv --python 3.12 /tmp/iris-venv
uv pip install --python /tmp/iris-venv/bin/python -r tools/iris-model/requirements.txt
mkdir -p /tmp/iris-download
curl -L -o /tmp/iris-download/iris_landmark.tflite "<URL above>"
shasum -a 256 /tmp/iris-download/iris_landmark.tflite
/tmp/iris-venv/bin/python -I tools/iris-model/convert.py /tmp/iris-download/iris_landmark.tflite App/Sources/Iris/IrisLandmark.mlpackage
/tmp/iris-venv/bin/python -I tools/iris-model/verify.py /tmp/iris-download/iris_landmark.tflite App/Sources/Iris/IrisLandmark.mlpackage
```

`convert.py` rebuilds the network layer by layer and copies the weights, keeping
the original input and outputs (renamed `image`, `eyeContour` and `iris`).
`verify.py` runs both models on random crops and drawn eyes and fails if any
point differs by more than a hundredth of a pixel.

## What the model expects

- Input: a 64 × 64 RGB crop, values 0 to 1, centered between the eye corners,
  rotated so the corners are level, 2.3 eye widths across. The eye on the
  image's right is mirrored first, so both look like the image-left eye.
- Outputs, in crop pixels with the origin top left: 71 eye and brow points
  (the first 15 outline the eye: one lid 0–8 with the corners at 0 and 8, the
  other lid 9–14) and 5 iris points, center first.

KestrelCore's `EyeCrop`, `EyeCropSampler` and `IrisModelOutput` implement this.
