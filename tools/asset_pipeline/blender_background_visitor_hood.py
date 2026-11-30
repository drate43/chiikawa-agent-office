"""Save a front-view hood profile correction and render its three orthographic views."""

import argparse
from pathlib import Path
import sys

import bpy
from bpy_extras.object_utils import world_to_camera_view

sys.path.insert(0, str(Path(__file__).resolve().parent))
from blender_background_visitor_reference import ASSET, VIEWS, aim_camera
from blender_sprites import export

SOURCE = "background-visitor-sleeves.blend"
TARGET = "background-visitor-hood.blend"

# Normalized front row and silhouette expansion on each side, in 256px output pixels.
# Crown rises independently above the existing face opening.
PROFILE = [
    (18, 0.0, 0.0), (25, 3.2, 5.0), (35, 4.2, 6.3),
    (45, 3.4, 4.0), (60, 2.3, 2.3), (75, 0.2, 0.2),
    (85, -0.5, -0.5), (95, -2.2, -2.2), (104, -2.2, -2.2),
    (110, 1.6, -0.5), (114, 1.8, 0.0), (117, 0.0, 0.0),
]


def revise(scene, camera):
    objects = bpy.data.collections[ASSET].objects
    suit = objects["Continuous hood and suit"]
    base = suit.shape_key_add(name="Original torso and hood")
    shaped = suit.shape_key_add(name="Reference front hood")
    pixel = camera.data.ortho_scale / 256.0
    for original, adjusted in zip(base.data, shaped.data):
        coord = original.co
        projected = world_to_camera_view(scene, camera, suit.matrix_world @ coord)
        row = (1.0 - projected.y) * 256.0 - 29.0
        for start, end in zip(PROFILE, PROFILE[1:]):
            if start[0] <= row < end[0]:
                t = (row - start[0]) / (end[0] - start[0])
                t = t * t * (3.0 - 2.0 * t)
                axis = 1 if coord.x < 0 else 2
                offset = start[axis] + (end[axis] - start[axis]) * t
                fade = min(1.0, abs(coord.x) / 0.32)
                adjusted.co.x += (-1.0 if coord.x < 0 else 1.0) * offset * fade * pixel
                break
        # Keep the face, ears, cuffs and body geometry separate from the crown.
        rise = max(0.0, 1.0 - (coord.x / 0.40) ** 2)
        rise *= max(0.0, min(1.0, (coord.z - 1.55) / 0.19))
        adjusted.co.z += 5.0 * pixel * rise

    set_camera_driver(shaped.driver_add("value").driver, camera)
    # Maintain the original projected face opening when the wider hood moves
    # in front of its rim. The orthographic front view ignores depth shifts.
    for obj in objects:
        if obj.name == "Slate face panel and dark binding" or obj.name.startswith("Cheek stitch "):
            rest = obj.location.y
            driver = obj.driver_add("location", 1).driver
            set_camera_driver(driver, camera, f"{rest!r} - 0.09 * ")


def set_camera_driver(driver, camera, prefix=""):
    camera_y = driver.variables.new()
    camera_y.name = "camera_y"
    camera_y.type = "TRANSFORMS"
    camera_y.targets[0].id = camera
    camera_y.targets[0].transform_type = "LOC_Y"
    camera_y.targets[0].transform_space = "WORLD_SPACE"
    driver.expression = prefix + "max(0, min(1, -camera_y / 6))"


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
            parser.error("Open the sleeve model and specify a new hood model")
        aim_camera(camera, VIEWS["front"])
        bpy.context.view_layer.update()
        revise(scene, camera)
        bpy.context.preferences.filepaths.file_preview_type = "NONE"
        bpy.ops.wm.save_as_mainfile(filepath=str(args.seed.resolve()))
    elif source.name != TARGET:
        parser.error("Open the saved hood model")
    for name, direction in VIEWS.items():
        aim_camera(camera, direction)
        bpy.context.view_layer.update()
        export(args.out.resolve() / name, [ASSET], [1], 256, "front")


if __name__ == "__main__":
    main()
