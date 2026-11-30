"""Edit the static visitor's depth and render common-scale orthographic views."""

import argparse
from math import sqrt
from pathlib import Path
import sys

import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from blender_background_visitor_reference import ASSET, VIEWS, aim_camera
from blender_sprites import export

SOURCE = "background-visitor-arms.blend"
TARGET = "background-visitor-static-depth.blend"
DIAGONAL = 6 / sqrt(2)
VIEWS = {**VIEWS, "quarter": (-DIAGONAL, -DIAGONAL, 0), "left": (6, 0, 0)}


def bump(height, center, radius):
    distance = min(1.0, abs(height - center) / radius)
    return (1.0 - distance * distance) ** 2


def shape_depth(point):
    y = point.y
    hood = bump(point.z, 1.245, 0.47)
    torso = bump(point.z, 0.48, 0.39)
    if y >= 0:
        point.y = y * (1.0 + 0.29 * hood + 0.23 * torso)
    else:
        point.y = y * (1.0 + 0.06 * hood + 0.14 * torso)


def revise(scene, collection):
    parts = collection.objects
    suit = parts["Continuous hood and suit"]
    for key in suit.data.shape_keys.key_blocks:
        for vertex in key.data:
            shape_depth(vertex.co)
    suit.data.update()

    # Keep the face inset flush as the front textile surface deepens.
    panel = parts["Slate face panel and dark binding"]
    for vertex in panel.data.vertices:
        shape_depth(vertex.co)
    panel.data.update()
    for part in parts:
        if part.name.startswith(("Cheek stitch ", "Button rim ", "Button center ")):
            shape_depth(part.location)

    # Separate the soles in depth and keep the near cuff on the rounded body.
    # X/Z and the feet's ground contact remain where the front model put them.
    for side, cuff_depth, foot_depth in ((-1, -0.120, 0.073), (1, -0.110, -0.059)):
        parts[f"Sleeve {side}"].location.y += cuff_depth
        parts[f"Sleeve seam {side}"].location.y += cuff_depth
        parts[f"Short foot {side}"].location.y += foot_depth

    # Trace the visible near sleeve against the body, which shares its color.
    sleeves = bpy.data.collections.new("Sleeves for visible contour")
    collection.children.link(sleeves)
    for side in (-1, 1):
        sleeves.objects.link(parts[f"Sleeve {side}"])
    rules = scene.view_layers[0].freestyle_settings.linesets
    line = rules.new("Visible sleeve contour")
    line.select_by_collection = True
    line.collection = sleeves
    line.select_silhouette = True
    line.select_border = False
    line.select_crease = False
    line.linestyle = rules[0].linestyle.copy()
    line.linestyle.thickness = 1.6
    driver = line.linestyle.driver_add("thickness").driver
    camera_x = driver.variables.new()
    camera_x.name = "camera_x"
    camera_x.type = "TRANSFORMS"
    camera_x.targets[0].id = scene.camera
    camera_x.targets[0].transform_type = "LOC_X"
    camera_x.targets[0].transform_space = "WORLD_SPACE"
    driver.expression = "1.6 * min(1, camera_x * camera_x / 36)"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--seed", type=Path)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    source = Path(bpy.data.filepath)
    scene = bpy.context.scene
    camera = scene.camera
    if args.seed:
        if source.name != SOURCE or args.seed.name != TARGET or args.seed.exists():
            parser.error("Open the arms model and specify a new static-depth model")
        revise(scene, bpy.data.collections[ASSET])
        aim_camera(camera, VIEWS["front"])
        bpy.context.view_layer.update()
        bpy.context.preferences.filepaths.file_preview_type = "NONE"
        bpy.ops.wm.save_as_mainfile(filepath=str(args.seed.resolve()), compress=True)
    elif source.name not in (SOURCE, TARGET):
        parser.error("Open either the baseline or static-depth model")
    for name, direction in VIEWS.items():
        aim_camera(camera, direction)
        bpy.context.view_layer.update()
        export(args.out.resolve() / name, [ASSET], [1], 256, "front")


if __name__ == "__main__":
    main()
