"""Compare outlines at a common height and ground pivot."""

import json
from pathlib import Path
from statistics import mean

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent
ROOT = OUT.parents[3]
REFERENCE = ROOT / "art/characters/residents/pajama_resident_lavender_reference_edit_20261026.png"
BEFORE = OUT.parent / "sleeves-model/front/background_visitor_0001.png"
AFTER = OUT / "front/background_visitor_0001.png"
HEIGHT = 199
BASELINE = 197
COLORS = {"Reference": "#222734", "Before": "#cd4967", "After": "#087d83"}


def align(path):
    image = Image.open(path).convert("RGBA")
    bounds = image.getchannel("A").point(lambda alpha: 255 if alpha >= 128 else 0).getbbox()
    crop = image.crop(bounds)
    scale = HEIGHT / crop.height
    crop = crop.resize((round(crop.width * scale), HEIGHT), Image.Resampling.LANCZOS)
    if path == REFERENCE:
        # No authored pivot: infer the same one-pixel-before-bottom convention.
        pivot_x, pivot_y = crop.width / 2, BASELINE
    else:
        manifest = json.loads(path.with_name("sprites.json").read_text())
        asset = next(iter(manifest["assets"].values()))
        source_x, source_y = asset["frames"][0]["pivot"]
        pivot_x, pivot_y = (source_x - bounds[0]) * scale, (source_y - bounds[1]) * scale
    output = Image.new("RGBA", (220, 205))
    output.paste(crop, (round(110 - pivot_x), round(BASELINE - pivot_y)))
    return output


def row_edges(mask, rows):
    return [mask.crop((0, y, mask.width, y + 1)).getbbox() for y in rows]


def contours(image):
    mask = image.getchannel("A").point(lambda alpha: 255 if alpha >= 128 else 0)
    face = Image.new("L", image.size)
    face.putdata([
        255 if a >= 128 and 67 <= r <= 133 and 85 <= g <= 153 and 90 <= b <= 163
        and g >= r + 4 and abs(b - g) < 32 else 0
        for r, g, b, a in image.getdata()
    ])
    result = {
        "Crown": [(x, mask.crop((x, 0, x + 1, 25)).getbbox()[1]) for x in range(82, 139)],
    }
    for name, shape, start, stop in (
        ("Cheek", mask, 27, 105),
        ("Lower junction", mask, 105, 115),
        ("Body", mask, 140, 179),
        ("Face", face, 29, 129),
    ):
        rows = list(range(start, stop))
        boxes = row_edges(shape, rows)
        result[f"{name} left"] = [(box[0], y) for y, box in zip(rows, boxes) if box]
        result[f"{name} right"] = [(box[2] - 1, y) for y, box in zip(rows, boxes) if box]
    return result


def metric(reference, candidate, name):
    if name == "Crown":
        return round(mean(abs(a[1] - b[1]) for a, b in zip(reference, candidate)), 2)
    expected = {y: x for x, y in reference}
    errors = [abs(x - expected[y]) for x, y in candidate if y in expected]
    return round(mean(errors), 2)


def main():
    images = {key: align(path) for key, path in zip(COLORS, (REFERENCE, BEFORE, AFTER))}
    data = {key: contours(image) for key, image in images.items()}
    stats = {
        key: {name: metric(data["Reference"][name], points, name) for name, points in data[key].items()}
        for key in ("Before", "After")
    }
    (OUT / "contour-measurements.json").write_text(json.dumps(stats, indent=2) + "\n")
    panel = Image.new("RGB", (1040, 810), "#f7f4ef")
    draw = ImageDraw.Draw(panel)
    draw.text((24, 16), "Front orthographic comparison / 199 px tall / common ground pivot", fill="#222734")
    for index, (key, color) in enumerate(COLORS.items()):
        x = 25 + index * 180
        draw.line((x, 44, x + 25, 44), fill=color, width=3)
        draw.text((x + 33, 38), key, fill=color)
    for index, (label, names) in enumerate((
        ("Hood only: crown / cheeks / lower junction", ("Crown", "Cheek", "Lower junction")),
        ("Face boundary only", ("Face",)),
        ("Body sides only", ("Body",)),
    )):
        x = 24 + index * 345
        draw.text((x, 79), label, fill="#222734")
        for key, paths in data.items():
            for name, points in paths.items():
                if name.startswith(names):
                    draw.line([(x + u * 1.4, 101 + v * 1.4) for u, v in points], fill=COLORS[key], width=2)
        draw.line((x + 142, 377, x + 166, 377), fill="#6e6a66")
    for index, (key, art) in enumerate(images.items()):
        x = 24 + index * 345
        draw.text((x, 413), key, fill=COLORS[key])
        art = art.resize((330, 308), Image.Resampling.NEAREST)
        panel.paste(art, (x, 438), art)
    draw.text((24, 777), "User reference pivot estimated between the feet. One color per source.", fill="#222734")
    panel.save(OUT / "front-outline-overlay.png")
    comparison = panel.crop((0, 400, panel.width, panel.height))
    comparison.save(OUT / "front-comparison.png")


if __name__ == "__main__":
    main()
