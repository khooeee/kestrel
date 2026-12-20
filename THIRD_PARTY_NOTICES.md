# Third-party notices

Kestrel is MIT licensed (see [LICENSE](LICENSE)). It also ships the following.

## MediaPipe Iris landmark model

`App/Sources/Iris/IrisLandmark.mlpackage` is MediaPipe's iris landmark model
(`iris_landmark.tflite`), converted from TensorFlow Lite to Core ML. The
network and its weights are unchanged; only the file format differs. See
`tools/iris-model` for how it was converted.

Copyright Google LLC. Licensed under the Apache License, Version 2.0; the full
text is in [LICENSES/Apache-2.0.txt](LICENSES/Apache-2.0.txt).

Source: https://github.com/google-ai-edge/mediapipe
