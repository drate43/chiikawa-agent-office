#!/usr/bin/env python3
"""Slice the six everyday action atlases into review-only 128px frames."""

import json
from pathlib import Path

from PIL import Image

from slice_gpt_walk_atlas import ROOT, HEIGHTS, separators, sha


ACTIONS = ("idle", "gathering", "studying", "waiting", "eating", "resting")


def build(character: str) -> None:
    source = ROOT / f"art/characters/{character}/gpt_actions_v1/raw/everyday_atlas_source.png"
    output = ROOT / f"godot/assets/candidates/{character}_actions_gpt_v1/everyday"
    output.mkdir(parents=True, exist_ok=True)
    atlas = Image.open(source).convert("RGBA")
    xs = separators(atlas, 2, False)
    ys = separators(atlas, 6, True)
    crops = []
    for row in range(6):
        pair = []
        for column in range(2):
            crop = atlas.crop((xs[column], ys[row], xs[column + 1], ys[row + 1]))
            alpha = crop.getchannel("A").point(lambda value: 0 if value <= 16 else value)
            crop.putalpha(alpha)
            bounds = alpha.getbbox()
            if bounds is None:
                raise ValueError(f"empty {character} {ACTIONS[row]} frame {column}")
            pair.append(crop.crop(bounds))
        crops.append(pair)
    base_height = max(crop.height for crop in crops[0])
    base_scale = HEIGHTS[character] / base_height
    contact = Image.new("RGBA", (256, 768))
    frames = []
    for row, pair in enumerate(crops):
        scale = min(base_scale, 104 / max(crop.width for crop in pair), 112 / max(crop.height for crop in pair))
        for column, crop in enumerate(pair):
            size = (round(crop.width * scale), round(crop.height * scale))
            scaled = crop.resize(size, Image.Resampling.LANCZOS)
            frame = Image.new("RGBA", (128, 128))
            frame.alpha_composite(scaled, (round(64 - size[0] / 2), 114 - size[1]))
            target = output / f"{ACTIONS[row]}_S_{column}.png"
            frame.save(target)
            contact.alpha_composite(frame, (128 * column, 128 * row))
            frames.append({"action": ACTIONS[row], "direction": "S", "frame": column, "path": target.name, "sha256": sha(target), "bbox": list(frame.getchannel("A").getbbox())})
    preview = output / "contact.png"
    contact.save(preview)
    metadata = {"character": character, "status": "review_candidate", "source": str(source.relative_to(ROOT)), "source_sha256": sha(source), "frame_size": [128, 128], "foot_y": 114, "frames": frames}
    (output / "manifest.json").write_text(json.dumps(metadata, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"{character}: {len(frames)} everyday frames, contact={preview.relative_to(ROOT)}, sha256={sha(preview)}")


if __name__ == "__main__":
    for name in HEIGHTS:
        build(name)
