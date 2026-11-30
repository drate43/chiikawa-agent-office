r"""Build and render the hooded visitor's editable motion scenes.

Build from the static source:
    blender -b art/source/background-visitor.blend --python-exit-code 1 \
      --python tools/asset_pipeline/blender_background_visitor_motion.py -- \
      --seed art/source/background-visitor-motion.blend \
      --out godot/assets/candidates/blender_background_visitor/motion
To render edits, open background-visitor-motion.blend and omit --seed.
"""

import argparse
from math import radians
from pathlib import Path
import sys

import bpy
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from blender_background_visitor import ASSET, VIEWS, aim_camera
from blender_sprites import export


# Each pose holds (label, hood lift, hood pitch/bank/turn, torso sway/lift,
# right sleeve raise, boot offsets). Boots use (forward, lift) in model space.
STILL = ((0, 0), (0, 0))
POSES = {
    "idle": (
        ("Rest", 0, (0, 0, 0), (0, 0), 0, STILL),
        ("Inhale", 0.021, (-1, -1, 0), (0, 0.014), 0, STILL),
        ("Full breath", 0.038, (-2, 0, 0), (0, 0.027), 0, STILL),
        ("Exhale", 0.013, (1, 1, 0), (0, 0.009), 0, STILL),
    ),
    "look": (
        ("Notice", 0.016, (-3, 2, 7), (0, 0.010), 0, STILL),
        ("Glance right", 0.023, (-5, 5, 22), (0.012, 0.017), 0, STILL),
        ("Follow up", 0.010, (-12, 3, 15), (0.008, 0.009), 0, STILL),
        ("Center", 0, (0, 0, 0), (0, 0), 0, STILL),
    ),
    "greet": (
        ("Ready", 0, (2, -3, -2), (-0.021, -0.020), 12, STILL),
        ("Raise sleeve", 0.019, (-2, 4, 0), (-0.030, 0.014), 110, STILL),
        ("Wave out", 0.027, (-3, -3, 3), (0.015, 0.021), 76, STILL),
        ("Wave in", 0.017, (-1, 4, 0), (-0.014, 0.012), 119, STILL),
        ("Lower sleeve", 0.007, (2, -2, 0), (-0.008, 0.005), 34, STILL),
        ("Rest", 0, (0, 0, 0), (0, 0), 0, STILL),
    ),
    "walk": (
        ("Near boot contact", 0.005, (-3, 0, 0), (0, 0.007), 0, ((0.20, 0), (-0.19, 0))),
        ("Near boot plant", -0.017, (-5, 0, 0), (0, -0.014), 0, ((0.07, 0), (-0.23, 0.09))),
        ("Far boot passes", 0.025, (-1, 0, 0), (0, 0.025), 0, ((-0.09, 0), (0.04, 0.16))),
        ("Far boot contact", 0.005, (-3, 0, 0), (0, 0.007), 0, ((-0.19, 0), (0.20, 0))),
        ("Far boot plant", -0.017, (-5, 0, 0), (0, -0.014), 0, ((-0.23, 0.09), (0.07, 0))),
        ("Near boot passes", 0.025, (-1, 0, 0), (0, 0.025), 0, ((0.04, 0.16), (-0.09, 0))),
    ),
}

HEAD_PARTS = ("Hood and cloth nubs", "Opening binding", "Face inset", "Eye -1", "Eye 1", "Mouth")


def smooth_weight(value, start, end):
    t = min(1.0, max(0.0, (value - start) / (end - start)))
    return t * t * (3.0 - 2.0 * t)


def animate(scene, collection, poses):
    objects = {obj.name.split(".", 1)[0]: obj for obj in collection.objects}
    suit = objects["Jumpsuit, sleeves and boots"]
    suit.shape_key_add(name="Basis")
    shoulder = Vector((0.40, -0.005, 0.77))
    neck = Vector((0, 0.02, 0.92))
    hood = bpy.data.objects.new("Hood pose", None)
    collection.objects.link(hood)
    hood.location = neck
    hood.empty_display_size = 0.10
    for name in HEAD_PARTS:
        part = objects[name]
        part.parent = hood
        part.location -= neck

    details = [objects[name] for name in ("Offset brass clasp", "Back neck cloth tab")]
    detail_positions = [part.location.copy() for part in details]
    shape_keys = []
    for label, _, _, sway_lift, sleeve_raise, boots in poses:
        sway, lift = sway_lift
        if not (sway or lift or sleeve_raise or boots != STILL):
            shape_keys.append(None)
            continue
        shape = suit.shape_key_add(name=label)
        shape_keys.append(shape)
        reach = min(sleeve_raise / 76, 1)
        sleeve_reach = Vector((0.17 * reach, -0.09 * reach, 0))
        sleeve_rotation = Matrix.Rotation(radians(-sleeve_raise), 3, "Y")
        for vertex, point in zip(suit.data.vertices, shape.data):
            rest = vertex.co + suit.location
            x, _, z = rest
            upper = smooth_weight(z, 0.21, 0.52)
            offset = Vector((sway * upper, 0, lift * upper))
            if sleeve_raise and x > 0.34:
                sleeve = smooth_weight(x, 0.34, 0.53) * smooth_weight(z, 0.33, 0.47)
                offset += sleeve * (shoulder + sleeve_rotation @ (rest - shoulder) + sleeve_reach - rest)
            forward, sole_lift = boots[0 if x < 0 else 1]
            boot = (1 - smooth_weight(z, 0.115, 0.39)) * smooth_weight(abs(x), 0.03, 0.115)
            offset.y -= forward * boot
            offset.z += sole_lift * boot
            point.co = vertex.co + offset

    looping = scene.name in {"idle", "walk"}
    keyed_poses = list(poses) + ([poses[0]] if looping else [])
    for frame, (_, hood_lift, angles, sway_lift, _, _) in enumerate(keyed_poses, 1):
        sway, lift = sway_lift
        hood.location = neck + Vector((sway, 0, hood_lift))
        hood.rotation_euler = tuple(radians(angle) for angle in angles)
        hood.keyframe_insert(data_path="location", frame=frame)
        hood.keyframe_insert(data_path="rotation_euler", frame=frame)
        for part, position in zip(details, detail_positions):
            part.location = position + Vector((sway, 0, lift))
            part.keyframe_insert(data_path="location", frame=frame)
        active = shape_keys[(frame - 1) % len(poses)]
        for shape in shape_keys:
            if shape is not None:
                shape.value = float(shape == active)
                shape.keyframe_insert(data_path="value", frame=frame)
    for frame, (label, *_) in enumerate(poses, 1):
        scene.timeline_markers.new(label, frame=frame)
    scene.frame_end = len(poses)
    scene.render.fps = 8
    scene.render.resolution_x = scene.render.resolution_y = 256
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.frame_set(1)


def seed(path):
    template = bpy.context.scene
    window = bpy.context.window
    template.collection.children[ASSET].name = "Template geometry"
    # Full copies keep each clip independently editable on frames starting at one.
    scenes = {}
    for name in POSES:
        window.scene = template
        bpy.ops.scene.new(type="FULL_COPY")
        scenes[name] = window.scene
        scenes[name].name = name
    window.scene = scenes["idle"]
    bpy.data.scenes.remove(template)
    for name, scene in scenes.items():
        window.scene = scene
        collection = next(child for child in scene.collection.children if child.name.startswith("Template geometry"))
        # Collection datablock names are global, while the export contract is shared.
        collection.name = f"{name} geometry"
        animate(scene, collection, POSES[name])
        aim_camera(scene.camera, VIEWS["right" if name == "walk" else "front"])
    window.scene = scenes["idle"]
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(path), compress=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--seed", type=Path, help="Build a new motion .blend from the open static source")
    parser.add_argument("--out", required=True, type=Path)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :])
    if args.seed:
        if args.seed.exists() or args.seed.suffix != ".blend":
            parser.error("--seed requires a new .blend file")
        seed(args.seed.resolve())
    for name in POSES:
        scene = bpy.data.scenes[name]
        bpy.context.window.scene = scene
        collection = scene.collection.children[f"{name} geometry"]
        collection.name = ASSET
        try:
            export(args.out.resolve() / name, [ASSET], range(1, scene.frame_end + 1), 256, "front")
        finally:
            collection.name = f"{name} geometry"


if __name__ == "__main__":
    main()
