"""Measure the front views and create a same-height review sheet (requires Pillow)."""

import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

OUTPUT = Path(__file__).resolve().parent
ROOT = OUTPUT.parents[3]
ASSET = "background_visitor_0001.png"
REFERENCE = ROOT / "art/characters/residents/pajama_resident_lavender_reference_edit_20261026.png"
PREVIOUS = ROOT / "godot/assets/candidates/blender_background_visitor"
SOURCES = [
    ("User edit", REFERENCE),
    ("Previous", PREVIOUS / "front" / ASSET),
    ("New front", OUTPUT / "front" / ASSET),
    ("New right", OUTPUT / "right" / ASSET),
    ("New rear", OUTPUT / "rear" / ASSET),
]


def measure(image):
    alpha = image.getchannel("A").point(lambda value: 255 if value >= 128 else 0)
    box = alpha.getbbox()
    width, height = alpha.crop(box).size
    pixels = image.load()
    face = []
    cloth = Counter()
    for y in range(box[1], box[3]):
        for x in range(box[0], box[2]):
            r, g, b, a = pixels[x, y]
            if a < 245:
                continue
            if 78 <= r <= 144 and 95 <= g <= 151 and 8 <= g-r <= 34 and 1 <= b-g <= 30:
                face.append((x, y, (r, g, b)))
            if b-g >= 15 and r-g >= 4 and r >= 145:
                cloth[r, g, b] += 1

    face_width = max(x for x, _, _ in face)-min(x for x, _, _ in face)+1
    face_bottom = max(y for _, y, _ in face)-box[1]+1
    face_rgb = Counter(rgb for _, _, rgb in face).most_common(1)[0][0]
    top_band = alpha.crop((box[0], box[1], box[2], box[1]+round(height*0.04)))
    ear_centers = []
    for start, end in ((0, width//2), (width//2, width)):
        area = top_band.crop((start, 0, end, top_band.height))
        weights = [sum(bool(area.getpixel((x, y))) for y in range(area.height))
                   for x in range(area.width)]
        if sum(weights):
            center = start + sum(x*w for x, w in enumerate(weights))/sum(weights)
            ear_centers.append(round((center-width/2)/height, 3))
    return {
        "alpha_128_bbox": box,
        "width_over_height": round(width/height, 3),
        "face_width_over_height": round(face_width/height, 3),
        "face_bottom_over_height": round(face_bottom/height, 3),
        "ear_center_x_over_height": ear_centers,
        "cloth_modal_srgb": cloth.most_common(1)[0][0],
        "face_modal_srgb": face_rgb,
    }


def silhouette(image):
    mask = image.getchannel("A").point(lambda value: 255 if value >= 128 else 0)
    crop = mask.crop(mask.getbbox())
    resized = crop.resize((round(crop.width/crop.height*300), 300), Image.Resampling.NEAREST)
    canvas = Image.new("L", (360, 300))
    canvas.paste(resized, ((360-resized.width)//2, 0))
    return set(i for i, value in enumerate(canvas.getdata()) if value)


def episode_sheet(still_path, rear):
    still = Image.open(still_path).convert("RGB")
    if still.size != (960, 540):
        raise ValueError("Expected the 960x540 episode 127 still")
    sheet = Image.new("RGBA", (1080, 426), "#f3efe8")
    draw = ImageDraw.Draw(sheet)
    title = ImageFont.load_default(size=17)
    detail = ImageFont.load_default(size=13)
    panels = [
        (252, "Episode 127 / scene", "Observed resident marked in gold"),
        (649, "Episode 127 / detail", "Observed rear · feet below frame"),
        (933, "Blender / new rear", "Candidate · complete inferred view"),
    ]
    for center, heading, subtitle in panels:
        draw.text((center, 18), heading, font=title, fill="#211c2d", anchor="mt")
        draw.text((center, 43), subtitle, font=detail, fill="#514661", anchor="mt")
    scene = still.resize((464, 261), Image.Resampling.LANCZOS)
    sheet.paste(scene, (20, 68))
    bounds = (262, 398, 398, 540)
    left, top, right, bottom = bounds
    draw.rectangle((20+left*464/960, 68+top*261/540,
                    20+right*464/960, 68+bottom*261/540-1),
                   outline="#ce8600", width=2)
    crop = still.crop(bounds)
    crop = crop.resize((220, round(crop.height*220/crop.width)), Image.Resampling.LANCZOS)
    sheet.paste(crop, (649-crop.width//2, 68))
    alpha_box = rear.getchannel("A").point(lambda a: 255 if a >= 128 else 0).getbbox()
    pose = rear.crop(alpha_box)
    pose = pose.resize((210, round(pose.height*210/pose.width)), Image.Resampling.LANCZOS)
    sheet.alpha_composite(pose, (933-pose.width//2, 68))
    for y, line in (
        (354, "Visible in the still: two round ears, broad hood, narrower body and muted blue-violet cloth."),
        (376, "The crop is cut off. Identity, feet, total height and the exact rear angle remain unconfirmed."),
        (398, "Source: ABEMA episode 127 · frame from Anna Movies repost (anime-episode-127-abema-1.webp)."),
    ):
        draw.text((20, y), line, font=detail, fill="#211c2d")
    sheet.convert("RGB").save(OUTPUT / "episode-127-rear-comparison.png")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--episode-127-still", type=Path, help="Local 960x540 WebP frame")
    args = parser.parse_args()
    images = [Image.open(path).convert("RGBA") for _, path in SOURCES]
    reference_mask = silhouette(images[0])
    metrics = {}
    for (label, path), image in zip(SOURCES[:3], images):
        mask = silhouette(image)
        metrics[label] = measure(image)
        metrics[label]["centered_silhouette_iou"] = round(
            len(mask & reference_mask)/len(mask | reference_mask), 3
        )
        metrics[label]["sha256"] = hashlib.sha256(path.read_bytes()).hexdigest()
    (OUTPUT / "measurements.json").write_text(json.dumps(metrics, indent=2) + "\n")

    sheet = Image.new("RGBA", (1190, 375), "#f3efe8")
    draw = ImageDraw.Draw(sheet)
    label_font = ImageFont.load_default(size=17)
    detail_font = ImageFont.load_default(size=12)
    notes = ["Front reference", "Front baseline", "Front model", "Estimated", "Estimated"]
    for index, ((label, _), image, note) in enumerate(zip(SOURCES, images, notes)):
        center = 119+index*238
        draw.text((center, 18), label, font=label_font, fill="#211c2d", anchor="mt")
        draw.text((center, 43), note, font=detail_font, fill="#514661", anchor="mt")
        alpha = image.getchannel("A").point(lambda value: 255 if value >= 128 else 0)
        crop = image.crop(alpha.getbbox())
        for height, top in ((210, 64), (55, 300)):
            sprite = crop.resize((round(crop.width/crop.height*height), height), Image.Resampling.LANCZOS)
            sheet.alpha_composite(sprite, (center-sprite.width//2, top))
    sheet.convert("RGB").save(OUTPUT / "reference-previous-new.png")
    if args.episode_127_still:
        episode_sheet(args.episode_127_still, images[-1])


if __name__ == "__main__":
    main()
