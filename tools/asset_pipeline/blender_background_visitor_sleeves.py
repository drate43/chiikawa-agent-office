"""Save and render the visitor's camera-dependent sleeve pose."""

import argparse
from pathlib import Path
import sys

SLEEVES = "background-visitor-sleeves.blend"


def revise(objects, camera):
    # Opposed orthographic views mirror the whole silhouette. Pull the existing
    # cuff and its stitch out in front, then tuck them into the torso at the rear.
    for name in ("Sleeve 1", "Sleeve seam 1"):
        sleeve = objects[name]
        for axis, extension in ((0, 0.185), (2, -0.055)):
            driver = sleeve.driver_add("location", axis).driver
            driver.type = "SCRIPTED"
            camera_y = driver.variables.new()
            camera_y.name = "camera_y"
            camera_y.type = "TRANSFORMS"
            target = camera_y.targets[0]
            target.id = camera
            target.transform_type = "LOC_Y"
            target.transform_space = "WORLD_SPACE"
            rest = sleeve.location[axis]
            driver.expression = f"{rest!r} + ({extension}) * max(0, min(1, -camera_y / 6))"


def render():
    import bpy
    sys.path.insert(0, str(Path(__file__).resolve().parent))

    from blender_background_visitor_reference import ASSET, VIEWS, aim_camera
    from blender_background_visitor_scored import SCORED
    from blender_sprites import export

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--seed", type=Path, help="Save a new sleeve revision .blend")
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    source = Path(bpy.data.filepath)
    camera = bpy.context.scene.camera
    if args.seed:
        if source.name != SCORED or args.seed.name != SLEEVES or args.seed.exists():
            parser.error("Open the scored .blend and provide a new sleeve revision .blend path")
        revise(bpy.data.collections[ASSET].objects, camera)
        aim_camera(camera, VIEWS["front"])
        bpy.context.view_layer.update()
        bpy.context.preferences.filepaths.file_preview_type = "NONE"
        bpy.ops.wm.save_as_mainfile(filepath=str(args.seed.resolve()))
    elif source.name != SLEEVES:
        parser.error("Open the saved sleeve revision .blend for rendering")

    for name, direction in VIEWS.items():
        aim_camera(camera, direction)
        bpy.context.view_layer.update()
        export(args.out.resolve() / name, [ASSET], [1], 256, "front")


def compare():
    import json

    from PIL import Image, ImageChops

    root = Path(__file__).resolve().parents[2]
    evidence = root / "docs/evidence/blender_background_visitor"
    previous = evidence / "scored-model"
    sys.path.insert(0, str(previous))
    from compare_scored import (
        REFERENCE, alpha_box, digest, measure, open_sprite, panel_sheet,
        silhouette, validate_renders,
    )
    import compare_scored

    parser = argparse.ArgumentParser(description="Build comparison plates and measurements")
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--rerender", type=Path, required=True)
    args = parser.parse_args(sys.argv[2:])
    compare_scored.OUTPUT = args.out
    source = root / "art/source" / SLEEVES
    current = validate_renders(args.out, source)
    validate_renders(args.rerender, source, current)
    scored = validate_renders(previous, source.with_name("background-visitor-scored.blend"))
    for view in ("right", "rear"):
        assert current[view].tobytes() == scored[view].tobytes(), view

    user_edit = open_sprite(REFERENCE)
    fronts = [("User edit", user_edit), ("Scored", scored["front"]),
              ("Sleeve revision", current["front"])]
    panel_sheet(fronts, "front-comparison.png", crop_alpha=True)

    def normalize(image, height):
        crop = image.crop(alpha_box(image))
        size = (round(crop.width * height / crop.height), height)
        return crop.resize(size, Image.Resampling.LANCZOS) if size != crop.size else crop

    panel_sheet([(label, normalize(image, 55)) for label, image in fronts], "front-55px.png")
    metrics = {}
    reference_mask = silhouette(user_edit)
    normalized = []
    for label, image in fronts:
        aligned = Image.new("RGBA", (170, 199))
        crop = normalize(image, 199)
        aligned.paste(crop, ((170 - crop.width) // 2, 0))
        normalized.append((label, aligned))
        mask = silhouette(image)
        metrics[label] = {
            **measure(image),
            "centered_silhouette_iou": round(len(mask & reference_mask) / len(mask | reference_mask), 6),
        }

    # The outer edge moves outward from its upper notch, then returns inward.
    for side, roi in (("left", (0, 105, 55, 145)), ("right", (115, 105, 170, 145))):
        panels = []
        for label, image in normalized:
            crop = image.crop(roi)
            panels.append((label, crop.resize((220, 160), Image.Resampling.NEAREST)))
            mask = image.getchannel("A").point(lambda a: 255 if a >= 128 else 0)
            edges = []
            for y in range(roi[1], roi[3]):
                left, _, right, _ = mask.crop((0, y, mask.width, y + 1)).getbbox()
                edges.append(-left if side == "left" else right - 1)
            # Quantify the outward recovery immediately after the hood-to-cuff
            # transition, using the largest ordered outward step in the crop.
            notch, tip = max(
                ((i, j) for i in range(len(edges) - 1) for j in range(i + 1, len(edges))),
                key=lambda pair: edges[pair[1]] - edges[pair[0]],
            )
            metrics[label][f"{side}_sleeve"] = {
                "notch_y": roi[1] + notch,
                "tip_y": roi[1] + tip,
                "notch_to_tip_px": edges[tip] - edges[notch],
                "tip_to_body_px": edges[tip] - edges[-1],
            }
        panel_sheet(panels, f"front-sleeve-{side}.png")

    earlier_plate = open_sprite(previous / "episode-127-rear-before-after.png")
    episode_crop = earlier_plate.crop((28, 48, 233, 262))
    panel_sheet([("Episode 127 / cropped", episode_crop), ("Scored rear", scored["rear"]),
                 ("Sleeve revision rear", current["rear"])], "rear-comparison.png")

    difference = ImageChops.difference(current["front"], scored["front"])
    alpha_delta = difference.getchannel("A").getbbox()
    assert alpha_delta is not None
    assert alpha_delta[0] >= 181 and alpha_delta[1] >= 137 and alpha_delta[3] <= 171
    combined = difference.getchannel("A")
    for channel in difference.split()[:3]:
        combined = ImageChops.lighter(combined, channel)
    visible_delta = combined.point(lambda delta: 255 if delta >= 16 else 0).getbbox()
    rear_alpha = current["rear"].getchannel("A").point(lambda a: 255 if a >= 128 else 0)
    rear_edges = {}
    for y in (110, 145, 152, 155, 157, 165, 175):
        left, _, right, _ = rear_alpha.crop((0, y, 256, y + 1)).getbbox()
        rear_edges[y] = {"left": left, "right_inclusive": right - 1, "width": right - left}
    alpha = current["front"].getchannel("A").getbbox()
    # Match the stored scene scale and prior placement evidence without Godot.
    scale = 0.27
    metrics["verification"] = {
        "blender": "5.3.0",
        "source_sha256": digest(source),
        "scored_seed_sha256": digest(source.with_name("background-visitor-scored.blend")),
        "user_edit_sha256": digest(REFERENCE),
        "reopened_render_pixels_match": ["front", "right", "rear"],
        "pixels_match_scored": ["right", "rear"],
        "front_changed_alpha_bbox": alpha_delta,
        "front_max_rgba_delta_at_least_16_bbox": visible_delta,
        "rear_alpha_128_rows": rear_edges,
        "pivot": [128, 226],
        "placement": {
            "method": "Offline alpha bounds and scene scale, with prior recorded anchor and route",
            "alpha_nonzero_bbox": alpha,
            "scale": scale,
            "world_width_px": round((alpha[2] - alpha[0]) * scale, 2),
            "world_height_px": round((alpha[3] - alpha[1]) * scale, 2),
            "world_bottom_minus_pivot_px": round((alpha[3] - 1 - 226) * scale, 2),
            "prior_anchor": [974, 201],
            "prior_route_clearance_px": 82.20,
        },
    }
    (args.out / "measurements.json").write_text(json.dumps(metrics, indent=2) + "\n")


if __name__ == "__main__":
    if sys.argv[1:2] == ["--compare"]:
        compare()
    else:
        render()
