"""Render local Blender source files to transparent Godot sprite candidates."""

import argparse
import hashlib
import json
import math
from pathlib import Path
import sys

import bpy
from bpy_extras.object_utils import world_to_camera_view


def material(name, rgb):
    result = bpy.data.materials.new(name)
    result.use_nodes = True
    nodes = result.node_tree.nodes
    nodes.clear()
    output = nodes.new("ShaderNodeOutputMaterial")
    emission = nodes.new("ShaderNodeEmission")
    emission.inputs["Color"].default_value = (*rgb, 1)
    result.node_tree.links.new(emission.outputs[0], output.inputs["Surface"])
    return result


def oval(name, collection, center, radii, paint):
    x, y, z = center
    rx, ry = radii
    points = [
        (x + rx * math.cos(i * math.tau / 48), y + ry * math.sin(i * math.tau / 48), z)
        for i in range(48)
    ]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(points, [], [list(range(len(points)))])
    obj = bpy.data.objects.new(name, mesh)
    collection.objects.link(obj)
    mesh.materials.append(paint)
    return obj


def seed(source):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    ink = material("Plum ink", (0.09, 0.041, 0.081))
    mint = material("Mint coat", (0.38, 0.74, 0.48))
    rose = material("Peach", (0.95, 0.38, 0.31))
    cream = material("Cream", (0.95, 0.85, 0.60))
    for name in ("mint_visitor", "seed_basket"):
        collection = bpy.data.collections.new(name)
        scene.collection.children.link(collection)
        pivot = bpy.data.objects.new("Ground pivot", None)
        pivot["sprite_pivot"] = True
        pivot.location = (0, -1.35, 0)
        collection.objects.link(pivot)

    visitor = bpy.data.collections["mint_visitor"]
    for x in (-0.40, 0.40):
        foot = [
            oval("Foot ink", visitor, (x, -1.13, 0), (0.28, 0.20), ink),
            oval("Foot fill", visitor, (x, -1.11, 0.01), (0.23, 0.15), mint),
        ]
        for obj in foot:
            for frame in range(1, 5):
                obj.location.y = 0.12 if frame == (2 if x < 0 else 4) else 0
                obj.keyframe_insert(data_path="location", frame=frame)
    scene.frame_end = 4
    scene.frame_set(1)
    oval("Coat ink", visitor, (0, -0.23, 0.02), (0.94, 1.01), ink)
    oval("Coat fill", visitor, (0, -0.22, 0.03), (0.88, 0.95), mint)
    oval("Apron", visitor, (0, -0.60, 0.04), (0.55, 0.39), cream)
    for x in (-0.33, 0.33):
        oval("Eye", visitor, (x, 0.08, 0.05), (0.06, 0.09), ink)
    for x in (-0.53, 0.53):
        oval("Cheek", visitor, (x, -0.10, 0.05), (0.11, 0.055), rose)
    oval("Mouth", visitor, (0, -0.055, 0.05), (0.07, 0.045), ink)
    oval("Bud", visitor, (-0.32, 0.78, 0.02), (0.24, 0.33), ink)
    oval("Bud fill", visitor, (-0.32, 0.78, 0.03), (0.18, 0.27), rose)
    oval("Leaf", visitor, (0.16, 0.88, 0.01), (0.34, 0.16), mint)

    basket = bpy.data.collections["seed_basket"]
    oval("Handle outline", basket, (0, -0.27, 0), (0.62, 0.57), ink)
    oval("Handle opening", basket, (0, -0.27, 0.01), (0.49, 0.46), cream)
    oval("Basket outline", basket, (0, -0.91, 0.02), (0.85, 0.42), ink)
    oval("Basket body", basket, (0, -0.90, 0.03), (0.78, 0.35), cream)
    for x, paint in [(-0.43, mint), (0, rose), (0.43, mint)]:
        oval("Seed packet", basket, (x, -0.73, 0.05), (0.18, 0.25), paint)

    camera_data = bpy.data.cameras.new("Sprite Camera")
    camera_data.type = "ORTHO"
    camera_data.ortho_scale = 3.45
    camera = bpy.data.objects.new("Sprite Camera", camera_data)
    scene.collection.objects.link(camera)
    camera.location = (0, 0, 8)
    scene.camera = camera
    scene.view_settings.view_transform = "Standard"
    scene.render.engine = "BLENDER_EEVEE"
    bpy.ops.wm.save_as_mainfile(filepath=str(source))


def pose_mint_visitor(collection, direction, frame):
    # The original visitor is made of flat layers in the camera plane.
    # Set a profile or rear pose using those layers and the existing foot lifts.
    stride = (0.16, 0.05, -0.16, -0.05)[(frame - 1) % 4]
    for obj in collection.objects:
        if obj.type != "MESH":
            continue
        name = obj.name
        layer = name.split(".", 1)[0]
        if direction == "back":
            obj.hide_render = layer in {"Eye", "Cheek", "Mouth", "Apron"}
            obj.scale.x = -1
        elif layer.startswith("Foot"):
            obj.scale.x = 0.78
            obj.delta_location.x = stride if name.endswith(".001") else -stride
        elif layer in {"Eye", "Cheek"}:
            obj.hide_render = name.endswith(".001")
            obj.delta_location.x = 0.74 if layer == "Eye" else 0.87
        elif layer == "Mouth":
            obj.scale.x = 0.58
            obj.delta_location.x = 0.59
        elif layer == "Apron":
            obj.scale.x = 0.33
            obj.delta_location.x = 0.43
        else:
            obj.scale.x = 0.78


def pose_mint_diagonal(collection, direction, frame):
    rear = direction == "back_diagonal"
    phase = (frame - 1) % 4
    stride = (0.12, 0.035, -0.12, -0.035)[phase]
    body_bob = (0, 0.025, 0, 0.025)[phase]
    for obj in collection.objects:
        if obj.type != "MESH":
            continue
        layer, _, suffix = obj.name.partition(".")
        if layer.startswith("Foot"):
            right = bool(suffix)
            planted = right == (phase in ((0, 1) if rear else (1, 2)))
            obj.scale.x = 0.80
            obj.delta_location.x = stride if right else -stride
            # Ground the lower sole at the pivot and preserve the source's lift keys.
            obj.delta_location.y = -0.02 if planted else 0.075
        elif layer in {"Eye", "Cheek", "Mouth", "Apron"}:
            obj.hide_render = rear
            if not rear:
                obj.scale.x = 0.78
                obj.delta_location.x = 0.27
                obj.delta_location.y = body_bob - 0.08
                if layer in {"Eye", "Cheek"}:
                    obj.delta_location.y += 0.055 if suffix else -0.025
                    if suffix:
                        obj.scale.x = 0.68
                        obj.delta_location.x = 0.24 if layer == "Eye" else 0.19
        else:
            obj.scale.x = -0.89 if rear else 0.89
            obj.delta_location.x = -0.045 if rear else 0.045
            obj.delta_location.y = body_bob
            if layer in {"Bud", "Bud fill", "Leaf"}:
                obj.delta_location.x += -0.10 if rear else -0.07


def export(dst, names, frames, size, direction):
    scene = bpy.context.scene
    camera = scene.camera
    if camera is None or camera.data.type != "ORTHO":
        raise ValueError("Set an active orthographic camera in the .blend scene")
    collections = {child.name: child for child in scene.collection.children}
    if len(set(names)) != len(names) or any(name not in collections for name in names):
        raise ValueError("Specify distinct top-level asset collections")
    if any(not name.replace("_", "").isalnum() for name in names):
        raise ValueError("Collection names may contain letters, numbers and underscores only")
    dst.mkdir(parents=True, exist_ok=True)
    scene.render.resolution_x = size
    scene.render.resolution_y = size
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    source = Path(bpy.data.filepath)
    if not source.is_file():
        raise ValueError("Open a saved .blend or use --seed")
    manifest = {"version": 1, "status": "local_candidate", "blender": bpy.app.version_string,
                "source": {"file": source.name, "sha256": hashlib.sha256(source.read_bytes()).hexdigest()},
                "assets": {}}
    for name in names:
        collection = collections[name]
        pivots = [obj for obj in collection.all_objects if obj.get("sprite_pivot")]
        if len(pivots) != 1:
            raise ValueError(f"{name}: provide one object with sprite_pivot enabled")
        for child in collections.values():
            child.hide_render = child != collection
        entries = []
        for frame in frames:
            scene.frame_set(frame)
            if name == "mint_visitor" and direction != "front":
                if direction.endswith("_diagonal"):
                    pose_mint_diagonal(collection, direction, frame)
                else:
                    pose_mint_visitor(collection, direction, frame)
            world_pivot = pivots[0].matrix_world.translation
            projected = world_to_camera_view(scene, camera, world_pivot)
            pivot = [round(projected.x * size), round((1 - projected.y) * size)]
            if not all(0 <= value < size for value in pivot):
                raise ValueError(f"{name}: pivot outside the frame")
            output = dst / f"{name}_{frame:04d}.png"
            scene.render.filepath = str(output)
            bpy.ops.render.render(write_still=True)
            image = bpy.data.images.load(str(output), check_existing=False)
            try:
                alpha = image.pixels[:][3::4]
                if not alpha or min(alpha) >= 0.01 or max(alpha) < 0.9:
                    raise ValueError(f"{output.name}: expected both transparent and opaque pixels")
            finally:
                bpy.data.images.remove(image)
            entries.append({"file": output.name, "frame": frame, "pivot": pivot,
                            "sha256": hashlib.sha256(output.read_bytes()).hexdigest()})
        manifest["assets"][name] = {"size": [size, size], "frames": entries}
    (dst / "sprites.json").write_text(json.dumps(manifest, indent=2) + "\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--seed", type=Path, help="Create an editable original demo .blend file")
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--asset", nargs="+", required=True)
    parser.add_argument("--frames", nargs="+", type=int, default=[1])
    parser.add_argument("--direction", choices=("front", "front_diagonal", "side", "back_diagonal", "back"),
                        default="front", help="Pose the original mint_visitor in a right-facing direction")
    parser.add_argument("--size", type=int, default=256, choices=(128, 256, 512))
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :])
    if min(args.frames) < 1 or len(set(args.frames)) != len(args.frames):
        parser.error("--frames requires distinct positive frame numbers")
    if args.seed:
        source = args.seed.resolve()
        if source.suffix != ".blend" or source.exists():
            parser.error("--seed requires a new .blend file")
        source.parent.mkdir(parents=True, exist_ok=True)
        seed(source)
    export(args.out.resolve(), args.asset, args.frames, args.size, args.direction)


if __name__ == "__main__":
    main()
