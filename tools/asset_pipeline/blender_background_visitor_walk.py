"""Key the visitor's separate feet and sleeves and export four walk views."""

import argparse
import hashlib
import json
from math import radians
from pathlib import Path
import shutil
import subprocess
import sys

if "--lock-front" not in sys.argv:
    import bpy
    from bpy_extras.object_utils import world_to_camera_view
    from mathutils import Matrix, Vector

    sys.dont_write_bytecode = True
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    from blender_background_visitor_arms import TARGET as SOURCE
    from blender_background_visitor_reference import ASSET, VIEWS, aim_camera
    from blender_sprites import export

    DIRECTIONS = {**VIEWS, "left": (6, 0, 0)}

TARGET = "background-visitor-walk.blend"
FPS = 6
SIZE = 256
# Forward, lift, pitch per foot, followed by the supporting foot.
POSES = (
    ("Left contact", (0.09, 0, 0), (-0.09, 0, 0), -1),
    ("Right passes", (0, 0, 0), (0, 0.085, -15), -1),
    ("Right contact", (-0.09, 0, 0), (0.09, 0, 0), 1),
    ("Left passes", (0, 0.085, -15), (0, 0, 0), 1),
)


def animate(scene, parts):
    for frame, (label, left, right, support) in enumerate((*POSES, ("Idle", (0, 0, 0), (0, 0, 0), 0)), 1):
        scene.timeline_markers.new(label, frame=frame)
        for side, (forward, lift, pitch) in zip((-1, 1), (left, right)):
            foot = parts[f"Short foot {side}"]
            passing = lift > 0
            foot.delta_location = (side * (0.032 if passing else 0.015 if support else 0), -forward, lift)
            foot.delta_rotation_euler.x = radians(pitch)
            foot.keyframe_insert(data_path="delta_location", frame=frame)
            foot.keyframe_insert(data_path="delta_rotation_euler", frame=frame)

            # Move the cuff and its seam together around the shoulder.
            swing = forward
            shoulder = Vector((side * 0.48, 0, 0.81))
            angle = radians(65 * swing)
            rotation = Matrix.Rotation(angle, 3, "X")
            for name in ("Sleeve", "Sleeve seam"):
                part = parts[f"{name} {side}"]
                # Driven transforms still supply the camera-specific rest shape.
                part.delta_location = rotation @ (part.location - shoulder) + shoulder - part.location
                part.delta_location.z += 0.025 * (1 if passing else 0)
                part.delta_rotation_euler.x = angle
                part.keyframe_insert(data_path="delta_location", frame=frame)
                part.keyframe_insert(data_path="delta_rotation_euler", frame=frame)

    scene.frame_start = 1
    scene.frame_end = len(POSES)
    scene.render.fps = FPS
    scene.render.fps_base = 1
    scene.frame_set(1)


def foot_positions(scene, camera, parts):
    pivot = parts["Ground pivot"].matrix_world.translation
    projected_pivot = world_to_camera_view(scene, camera, pivot)
    frames = []
    for frame in (1, 2, 3, 4, 1):
        scene.frame_set(frame)
        feet = {}
        for side in (-1, 1):
            foot = parts[f"Short foot {side}"]
            sole = foot.matrix_world @ Vector((0, 0, min(vertex.co.z for vertex in foot.data.vertices)))
            projected = world_to_camera_view(scene, camera, sole)
            feet[str(side)] = [round((projected.x - projected_pivot.x) * SIZE, 2),
                              round((projected_pivot.y - projected.y) * SIZE, 2)]
        frames.append({"frame": frame, "support": POSES[frame - 1][3], "sole_px": feet})
    steps = []
    for start, end in zip(frames, frames[1:]):
        support = str(start["support"])
        start_xy, end_xy = start["sole_px"][support], end["sole_px"][support]
        steps.append([round(b - a, 2) for a, b in zip(start_xy, end_xy)])
    return {"frames": frames[:-1], "support_deltas_px": steps}


def lock_front(root, evidence):
    from PIL import Image

    approved = Path(__file__).resolve().parents[2] / "docs/evidence/blender_background_visitor/arms-profile/front"
    front = root / "front"
    idle = root / "idle"
    idle.mkdir(parents=True, exist_ok=True)
    filename = "background_visitor_0001.png"
    for name in (filename, "sprites.json"):
        shutil.copyfile(approved / name, idle / name)

    baseline = Image.open(approved / filename).convert("RGBA")
    regions = {"screen_left_sleeve": (44, 140, 77, 166),
               "screen_right_sleeve": (179, 140, 213, 167),
               "feet": (105, 209, 151, 231)}
    manifest_path = front / "sprites.json"
    manifest = json.loads(manifest_path.read_text())
    measured = []
    for frame in manifest["assets"]["background_visitor"]["frames"]:
        path = front / frame["file"]
        moving = Image.open(path).convert("RGBA")
        locked = baseline.copy()
        for box in regions.values():
            locked.paste(moving.crop(box), box[:2])
        locked.save(path)
        result = Image.open(path).convert("RGBA")
        counts = dict.fromkeys(regions, 0)
        for index, (before, after) in enumerate(zip(baseline.getdata(), result.getdata())):
            if before == after:
                continue
            y, x = divmod(index, baseline.width)
            for name, (x0, y0, x1, y1) in regions.items():
                if x0 <= x < x1 and y0 <= y < y1:
                    counts[name] += 1
                    break
            else:
                raise ValueError(f"{path.name}: pixel changed outside the motion regions")
        measured.append({"frame": frame["frame"], "changed_pixels_by_region": counts, "outside_changed": 0})
        frame["sha256"] = hashlib.sha256(path.read_bytes()).hexdigest()
    manifest_path.write_text(json.dumps(manifest, indent=2) + "\n")
    (evidence / "front-lock.json").write_text(json.dumps({"regions_xyxy": regions, "frames": measured}, indent=2) + "\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--seed", type=Path)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--evidence", type=Path, required=True)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    scene = bpy.context.scene
    camera = scene.camera
    parts = bpy.data.collections[ASSET].objects
    source = Path(bpy.data.filepath)
    if args.seed:
        if source.name != SOURCE or args.seed.name != TARGET or args.seed.exists():
            parser.error("Open the arms model and specify a new walk model")
        aim_camera(camera, DIRECTIONS["front"])
        bpy.context.view_layer.update()
        animate(scene, parts)
        bpy.context.preferences.filepaths.file_preview_type = "NONE"
        bpy.ops.wm.save_as_mainfile(filepath=str(args.seed.resolve()), compress=True)
    elif source.name != TARGET:
        parser.error("Open the editable walk model")

    measurements = {"fps": scene.render.fps, "directions": {}}
    for name, direction in DIRECTIONS.items():
        aim_camera(camera, direction)
        bpy.context.view_layer.update()
        export(args.out.resolve() / name, [ASSET], range(1, scene.frame_end + 1), SIZE, "front")
        if name in ("right", "left"):
            measurements["directions"][name] = foot_positions(scene, camera, parts)

    args.evidence.mkdir(parents=True, exist_ok=True)
    (args.evidence / "support-feet.json").write_text(json.dumps(measurements, indent=2) + "\n")


    subprocess.run(["python3", __file__, "--lock-front", str(args.out.resolve()),
                    str(args.evidence.resolve())], check=True)


if __name__ == "__main__":
    if len(sys.argv) == 4 and sys.argv[1] == "--lock-front":
        lock_front(Path(sys.argv[2]), Path(sys.argv[3]))
    else:
        main()
