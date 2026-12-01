"""Stage the editable translation against a clean Steam demo."""

import hashlib
import json
import shutil
import subprocess
from pathlib import Path
from urllib.request import urlopen


TRANSLATION = Path(__file__).resolve().parents[1] / "translation"


def sha256(data):
    return hashlib.sha256(data).hexdigest()


def prepare_payload(demo, destination):
    inputs = json.loads((TRANSLATION / "inputs.json").read_bytes())
    demo = demo.resolve(strict=True)
    for name, expected in inputs["guards"].items():
        if sha256((demo / name).read_bytes()) != expected:
            raise ValueError(f"Steam demo build {inputs['steamBuild']} required: {name} differs")

    shutil.copytree(TRANSLATION / "game", destination / "game")
    originals = {}
    for name, entry in inputs["patches"].items():
        data = (demo / name).read_bytes()
        original = entry["originalSha256"]
        if sha256(data) != original:
            raise ValueError(f"A clean Steam demo is required: {name} differs")
        file = destination / name
        file.parent.mkdir(parents=True, exist_ok=True)
        file.write_bytes(data)
        patch = (TRANSLATION / entry["file"]).read_bytes()
        subprocess.run(
            ["patch", "--batch", "--forward", "--fuzz=0", "-p1"],
            input=patch, cwd=destination, check=True, capture_output=True,
        )
        originals[name] = original

    fonts = destination / "game/vnr/fonts"
    fonts.mkdir(parents=True)
    for name, entry in inputs["fonts"].items():
        license_file = TRANSLATION / name
        if license_file.is_file():
            data = license_file.read_bytes()
        else:
            with urlopen(entry["url"], timeout=90) as response:
                data = response.read(20_000_001)
        if sha256(data) != entry["sha256"]:
            raise ValueError(f"Pinned font input differs: {name}")
        (fonts / name).write_bytes(data)

    files = {path.relative_to(destination).as_posix(): sha256(path.read_bytes())
             for path in sorted((destination / "game").rglob("*")) if path.is_file()}
    manifest = {
        "steamApp": inputs["steamApp"],
        "steamBuild": inputs["steamBuild"],
        "locales": inputs["locales"],
        "originalHashesForPatchedPaths": originals,
        "payloadSha256": files,
    }
    (destination / "candidate.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    return inputs["guards"]
