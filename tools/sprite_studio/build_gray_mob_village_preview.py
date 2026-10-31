#!/usr/bin/env python3
"""Place the validated gray mob Walk S batch at village scale for local preview."""

import json
import tempfile
from pathlib import Path

from PIL import Image

from sprite_studio import digest, normalize_batch


ROOT = Path(__file__).resolve().parents[2]
WORKSPACE = ROOT / "art/sprite_studio"
BATCH = WORKSPACE / "batches/gray_mob_walk_s_f2f75bdecb70.json"
OUTPUT = ROOT / "godot/assets/candidates/gray_mob_gpt_v2_runtime"


def main() -> None:
    batch = json.loads(BATCH.read_text(encoding="utf-8"))
    if batch["validation_results"]["status"] != "validated":
        raise ValueError("gray mob preview requires a validated batch")
    OUTPUT.mkdir(parents=True, exist_ok=True)
    (OUTPUT / ".gdignore").touch()
    with tempfile.TemporaryDirectory() as temporary:
        frames, _ = normalize_batch(WORKSPACE, batch, Path(temporary))
        crops = []
        for frame in frames:
            image = Image.open(frame["path"]).convert("RGBA")
            bounds = image.getchannel("A").getbbox()
            crops.append(image.crop(bounds))
        scale = 55 / max(crop.height for crop in crops)
        for index, crop in enumerate(crops):
            size = (round(crop.width * scale), round(crop.height * scale))
            scaled = crop.resize(size, Image.Resampling.LANCZOS)
            canvas = Image.new("RGBA", (128, 128))
            canvas.alpha_composite(scaled, (round(64 - size[0] / 2), 112 - size[1]))
            target = OUTPUT / f"walk_s_{index:02d}.png"
            canvas.save(target)
            print(f"{target.relative_to(ROOT)} sha256={digest(target)}")


if __name__ == "__main__":
    main()
