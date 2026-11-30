"""Adjust the two front-view cuffs independently and render all reference views."""

import argparse
from pathlib import Path
import sys

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
from blender_background_visitor_reference import ASSET, VIEWS, aim_camera
from blender_background_visitor_hood import TARGET as SOURCE, set_camera_driver
from blender_sprites import export

TARGET = "background-visitor-arms.blend"
FRONT_WEIGHT = "max(0, min(1, -camera_y / 6))"


def add_front_offset(owner, path, camera, amount, index=-1):
    initial = getattr(owner, path)
    if index >= 0:
        initial = initial[index]
    animation = owner.animation_data
    channel = animation.drivers.find(path, index=max(0, index)) if animation else None
    if channel:
        channel.driver.expression = f"({channel.driver.expression}) + ({amount!r}) * {FRONT_WEIGHT}"
        return
    channel = owner.driver_add(path, index) if index >= 0 else owner.driver_add(path)
    set_camera_driver(channel.driver, camera, f"{initial!r} + ({amount!r}) * ")


def revise(camera):
    objects = bpy.data.collections[ASSET].objects
    # The left cuff needs more width and lift than the right. A shared
    # transform would erase the difference visible in the user reference.
    for side, x, z, roundness, seam_width, seam_join, roll in (
        (-1, -0.043, 0.033, 0.008, 0.0015, -0.012, -0.045),
        (1, -0.009, 0.016, 0.005, 0.0022, 0.020, 0.0),
    ):
        cuff = objects[f"Sleeve {side}"]
        seam = objects[f"Sleeve seam {side}"]
        for part in (cuff, seam):
            add_front_offset(part, "location", camera, x, 0)
            add_front_offset(part, "location", camera, z, 2)
        add_front_offset(cuff, "scale", camera, roundness, 2)
        if roll:
            add_front_offset(cuff, "rotation_euler", camera, roll, 1)
        add_front_offset(seam, "location", camera, seam_join, 0)
        add_front_offset(seam, "location", camera, -0.010, 1)
        add_front_offset(seam.data, "bevel_depth", camera, seam_width)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--seed", type=Path)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    source = Path(bpy.data.filepath)
    camera = bpy.context.scene.camera
    if args.seed:
        if source.name != SOURCE or args.seed.name != TARGET or args.seed.exists():
            parser.error("Open the hood model and specify a new arms model")
        aim_camera(camera, VIEWS["front"])
        bpy.context.view_layer.update()
        revise(camera)
        bpy.context.preferences.filepaths.file_preview_type = "NONE"
        bpy.ops.wm.save_as_mainfile(filepath=str(args.seed.resolve()))
    elif source.name != TARGET:
        parser.error("Open the editable arms model")
    for name, direction in VIEWS.items():
        aim_camera(camera, direction)
        bpy.context.view_layer.update()
        export(args.out.resolve() / name, [ASSET], [1], 256, "front")


if __name__ == "__main__":
    main()
