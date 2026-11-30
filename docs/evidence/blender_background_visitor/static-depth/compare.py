"""Lay out equal-scale Blender renders and separately labelled reference evidence."""

import json
from pathlib import Path
import sys

from PIL import Image, ImageDraw, ImageFont

OUT = Path(__file__).resolve().parent
ROOT = OUT.parents[3]
ART = ROOT / "art/characters/residents/pajama_resident_lavender_reference_edit_20261026.png"
VIEWS = ("front", "quarter", "right", "left", "rear")
FILENAME = "background_visitor_0001.png"
FONT_NAME = "/System/Library/Fonts/Supplemental/Arial.ttf"


def label(draw, point, words, size=18, fill="#222738"):
    draw.text(point, words, font=ImageFont.truetype(FONT_NAME, size), fill=fill)


def place(panel, image, x, y, max_size):
    area = image.convert("RGBA")
    area.thumbnail(max_size, Image.Resampling.LANCZOS)
    panel.paste(area, (x, y), area)


def metrics(image):
    alpha = image.getchannel("A").point(lambda value: 255 if value >= 128 else 0)
    bounds = alpha.getbbox()
    rows = {}
    for row in (70, 100, 140, 165, 180, 211):
        width = alpha.crop((0, row, 256, row + 1)).getbbox()
        rows[row] = width[2] - width[0]
    return {"width": bounds[2] - bounds[0], "height": bounds[3] - bounds[1], "row_widths": rows}


def main():
    baseline, primary, still_127 = map(Path, sys.argv[1:])
    panel = Image.new("RGB", (1390, 1254), "#f6f2ec")
    draw = ImageDraw.Draw(panel)
    label(draw, (25, 17), "Lavender hood resident / static Blender model", 30)
    label(draw, (25, 58), "Same orthographic scale, 256 px canvas and ground pivot for every model view.", 19)
    measurements = {}
    for row, (stage, directory) in enumerate((("Before", baseline), ("Depth revision", OUT / "after"))):
        y = 104 + row * 285
        label(draw, (25, y), stage, 19)
        measurements[stage] = {}
        for index, name in enumerate(VIEWS):
            x = 22 + index * 274
            image = Image.open(directory / name / FILENAME).convert("RGBA")
            measurements[stage][name] = metrics(image)
            label(draw, (x + 146, y), {"quarter": "45°", "right": "Right", "left": "Left"}.get(name, name.title()))
            draw.rectangle((x, y + 24, x + 255, y + 279), fill="#fcfaf8")
            panel.paste(image, (x, y + 24), image)
            draw.line((x + 65, y + 250, x + 191, y + 250), fill="#b9afa4")
    label(draw, (25, 689), "Reference evidence / separately sized to show details", 22)
    references = [
        ("User-provided front edit", Image.open(ART).convert("RGBA"), None),
        ("Episode 144 / named team", Image.open(primary / "144.jpg"), (143, 165, 580, 356)),
        ("Official plush / front", Image.open(primary / "merch1.jpg"), (107, 139, 307, 398)),
        ("Official plush / rear", Image.open(primary / "merch6.jpg"), (112, 143, 305, 403)),
        ("Episode 127 / similar figure", Image.open(still_127), (262, 398, 398, 540)),
    ]
    for index, (title, picture, crop) in enumerate(references):
        x = 25 + index * 274
        label(draw, (x, 729), title, 16)
        if crop is None:
            picture = picture.crop(picture.getchannel("A").point(lambda value: 255 if value >= 128 else 0).getbbox())
        else:
            picture = picture.crop(crop)
        place(panel, picture, x + 7, 759, (250, 218))
    # Detail row uses the same normalized scale and crop for user edit and Blender fronts.
    user = Image.open(ART).convert("RGBA")
    user = user.crop(user.getchannel("A").point(lambda value: 255 if value >= 128 else 0).getbbox())
    strip = [("User edit", user)]
    for stage, directory in (("Before", baseline), ("Depth revision", OUT / "after")):
        front = Image.open(directory / "front" / FILENAME).convert("RGBA")
        strip.append((stage, front.crop(front.getbbox())))
    for index, (title, picture) in enumerate(strip):
        x = 24 + index * 450
        label(draw, (x, 1002), title + " / front details", 16)
        picture = picture.resize((round(picture.width * 200 / picture.height), 200), Image.Resampling.LANCZOS)
        for j, (top, bottom, caption) in enumerate(((0, 37, "Ears / hood"), (37, 112, "Face border"), (112, 200, "Arms / buttons / feet"))):
            tile = picture.crop((0, top, picture.width, bottom))
            place(panel, tile, x + j * 142, 1040, (136, 154))
            label(draw, (x + j * 142, 1205), caption, 12)
    panel.save(OUT / "comparison.png")
    (OUT / "silhouette.json").write_text(json.dumps(measurements, indent=2) + "\n")


if __name__ == "__main__":
    main()
