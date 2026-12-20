"""Converts MediaPipe's iris landmark model from TensorFlow Lite to Core ML.

Rebuilds the network layer by layer with coremltools, copying the weights, so
Core ML runs it natively. The Core ML model keeps the original
input and outputs:

  image       float32 [1, 64, 64, 3]  RGB eye crop, values 0 to 1
  eyeContour  float32 [1, 213]        71 eye and brow points, x y z each
  iris        float32 [1, 15]         5 iris points (center first), x y z each

Points are in pixels of the 64 x 64 crop, origin top left.

Usage: python convert.py iris_landmark.tflite IrisLandmark.mlpackage
"""

import sys

import coremltools as ct
import numpy as np
import tflite
from coremltools.converters.mil import Builder as mb

OPERATORS = {value: name for name, value in vars(tflite.BuiltinOperator).items() if not name.startswith("_")}


class Graph:
    """Reads tensors, weights and layers out of a .tflite file."""

    def __init__(self, path):
        self.model = tflite.Model.GetRootAsModel(open(path, "rb").read(), 0)
        self.graph = self.model.Subgraphs(0)

    def operators(self):
        for index in range(self.graph.OperatorsLength()):
            op = self.graph.Operators(index)
            code = self.model.OperatorCodes(op.OpcodeIndex())
            name = OPERATORS[max(code.BuiltinCode(), code.DeprecatedBuiltinCode())]
            inputs = [op.Inputs(i) for i in range(op.InputsLength())]
            outputs = [op.Outputs(i) for i in range(op.OutputsLength())]
            yield name, op, inputs, outputs

    def weights(self, index):
        tensor = self.graph.Tensors(index)
        data = self.model.Buffers(tensor.Buffer()).DataAsNumpy()
        dtype = {tflite.TensorType.FLOAT32: np.float32, tflite.TensorType.INT32: np.int32}[tensor.Type()]
        return data.view(dtype).reshape(tensor.ShapeAsNumpy())

    def name(self, index):
        return self.graph.Tensors(index).Name().decode()

    def input_index(self):
        return self.graph.Inputs(0)

    def output_indices(self):
        return [self.graph.Outputs(i) for i in range(self.graph.OutputsLength())]


def options(op, kind):
    table = op.BuiltinOptions()
    parsed = kind()
    parsed.Init(table.Bytes, table.Pos)
    return parsed


def padding(parsed):
    return "same" if parsed.Padding() == tflite.Padding.SAME else "valid"


def activate(x, parsed):
    function = parsed.FusedActivationFunction()
    if function == tflite.ActivationFunctionType.NONE:
        return x
    if function == tflite.ActivationFunctionType.RELU:
        return mb.relu(x=x)
    raise ValueError(f"unsupported fused activation {function}")


def layer(graph, name, op, inputs, values):
    """Builds one TensorFlow Lite layer as Core ML ops on NCHW tensors."""
    x = values[inputs[0]]
    if name == "CONV_2D":
        parsed = options(op, tflite.Conv2DOptions)
        kernel = graph.weights(inputs[1]).transpose(0, 3, 1, 2)
        y = mb.conv(
            x=x, weight=kernel, bias=graph.weights(inputs[2]),
            strides=[parsed.StrideH(), parsed.StrideW()],
            dilations=[parsed.DilationHFactor(), parsed.DilationWFactor()],
            pad_type=padding(parsed),
        )
        return activate(y, parsed)
    if name == "DEPTHWISE_CONV_2D":
        parsed = options(op, tflite.DepthwiseConv2DOptions)
        kernel = graph.weights(inputs[1])  # [1, kh, kw, channels]
        channels = kernel.shape[3]
        y = mb.conv(
            x=x, weight=kernel[0].transpose(2, 0, 1)[:, None, :, :], bias=graph.weights(inputs[2]),
            strides=[parsed.StrideH(), parsed.StrideW()],
            dilations=[parsed.DilationHFactor(), parsed.DilationWFactor()],
            pad_type=padding(parsed), groups=channels // parsed.DepthMultiplier(),
        )
        return activate(y, parsed)
    if name == "PRELU":
        return mb.prelu(x=x, alpha=graph.weights(inputs[1]).reshape(-1))
    if name == "ADD":
        return activate(mb.add(x=x, y=values[inputs[1]]), options(op, tflite.AddOptions))
    if name == "MAX_POOL_2D":
        parsed = options(op, tflite.Pool2DOptions)
        y = mb.max_pool(
            x=x, kernel_sizes=[parsed.FilterHeight(), parsed.FilterWidth()],
            strides=[parsed.StrideH(), parsed.StrideW()], pad_type=padding(parsed),
        )
        return activate(y, parsed)
    if name == "PAD":
        n, h, w, c = graph.weights(inputs[1])  # NHWC before/after pairs
        return mb.pad(x=x, pad=np.concatenate([n, c, h, w]).astype(np.int32), mode="constant", constant_val=0.0)
    if name == "RESHAPE":
        # Only the final 1 x 1 outputs are reshaped, where NCHW and NHWC agree.
        return mb.reshape(x=x, shape=[1, -1])
    raise ValueError(f"unsupported layer {name}")


def build(graph):
    output_names = {graph.output_indices()[0]: "eyeContour", graph.output_indices()[1]: "iris"}

    @mb.program(input_specs=[mb.TensorSpec(shape=(1, 64, 64, 3))])
    def program(image):
        values = {graph.input_index(): mb.transpose(x=image, perm=[0, 3, 1, 2])}
        for name, op, inputs, outputs in graph.operators():
            values[outputs[0]] = layer(graph, name, op, inputs, values)
        return tuple(mb.identity(x=values[index], name=output_names[index]) for index in graph.output_indices())

    return program


def main(source, destination):
    graph = Graph(source)
    model = ct.convert(
        build(graph),
        convert_to="mlprogram",
        minimum_deployment_target=ct.target.macOS15,
        compute_precision=ct.precision.FLOAT32,
    )
    model.short_description = "MediaPipe Iris landmark model, converted to Core ML. Apache License 2.0, Copyright Google LLC."
    model.input_description["image"] = "RGB eye crop, 64 x 64, values 0 to 1, NHWC"
    model.output_description["eyeContour"] = "71 eye and brow points (x, y, z) in crop pixels"
    model.output_description["iris"] = "5 iris points (x, y, z) in crop pixels, center first"
    model.save(destination)


if __name__ == "__main__":
    main(*sys.argv[1:3])
