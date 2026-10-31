#!/usr/bin/env python3
"""Align two scene-guided Chiikawa weed-pulling poses for visual review."""

from pathlib import Path

from PIL import Image


ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "art/characters/chiikawa/actions/grass_pull_gpt_v2"
OUTPUT = ROOT / "godot/assets/candidates/chiikawa_grass_pull_gpt_v2"
NAMES = ("grip_scene_reference_raw.png", "tug_scene_reference_raw.png")


def main() -> None:
    crops = []
    for name in NAMES:
        image = Image.open(SOURCE / name).convert("RGBA")
        alpha = image.getchannel("A").point(lambda value: 0 if value <= 16 else value)
        image.putalpha(alpha)
        crops.append(image.crop(alpha.getbbox()))
    scale = min(85 / max(crop.height for crop in crops), 100 / max(crop.width for crop in crops))
    OUTPUT.mkdir(parents=True, exist_ok=True)
    contact = Image.new("RGBA", (256, 128))
    for index, crop in enumerate(crops):
        size = (round(crop.width * scale), round(crop.height * scale))
        crop = crop.resize(size, Image.Resampling.LANCZOS)
        frame = Image.new("RGBA", (128, 128))
        frame.alpha_composite(crop, (round(64 - size[0] / 2), 114 - size[1]))
        frame.save(OUTPUT / f"grass_pull_S_{index}.png")
        contact.alpha_composite(frame, (index * 128, 0))
    contact.save(OUTPUT / "contact.png")


if __name__ == "__main__":
    main()
