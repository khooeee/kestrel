# /// script
# requires-python = ">=3.12,<3.13"
# dependencies = ["coremltools==9.0", "openvino==2025.4.0", "numpy==2.2.6"]
# ///
"""Rebuild and verify Intel's gaze-estimation-adas-0002 with uv run tools/intel-model/convert.py."""

import hashlib
from pathlib import Path
import subprocess
import xml.etree.ElementTree as ET

import coremltools as ct
from coremltools.converters.mil import Builder as mb
import numpy as np
import openvino as ov

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "build/intel"
URL = "https://storage.openvinotoolkit.org/repositories/open_model_zoo/2023.0/models_bin/1/gaze-estimation-adas-0002/FP32/"
DIGESTS = {
    "xml": "2c70fa1448aa923869b96848f1d218ac2efab5f718a57b486d7256c46853726fde71e3165398458e973200612e17529c",
    "bin": "044e39075331a7e5b3a7da7a39ccc40defda03326375295aa091b273e7395b3ab92db076d7828b9a68795fd496b572c8",
}


def fetch():
    SOURCE.mkdir(exist_ok=True, parents=True)
    for ext, digest in DIGESTS.items():
        path = SOURCE / f"gaze.{ext}"
        if not path.exists():
            subprocess.run(["curl", "-fsSL", URL + f"gaze-estimation-adas-0002.{ext}", "-o", path], check=True)
        if hashlib.sha384(path.read_bytes()).hexdigest() != digest:
            raise ValueError(f"Unexpected file: {path}")


def build():
    network = ET.parse(SOURCE / "gaze.xml")
    weights = (SOURCE / "gaze.bin").read_bytes()
    edges = {}
    for edge in network.findall("edges/edge"):
        edges.setdefault(edge.get("to-layer"), {})[int(edge.get("to-port"))] = edge.get("from-layer")

    def integers(value):
        return [int(x) for x in value.split(",")]

    eye = (1, 3, 60, 60)

    @mb.program(input_specs=[mb.TensorSpec(shape=eye), mb.TensorSpec(shape=eye), mb.TensorSpec(shape=(1, 3))])
    def network_program(left_eye_image, right_eye_image, head_pose_angles):
        inputs = locals()
        outputs = {}
        for node in network.findall("layers/layer"):
            index = node.get("id")
            kind = node.get("type")
            data = node.find("data")
            ports = edges.get(index, {})
            args = [outputs[ports[i]] for i in range(len(ports))]
            if kind == "Parameter":
                value = inputs[node.get("name")]
            elif kind == "Const":
                dtype = {"f32": "<f4", "i64": "<i8"}[data.get("element_type")]
                start = int(data.get("offset"))
                raw = weights[start:start + int(data.get("size"))]
                value = np.frombuffer(raw, dtype).reshape(integers(data.get("shape")))
            elif kind == "Convolution":
                pad = integers(data.get("pads_begin"))
                value = mb.conv(x=args[0], weight=args[1], strides=integers(data.get("strides")),
                                pad_type="custom", pad=[pad[0], pad[0], pad[1], pad[1]])
            elif kind in ("Add", "Multiply"):
                operation = mb.add if kind == "Add" else mb.mul
                value = operation(x=args[0], y=args[1])
            elif kind == "ReLU":
                value = mb.relu(x=args[0])
            elif kind == "Concat":
                value = mb.concat(values=args, axis=1)
            elif kind == "Reshape":
                value = mb.reshape(x=args[0], shape=[1, -1])
            elif kind == "Unsqueeze":
                value = mb.expand_dims(x=args[0], axes=args[1].astype(np.int32))
            else:
                raise ValueError(kind)
            outputs[index] = value
            # Only two singleton spatial dimensions remain. Collapse both at once.
            if index == "129":
                return mb.reshape(x=value, shape=[1, 3], name="gaze_vector")

    return ct.convert(network_program, convert_to="mlprogram", minimum_deployment_target=ct.target.macOS15,
                      compute_precision=ct.precision.FLOAT32, compute_units=ct.ComputeUnit.CPU_ONLY)


def verify(model):
    reference = ov.Core().compile_model(SOURCE / "gaze.xml", "CPU", {"INFERENCE_PRECISION_HINT": "f32"})
    random = np.random.default_rng(33)
    max_error = 0
    for _ in range(20):
        inputs = {name: random.uniform(0, 255, (1, 3, 60, 60)).astype("f")
                  for name in ["left_eye_image", "right_eye_image"]}
        inputs["head_pose_angles"] = random.uniform(-30, 30, (1, 3)).astype("f")
        expected = reference(inputs)[0]
        actual = model.predict(inputs)["gaze_vector"]
        np.testing.assert_allclose(expected, actual, atol=1e-4, rtol=0)
        max_error = max(max_error, np.max(np.abs(expected - actual)))
    print(f"Max absolute difference over 20 cases: {max_error:.8f}")


if __name__ == "__main__":
    fetch()
    model = build()
    verify(model)
    model.short_description = "Intel gaze-estimation-adas-0002, converted to Core ML. Apache License 2.0."
    model.save(str(ROOT / "App/Sources/Models/IntelGaze.mlpackage"))
