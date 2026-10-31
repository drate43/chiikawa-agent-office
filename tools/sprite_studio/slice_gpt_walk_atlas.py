#!/usr/bin/env python3
"""Slice three GPT walk atlases into aligned, review-only Godot candidate frames."""

import hashlib
import json
from collections import deque
from pathlib import Path

from PIL import Image, ImageFilter


ROOT = Path(__file__).resolve().parents[2]
DIRECTIONS = ("N", "NE", "E", "SE", "S")
HEIGHTS = {"chiikawa": 104, "hachiware": 104, "usagi": 112}


def main_component(image: Image.Image) -> Image.Image:
    alpha = image.getchannel("A")
    width, height = image.size
    pixels = alpha.load()
    seen = bytearray(width * height)
    largest = []
    for y in range(height):
        for x in range(width):
            index = y * width + x
            if seen[index] or pixels[x, y] <= 64:
                continue
            seen[index] = 1
            queue = deque([index])
            component = []
            while queue:
                current = queue.popleft()
                component.append(current)
                cx, cy = current % width, current // width
                for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
                    neighbor = ny * width + nx
                    if 0 <= nx < width and 0 <= ny < height and not seen[neighbor] and pixels[nx, ny] > 64:
                        seen[neighbor] = 1
                        queue.append(neighbor)
            if len(component) > len(largest):
                largest = component
    if not largest:
        raise ValueError("atlas cell has no visible figure")
    mask = Image.new("L", image.size)
    mask_pixels = mask.load()
    for index in largest:
        mask_pixels[index % width, index // width] = 255
    mask = mask.filter(ImageFilter.MaxFilter(5))
    alpha = Image.composite(alpha, Image.new("L", image.size), mask)
    alpha = alpha.point(lambda value: 0 if value <= 16 else value)
    image.putalpha(alpha)
    return image.crop(alpha.getbbox())


def sha(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def separators(atlas: Image.Image, parts: int, vertical: bool) -> list[int]:
    alpha = atlas.getchannel("A")
    width, height = atlas.size
    pixels = alpha.load()
    length = height if vertical else width
    cross = width if vertical else height
    result = [0]
    for part in range(1, parts):
        expected = round(length * part / parts)
        radius = round(length / parts * 0.3)
        empty = []
        for coordinate in range(expected - radius, expected + radius + 1):
            count = sum((pixels[other, coordinate] if vertical else pixels[coordinate, other]) > 128 for other in range(cross))
            if count == 0:
                empty.append(coordinate)
        if not empty:
            raise ValueError(f"no transparent divider near {expected}")
        runs = []
        start = previous = empty[0]
        for coordinate in empty[1:]:
            if coordinate > previous + 1:
                runs.append((start, previous))
                start = coordinate
            previous = coordinate
        runs.append((start, previous))
        start, end = min(runs, key=lambda run: abs((run[0] + run[1]) / 2 - expected))
        result.append(round((start + end) / 2))
    return result + [length]


def build(character: str) -> None:
    source = ROOT / f"art/characters/{character}/gpt_walk_v3/raw/walk_atlas_source.png"
    output = ROOT / f"godot/assets/candidates/{character}_walk_gpt_v3"
    output.mkdir(parents=True, exist_ok=True)
    atlas = Image.open(source).convert("RGBA")
    xs = separators(atlas, 4, False)
    ys = separators(atlas, 5, True)
    crops = []
    for row in range(5):
        for column in range(4):
            bounds = (xs[column], ys[row], xs[column + 1], ys[row + 1])
            crops.append(main_component(atlas.crop(bounds)))
    scale = min(HEIGHTS[character] / max(crop.height for crop in crops), 104 / max(crop.width for crop in crops))
    sheet = Image.new("RGBA", (128 * 4, 128 * 5))
    frames = []
    for index, crop in enumerate(crops):
        size = (round(crop.width * scale), round(crop.height * scale))
        scaled = crop.resize(size, Image.Resampling.LANCZOS)
        frame = Image.new("RGBA", (128, 128))
        frame.alpha_composite(scaled, (round(64 - size[0] / 2), 114 - size[1]))
        direction, number = DIRECTIONS[index // 4], index % 4
        target = output / f"walk_{direction}_{number}.png"
        frame.save(target)
        sheet.alpha_composite(frame, (number * 128, index // 4 * 128))
        frames.append({"direction": direction, "frame": number, "path": target.name, "sha256": sha(target), "bbox": list(frame.getchannel("A").getbbox())})
    contact = output / "contact.png"
    sheet.save(contact)
    metadata = {"character": character, "status": "review_candidate", "source": str(source.relative_to(ROOT)), "source_sha256": sha(source), "frame_size": [128, 128], "foot_y": 114, "drawn_directions": list(DIRECTIONS), "frames": frames}
    (output / "manifest.json").write_text(json.dumps(metadata, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"{character}: 20 frames, contact={contact.relative_to(ROOT)}, sha256={sha(contact)}")


if __name__ == "__main__":
    for name in HEIGHTS:
        build(name)
