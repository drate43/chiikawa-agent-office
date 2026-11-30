"""Compare the scored renders and verify their Blender manifests (requires Pillow)."""

import argparse
import hashlib
import json
from pathlib import Path
import sys

from PIL import Image, ImageDraw, ImageFont

OUTPUT = Path(__file__).resolve().parent
BASELINE = OUTPUT.parent / "reference-model"
sys.path.insert(0, str(BASELINE))
from compare import ASSET, REFERENCE, ROOT, measure, silhouette

VIEWS = ("front", "right", "rear")


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def open_sprite(path):
    with Image.open(path) as image:
        return image.convert("RGBA")


def alpha_box(image):
    return image.getchannel("A").point(lambda value: 255 if value >= 128 else 0).getbbox()


def validate_renders(directory, source, expected=None):
    renders = {}
    for view in VIEWS:
        folder = directory / view
        manifest = json.loads((folder / "sprites.json").read_text())
        asset = manifest["assets"]["background_visitor"]
        entry, = asset["frames"]
        image = open_sprite(folder / ASSET)
        assert manifest["blender"] == "5.3.0", view
        assert manifest["source"] == {"file": source.name, "sha256": digest(source)}, view
        assert asset["size"] == [256, 256] and image.size == (256, 256), view
        assert entry == {"file": ASSET, "frame": 1, "pivot": [128, 226],
                         "sha256": digest(folder / ASSET)}, view
        assert image.getchannel("A").getextrema() == (0, 255), view
        if expected is not None:
            assert image.tobytes() == expected[view].tobytes(), view
        renders[view] = image
    return renders


def panel_sheet(panels, filename, crop_alpha=False):
    panel_width = 260
    sheet = Image.new("RGBA", (panel_width * len(panels), 332), "#f3efe8")
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.load_default(size=16)
    for index, (label, image) in enumerate(panels):
        center = panel_width * index + panel_width // 2
        draw.text((center, 18), label, fill="#211c2d", font=font, anchor="mt")
        if crop_alpha:
            image = image.crop(alpha_box(image))
            width = round(image.width * 246 / image.height)
            image = image.resize((width, 246), Image.Resampling.LANCZOS)
        sheet.alpha_composite(image, (center - image.width // 2, 48))
    sheet.convert("RGB").save(OUTPUT / filename)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--episode-127-still", type=Path, required=True)
    parser.add_argument("--rerender", type=Path, help="Validate pixels from an independent reopen")
    args = parser.parse_args()
    source = ROOT / "art/source/background-visitor-scored.blend"
    renders = validate_renders(OUTPUT, source)
    if args.rerender:
        validate_renders(args.rerender, source, renders)

    front_paths = [REFERENCE, BASELINE / "front" / ASSET, OUTPUT / "front" / ASSET]
    front_labels = ("User edit", "Reference front", "Scored front")
    front_images = [open_sprite(path) for path in front_paths]
    reference_mask = silhouette(front_images[0])
    metrics = {}
    for label, path, image in zip(front_labels, front_paths, front_images):
        mask = silhouette(image)
        metrics[label] = {
            **measure(image),
            "centered_silhouette_iou": round(len(mask & reference_mask) / len(mask | reference_mask), 3),
            "sha256": digest(path),
        }
    panel_sheet(list(zip(front_labels, front_images)), "front-before-after.png", crop_alpha=True)

    still = open_sprite(args.episode_127_still)
    assert still.size == (960, 540)
    crop = still.crop((262, 398, 398, 540))
    crop = crop.resize((205, 214), Image.Resampling.LANCZOS)
    previous_rear = open_sprite(BASELINE / "rear" / ASSET)
    panel_sheet(
        [("Episode 127 / cropped", crop), ("Reference rear", previous_rear),
         ("Scored rear", renders["rear"])],
        "episode-127-rear-before-after.png",
    )
    for label, image in (("Reference rear", previous_rear), ("Scored rear", renders["rear"])):
        alpha = image.getchannel("A")
        spans = {}
        for y in (110, 130, 145, 155, 160, 166, 175, 190, 205):
            row = alpha.crop((0, y, 256, y + 1)).point(lambda value: 255 if value >= 128 else 0)
            left, _, right, _ = row.getbbox()
            spans[y] = {"left": left, "right_inclusive": right - 1, "width": right - left}
        metrics[label] = {"alpha_128_bbox": alpha_box(image), "row_spans": spans}
    metrics["verification"] = {
        "source_sha256": digest(source),
        "episode_127_still_sha256": digest(args.episode_127_still),
        "reopened_render_pixels_match": args.rerender is not None,
        "pivot": [128, 226],
        "alpha_128_bottom_y": {view: alpha_box(image)[3] - 1 for view, image in renders.items()},
    }
    (OUTPUT / "measurements.json").write_text(json.dumps(metrics, indent=2) + "\n")


if __name__ == "__main__":
    main()
