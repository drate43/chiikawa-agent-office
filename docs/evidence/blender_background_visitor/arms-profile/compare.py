"""Measure and compare cuff silhouettes at a common height and pivot."""

import json
from pathlib import Path
from runpy import run_path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent
HOOD = OUT.parent / "hood-profile"
comparison = run_path(str(HOOD / "compare.py"))
sources = {
    "User reference": comparison["REFERENCE"],
    "Hood revision": HOOD / "front/background_visitor_0001.png",
    "Arms revision": OUT / "front/background_visitor_0001.png",
}
sleeve_rows = range(113, 138)


def sleeve_edges(image):
    mask = image.getchannel("A").point(lambda alpha: 255 if alpha >= 128 else 0)
    bounds = [mask.crop((0, y, mask.width, y + 1)).getbbox() for y in sleeve_rows]
    return [[110 - row[0] for row in bounds], [row[2] - 111 for row in bounds]]


def paint_panel(images, roi, title, filename, factor):
    width, height = (roi[2] - roi[0]) * factor, (roi[3] - roi[1]) * factor
    panel = Image.new("RGB", (3 * (width + 24), height + 66), "#f7f4ef")
    draw = ImageDraw.Draw(panel)
    draw.text((12, 10), title, fill="#20232a")
    for index, (label, image) in enumerate(images.items()):
        x = 12 + index * (width + 24)
        draw.text((x, 34), label, fill="#20232a")
        art = image.crop(roi).resize((width, height), Image.Resampling.NEAREST)
        panel.paste(art, (x, 56), art)
    panel.save(OUT / filename)


def main():
    images = {label: comparison["align"](path) for label, path in sources.items()}
    expected = sleeve_edges(images["User reference"])
    metrics = {}
    for label, image in images.items():
        metrics[label] = {}
        for side, observed, target in zip(("left", "right"), sleeve_edges(image), expected):
            width = max(observed)
            tip = [y for y, value in zip(sleeve_rows, observed) if value == width]
            metrics[label][side] = {
                "tip_offset_from_pivot": width,
                "tip_center_row": round(sum(tip) / len(tip), 2),
                "mean_contour_error": round(sum(abs(a - b) for a, b in zip(observed, target)) / len(observed), 2),
            }
    preserved = {}
    for view in ("right", "rear"):
        name = f"{view}/background_visitor_0001.png"
        earlier = Image.open(HOOD / name).convert("RGBA")
        current = Image.open(OUT / name).convert("RGBA")
        preserved[view] = earlier.tobytes() == current.tobytes()
    metrics["orthographic_rgba_preserved"] = preserved
    (OUT / "measurements.json").write_text(json.dumps(metrics, indent=2) + "\n")
    paint_panel(images, (24, 102, 69, 144), "Screen left / 199 px height and common pivot",
                "left-arm-before-after.png", 5)
    paint_panel(images, (151, 102, 196, 144), "Screen right / 199 px height and common pivot",
                "right-arm-before-after.png", 5)
    paint_panel(images, (23, 0, 197, 199), "Front / 199 px height and common pivot",
                "front-comparison.png", 1)


if __name__ == "__main__":
    main()
