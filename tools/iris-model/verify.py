"""Checks the Core ML iris model against the original TensorFlow Lite model.

Runs both on random crops and on drawn eyes with the iris in different places,
and fails if any output differs by more than a hundredth of a pixel. The
drawn eyes also confirm the iris center moves the way the iris does.

Usage: python verify.py iris_landmark.tflite IrisLandmark.mlpackage
"""

import sys

import coremltools as ct
import numpy as np
from ai_edge_litert.interpreter import Interpreter

TOLERANCE = 0.01


def drawn_eye(iris_x, iris_y):
    """A pale almond-shaped eye with a dark iris centered at (iris_x, iris_y)."""
    ys, xs = np.mgrid[0:64, 0:64].astype(np.float32)
    image = np.full((64, 64, 3), 0.75, np.float32)
    almond = ((xs - 32) / 20) ** 2 + ((ys - 32) / 9) ** 2 <= 1
    image[almond] = 0.95
    iris = ((xs - iris_x) ** 2 + (ys - iris_y) ** 2 <= 7 ** 2) & almond
    image[iris] = 0.3
    pupil = ((xs - iris_x) ** 2 + (ys - iris_y) ** 2 <= 3 ** 2) & almond
    image[pupil] = 0.05
    return image


def reference(interpreter, image):
    interpreter.set_tensor(interpreter.get_input_details()[0]["index"], image[None])
    interpreter.invoke()
    outputs = {d["name"]: interpreter.get_tensor(d["index"]) for d in interpreter.get_output_details()}
    return outputs["output_eyes_contours_and_brows"], outputs["output_iris"]


def main(source, converted):
    interpreter = Interpreter(model_path=source)
    interpreter.allocate_tensors()
    model = ct.models.MLModel(converted, compute_units=ct.ComputeUnit.CPU_ONLY)

    rng = np.random.default_rng(7)
    images = [rng.random((64, 64, 3), dtype=np.float32) for _ in range(5)]
    images += [drawn_eye(x, 32) for x in (24, 32, 40)]

    worst = 0.0
    centers = []
    for image in images:
        eye, iris = reference(interpreter, image)
        result = model.predict({"image": image[None]})
        worst = max(worst, np.abs(result["eyeContour"] - eye).max(), np.abs(result["iris"] - iris).max())
        centers.append(result["iris"][0, :2])
    print(f"largest difference from TensorFlow Lite: {worst:.5f} pixels")

    drawn = [f"({x:.1f}, {y:.1f})" for x, y in centers[-3:]]
    print("iris centers for irises drawn at x 24, 32, 40:", ", ".join(drawn))
    if worst > TOLERANCE:
        sys.exit("FAIL: outputs differ")
    if not centers[-3][0] < centers[-2][0] < centers[-1][0]:
        sys.exit("FAIL: iris center doesn't follow the drawn iris")
    print("ok")


if __name__ == "__main__":
    main(*sys.argv[1:3])
