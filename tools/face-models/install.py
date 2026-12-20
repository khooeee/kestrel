# /// script
# requires-python = ">=3.12,<3.13"
# dependencies = ["coremltools==9.0", "numpy==2.2.6", "safetensors==0.6.2", "torch==2.7.0", "torchvision==0.22.0"]
# ///
"""Install verified ptgaze face models locally. Run via make install-models."""

import argparse
import hashlib
from pathlib import Path
import shutil
import subprocess
import tempfile

import coremltools as ct
import numpy as np
from safetensors.torch import load_file
import torch
from torch import nn
from torchvision.models import resnet18

MODELS = {
    "eth": (
        "ETHXGaze", "ptgaze-eth-xgaze-resnet18", "5b6aebd02c7a612b50afb2e48c453f23533b8de3",
        "d1c91b2aa6a0c73856c16890d337afdecdb05563ed52182dfdb77742f1c856bc",
    ),
    "mpii": (
        "MPIIFaceGaze", "ptgaze-mpiifacegaze-resnet-simple", "766311228bc5364889387926ed361e658f90049f",
        "094f1cdd95e4e8d1b11ae63df8404095df9b1ee082d0d7e720baf323d972d2c7",
    ),
}
DEFAULT_DIR = Path.home() / "Library/Application Support/Kestrel/Models"


class MPIIFaceGaze(nn.Module):
    """Three residual stages and the spatial weighting head from ptgaze."""

    def __init__(self):
        super().__init__()
        extractor = resnet18()
        del extractor.layer4, extractor.avgpool, extractor.fc
        self.feature_extractor = extractor
        self.conv = nn.Conv2d(256, 1, 1)
        self.fc = nn.Linear(256 * 14 * 14, 2)

    def forward(self, image):
        net = self.feature_extractor
        x = net.maxpool(net.relu(net.bn1(net.conv1(image))))
        features = net.layer3(net.layer2(net.layer1(x)))
        attention = torch.relu(self.conv(features))
        weighted = features * attention
        if torch.jit.is_tracing():
            # A single 50,176-input linear layer returns zeros on some Core ML CPUs.
            # Sum two smaller products, applying the original bias exactly once.
            x = weighted.flatten(1)
            split = 128 * 14 * 14
            first = nn.functional.linear(x[:, :split], self.fc.weight[:, :split], self.fc.bias)
            second = nn.functional.linear(x[:, split:], self.fc.weight[:, split:])
            return first + second
        return self.fc(weighted.flatten(1))


class CameraInput(nn.Module):
    """Kestrel supplies planar BGR, 0 to 255. Keep per-model preprocessing in Core ML."""

    def __init__(self, network, rgb):
        super().__init__()
        self.network = network
        self.rgb = rgb
        self.register_buffer("mean", torch.tensor([0.406, 0.456, 0.485]).view(1, 3, 1, 1))
        self.register_buffer("std", torch.tensor([0.225, 0.224, 0.229]).view(1, 3, 1, 1))

    def forward(self, frame):
        image = (frame / 255 - self.mean) / self.std
        return self.network(image.flip(1) if self.rgb else image)


def convert(key, source, package):
    network = resnet18(num_classes=2) if key == "eth" else MPIIFaceGaze()
    network.load_state_dict(load_file(source))
    camera = CameraInput(network, rgb=key == "eth").eval()
    sample = torch.zeros((1, 3, 224, 224))
    traced = torch.jit.trace(camera, sample)
    model = ct.convert(
        traced, inputs=[ct.TensorType(name="image", shape=sample.shape)],
        outputs=[ct.TensorType(name="angles")], convert_to="mlprogram",
        minimum_deployment_target=ct.target.macOS15, compute_precision=ct.precision.FLOAT32,
        compute_units=ct.ComputeUnit.CPU_ONLY,
    )
    model.user_defined_metadata["kestrel"] = package.stem
    model.license = "MIT, Copyright (c) 2017 hysts. See ptgaze model card for training data terms."
    model.save(str(package))
    subprocess.run(["xcrun", "coremlcompiler", "compile", package, package.parent], check=True)
    compiled = package.with_suffix(".mlmodelc")
    verify(network, key, compiled)
    return compiled


def verify(network, key, compiled):
    """Test the compiled artifact with independent channel ordering and normalization."""
    model = ct.models.CompiledMLModel(str(compiled), compute_units=ct.ComputeUnit.CPU_ONLY)
    random = np.random.default_rng(127)
    mean = np.array([0.485, 0.456, 0.406], dtype=np.float32)
    std = np.array([0.229, 0.224, 0.225], dtype=np.float32)
    worst = 0
    for _ in range(6):
        rgb = random.uniform(0, 255, size=(224, 224, 3)).astype("f")
        normalized = (rgb / 255 - mean) / std
        expected = normalized if key == "eth" else normalized[:, :, ::-1]
        with torch.no_grad():
            angles = network(torch.from_numpy(expected.copy()).permute(2, 0, 1).unsqueeze(0)).numpy()
        bgr = rgb[:, :, ::-1].transpose(2, 0, 1)[None].copy()
        prediction = model.predict({"image": bgr})["angles"]
        if not np.isfinite(prediction).all():
            raise ValueError("Invalid gaze prediction")
        np.testing.assert_allclose(prediction, angles, rtol=0, atol=1e-4)
        worst = max(worst, np.max(np.abs(prediction - angles)))
    print(f"{key}: maximum angle difference {worst:.8f} radians", flush=True)


def install(key, directory):
    name, repo, revision, sha = MODELS[key]
    url = f"https://huggingface.co/hysts/{repo}/resolve/{revision}/model.safetensors"
    directory.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=directory) as temp:
        source = Path(temp) / "model.safetensors"
        print(f"Downloading {name} from {repo}…", flush=True)
        subprocess.run(["curl", "-fsSL", "--retry", "2", "--max-time", "300", url, "-o", source], check=True)
        if hashlib.sha256(source.read_bytes()).hexdigest() != sha:
            raise ValueError(f"Unexpected checksum for {repo}")
        compiled = convert(key, source, Path(temp) / f"{name}-v1.mlpackage")
        shutil.copyfile(Path(__file__).with_name("LICENSE.txt"), compiled / "LICENSE.txt")
        target = directory / compiled.name
        backup = Path(temp) / "previous"
        if target.exists():
            target.rename(backup)
        try:
            compiled.rename(target)
        except OSError:
            if backup.exists():
                backup.rename(target)
            raise
        print(f"Installed {target}", flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--model", choices=MODELS)
    parser.add_argument("--directory", type=Path, default=DEFAULT_DIR)
    args = parser.parse_args()
    for choice in [args.model] if args.model else MODELS:
        install(choice, args.directory)
