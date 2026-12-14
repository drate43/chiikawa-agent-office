"""Bake only Kani's and Kurimanju's bowl performances on their supplied V2 rigs.

At the V2 root:
  blender -b --factory-startup -t 4 --python-exit-code 1 \
      -P art/characters/turns/render_ramen.py -- /absolute/staging
  godot --headless --path godot --script "$PWD/art/characters/turns/pack_ramen.gd" -- /absolute/staging
All renders and editable clips are staged. The full motion libraries are read only.
"""
from pathlib import Path
import runpy
import sys

import bpy
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
stage = Path(args[0]).resolve()
source = Path.cwd() / "art/characters"
sys.path.insert(0, str(source / "turns"))
# additional.py also runs its full export loop at import. Select no full resident.
sys.argv.extend(["only", "ramen_only"])
import additional as poses


def bowl_contact(resident, frame):
    # The default bowl hides the short strands against these two lower faces.
    # Keep both wrists on the rim and leave a small gap up to the mouth.
    lift = {"kani": (0, .022, .063, .092, .087, .071, .032, .007),
            "kurimanju": (0, .026, .089, .105, .097, .057, .021, 0)}[resident][frame]
    bowl = next(o for o, group in poses.groups.items() if group == "bowl" and o.name == "Bowl")
    height = .409 + lift
    shift = height - bowl.location.z
    for obj in [*poses.groups, *poses.props]:
        source = poses.props.get(obj, obj)
        group = poses.groups.get(source)
        if group == "bowl":
            obj.location.z += shift - (.025 if source.name.startswith("Toppings") else 0)
            if obj in poses.props and not source.name.startswith("Toppings"):
                obj.scale.x *= 1.055 / 1.14
                obj.scale.y *= 1.04 / 1.115
        elif group == "noodles":
            obj.hide_render = frame not in (2, 3, 4, 5, 6)
            if obj.hide_render:
                continue
            bottom = height + .223
            top = (.0, .0, .987, 1.004, 1.013, .997, .811, .0)[frame]
            index = round(obj.location.x / .04)
            obj.location = (.048 * index, -1.155, (bottom + top) / 2)
            obj.scale = (.019, .02, (top - bottom) / 2)
            obj.rotation_euler.y = -.154 * index
    view = poses.body.rotation_euler.to_matrix().transposed() @ (
        Vector((0, 0, 1.065)) - poses.cam.location).normalized()
    for side, arm in poses.arms.items():
        palm = poses.palms[side]
        target = palm.matrix_basis.translation
        target.z += shift
        arm.matrix_basis, palm.matrix_basis = poses.arm_pose(
            Vector((side * .462, -.205, .661)), target, Vector((-side, 0, .08)), view)


def bake(resident):
    action = f"{resident}_v1_ramen_S"
    poses.setup(resident)
    keys = []
    for i in range(8):
        poses.render(resident, f"{resident}_v1_ramen", "S", i, 8)
        bowl_contact(resident, i)
        bpy.context.view_layer.update()
        actors = [poses.body, poses.cam, *poses.parts, *poses.palms.values(), *poses.props]
        keys.append({o.name: (o.matrix_basis.copy(), o.hide_render) for o in actors})

    # Retain the village model, its materials, camera scale and outlined props.
    bpy.ops.wm.open_mainfile(filepath=str(source / resident / "solo_3d_v2/motions.blend"))
    scene = bpy.context.scene
    if set(keys[0]) != set(scene.objects.keys()):
        raise ValueError(f"{resident}: rig changed {set(keys[0]) ^ set(scene.objects.keys())}")
    for obj in scene.objects:
        obj.animation_data_clear()
    scene.timeline_markers.clear()
    scene.timeline_markers.new(action, frame=1)
    scene.frame_start = 1
    scene.frame_end = len(keys)
    scene.render.fps = 6
    for frame, pose in enumerate(keys, 1):
        for name, (matrix, hidden) in pose.items():
            obj = scene.objects[name]
            obj.matrix_basis = matrix
            obj.hide_render = obj.hide_viewport = hidden
            for prop in ("location", "rotation_euler", "scale", "hide_render", "hide_viewport"):
                obj.keyframe_insert(data_path=prop, frame=frame)
    scene.frame_set(1)
    dest = stage / resident / "solo_3d_v2"
    dest.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(dest / "ramen.blend"), compress=True)
    runpy.run_path(str(Path(__file__).with_name("render_room_poses.py")), run_name="__main__")


for name in args[1:] or ("kani", "kurimanju"):
    if name not in ("kani", "kurimanju"):
        raise ValueError(name)
    bake(name)
